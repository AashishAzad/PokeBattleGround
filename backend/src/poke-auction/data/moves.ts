import { BattleMove, MoveCategory } from '../types/poke-auction.types';

// A curated table of damaging moves, keyed by PokeAPI's move slug. The
// auction intersects each Pokémon's real PokeAPI learnset with this table,
// so a Pokémon only ever uses moves it can genuinely learn — while we avoid
// fetching hundreds of individual move documents per match.
//
// Moves that need a charge or recharge turn (Hyper Beam, Solar Beam, ...)
// are left out on purpose: the simulator has no multi-turn moves, so they
// would be strictly better here than in the real games.
//
// Tuple: [type, power, accuracy, category, priority]
type MoveRow = [string, number, number, 'p' | 's', number?];

const MOVE_ROWS: Record<string, MoveRow> = {
  // Normal
  tackle: ['normal', 40, 100, 'p'],
  'quick-attack': ['normal', 40, 100, 'p', 1],
  'extreme-speed': ['normal', 80, 100, 'p', 2],
  'body-slam': ['normal', 85, 100, 'p'],
  'double-edge': ['normal', 120, 100, 'p'],
  return: ['normal', 102, 100, 'p'],
  facade: ['normal', 70, 100, 'p'],
  'hyper-voice': ['normal', 90, 100, 's'],
  boomburst: ['normal', 140, 100, 's'],
  'tri-attack': ['normal', 80, 100, 's'],
  slash: ['normal', 70, 100, 'p'],
  headbutt: ['normal', 70, 100, 'p'],
  judgment: ['normal', 100, 100, 's'],
  swift: ['normal', 60, 100, 's'],
  // Fire
  ember: ['fire', 40, 100, 's'],
  flamethrower: ['fire', 90, 100, 's'],
  'fire-blast': ['fire', 110, 85, 's'],
  'heat-wave': ['fire', 95, 90, 's'],
  overheat: ['fire', 130, 90, 's'],
  'flare-blitz': ['fire', 120, 100, 'p'],
  'fire-punch': ['fire', 75, 100, 'p'],
  'fire-fang': ['fire', 65, 95, 'p'],
  'sacred-fire': ['fire', 100, 95, 'p'],
  'blue-flare': ['fire', 130, 85, 's'],
  'v-create': ['fire', 180, 95, 'p'],
  eruption: ['fire', 150, 100, 's'],
  'mystical-fire': ['fire', 75, 100, 's'],
  'fire-lash': ['fire', 80, 100, 'p'],
  'armor-cannon': ['fire', 120, 100, 's'],
  'blaze-kick': ['fire', 85, 90, 'p'],
  'lava-plume': ['fire', 80, 100, 's'],
  // Water
  'water-gun': ['water', 40, 100, 's'],
  surf: ['water', 90, 100, 's'],
  'hydro-pump': ['water', 110, 80, 's'],
  scald: ['water', 80, 100, 's'],
  waterfall: ['water', 80, 100, 'p'],
  'aqua-tail': ['water', 90, 90, 'p'],
  'aqua-jet': ['water', 40, 100, 'p', 1],
  liquidation: ['water', 85, 100, 'p'],
  crabhammer: ['water', 100, 90, 'p'],
  'origin-pulse': ['water', 110, 85, 's'],
  'water-spout': ['water', 150, 100, 's'],
  'steam-eruption': ['water', 110, 95, 's'],
  'hydro-cannon': ['water', 150, 90, 's'],
  'wave-crash': ['water', 120, 100, 'p'],
  'sparkling-aria': ['water', 90, 100, 's'],
  'surging-strikes': ['water', 75, 100, 'p'],
  // Electric
  'thunder-shock': ['electric', 40, 100, 's'],
  thunderbolt: ['electric', 90, 100, 's'],
  thunder: ['electric', 110, 70, 's'],
  'wild-charge': ['electric', 90, 100, 'p'],
  'thunder-punch': ['electric', 75, 100, 'p'],
  'thunder-fang': ['electric', 65, 95, 'p'],
  'volt-tackle': ['electric', 120, 100, 'p'],
  discharge: ['electric', 80, 100, 's'],
  'bolt-strike': ['electric', 130, 85, 'p'],
  'fusion-bolt': ['electric', 100, 100, 'p'],
  'plasma-fists': ['electric', 100, 100, 'p'],
  'zap-cannon': ['electric', 120, 50, 's'],
  'electro-drift': ['electric', 100, 100, 's'],
  'bolt-beak': ['electric', 85, 100, 'p'],
  // Grass
  'vine-whip': ['grass', 45, 100, 'p'],
  'razor-leaf': ['grass', 55, 95, 'p'],
  'energy-ball': ['grass', 90, 100, 's'],
  'giga-drain': ['grass', 75, 100, 's'],
  'leaf-storm': ['grass', 130, 90, 's'],
  'leaf-blade': ['grass', 90, 100, 'p'],
  'wood-hammer': ['grass', 120, 100, 'p'],
  'power-whip': ['grass', 120, 85, 'p'],
  'seed-bomb': ['grass', 80, 100, 'p'],
  'petal-blizzard': ['grass', 90, 100, 'p'],
  'frenzy-plant': ['grass', 150, 90, 's'],
  'seed-flare': ['grass', 120, 85, 's'],
  'drum-beating': ['grass', 80, 100, 'p'],
  'flower-trick': ['grass', 70, 100, 'p'],
  'trop-kick': ['grass', 70, 100, 'p'],
  'horn-leech': ['grass', 75, 100, 'p'],
  // Ice
  'ice-beam': ['ice', 90, 100, 's'],
  blizzard: ['ice', 110, 70, 's'],
  'ice-punch': ['ice', 75, 100, 'p'],
  'ice-fang': ['ice', 65, 95, 'p'],
  'icicle-crash': ['ice', 85, 90, 'p'],
  'ice-shard': ['ice', 40, 100, 'p', 1],
  'freeze-dry': ['ice', 70, 100, 's'],
  'glacial-lance': ['ice', 120, 100, 'p'],
  'ice-burn': ['ice', 140, 90, 's'],
  avalanche: ['ice', 60, 100, 'p'],
  'triple-axel': ['ice', 80, 90, 'p'],
  // Fighting
  'close-combat': ['fighting', 120, 100, 'p'],
  'aura-sphere': ['fighting', 80, 100, 's'],
  'focus-blast': ['fighting', 120, 70, 's'],
  'drain-punch': ['fighting', 75, 100, 'p'],
  'brick-break': ['fighting', 75, 100, 'p'],
  'mach-punch': ['fighting', 40, 100, 'p', 1],
  'dynamic-punch': ['fighting', 100, 50, 'p'],
  'cross-chop': ['fighting', 100, 80, 'p'],
  'sacred-sword': ['fighting', 90, 100, 'p'],
  'secret-sword': ['fighting', 85, 100, 's'],
  superpower: ['fighting', 120, 100, 'p'],
  'high-jump-kick': ['fighting', 130, 90, 'p'],
  'sky-uppercut': ['fighting', 85, 90, 'p'],
  'hammer-arm': ['fighting', 100, 90, 'p'],
  'body-press': ['fighting', 80, 100, 'p'],
  'vacuum-wave': ['fighting', 40, 100, 's', 1],
  'collision-course': ['fighting', 100, 100, 'p'],
  'meteor-assault': ['fighting', 150, 100, 'p'],
  // Poison
  'sludge-bomb': ['poison', 90, 100, 's'],
  'sludge-wave': ['poison', 95, 100, 's'],
  'gunk-shot': ['poison', 120, 80, 'p'],
  'poison-jab': ['poison', 80, 100, 'p'],
  'cross-poison': ['poison', 70, 100, 'p'],
  'malignant-chain': ['poison', 100, 100, 's'],
  // Ground
  earthquake: ['ground', 100, 100, 'p'],
  'earth-power': ['ground', 90, 100, 's'],
  'precipice-blades': ['ground', 120, 85, 'p'],
  'high-horsepower': ['ground', 95, 95, 'p'],
  'drill-run': ['ground', 80, 95, 'p'],
  bulldoze: ['ground', 60, 100, 'p'],
  'mud-shot': ['ground', 55, 95, 's'],
  'land-s-wrath': ['ground', 90, 100, 'p'],
  'thousand-arrows': ['ground', 90, 100, 'p'],
  'headlong-rush': ['ground', 120, 100, 'p'],
  'scorching-sands': ['ground', 70, 100, 's'],
  // Flying
  'brave-bird': ['flying', 120, 100, 'p'],
  hurricane: ['flying', 110, 70, 's'],
  'air-slash': ['flying', 75, 95, 's'],
  'aerial-ace': ['flying', 60, 100, 'p'],
  'drill-peck': ['flying', 80, 100, 'p'],
  aeroblast: ['flying', 100, 95, 's'],
  'dragon-ascent': ['flying', 120, 100, 'p'],
  'oblivion-wing': ['flying', 80, 100, 's'],
  'wing-attack': ['flying', 60, 100, 'p'],
  acrobatics: ['flying', 110, 100, 'p'],
  'bleakwind-storm': ['flying', 100, 80, 's'],
  // Psychic
  psychic: ['psychic', 90, 100, 's'],
  psyshock: ['psychic', 80, 100, 's'],
  psystrike: ['psychic', 100, 100, 's'],
  'zen-headbutt': ['psychic', 80, 90, 'p'],
  'psycho-cut': ['psychic', 70, 100, 'p'],
  extrasensory: ['psychic', 80, 100, 's'],
  psybeam: ['psychic', 65, 100, 's'],
  confusion: ['psychic', 50, 100, 's'],
  'photon-geyser': ['psychic', 100, 100, 's'],
  'prismatic-laser': ['psychic', 160, 100, 's'],
  'luster-purge': ['psychic', 95, 100, 's'],
  'mist-ball': ['psychic', 95, 100, 's'],
  'psycho-boost': ['psychic', 140, 90, 's'],
  'expanding-force': ['psychic', 80, 100, 's'],
  'esper-wing': ['psychic', 80, 100, 's'],
  // Bug
  'x-scissor': ['bug', 80, 100, 'p'],
  'bug-buzz': ['bug', 90, 100, 's'],
  megahorn: ['bug', 120, 85, 'p'],
  'u-turn': ['bug', 70, 100, 'p'],
  'leech-life': ['bug', 80, 100, 'p'],
  'signal-beam': ['bug', 75, 100, 's'],
  'pollen-puff': ['bug', 90, 100, 's'],
  // Rock
  'stone-edge': ['rock', 100, 80, 'p'],
  'rock-slide': ['rock', 75, 90, 'p'],
  'power-gem': ['rock', 80, 100, 's'],
  'rock-tomb': ['rock', 60, 95, 'p'],
  'head-smash': ['rock', 150, 80, 'p'],
  'ancient-power': ['rock', 60, 100, 's'],
  'diamond-storm': ['rock', 100, 95, 'p'],
  'rock-blast': ['rock', 75, 90, 'p'],
  // Ghost
  'shadow-ball': ['ghost', 80, 100, 's'],
  'shadow-claw': ['ghost', 70, 100, 'p'],
  'shadow-sneak': ['ghost', 40, 100, 'p', 1],
  'phantom-force': ['ghost', 90, 100, 'p'],
  'shadow-force': ['ghost', 120, 100, 'p'],
  poltergeist: ['ghost', 110, 90, 'p'],
  hex: ['ghost', 65, 100, 's'],
  'spectral-thief': ['ghost', 90, 100, 'p'],
  'moongeist-beam': ['ghost', 100, 100, 's'],
  'shadow-bone': ['ghost', 85, 100, 'p'],
  'astral-barrage': ['ghost', 120, 100, 's'],
  'bitter-blade': ['fire', 90, 100, 'p'],
  'shadow-punch': ['ghost', 60, 100, 'p'],
  'make-it-rain': ['steel', 120, 100, 's'],
  // Dragon
  'dragon-claw': ['dragon', 80, 100, 'p'],
  'dragon-pulse': ['dragon', 85, 100, 's'],
  'draco-meteor': ['dragon', 130, 90, 's'],
  outrage: ['dragon', 120, 100, 'p'],
  'dragon-rush': ['dragon', 100, 75, 'p'],
  'roar-of-time': ['dragon', 150, 90, 's'],
  'spacial-rend': ['dragon', 100, 95, 's'],
  'dragon-darts': ['dragon', 100, 100, 'p'],
  'scale-shot': ['dragon', 75, 90, 'p'],
  'clanging-scales': ['dragon', 110, 100, 's'],
  'core-enforcer': ['dragon', 100, 100, 's'],
  'dragon-energy': ['dragon', 150, 100, 's'],
  'dynamax-cannon': ['dragon', 100, 100, 's'],
  'glaive-rush': ['dragon', 120, 100, 'p'],
  'breaking-swipe': ['dragon', 60, 100, 'p'],
  'dragon-breath': ['dragon', 60, 100, 's'],
  // Dark
  crunch: ['dark', 80, 100, 'p'],
  'dark-pulse': ['dark', 80, 100, 's'],
  'knock-off': ['dark', 97, 100, 'p'],
  'sucker-punch': ['dark', 70, 100, 'p', 1],
  'night-slash': ['dark', 70, 100, 'p'],
  'foul-play': ['dark', 95, 100, 'p'],
  'throat-chop': ['dark', 80, 100, 'p'],
  'kowtow-cleave': ['dark', 85, 100, 'p'],
  'wicked-blow': ['dark', 75, 100, 'p'],
  'fiery-wrath': ['dark', 90, 100, 's'],
  'hyperspace-fury': ['dark', 100, 100, 'p'],
  bite: ['dark', 60, 100, 'p'],
  'false-surrender': ['dark', 80, 100, 'p'],
  'jaw-lock': ['dark', 80, 100, 'p'],
  'darkest-lariat': ['dark', 85, 100, 'p'],
  // Steel
  'iron-head': ['steel', 80, 100, 'p'],
  'flash-cannon': ['steel', 80, 100, 's'],
  'meteor-mash': ['steel', 90, 90, 'p'],
  'bullet-punch': ['steel', 40, 100, 'p', 1],
  'iron-tail': ['steel', 100, 75, 'p'],
  'heavy-slam': ['steel', 100, 100, 'p'],
  'steel-beam': ['steel', 140, 95, 's'],
  'doom-desire': ['steel', 140, 100, 's'],
  'sunsteel-strike': ['steel', 100, 100, 'p'],
  'behemoth-blade': ['steel', 100, 100, 'p'],
  'behemoth-bash': ['steel', 100, 100, 'p'],
  'gigaton-hammer': ['steel', 160, 100, 'p'],
  'smart-strike': ['steel', 70, 100, 'p'],
  'steel-wing': ['steel', 70, 90, 'p'],
  'gyro-ball': ['steel', 80, 100, 'p'],
  'anchor-shot': ['steel', 80, 100, 'p'],
  // Fairy
  moonblast: ['fairy', 95, 100, 's'],
  'dazzling-gleam': ['fairy', 80, 100, 's'],
  'play-rough': ['fairy', 90, 90, 'p'],
  'spirit-break': ['fairy', 75, 100, 'p'],
  'fleur-cannon': ['fairy', 130, 90, 's'],
  'draining-kiss': ['fairy', 50, 100, 's'],
  'light-of-ruin': ['fairy', 140, 90, 's'],
  'strange-steam': ['fairy', 90, 95, 's'],
  'misty-explosion': ['fairy', 100, 100, 's'],
};

