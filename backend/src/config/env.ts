/**
 * src/config/env.ts
 * ─────────────────────────────────────────────────────────────────────────────
 * Chargement et validation stricte (Zod) des variables d'environnement.
 * ─────────────────────────────────────────────────────────────────────────────
 */

import { z } from 'zod';
import dotenv from 'dotenv';

dotenv.config();

const envSchema = z.object({
  // Serveur
  PORT: z.string().default('3000'),
  NODE_ENV: z.enum(['development', 'production', 'test']).default('development'),
  CORS_ORIGIN: z.string().min(1, 'CORS_ORIGIN requis'),

  // Base de données
  DATABASE_URL: z.string().url(),
  DB_POOL_MIN: z.string().transform(Number).default('2'),
  DB_POOL_MAX: z.string().transform(Number).default('10'),

  // Blockchain
  RPC_URL: z.string().url(),
  WS_RPC_URL: z.string().url(),
  CONTRACT_ADDRESS: z.string().regex(/^0x[a-fA-F0-9]{40}$/, 'Adresse de contrat invalide'),
  CHAIN_ID: z.string().transform(Number),

  // Sécurité & Opérateur
  ADMIN_API_KEY: z.string().min(32, 'La clé admin doit faire au moins 32 caractères pour la sécurité'),
  ADMIN_PRIVATE_KEY: z.string().regex(/^0x[a-fA-F0-9]{64}$/, 'ADMIN_PRIVATE_KEY invalide').optional(),
  AUTO_START_GAME_LOOP: z.enum(['true', 'false']).default('false'),

  // API Mobile Money (Lumitel / Econet)
  API_BASE_URL: z.string().url().default('http://localhost:3000'),
  LUMITEL_API_URL: z.string().url().default('https://api.lumitel.bi'),
  LUMITEL_MERCHANT_ID: z.string().optional(),
  LUMITEL_API_KEY: z.string().optional(),
  LUMITEL_WEBHOOK_SECRET: z.string().optional(),

  ECONET_API_URL: z.string().url().default('https://api.econet.bi'),
  ECONET_MERCHANT_CODE: z.string().optional(),
  ECONET_API_KEY: z.string().optional(),
  ECONET_WEBHOOK_SECRET: z.string().optional(),

  // Logging
  LOG_LEVEL: z.enum(['error', 'warn', 'info', 'http', 'verbose', 'debug', 'silly']).default('info'),
});

const parseResult = envSchema.safeParse(process.env);

if (!parseResult.success) {
  console.error('❌ ERREUR DE CONFIGURATION CRITIQUE :');
  console.error("Les variables d'environnement suivantes sont manquantes ou invalides :");
  parseResult.error.issues.forEach((issue) => {
    console.error(`  - ${issue.path.join('.')} : ${issue.message}`);
  });
  process.exit(1);
}

export const env = parseResult.data;
