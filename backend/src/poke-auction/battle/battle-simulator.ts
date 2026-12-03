import { getEffectiveness } from '../../type-clash/type-effectiveness';
import {
  AuctionPokemon,
  BattleEvent,
  BattleMove,
} from '../types/poke-auction.types';

// A simplified level-50 singles battle: each side sends its team out in the
// order the Pokémon were won, every turn both active Pokémon pick their
// most damaging move against the current opponent, and the faster one (or
// the one using a priority move) strikes first. Damage follows the
// main-series formula with STAB, type effectiveness, critical hits,
// accuracy and a random roll, so stronger and better-matched teams win
// more often without every battle being a foregone conclusion.

const LEVEL = 50;
// Safety valve for stalemates (e.g. two Pokémon that can't touch each
// other); real battles end in a few dozen turns.
const MAX_TURNS = 150;
const CRIT_CHANCE = 1 / 24;

export type Rng = () => number;

export interface BattleSide {
  trainer: string;
  team: AuctionPokemon[];
}

export interface BattleResult {
  log: BattleEvent[];
  winnerSide: 0 | 1;
  survivors: [number, number];
}

interface Fighter {
  mon: AuctionPokemon;
  maxHp: number;
  hp: number;
  attack: number;
  defense: number;
  specialAttack: number;
  specialDefense: number;
  speed: number;
}

const hpStat = (base: number) =>
  Math.floor(((2 * base + 31) * LEVEL) / 100) + LEVEL + 10;
const otherStat = (base: number) =>
  Math.floor(((2 * base + 31) * LEVEL) / 100) + 5;

function toFighter(mon: AuctionPokemon): Fighter {
  const maxHp = hpStat(mon.stats.hp);
  return {
    mon,
    maxHp,
    hp: maxHp,
    attack: otherStat(mon.stats.attack),
    defense: otherStat(mon.stats.defense),
    specialAttack: otherStat(mon.stats.specialAttack),
    specialDefense: otherStat(mon.stats.specialDefense),
    speed: otherStat(mon.stats.speed),
  };
}

function effectiveness(move: BattleMove, defender: Fighter): number {
  return defender.mon.types.reduce(
    (mult, t) => mult * getEffectiveness(move.type, t),
    1,
  );
}

function baseDamage(move: BattleMove, attacker: Fighter, defender: Fighter) {
  const physical = move.category === 'physical';
  const a = physical ? attacker.attack : attacker.specialAttack;
  const d = physical ? defender.defense : defender.specialDefense;
  const stab = attacker.mon.types.includes(move.type) ? 1.5 : 1;
  const raw =
    Math.floor(
      Math.floor((Math.floor((2 * LEVEL) / 5) + 2) * move.power * (a / d)) / 50,
    ) + 2;
  return raw * stab * effectiveness(move, defender);
}

function expectedDamage(
  move: BattleMove,
  attacker: Fighter,
  defender: Fighter,
) {
  return baseDamage(move, attacker, defender) * 0.925 * (move.accuracy / 100);
}

function chooseMove(
  attacker: Fighter,
  defender: Fighter,
  rng: Rng,
): BattleMove {
  const moves = attacker.mon.moves;
  // A priority move that should finish the opponent off is always taken.
  const finisher = moves.find(
    (m) =>
      m.priority > 0 &&
      baseDamage(m, attacker, defender) * 0.85 >= defender.hp &&
      effectiveness(m, defender) > 0,
  );
  if (finisher) return finisher;
  const ranked = [...moves].sort(
    (a, b) =>
      expectedDamage(b, attacker, defender) -
      expectedDamage(a, attacker, defender),
  );
  // Occasionally go with the second-best option so replays feel varied.
  if (ranked.length > 1 && rng() < 0.15) {
    const second = ranked[1];
    if (expectedDamage(second, attacker, defender) > 0) return second;
  }
  return ranked[0];
}

const pick = <T>(rng: Rng, options: T[]): T =>
  options[Math.floor(rng() * options.length) % options.length];

