import { seededRng, simulateBattle } from './battle/battle-simulator';
import { buildClues } from './data/clues';
import { buildMoveset, lookupMove, prettifyMoveName } from './data/moves';
import {
  FULLY_EVOLVED_IDS,
  LEGENDARY_IDS,
  LOT_RECIPE,
  MYTHICAL_IDS,
  PSEUDO_LEGENDARY_IDS,
  STARTER_FINAL_IDS,
} from './data/pokemon-pools';
import { PokeAuctionMatch, UNCONTESTED_WINDOW_MS } from './poke-auction-match';
import {
  AuctionPokemon,
  DECISION_WINDOW_MS,
  MATCH_INTRO_MS,
  OPENING_WINDOW_MS,
  PublicMatchState,
  RAISE_WINDOW_MS,
  REVEAL_PAUSE_MS,
  STARTING_COINS,
} from './types/poke-auction.types';

function mon(
  id: number,
  name: string,
  types: string[],
  base: number,
  moveSlugs: string[],
): AuctionPokemon {
  return {
    id,
    name,
    spriteUrl: `https://example.com/${id}.png`,
    types,
    tier: 'evolved',
    stats: {
      hp: base,
      attack: base,
      defense: base,
      specialAttack: base,
      specialDefense: base,
      speed: base,
    },
    moves: moveSlugs.map((s) => lookupMove(s)!),
    clues: ['clue one', 'clue two', 'clue three'],
  };
}

const strongTeam = () =>
  Array.from({ length: 6 }, (_, i) =>
    mon(900 + i, `Titan${i}`, ['dragon'], 130, ['outrage', 'earthquake']),
  );
const weakTeam = () =>
  Array.from({ length: 6 }, (_, i) =>
    mon(800 + i, `Tiny${i}`, ['normal'], 40, ['tackle']),
  );

describe('pokemon pools', () => {
  it('uses the 2/2/2/2/2/2 lot recipe', () => {
    expect(LOT_RECIPE).toHaveLength(12);
    for (const tier of [
      'legendary',
      'mythical',
      'pseudo',
      'starter',
      'evolved',
      'wildcard',
    ]) {
      expect(LOT_RECIPE.filter((t) => t === tier)).toHaveLength(2);
    }
  });

  it('keeps the tier lists disjoint', () => {
    const all = [
      ...LEGENDARY_IDS,
      ...MYTHICAL_IDS,
      ...PSEUDO_LEGENDARY_IDS,
      ...STARTER_FINAL_IDS,
      ...FULLY_EVOLVED_IDS,
    ];
    expect(new Set(all).size).toBe(all.length);
  });
});

describe('moves', () => {
  it('formats PokeAPI slugs as display names', () => {
    expect(prettifyMoveName('aura-sphere')).toBe('Aura Sphere');
    expect(prettifyMoveName('land-s-wrath')).toBe("Land's Wrath");
  });

  it('builds a STAB-first set only from learnable moves', () => {
    const moves = buildMoveset({
      types: ['fighting', 'steel'],
      attack: 110,
      specialAttack: 115,
      learnableMoves: [
        'aura-sphere',
        'flash-cannon',
        'dark-pulse',
        'extreme-speed',
        'ice-punch',
        'not-a-real-move',
      ],
    });
    const names = moves.map((m) => m.name);
    expect(names).toContain('Aura Sphere');
    expect(names).toContain('Flash Cannon');
    expect(moves.length).toBeLessThanOrEqual(4);
    expect(names).not.toContain('Not A Real Move');
  });

  it('falls back to a same-type move when the learnset is empty', () => {
    const moves = buildMoveset({
      types: ['ghost'],
      attack: 50,
      specialAttack: 130,
      learnableMoves: [],
    });
    expect(moves[0].name).toBe('Shadow Ball');
  });
});

