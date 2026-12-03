import { PokemonDetails } from '../../pokemon/types/pokemon-stats.type';
import { BattleMove, PokemonTier } from '../types/poke-auction.types';

// Builds the short "briefing" shown for a mystery lot. Each lot gets three
// clues drawn from three buckets, so players always learn something about
// its look or typing, something about its nature, and one extra detail —
// but never its name, art or full profile.

type Rng = () => number;

const ROMAN = ['', 'I', 'II', 'III', 'IV', 'V', 'VI', 'VII', 'VIII', 'IX'];

const STAT_LABELS: Record<keyof PokemonDetails['stats'], string> = {
  hp: 'HP',
  attack: 'Attack',
  defense: 'Defense',
  specialAttack: 'Special Attack',
  specialDefense: 'Special Defense',
  speed: 'Speed',
};

const cap = (s: string) => s.charAt(0).toUpperCase() + s.slice(1);
const pickFrom = <T>(rng: Rng, items: T[]): T =>
  items[Math.floor(rng() * items.length) % items.length];

const TIER_LINES: Record<PokemonTier, string[]> = {
  legendary: [
    'Legends speak of this Pokémon — it is said to shape the world itself.',
    'A Legendary Pokémon whose power is told in ancient myths.',
  ],
  mythical: [
    'Sightings are so rare that many doubt this Mythical Pokémon even exists.',
    'A Mythical Pokémon, seldom seen by anyone.',
  ],
  pseudo: [
    'The final form of a slow-growing, three-stage line famed for raw power.',
    'Trainers spend ages raising it — its line takes a long time to fully evolve.',
  ],
  starter: [
    'Many trainers chose its first form as their very first partner.',
    'It is the final evolution of a starter Pokémon.',
  ],
  evolved: [
    'It has already reached its final evolution.',
    'A seasoned Pokémon with no further evolutions ahead.',
  ],
  wildcard: [
    'A wildcard — it may still have some growing up to do.',
    'Nobody quite knows what to expect from this one.',
  ],
};

export function buildClues(
  details: PokemonDetails,
  tier: PokemonTier,
  moves: BattleMove[],
  rng: Rng = Math.random,
): string[] {
  const gen = ROMAN[details.generation] ?? `${details.generation}`;
  const appearance = () =>
    `A mostly ${details.color} Pokémon first discovered in Generation ${gen}.`;
  const typing = () => {
    if (details.types.length === 1) {
      return `A pure ${cap(details.types[0])}-type Pokémon.`;
    }
    const shown = pickFrom(rng, details.types);
    return `A dual-type Pokémon — one of its types is ${cap(shown)}.`;
  };
  const genus = () =>
    details.genus
      ? `The Pokédex files it as the "${details.genus}".`
      : typing();
  const tierLine = () => pickFrom(rng, TIER_LINES[tier]);
  const standout = () => {
    const entries = Object.entries(details.stats) as [
      keyof PokemonDetails['stats'],
      number,
    ][];
    const [best] = entries.reduce((a, b) => (b[1] > a[1] ? b : a));
    return `Its standout stat is ${STAT_LABELS[best]}.`;
  };
  const size = () =>
    `It stands about ${details.heightM} m tall and weighs ${details.weightKg} kg.`;
  const signatureMove = () => {
    const strongest = [...moves].sort((a, b) => b.power - a.power)[0];
    return strongest
      ? `In battle it can unleash ${strongest.name}.`
      : standout();
  };

  const primary = rng() < 0.5 ? appearance : typing;
  const other = primary === appearance ? typing : appearance;
  const secondary = pickFrom(rng, [genus, tierLine, standout]);
  const tertiary = pickFrom(rng, [size, signatureMove, other]);

  return [primary(), secondary(), tertiary()];
}
