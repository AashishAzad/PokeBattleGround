import { randomUUID } from 'node:crypto';
import { Logger } from '@nestjs/common';
import {
  ConnectedSocket,
  MessageBody,
  OnGatewayConnection,
  OnGatewayDisconnect,
  SubscribeMessage,
  WebSocketGateway,
  WebSocketServer,
} from '@nestjs/websockets';
import { Server, Socket } from 'socket.io';
import { WsAuthService } from '../auth/ws-auth.service';
import type { AuthenticatedUser } from '../auth/types/auth.types';
import { GameMode, GameType } from '../game-scores/dto/submit-score.dto';
import { GameScoresService } from '../game-scores/game-scores.service';
import { PokeAuctionMatch } from './poke-auction-match';
import { PokeAuctionPoolService } from './poke-auction-pool.service';
import { POKE_AUCTION_EVENTS } from './types/poke-auction.types';

// How long a finished match lingers before it is dropped, so a client that
// is still playing the battle animation can't be thrown into a new queue
// by stale state.
const FINISHED_MATCH_TTL_MS = 60_000;

interface QueuedPlayer {
  socket: Socket;
  user: AuthenticatedUser;
}

interface ActiveMatch {
  match: PokeAuctionMatch;
  room: string;
  socketsByUserId: Map<string, string>;
}

