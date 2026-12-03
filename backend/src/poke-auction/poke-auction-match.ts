import { Rng, simulateBattle } from './battle/battle-simulator';
import {
  ALLOWED_RAISES,
  AUTO_REVEAL_PAUSE_MS,
  AcquiredHow,
  AuctionPokemon,
  BattleOutcome,
  BidLogEntry,
  DECISION_WINDOW_MS,
  LotMode,
  MATCH_INTRO_MS,
  MatchPhase,
  OPENING_BID,
  OPENING_WINDOW_MS,
  POINTS_PER_SURVIVOR,
  PublicMatchState,
  PublicReveal,
  RAISE_WINDOW_MS,
  RevealedPokemon,
  REVEAL_PAUSE_MS,
  STARTING_COINS,
  TEAM_SIZE,
  TOTAL_LOTS,
  WIN_BONUS,
} from './types/poke-auction.types';

// When the player who would have to outbid can't afford even +1, there's
// nothing to wait for — the lot closes after this short beat instead.
export const UNCONTESTED_WINDOW_MS = 1500;
const BID_LOG_LENGTH = 6;

export interface MatchPlayer {
  userId: string;
  username: string;
}

interface PlayerState extends MatchPlayer {
  coins: number;
  team: AuctionPokemon[];
}

interface LotState {
  mode: LotMode;
  turnIdx: 0 | 1;
  highestBid: number;
  leaderIdx: 0 | 1 | null;
  deciderIdx: 0 | 1 | null;
  timerEndsAt: number;
  timerTotalMs: number;
}

export interface MatchCallbacks {
  onChange(state: PublicMatchState): void;
  onComplete(result: { winnerUserId: string; pointsAwarded: number }): void;
}

export interface MatchOptions {
  battleRng?: Rng;
  now?: () => number;
}

// The server-authoritative state machine for one Poké Auction match.
// Every public method runs synchronously on in-memory state (no awaits),
// so two bids arriving back to back can never interleave mid-update.
export class PokeAuctionMatch {
  private readonly players: [PlayerState, PlayerState];
  private phase: MatchPhase = 'intro';
  private lotIndex = 0;
  private lot: LotState | null = null;
  private reveal: PublicReveal | null = null;
  private bidLog: BidLogEntry[] = [];
  private battle: BattleOutcome | null = null;
  private message: string | null = null;
  private timer: NodeJS.Timeout | null = null;
  private readonly now: () => number;

  constructor(
    readonly matchId: string,
    players: [MatchPlayer, MatchPlayer],
    private readonly lots: AuctionPokemon[],
    private readonly callbacks: MatchCallbacks,
    private readonly options: MatchOptions = {},
  ) {
    if (lots.length !== TOTAL_LOTS) {
      throw new Error(`A match needs exactly ${TOTAL_LOTS} lots`);
    }
    this.players = [
      { ...players[0], coins: STARTING_COINS, team: [] },
      { ...players[1], coins: STARTING_COINS, team: [] },
    ];
    this.now = options.now ?? Date.now;
  }

  get isOver(): boolean {
    return this.phase === 'battle' || this.phase === 'aborted';
  }

  hasPlayer(userId: string): boolean {
    return this.players.some((p) => p.userId === userId);
  }

  start() {
    this.phase = 'intro';
    this.emit();
    this.schedule(MATCH_INTRO_MS, () => this.openNextLot());
  }

  /** Returns an error message, or null if the raise was accepted. */
  bid(userId: string, raise: number): string | null {
    const lot = this.lot;
    if (this.phase !== 'bidding' || !lot || lot.mode !== 'bid') {
      return 'There is no open bid right now';
    }
    if (!(ALLOWED_RAISES as readonly number[]).includes(raise)) {
      return 'Invalid bid amount';
    }
    const idx = this.indexOf(userId);
    if (idx === null) return 'You are not in this match';
    if (lot.leaderIdx === idx) return 'You already hold the highest bid';
    const total = lot.highestBid + raise;
    const bidder = this.players[idx];
    if (total > bidder.coins) return 'Not enough PokéCoins for that bid';

    lot.highestBid = total;
    lot.leaderIdx = idx;
    this.bidLog = [
      { userId, username: bidder.username, raise, total },
      ...this.bidLog,
    ].slice(0, BID_LOG_LENGTH);
    this.startLotTimer(this.bidWindowFor(lot, RAISE_WINDOW_MS), () =>
      this.closeBidding(),
    );
    this.emit();
    return null;
  }