describe('clues', () => {
  it('never mentions the Pokémon name', () => {
    const details = {
      id: 448,
      name: 'lucario',
      displayName: 'Lucario',
      spriteUrl: '',
      types: ['fighting', 'steel'],
      stats: {
        hp: 70,
        attack: 110,
        defense: 70,
        specialAttack: 115,
        specialDefense: 70,
        speed: 90,
      },
      generation: 4,
      color: 'blue',
      genus: 'Aura Pokémon',
      isLegendary: false,
      isMythical: false,
      heightM: 1.2,
      weightKg: 54,
      hasPreEvolution: true,
      moveNames: [],
    };
    for (let seed = 1; seed < 40; seed++) {
      const clues = buildClues(
        details,
        'evolved',
        [lookupMove('aura-sphere')!],
        seededRng(seed),
      );
      expect(clues).toHaveLength(3);
      for (const clue of clues)
        expect(clue.toLowerCase()).not.toContain('lucario');
    }
  });
});

describe('simulateBattle', () => {
  it('lets a much stronger team win with survivors to spare', () => {
    const result = simulateBattle(
      [
        { trainer: 'Ash', team: strongTeam() },
        { trainer: 'Gary', team: weakTeam() },
      ],
      seededRng(7),
    );
    expect(result.winnerSide).toBe(0);
    expect(result.survivors[1]).toBe(0);
    expect(result.survivors[0]).toBeGreaterThan(3);
    expect(result.log[0].kind).toBe('info');
    expect(result.log.some((e) => e.kind === 'faint')).toBe(true);
  });

  it('is reproducible with the same seed', () => {
    const run = () =>
      simulateBattle(
        [
          { trainer: 'A', team: strongTeam() },
          { trainer: 'B', team: strongTeam() },
        ],
        seededRng(42),
      );
    expect(run().log.map((e) => e.text)).toEqual(run().log.map((e) => e.text));
  });

  it('reports immunity instead of dealing damage', () => {
    const ghosts = Array.from({ length: 6 }, (_, i) =>
      mon(700 + i, `Spook${i}`, ['ghost'], 80, ['shadow-ball', 'crunch']),
    );
    const result = simulateBattle(
      [
        { trainer: 'Normals', team: weakTeam() },
        { trainer: 'Ghosts', team: ghosts },
      ],
      seededRng(3),
    );
    expect(result.log.some((e) => e.kind === 'immune')).toBe(true);
    expect(result.winnerSide).toBe(1);
    expect(result.survivors[1]).toBe(6);
  });
});

