import { drizzle } from 'drizzle-orm/postgres-js';
import { migrate } from 'drizzle-orm/postgres-js/migrator';
import path from 'node:path';
import postgres from 'postgres';
import { env } from '../env.js';
import * as schema from './schema.js';

export const sqlClient = postgres(env.DATABASE_URL, { max: 10 });
export const db = drizzle(sqlClient, { schema });
export { schema };

export async function runMigrations(): Promise<void> {
  const folder = path.resolve(process.cwd(), 'src/db/migrations');
  await migrate(db, { migrationsFolder: folder });
}

export async function closeDb(): Promise<void> {
  await sqlClient.end({ timeout: 5 });
}