// Matchmaking + transport for Poké Auction. Matches are strictly two
// players, so instead of one shared lobby the gateway pairs players from a
// queue and runs any number of matches side by side, each in its own
// Socket.IO room. Match state lives in memory next to its timers (the same
// single-instance assumption the other live games make).
@WebSocketGateway({ cors: { origin: '*' } })
export class PokeAuctionGateway
  implements OnGatewayConnection, OnGatewayDisconnect
{
  @WebSocketServer()
  server: Server;

  private readonly logger = new Logger(PokeAuctionGateway.name);
  private queue: QueuedPlayer[] = [];
  private readonly matches = new Map<string, ActiveMatch>();
  private readonly matchIdByUserId = new Map<string, string>();
  // Users whose match is being prepared (lots loading from PokeAPI).
  private readonly preparing = new Set<string>();

  constructor(
    private readonly poolService: PokeAuctionPoolService,
    private readonly gameScoresService: GameScoresService,
    private readonly wsAuth: WsAuthService,
  ) {}

  async handleConnection(client: Socket) {
    const user = await this.wsAuth.authenticate(client);
    if (!user) {
      client.disconnect(true);
    }
  }

  handleDisconnect(client: Socket) {
    this.queue = this.queue.filter((q) => q.socket.id !== client.id);
    const user = client.data.user as AuthenticatedUser | undefined;
    if (!user) return;
    const active = this.activeMatchFor(user.userId);
    if (
      active &&
      active.socketsByUserId.get(user.userId) === client.id &&
      !active.match.isOver
    ) {
      active.match.abort(
        `${user.username} left the match. No points were awarded.`,
      );
      this.cleanupMatch(active.match.matchId);
    }
  }

  @SubscribeMessage(POKE_AUCTION_EVENTS.JOIN_QUEUE)
  async onJoinQueue(@ConnectedSocket() client: Socket) {
    const user = await this.wsAuth.authenticate(client);
    if (!user) {
      client.disconnect(true);
      return;
    }
    if (this.activeMatchFor(user.userId) || this.preparing.has(user.userId)) {
      this.sendError(client, 'You are already in a Poké Auction match');
      return;
    }
    if (this.queue.some((q) => q.user.userId === user.userId)) {
      this.sendError(client, 'You are already waiting for an opponent');
      return;
    }

    const opponent = this.queue.shift();
    if (!opponent) {
      this.queue.push({ socket: client, user });
      client.emit(POKE_AUCTION_EVENTS.QUEUE_UPDATE, { waiting: true });
      return;
    }
    await this.startMatch(opponent, { socket: client, user });
  }

  @SubscribeMessage(POKE_AUCTION_EVENTS.LEAVE_QUEUE)
  onLeaveQueue(@ConnectedSocket() client: Socket) {
    this.queue = this.queue.filter((q) => q.socket.id !== client.id);
    client.emit(POKE_AUCTION_EVENTS.QUEUE_UPDATE, { waiting: false });
  }

  @SubscribeMessage(POKE_AUCTION_EVENTS.BID)
  onBid(
    @ConnectedSocket() client: Socket,
    @MessageBody() payload: { amount?: unknown },
  ) {
    const user = client.data.user as AuthenticatedUser | undefined;
    const active = user ? this.activeMatchFor(user.userId) : undefined;
    if (!user || !active) return;
    const amount = typeof payload?.amount === 'number' ? payload.amount : NaN;
    const error = active.match.bid(user.userId, amount);
    if (error) this.sendError(client, error);
  }

  @SubscribeMessage(POKE_AUCTION_EVENTS.DECIDE)
  onDecide(
    @ConnectedSocket() client: Socket,
    @MessageBody() payload: { choice?: unknown },
  ) {
    const user = client.data.user as AuthenticatedUser | undefined;
    const active = user ? this.activeMatchFor(user.userId) : undefined;
    if (!user || !active) return;
    const choice = payload?.choice;
    if (choice !== 'keep' && choice !== 'throw') {
      this.sendError(client, 'Invalid choice');
      return;
    }
    const error = active.match.decide(user.userId, choice);
    if (error) this.sendError(client, error);
  }

  // ---- match lifecycle ----------------------------------------------------

  private async startMatch(a: QueuedPlayer, b: QueuedPlayer) {
    const matchId = randomUUID();
    const room = `poke-auction:${matchId}`;
    const players = [a, b];
    for (const p of players) {
      this.preparing.add(p.user.userId);
      p.socket.emit(POKE_AUCTION_EVENTS.PREPARING, {
        opponent: (p === a ? b : a).user.username,
      });
    }

    try {
      const lots = await this.poolService.buildLots();
      // Either player may have dropped while the lots were loading.
      const dropped = players.find((p) => p.socket.disconnected);
      if (dropped) {
        const stayer = players.find((p) => p !== dropped)!;
        this.sendError(
          stayer.socket,
          `${dropped.user.username} left before the auction began`,
        );
        stayer.socket.emit(POKE_AUCTION_EVENTS.QUEUE_UPDATE, {
          waiting: false,
        });
        return;
      }

      for (const p of players) await p.socket.join(room);
      const match = new PokeAuctionMatch(
        matchId,
        [
          { userId: a.user.userId, username: a.user.username },
          { userId: b.user.userId, username: b.user.username },
        ],
        lots,
        {
          onChange: (state) =>
            this.server.to(room).emit(POKE_AUCTION_EVENTS.STATE, state),
          onComplete: (result) => {
            void this.finishMatch(matchId, result);
          },
        },
      );
      this.matches.set(matchId, {
        match,
        room,
        socketsByUserId: new Map(
          players.map((p) => [p.user.userId, p.socket.id]),
        ),
      });
      for (const p of players) this.matchIdByUserId.set(p.user.userId, matchId);
      this.logger.log(
        `Poké Auction match ${matchId} started: ${a.user.username} vs ${b.user.username}`,
      );
      match.start();
    } catch (err) {
      const error = err instanceof Error ? err : new Error(String(err));
      this.logger.error(
        `Failed to prepare auction: ${error.message}`,
        error.stack,
      );
      for (const p of players) {
        this.sendError(
          p.socket,
          'Could not prepare the auction — please try again in a moment',
        );
        p.socket.emit(POKE_AUCTION_EVENTS.QUEUE_UPDATE, { waiting: false });
      }
    } finally {
      for (const p of players) this.preparing.delete(p.user.userId);
    }
  }

  private async finishMatch(
    matchId: string,
    result: { winnerUserId: string; pointsAwarded: number },
  ) {
    try {
      await this.gameScoresService.submitScore({
        userId: result.winnerUserId,
        gameType: GameType.POKE_AUCTION,
        mode: GameMode.MULTI,
        score: result.pointsAwarded,
      });
    } catch (err) {
      const error = err instanceof Error ? err : new Error(String(err));
      this.logger.error(`Failed to save auction score: ${error.message}`);
    }
    // Free both players immediately so they can queue again, but keep the
    // room around briefly for any late messages.
    const active = this.matches.get(matchId);
    if (!active) return;
    for (const userId of active.socketsByUserId.keys()) {
      this.matchIdByUserId.delete(userId);
    }
    setTimeout(() => this.cleanupMatch(matchId), FINISHED_MATCH_TTL_MS);
  }

  private cleanupMatch(matchId: string) {
    const active = this.matches.get(matchId);
    if (!active) return;
    active.match.dispose();
    for (const userId of active.socketsByUserId.keys()) {
      if (this.matchIdByUserId.get(userId) === matchId) {
        this.matchIdByUserId.delete(userId);
      }
    }
    this.server.in(active.room).socketsLeave(active.room);
    this.matches.delete(matchId);
  }

  private activeMatchFor(userId: string): ActiveMatch | undefined {
    const matchId = this.matchIdByUserId.get(userId);
    return matchId ? this.matches.get(matchId) : undefined;
  }

  private sendError(client: Socket, message: string) {
    client.emit(POKE_AUCTION_EVENTS.ERROR, { message });
  }
}