describe('PokeAuctionMatch', () => {
  let states: PublicMatchState[];
  let completed: { winnerUserId: string; pointsAwarded: number } | null;
  let match: PokeAuctionMatch;
  const last = () => states[states.length - 1];

  beforeEach(() => {
    jest.useFakeTimers();
    states = [];
    completed = null;
    const lots = [...strongTeam(), ...weakTeam()];
    match = new PokeAuctionMatch(
      'm1',
      [
        { userId: 'u1', username: 'Ash' },
        { userId: 'u2', username: 'Gary' },
      ],
      lots,
      {
        onChange: (s) => states.push(s),
        onComplete: (r) => (completed = r),
      },
      { battleRng: seededRng(1) },
    );
    match.start();
  });

  afterEach(() => {
    match.dispose();
    jest.useRealTimers();
  });

  it('opens lot 1 held by player 1 at the opening bid, without leaking the Pokémon', () => {
    expect(last().phase).toBe('intro');
    jest.advanceTimersByTime(MATCH_INTRO_MS);
    const state = last();
    expect(state.phase).toBe('bidding');
    expect(state.lot).toMatchObject({
      number: 1,
      mode: 'bid',
      turnUserId: 'u1',
      leaderUserId: 'u1',
      highestBid: 1,
    });
    expect(JSON.stringify(state)).not.toContain('Titan0');
  });

  it('gives an uncontested lot to the turn player for 1 coin', () => {
    // The opening window is long enough to read the clues.
    jest.advanceTimersByTime(MATCH_INTRO_MS + OPENING_WINDOW_MS - 1);
    expect(last().phase).toBe('bidding');
    jest.advanceTimersByTime(1);
    const state = last();
    expect(state.phase).toBe('reveal');
    expect(state.reveal).toMatchObject({
      winnerUserId: 'u1',
      price: 1,
      how: 'bid',
    });
    expect(state.players[0].coins).toBe(STARTING_COINS - 1);
    expect(state.players[0].team[0].name).toBe('Titan0');
  });

  it('alternates the default holder each lot', () => {
    jest.advanceTimersByTime(
      MATCH_INTRO_MS + OPENING_WINDOW_MS + REVEAL_PAUSE_MS,
    );
    expect(last().lot).toMatchObject({
      number: 2,
      turnUserId: 'u2',
      leaderUserId: 'u2',
    });
  });

  it('drops to the raise window after a bid and charges the final bidder', () => {
    jest.advanceTimersByTime(MATCH_INTRO_MS + 40_000);
    expect(match.bid('u1', 2)).toBe('You already hold the highest bid');
    expect(match.bid('u2', 7)).toBe('Invalid bid amount');
    expect(match.bid('u2', 3)).toBeNull();
    expect(last().lot).toMatchObject({ highestBid: 4, leaderUserId: 'u2' });
    expect(last().lot!.timerTotalMs).toBe(RAISE_WINDOW_MS);
    jest.advanceTimersByTime(RAISE_WINDOW_MS - 1); // past the opening window
    expect(last().phase).toBe('bidding');
    jest.advanceTimersByTime(1);
    expect(last().reveal).toMatchObject({ winnerUserId: 'u2', price: 4 });
    expect(last().players[1].coins).toBe(STARTING_COINS - 4);
  });

  it('rejects bids above the purse', () => {
    jest.advanceTimersByTime(MATCH_INTRO_MS);
    match.bid('u2', 5); // 6
    match.bid('u1', 5); // 11
    match.bid('u2', 5); // 16
    match.bid('u1', 5); // 21
    expect(match.bid('u2', 5)).toBe('Not enough PokéCoins for that bid');
    expect(last().lot).toMatchObject({ highestBid: 21, leaderUserId: 'u1' });
  });

  it('switches to Keep/Throw once a player is broke, and finishes with a battle', () => {
    jest.advanceTimersByTime(MATCH_INTRO_MS);
    // Player 2 spends everything on lot 1.
    expect(match.bid('u2', 5)).toBeNull(); // 6
    expect(match.bid('u1', 5)).toBeNull(); // 11
    expect(match.bid('u2', 5)).toBeNull(); // 16
    expect(match.bid('u1', 5)).toBeNull(); // 21
    expect(match.bid('u2', 4)).toBeNull(); // 25
    jest.advanceTimersByTime(UNCONTESTED_WINDOW_MS);
    expect(last().players[1].coins).toBe(0);
    jest.advanceTimersByTime(REVEAL_PAUSE_MS);

    const lot = last().lot!;
    expect(lot.mode).toBe('decide');
    expect(lot.deciderUserId).toBe('u1');
    expect(match.bid('u1', 1)).toBe('There is no open bid right now');
    expect(match.decide('u2', 'keep')).toBe('It is not your call');
    expect(match.decide('u1', 'throw')).toBeNull();
    expect(last().reveal).toMatchObject({
      winnerUserId: 'u2',
      how: 'thrown',
      price: 0,
    });

    // Let everything else default (Keep) until teams are full.
    jest.advanceTimersByTime(900_000);
    const final = last();
    expect(final.phase).toBe('battle');
    expect(final.players[0].team).toHaveLength(6);
    expect(final.players[1].team).toHaveLength(6);
    // Once u1 had 6, the rest went to u2 automatically.
    expect(final.battle).not.toBeNull();
    expect(completed).not.toBeNull();
    expect(completed!.pointsAwarded).toBe(final.battle!.pointsAwarded);
  });

  it('defaults an undecided lot to Keep', () => {
    jest.advanceTimersByTime(MATCH_INTRO_MS);
    match.bid('u2', 5);
    match.bid('u1', 5);
    match.bid('u2', 5);
    match.bid('u1', 5);
    match.bid('u2', 4);
    jest.advanceTimersByTime(
      UNCONTESTED_WINDOW_MS + REVEAL_PAUSE_MS + DECISION_WINDOW_MS,
    );
    expect(last().reveal).toMatchObject({ winnerUserId: 'u1', how: 'kept' });
  });

  it('can be aborted', () => {
    match.abort('Gary left');
    expect(last()).toMatchObject({ phase: 'aborted', message: 'Gary left' });
    expect(match.isOver).toBe(true);
  });
});