export function simulateBattle(
  sides: [BattleSide, BattleSide],
  rng: Rng = Math.random,
): BattleResult {
  const teams: [Fighter[], Fighter[]] = [
    sides[0].team.map(toFighter),
    sides[1].team.map(toFighter),
  ];
  const active: [number, number] = [0, 0];
  const log: BattleEvent[] = [];

  const hpSnapshot = (): [number[], number[]] => [
    teams[0].map((f) => Math.round((f.hp / f.maxHp) * 100)),
    teams[1].map((f) => Math.round((f.hp / f.maxHp) * 100)),
  ];
  const push = (event: Omit<BattleEvent, 'active' | 'hp'>) =>
    log.push({ ...event, active: [active[0], active[1]], hp: hpSnapshot() });

  const nameOf = (side: 0 | 1) => teams[side][active[side]].mon.name;
  const aliveCount = (side: 0 | 1) =>
    teams[side].filter((f) => f.hp > 0).length;

  push({
    kind: 'info',
    side: null,
    text: `${sides[0].trainer} and ${sides[1].trainer} step onto the battlefield!`,
  });
  for (const side of [0, 1] as const) {
    push({
      kind: 'send_out',
      side,
      text: `${sides[side].trainer} leads with ${nameOf(side)}!`,
    });
  }

  let turn = 0;
  while (aliveCount(0) > 0 && aliveCount(1) > 0 && turn < MAX_TURNS) {
    turn++;
    const moves: [BattleMove, BattleMove] = [
      chooseMove(teams[0][active[0]], teams[1][active[1]], rng),
      chooseMove(teams[1][active[1]], teams[0][active[0]], rng),
    ];
    const speed0 = teams[0][active[0]].speed;
    const speed1 = teams[1][active[1]].speed;
    let order: [0 | 1, 0 | 1];
    if (moves[0].priority !== moves[1].priority) {
      order = moves[0].priority > moves[1].priority ? [0, 1] : [1, 0];
    } else if (speed0 !== speed1) {
      order = speed0 > speed1 ? [0, 1] : [1, 0];
    } else {
      order = rng() < 0.5 ? [0, 1] : [1, 0];
    }

    for (const side of order) {
      const foe = (1 - side) as 0 | 1;
      const attacker = teams[side][active[side]];
      const defender = teams[foe][active[foe]];
      if (attacker.hp <= 0 || defender.hp <= 0) continue;
      const move = moves[side];
      const a = attacker.mon.name;
      const d = defender.mon.name;

      const eff = effectiveness(move, defender);
      if (eff === 0) {
        push({
          kind: 'immune',
          side,
          effectiveness: 0,
          text: `${a} used ${move.name}, but it doesn't affect ${d}…`,
        });
        continue;
      }
      if (rng() * 100 >= move.accuracy) {
        push({
          kind: 'miss',
          side,
          text: pick(rng, [
            `${a} used ${move.name}! ${d} jumped and dodged the attack. No damage taken.`,
            `${a} used ${move.name}, but ${d} sidestepped it at the last second!`,
            `${a}'s ${move.name} went wide — ${d} is untouched!`,
          ]),
        });
        continue;
      }
      const critical = rng() < CRIT_CHANCE;
      const roll = 0.85 + rng() * 0.15;
      const damage = Math.max(
        1,
        Math.floor(
          baseDamage(move, attacker, defender) * roll * (critical ? 1.5 : 1),
        ),
      );
      const dealt = Math.min(damage, defender.hp);
      defender.hp -= dealt;

      let text = `${a} used ${move.name}! It hits ${d}. ${d} lost ${dealt} HP.`;
      if (critical) text += ' A critical hit!';
      if (eff > 1) text += " It's super effective!";
      else if (eff < 1) text += " It's not very effective…";
      push({
        kind: 'attack',
        side,
        text,
        damage: dealt,
        effectiveness: eff,
        critical,
      });

      if (defender.hp <= 0) {
        push({
          kind: 'faint',
          side: foe,
          text: pick(rng, [
            `${d} fainted!`,
            `${d} is knocked out!`,
            `${d} can't battle anymore!`,
          ]),
        });
      }
    }

    // Replace fainted actives with the next Pokémon still able to battle.
    for (const side of [0, 1] as const) {
      if (teams[side][active[side]].hp > 0) continue;
      const next = teams[side].findIndex((f) => f.hp > 0);
      if (next === -1) continue;
      active[side] = next;
      push({
        kind: 'send_out',
        side,
        text: pick(rng, [
          `${sides[side].trainer} sends out ${nameOf(side)}!`,
          `Go, ${nameOf(side)}! ${sides[side].trainer} sends in the next challenger.`,
          `${nameOf(side)} enters the battle for ${sides[side].trainer}!`,
        ]),
      });
    }
  }

  const survivors: [number, number] = [aliveCount(0), aliveCount(1)];
  let winnerSide: 0 | 1;
  if (survivors[0] !== survivors[1]) {
    winnerSide = survivors[0] > survivors[1] ? 0 : 1;
  } else {
    // Only reachable via the turn cap: fall back to remaining HP share.
    const share = (side: 0 | 1) =>
      teams[side].reduce((sum, f) => sum + f.hp / f.maxHp, 0);
    winnerSide = share(0) >= share(1) ? 0 : 1;
  }
  push({
    kind: 'info',
    side: winnerSide,
    text: `${sides[winnerSide].trainer} wins the battle with ${survivors[winnerSide]} Pokémon still standing!`,
  });
  return { log, winnerSide, survivors };
}

// Small deterministic PRNG (mulberry32) so tests can replay a battle.
export function seededRng(seed: number): Rng {
  let a = seed >>> 0;
  return () => {
    a = (a + 0x6d2b79f5) >>> 0;
    let t = a;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}