  /**
   * Keep or Give (sent as 'throw'), for the only player who can still
   * afford anything.
   */
  decide(userId: string, choice: 'keep' | 'throw'): string | null {
    const lot = this.lot;
    if (this.phase !== 'bidding' || !lot || lot.mode !== 'decide') {
      return 'There is no decision to make right now';
    }
    const idx = this.indexOf(userId);
    if (idx === null || lot.deciderIdx !== idx) {
      return 'It is not your call';
    }
    if (choice !== 'keep' && choice !== 'throw') return 'Invalid choice';
    if (choice === 'keep') this.resolveLot(idx, 0, 'kept');
    else this.resolveLot(this.other(idx), 0, 'thrown');
    return null;
  }

  /** Ends the match early, e.g. because a player disconnected. */
  abort(reason: string) {
    if (this.isOver) return;
    this.clearTimer();
    this.phase = 'aborted';
    this.lot = null;
    this.message = reason;
    this.emit();
  }

  dispose() {
    this.clearTimer();
  }

  toPublic(): PublicMatchState {
    const lot = this.lot;
    const current = this.lots[this.lotIndex];
    return {
      matchId: this.matchId,
      phase: this.phase,
      players: [this.publicPlayer(0), this.publicPlayer(1)],
      totalLots: TOTAL_LOTS,
      teamSize: TEAM_SIZE,
      startingCoins: STARTING_COINS,
      lot:
        lot && current
          ? {
              number: this.lotIndex + 1,
              clues: current.clues,
              mode: lot.mode,
              turnUserId: this.players[lot.turnIdx].userId,
              highestBid: lot.highestBid,
              leaderUserId:
                lot.leaderIdx === null
                  ? null
                  : this.players[lot.leaderIdx].userId,
              deciderUserId:
                lot.deciderIdx === null
                  ? null
                  : this.players[lot.deciderIdx].userId,
              timerMs: Math.max(0, lot.timerEndsAt - this.now()),
              timerTotalMs: lot.timerTotalMs,
            }
          : null,
      reveal: this.reveal,
      bidLog: this.bidLog,
      battle: this.battle,
      message: this.message,
    };
  }

  // ---- lot flow -----------------------------------------------------------

  private openNextLot() {
    if (this.lotIndex >= TOTAL_LOTS) {
      this.runBattle();
      return;
    }
    this.reveal = null;
    this.bidLog = [];
    const turnIdx = (this.lotIndex % 2) as 0 | 1;
    const [p0, p1] = this.players;

    // A full team takes no more Pokémon: everything left goes to the other
    // player without bidding.
    const fullIdx =
      p0.team.length >= TEAM_SIZE ? 0 : p1.team.length >= TEAM_SIZE ? 1 : null;
    if (fullIdx !== null) {
      this.phase = 'bidding';
      this.lot = this.newLot('auto', turnIdx, 0, null, null, 0);
      this.resolveLot(this.other(fullIdx), 0, 'auto');
      return;
    }

    const canPay = (p: PlayerState) => p.coins >= OPENING_BID;
    this.phase = 'bidding';
    if (canPay(p0) && canPay(p1)) {
      // Contested lot: the turn player holds it at the opening price.
      this.lot = this.newLot('bid', turnIdx, OPENING_BID, turnIdx, null, 0);
      this.startLotTimer(this.bidWindowFor(this.lot, OPENING_WINDOW_MS), () =>
        this.closeBidding(),
      );
    } else {
      // Only one player (or nobody) can pay, so bidding is meaningless —
      // the player with coins (or the turn player) decides Keep or Give.
      const deciderIdx: 0 | 1 = canPay(p0) ? 0 : canPay(p1) ? 1 : turnIdx;
      this.lot = this.newLot('decide', turnIdx, 0, null, deciderIdx, 0);
      this.startLotTimer(DECISION_WINDOW_MS, () =>
        this.resolveLot(deciderIdx, 0, 'kept'),
      );
    }
    this.emit();
  }

