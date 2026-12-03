import { Injectable, Logger } from '@nestjs/common';
import { PokemonService } from '../pokemon/pokemon.service';
import { buildClues } from './data/clues';
import { buildMoveset } from './data/moves';
import {
  LOT_RECIPE,
  candidateIdsForTier,
  tierOfId,
} from './data/pokemon-pools';
import { AuctionPokemon, PokemonTier } from './types/poke-auction.types';

const MAX_ATTEMPTS_PER_LOT = 4;

// Assembles the 12 mystery lots for one match: 2 Legendary, 2 Mythical,
// 2 pseudo-legendary, 2 fully evolved starters, 2 other fully evolved
// Pokémon and 2 wildcards — all distinct, in random order.
@Injectable()
export class PokeAuctionPoolService {
  private readonly logger = new Logger(PokeAuctionPoolService.name);

  constructor(private readonly pokemonService: PokemonService) {}

  async buildLots(): Promise<AuctionPokemon[]> {
    const used = new Set<number>();
    const lots = await Promise.all(
      LOT_RECIPE.map((tier) => this.loadLot(tier, used)),
    );
    return shuffle(lots);
  }

  private async loadLot(
    tier: PokemonTier,
    used: Set<number>,
  ): Promise<AuctionPokemon> {
    let lastError: unknown;
    for (let attempt = 0; attempt < MAX_ATTEMPTS_PER_LOT; attempt++) {
      // Reserving the id happens synchronously, before any await, so
      // parallel lot loads can never pick the same Pokémon twice.
      const id = pickUnused(candidateIdsForTier(tier), used);
      used.add(id);
      try {
        return await this.toAuctionPokemon(id, tier);
      } catch (err) {
        lastError = err;
        this.logger.warn(
          `Could not load Pokémon #${id} for a ${tier} lot, retrying: ${String(err)}`,
        );
      }
    }
    throw lastError instanceof Error
      ? lastError
      : new Error(`Could not build a ${tier} lot`);
  }

  private async toAuctionPokemon(
    id: number,
    slotTier: PokemonTier,
  ): Promise<AuctionPokemon> {
    const details = await this.pokemonService.getPokemonDetails(id);
    // Wildcards are labelled with what they really turned out to be.
    const tier = slotTier === 'wildcard' ? tierOfId(id) : slotTier;
    const moves = buildMoveset({
      types: details.types,
      attack: details.stats.attack,
      specialAttack: details.stats.specialAttack,
      learnableMoves: details.moveNames,
    });
    return {
      id: details.id,
      name: details.displayName,
      spriteUrl: details.spriteUrl,
      types: details.types,
      tier,
      stats: details.stats,
      moves,
      clues: buildClues(details, tier, moves),
    };
  }
}

function pickUnused(candidates: number[], used: Set<number>): number {
  const free = candidates.filter((id) => !used.has(id));
  const pool = free.length > 0 ? free : candidates;
  return pool[Math.floor(Math.random() * pool.length)];
}

function shuffle<T>(items: T[]): T[] {
  const copy = [...items];
  for (let i = copy.length - 1; i > 0; i--) {
    const j = Math.floor(Math.random() * (i + 1));
    [copy[i], copy[j]] = [copy[j], copy[i]];
  }
  return copy;
}
