import { PokemonTier } from '../types/poke-auction.types';

// Curated National Pokédex ids per auction tier. PokeAPI has no direct
// "pseudo-legendary", "starter" or "fully evolved" flag, so these lists
// are the source of truth for those tiers. Only default forms are used
// (PokeAPI's /pokemon/{id} returns the default form for every id here).

export const LEGENDARY_IDS = [
  144, 145, 146, 150, 243, 244, 245, 249, 250, 377, 378, 379, 380, 381, 382,
  383, 384, 480, 481, 482, 483, 484, 485, 486, 487, 488, 638, 639, 640, 641,
  642, 643, 644, 645, 646, 716, 717, 718, 785, 786, 787, 788, 791, 792, 800,
  888, 889, 890, 894, 895, 896, 897, 898, 1001, 1002, 1003, 1004, 1007, 1008,
];

export const MYTHICAL_IDS = [
  151, 251, 385, 386, 490, 491, 492, 493, 494, 647, 648, 649, 719, 720, 721,
  801, 802, 807, 809, 893, 1025,
];

export const PSEUDO_LEGENDARY_IDS = [
  149, 248, 373, 376, 445, 635, 706, 784, 887, 998,
];

// Final evolutions of every generation's three starters.
export const STARTER_FINAL_IDS = [
  3, 6, 9, 154, 157, 160, 254, 257, 260, 389, 392, 395, 497, 500, 503, 652, 655,
  658, 724, 727, 730, 812, 815, 818, 908, 911, 914,
];

// Fully evolved Pokémon that are not legendary, mythical, pseudo-legendary
// or starters.
export const FULLY_EVOLVED_IDS = [
  26, 59, 62, 65, 68, 76, 94, 103, 115, 121, 127, 128, 130, 131, 134, 135, 136,
  142, 143, 196, 197, 212, 214, 229, 232, 242, 282, 286, 289, 306, 310, 330,
  334, 350, 359, 405, 407, 409, 430, 442, 448, 452, 461, 464, 466, 467, 468,
  470, 471, 473, 475, 477, 478, 530, 534, 553, 571, 609, 612, 637, 663, 681,
  697, 700, 701, 745, 763, 778, 823, 858, 861, 936, 937, 959, 970, 983, 1000,
];

// Not-fully-evolved Pokémon that can only show up in the wildcard slots.
export const MIDDLE_STAGE_IDS = [
  2, 5, 8, 25, 64, 67, 93, 133, 148, 247, 281, 372, 375, 444, 611, 634, 705,
  783, 886, 997,
];

// The 12-lot recipe: 2 of each guaranteed tier plus 2 wildcards that may
// come from any list above (including middle stages).
export const LOT_RECIPE: PokemonTier[] = [
  'legendary',
  'legendary',
  'mythical',
  'mythical',
  'pseudo',
  'pseudo',
  'starter',
  'starter',
  'evolved',
  'evolved',
  'wildcard',
  'wildcard',
];

const TIER_LISTS: Record<Exclude<PokemonTier, 'wildcard'>, number[]> = {
  legendary: LEGENDARY_IDS,
  mythical: MYTHICAL_IDS,
  pseudo: PSEUDO_LEGENDARY_IDS,
  starter: STARTER_FINAL_IDS,
  evolved: FULLY_EVOLVED_IDS,
};

export const WILDCARD_IDS = [
  ...LEGENDARY_IDS,
  ...MYTHICAL_IDS,
  ...PSEUDO_LEGENDARY_IDS,
  ...STARTER_FINAL_IDS,
  ...FULLY_EVOLVED_IDS,
  ...MIDDLE_STAGE_IDS,
];

export function candidateIdsForTier(tier: PokemonTier): number[] {
  return tier === 'wildcard' ? WILDCARD_IDS : TIER_LISTS[tier];
}

// The real tier of a Pokémon, used to label wildcard picks once revealed.
export function tierOfId(id: number): PokemonTier {
  if (LEGENDARY_IDS.includes(id)) return 'legendary';
  if (MYTHICAL_IDS.includes(id)) return 'mythical';
  if (PSEUDO_LEGENDARY_IDS.includes(id)) return 'pseudo';
  if (STARTER_FINAL_IDS.includes(id)) return 'starter';
  if (FULLY_EVOLVED_IDS.includes(id)) return 'evolved';
  return 'wildcard';
}
