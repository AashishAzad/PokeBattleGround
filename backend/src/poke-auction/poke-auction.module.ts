import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module';
import { GameScoresModule } from '../game-scores/game-scores.module';
import { PokemonModule } from '../pokemon/pokemon.module';
import { PokeAuctionPoolService } from './poke-auction-pool.service';
import { PokeAuctionGateway } from './poke-auction.gateway';

@Module({
  imports: [AuthModule, PokemonModule, GameScoresModule],
  providers: [PokeAuctionGateway, PokeAuctionPoolService],
})
export class PokeAuctionModule {}
