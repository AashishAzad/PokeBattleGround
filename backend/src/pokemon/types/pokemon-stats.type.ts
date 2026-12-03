// Our own internal shape for a Pokémon, deliberately independent of
// PokeAPI's raw (deeply nested) response format. Every game module depends
// on THIS type, never on PokeAPI's response shape directly — that's what
// makes PokemonService swappable/mockable later.
export interface PokemonSummary {
  id: number;
  name: string;
  spriteUrl: string;
  types: string[];
  stats: {
    hp: number;
    attack: number;
    defense: number;
    specialAttack: number;
    specialDefense: number;
    speed: number;
  };
}

// A richer profile used by games that need flavour and battle data
// (Poké Auction): species info for clues, plus the learnable move slugs.
export interface PokemonDetails extends PokemonSummary {
  displayName: string; // proper English name, e.g. "Mr. Mime", "Giratina"
  generation: number; // 1-9
  color: string; // PokeAPI's Pokédex colour, e.g. "blue"
  genus: string | null; // e.g. "Aura Pokémon"
  isLegendary: boolean;
  isMythical: boolean;
  heightM: number;
  weightKg: number;
  hasPreEvolution: boolean;
  moveNames: string[]; // PokeAPI move slugs, e.g. "aura-sphere"
}