  private closeBidding() {
    const lot = this.lot;
    if (!lot || lot.leaderIdx === null) return;
    this.resolveLot(lot.leaderIdx, lot.highestBid, 'bid');
  }

  private resolveLot(winnerIdx: 0 | 1, price: number, how: AcquiredHow) {
    this.clearTimer();
    const pokemon = this.lots[this.lotIndex];
    const winner = this.players[winnerIdx];
    winner.coins -= price;
    winner.team.push(pokemon);
    this.reveal = {
      lotNumber: this.lotIndex + 1,
      pokemon: toRevealed(pokemon),
      winnerUserId: winner.userId,
      price,
      how,
    };
    this.lot = null;
    this.phase = 'reveal';
    this.lotIndex++;
    this.emit();
    this.schedule(how === 'auto' ? AUTO_REVEAL_PAUSE_MS : REVEAL_PAUSE_MS, () =>
      this.openNextLot(),
    );
  }

  private runBattle() {
    const result = simulateBattle(
      [
        { trainer: this.players[0].username, team: this.players[0].team },
        { trainer: this.players[1].username, team: this.players[1].team },
      ],
      this.options.battleRng,
    );
    const winner = this.players[result.winnerSide];
    const pointsAwarded =
      WIN_BONUS + POINTS_PER_SURVIVOR * result.survivors[result.winnerSide];
    this.battle = {
      log: result.log,
      winnerUserId: winner.userId,
      survivors: result.survivors,
      pointsAwarded,
    };
    this.phase = 'battle';
    this.reveal = null;
    this.lot = null;
    this.emit();
    this.callbacks.onComplete({ winnerUserId: winner.userId, pointsAwarded });
  }

  // ---- helpers ------------------------------------------------------------

  private newLot(
    mode: LotMode,
    turnIdx: 0 | 1,
    highestBid: number,
    leaderIdx: 0 | 1 | null,
    deciderIdx: 0 | 1 | null,
    timerTotalMs: number,
  ): LotState {
    return {
      mode,
      turnIdx,
      highestBid,
      leaderIdx,
      deciderIdx,
      timerEndsAt: this.now() + timerTotalMs,
      timerTotalMs,
    };
  }

  // [fullWindow] (45 s when a lot opens, 10 s after a raise) normally; a
  // short one when the trailing player can't afford to raise at all.
  private bidWindowFor(lot: LotState, fullWindow: number): number {
    if (lot.leaderIdx === null) return fullWindow;
    const challenger = this.players[this.other(lot.leaderIdx)];
    return challenger.coins >= lot.highestBid + 1
      ? fullWindow
      : UNCONTESTED_WINDOW_MS;
  }

  private startLotTimer(ms: number, onExpire: () => void) {
    if (this.lot) {
      this.lot.timerEndsAt = this.now() + ms;
      this.lot.timerTotalMs = ms;
    }
    this.schedule(ms, onExpire);
  }

  private schedule(ms: number, fn: () => void) {
    this.clearTimer();
    this.timer = setTimeout(() => {
      this.timer = null;
      fn();
    }, ms);
  }

  private clearTimer() {
    if (this.timer) clearTimeout(this.timer);
    this.timer = null;
  }

  private indexOf(userId: string): 0 | 1 | null {
    if (this.players[0].userId === userId) return 0;
    if (this.players[1].userId === userId) return 1;
    return null;
  }

  private other(idx: 0 | 1): 0 | 1 {
    return idx === 0 ? 1 : 0;
  }

  private publicPlayer(idx: 0 | 1) {
    const p = this.players[idx];
    return {
      userId: p.userId,
      username: p.username,
      coins: p.coins,
      team: p.team.map(toRevealed),
    };
  }

  private emit() {
    this.callbacks.onChange(this.toPublic());
  }
}

function toRevealed(p: AuctionPokemon): RevealedPokemon {
  const s = p.stats;
  return {
    id: p.id,
    name: p.name,
    spriteUrl: p.spriteUrl,
    types: p.types,
    tier: p.tier,
    baseStatTotal:
      s.hp +
      s.attack +
      s.defense +
      s.specialAttack +
      s.specialDefense +
      s.speed,
    moves: p.moves.map((m) => m.name),
  };
}
