// Poké Auction — two players start with the same purse of PokéCoins and
// bid blind on 12 mystery Pokémon (only a couple of clues are shown).
// Once both teams of 6 are complete, the server simulates a 6v6 battle and
// the winner scores by how many of their Pokémon are still standing.

export const STARTING_COINS = 25;
export const TEAM_SIZE = 6;
export const TOTAL_LOTS = TEAM_SIZE * 2;

// A new lot stays open this long, so both players have time to read the
// clues before it goes to the turn player by default.
export const OPENING_WINDOW_MS = 45000;
// Every raise resets the bid clock to this.
export const RAISE_WINDOW_MS = 10000;
// How long the only player with coins gets to read the clues and choose
// Keep or Give before the lot defaults to Keep.
export const DECISION_WINDOW_MS = 45000;
// How long a revealed Pokémon stays on screen before the next lot opens.
export const REVEAL_PAUSE_MS = 3200;
// Shorter pause for lots that are handed out automatically (one team full).
export const AUTO_REVEAL_PAUSE_MS = 2000;
// Brief beat between "match found" and the first lot so both clients can
// render the board before the clock starts.
export const MATCH_INTRO_MS = 2500;

// The opening price of every contested lot: the turn player holds it at
// this bid until the opponent raises.
export const OPENING_BID = 1;
export const ALLOWED_RAISES = [1, 2, 3, 4, 5] as const;

// Scoring: a flat win bonus plus a bonus per surviving Pokémon, so a
// bigger margin of victory is worth more on the leaderboard.
export const WIN_BONUS = 50;
export const POINTS_PER_SURVIVOR = 50;

export type PokemonTier =
  'legendary' | 'mythical' | 'pseudo' | 'starter' | 'evolved' | 'wildcard';

export type MoveCategory = 'physical' | 'special';

export interface BattleMove {
  name: string; // display name, e.g. "Aura Sphere"
  type: string;
  power: number;
  accuracy: number; // 0-100; 100 also covers "never misses"
  category: MoveCategory;
  priority: number;
}

// Everything the server knows about one auction Pokémon. The name, art and
// stats stay server-side until the lot is resolved.
export interface AuctionPokemon {
  id: number;
  name: string;
  spriteUrl: string;
  types: string[];
  tier: PokemonTier;
  stats: {
    hp: number;
    attack: number;
    defense: number;
    specialAttack: number;
    specialDefense: number;
    speed: number;
  };
  moves: BattleMove[];
  clues: string[];
}

// What clients see once a Pokémon has been revealed.
export interface RevealedPokemon {
  id: number;
  name: string;
  spriteUrl: string;
  types: string[];
  tier: PokemonTier;
  baseStatTotal: number;
  moves: string[];
}

export type LotMode = 'bid' | 'decide' | 'auto';
// 'thrown' is shown to players as "Given"; the wire value stays the same
// so already-installed clients keep working.
export type AcquiredHow = 'bid' | 'kept' | 'thrown' | 'auto';

export type MatchPhase =
  'intro' | 'bidding' | 'reveal' | 'battle' | 'finished' | 'aborted';

export interface PublicPlayer {
  userId: string;
  username: string;
  coins: number;
  team: RevealedPokemon[];
}

export interface PublicLot {
  number: number; // 1-based
  clues: string[];
  mode: LotMode;
  turnUserId: string;
  highestBid: number;
  leaderUserId: string | null;
  deciderUserId: string | null;
  timerMs: number; // remaining when this snapshot was sent
  timerTotalMs: number;
}

export interface PublicReveal {
  lotNumber: number;
  pokemon: RevealedPokemon;
  winnerUserId: string;
  price: number;
  how: AcquiredHow;
}

export interface BidLogEntry {
  userId: string;
  username: string;
  raise: number;
  total: number;
}

export interface BattleEvent {
  kind: 'send_out' | 'attack' | 'miss' | 'immune' | 'faint' | 'info';
  text: string;
  side: 0 | 1 | null;
  // Team index of each side's active Pokémon after this event.
  active: [number, number];
  // Current HP percentage of every team member after this event.
  hp: [number[], number[]];
  damage?: number;
  effectiveness?: number;
  critical?: boolean;
}

export interface BattleOutcome {
  log: BattleEvent[];
  winnerUserId: string;
  survivors: [number, number];
  pointsAwarded: number;
}

export interface PublicMatchState {
  matchId: string;
  phase: MatchPhase;
  players: [PublicPlayer, PublicPlayer];
  totalLots: number;
  teamSize: number;
  startingCoins: number;
  lot: PublicLot | null;
  reveal: PublicReveal | null;
  bidLog: BidLogEntry[];
  battle: BattleOutcome | null;
  message: string | null;
}

export const POKE_AUCTION_EVENTS = {
  JOIN_QUEUE: 'auction:joinQueue',
  LEAVE_QUEUE: 'auction:leaveQueue',
  BID: 'auction:bid',
  DECIDE: 'auction:decide',
  QUEUE_UPDATE: 'auction:queueUpdate',
  PREPARING: 'auction:preparing',
  STATE: 'auction:state',
  ERROR: 'auction:error',
} as const;