// Guaranteed same-type moves, used when a learnset is unavailable (PokeAPI
// down) or happens to contain nothing from the table above for a type.
const FALLBACK_BY_TYPE: Record<string, { physical: string; special: string }> =
  {
    normal: { physical: 'body-slam', special: 'hyper-voice' },
    fire: { physical: 'fire-punch', special: 'flamethrower' },
    water: { physical: 'waterfall', special: 'surf' },
    electric: { physical: 'wild-charge', special: 'thunderbolt' },
    grass: { physical: 'seed-bomb', special: 'energy-ball' },
    ice: { physical: 'ice-punch', special: 'ice-beam' },
    fighting: { physical: 'brick-break', special: 'aura-sphere' },
    poison: { physical: 'poison-jab', special: 'sludge-bomb' },
    ground: { physical: 'earthquake', special: 'earth-power' },
    flying: { physical: 'aerial-ace', special: 'air-slash' },
    psychic: { physical: 'zen-headbutt', special: 'psychic' },
    bug: { physical: 'x-scissor', special: 'bug-buzz' },
    rock: { physical: 'rock-slide', special: 'power-gem' },
    ghost: { physical: 'shadow-claw', special: 'shadow-ball' },
    dragon: { physical: 'dragon-claw', special: 'dragon-pulse' },
    dark: { physical: 'crunch', special: 'dark-pulse' },
    steel: { physical: 'iron-head', special: 'flash-cannon' },
    fairy: { physical: 'play-rough', special: 'moonblast' },
  };

