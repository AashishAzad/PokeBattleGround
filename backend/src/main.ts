import { ValidationPipe } from '@nestjs/common';
import { NestFactory } from '@nestjs/core';
import { AppModule } from './app.module';
import { runMigrations } from './database/migrate';

async function bootstrap() {
  // Bring the database schema up to date before serving any traffic. If a
  // migration fails, the process exits and Render keeps the previous
  // version live instead of deploying a broken one. (AppModule's
  // ConfigModule.forRoot has already loaded .env by this point.)
  // RUN_MIGRATIONS=false skips this, e.g. to start against a DB you only
  // want to read.
  if (process.env.RUN_MIGRATIONS !== 'false') {
    const databaseUrl = process.env.DATABASE_URL;
    if (!databaseUrl) throw new Error('DATABASE_URL is not set');
    await runMigrations(databaseUrl);
  }

  const app = await NestFactory.create(AppModule);

  // Global validation: every incoming request body gets checked against
  // its DTO's class-validator decorators before it ever reaches a controller.
  app.useGlobalPipes(
    new ValidationPipe({
      whitelist: true, // strips properties not defined in the DTO
      forbidNonWhitelisted: true, // rejects requests with unexpected extra fields
      transform: true, // auto-converts incoming JSON into DTO class instances
    }),
  );

  // Needed since Flutter web will call this API from a different origin.
  // Tighten to a specific origin before any real deployment.
  app.enableCors();

  await app.listen(process.env.PORT ?? 3000);
}

bootstrap().catch((err) => {
  console.error('Failed to start the server:', err);
  process.exit(1);
});
