/**
 * src/config/db.ts
 * ─────────────────────────────────────────────────────────────────────────────
 * Configuration et instanciation du pool de connexion PostgreSQL.
 * Active automatiquement SSL pour les bases distantes (Neon, Supabase, etc.).
 * ─────────────────────────────────────────────────────────────────────────────
 */

import { Pool, PoolClient } from 'pg';
import { env } from './env';
import { logger } from './logger';

const isLocalDb =
  env.DATABASE_URL.includes('localhost') ||
  env.DATABASE_URL.includes('127.0.0.1');

const requiresSsl =
  !isLocalDb || env.DATABASE_URL.includes('sslmode=require');

export const dbPool = new Pool({
  connectionString: env.DATABASE_URL,
  min: env.DB_POOL_MIN,
  max: env.DB_POOL_MAX,
  idleTimeoutMillis: 30000,
  connectionTimeoutMillis: 10000,
  ssl: requiresSsl ? { rejectUnauthorized: false } : false,
});

dbPool.on('error', (err) => {
  logger.error('Erreur inattendue sur le pool de base de données PostgreSQL', err);
});

export async function query<T = Record<string, unknown>>(
  text: string,
  params?: unknown[]
): Promise<T[]> {
  const start = Date.now();
  try {
    const res = await dbPool.query(text, params);
    const duration = Date.now() - start;
    if (env.NODE_ENV === 'development') {
      logger.debug(`SQL Executed in ${duration}ms: ${text.substring(0, 50)}...`);
    }
    return res.rows as T[];
  } catch (error) {
    logger.error(`Erreur SQL: ${text}`, error);
    throw error;
  }
}

export async function withTransaction<T>(
  callback: (client: PoolClient) => Promise<T>
): Promise<T> {
  const client = await dbPool.connect();
  try {
    await client.query('BEGIN');
    const result = await callback(client);
    await client.query('COMMIT');
    return result;
  } catch (error) {
    await client.query('ROLLBACK');
    logger.error('Transaction annulée suite à une erreur', error);
    throw error;
  } finally {
    client.release();
  }
}
