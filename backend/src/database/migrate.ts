import { Logger } from '@nestjs/common';
import { join } from 'node:path';
import { drizzle } from 'drizzle-orm/postgres-js';
import { migrate } from 'drizzle-orm/postgres-js/migrator';
import postgres from 'postgres';

// Same folder from src/database (dev) and dist/database (build).
const MIGRATIONS_FOLDER = join(__dirname, '..', '..', 'drizzle', 'migrations');

/**
 * Applies any migration in drizzle/migrations that this database hasn't
 * recorded yet (drizzle.__drizzle_migrations), then closes its connection.
 * Runs before the app starts serving, so every environment's schema
 * matches the code it runs: a deploy can't go live with a missing column,
 * and nobody pastes SQL into Supabase by hand.
 *
 * Migrations must stay backward compatible ("expand, then contract"): the
 * old version keeps serving traffic until the new one is up.
 */
export async function runMigrations(databaseUrl: string): Promise<void> {
  const logger = new Logger('Migrations');
  // One short-lived connection; `prepare: false` because Supabase's
  // transaction pooler doesn't support prepared statements.
  const client = postgres(databaseUrl, {
    max: 1,
    prepare: false,
    onnotice: () => {}, // hides "already exists, skipping" notices
  });
  try {
    await migrate(drizzle(client), { migrationsFolder: MIGRATIONS_FOLDER });
    logger.log('Database schema is up to date');
  } finally {
    await client.end();
  }
}
