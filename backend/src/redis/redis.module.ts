import { Global, Module } from '@nestjs/common';
import { ConfigModule, ConfigService } from '@nestjs/config';
import Redis from 'ioredis';

export const REDIS_CLIENT = Symbol('REDIS_CLIENT');

// @Global() so any module (matchmaking, game state, caching) can inject
// REDIS_CLIENT without re-importing RedisModule everywhere.
@Global()
@Module({
  imports: [ConfigModule],
  providers: [
    {
      provide: REDIS_CLIENT,
      inject: [ConfigService],
      useFactory: (config: ConfigService) => {
        const url = config.getOrThrow<string>('REDIS_URL');
        // Lets staging (and local dev) share the single free Upstash
        // database with production: with REDIS_KEY_PREFIX=staging: every
        // key becomes "staging:<key>", so the environments never touch each
        // other's data. Production leaves it unset. ioredis applies the
        // prefix to every command, so services keep using plain key names.
        // (It does not apply to KEYS/SCAN patterns, which the app doesn't use.)
        const keyPrefix = config.get<string>('REDIS_KEY_PREFIX') || undefined;
        // Upstash requires TLS — ioredis detects this automatically from
        // the `rediss://` scheme in the URL.
        return new Redis(url, {
          maxRetriesPerRequest: 3,
          keyPrefix,
        });
      },
    },
  ],
  exports: [REDIS_CLIENT],
})
export class RedisModule {}