export function prettifyMoveName(slug: string): string {
  return slug
    .split('-')
    .map((w) => (w === 's' ? "'s" : w.charAt(0).toUpperCase() + w.slice(1)))
    .join(' ')
    .replace(" 's", "'s");
}

export function lookupMove(slug: string): BattleMove | null {
  const row = MOVE_ROWS[slug];
  if (!row) return null;
  const [type, power, accuracy, cat, priority] = row;
  const category: MoveCategory = cat === 'p' ? 'physical' : 'special';
  return {
    name: prettifyMoveName(slug),
    type,
    power,
    accuracy,
    category,
    priority: priority ?? 0,
  };
}

export function isKnownMove(slug: string): boolean {
  return slug in MOVE_ROWS;
}

interface MovesetInput {
  types: string[];
  attack: number;
  specialAttack: number;
  learnableMoves: string[];
}

// Picks a 4-move battle set from what the Pokémon can actually learn:
// the strongest same-type (STAB) move per own type first, then the
// strongest coverage moves of other types, then a priority move if one is
// available. Moves matching the Pokémon's better attacking stat are
// favoured, the same way a sensible trainer would build the set.
export function buildMoveset(input: MovesetInput): BattleMove[] {
  const preferred: MoveCategory =
    input.attack >= input.specialAttack ? 'physical' : 'special';
  const statWeight = (m: BattleMove) =>
    m.category === preferred
      ? 1
      : Math.min(input.attack, input.specialAttack) /
        Math.max(input.attack, input.specialAttack, 1);
  // Very low-accuracy moves and recharge moves are valued a bit lower.
  const value = (m: BattleMove) =>
    Math.min(m.power, 130) * (m.accuracy / 100) * statWeight(m);

  const learnable = [...new Set(input.learnableMoves)]
    .map(lookupMove)
    .filter((m): m is BattleMove => m !== null);

  const chosen: BattleMove[] = [];
  const take = (m: BattleMove | undefined) => {
    if (m && !chosen.some((c) => c.name === m.name)) chosen.push(m);
  };

  for (const type of input.types) {
    const best = learnable
      .filter((m) => m.type === type)
      .sort((a, b) => value(b) - value(a))[0];
    const fallback = FALLBACK_BY_TYPE[type];
    take(
      best ??
        (fallback ? (lookupMove(fallback[preferred]) ?? undefined) : undefined),
    );
  }

  const coverage = learnable
    .filter((m) => !input.types.includes(m.type) && m.priority === 0)
    .sort((a, b) => value(b) - value(a));
  const coveredTypes = new Set(chosen.map((m) => m.type));
  for (const move of coverage) {
    if (chosen.length >= 3) break;
    if (coveredTypes.has(move.type)) continue;
    coveredTypes.add(move.type);
    take(move);
  }

  const priorityMove = learnable
    .filter((m) => m.priority > 0)
    .sort((a, b) => value(b) - value(a))[0];
  if (chosen.length < 4) take(priorityMove);

  // Fill any remaining slots with the next best options.
  for (const move of learnable.sort((a, b) => value(b) - value(a))) {
    if (chosen.length >= 4) break;
    take(move);
  }
  if (chosen.length === 0) take(lookupMove('tackle') ?? undefined);
  return chosen.slice(0, 4);
}
