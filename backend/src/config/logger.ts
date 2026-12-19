/**
 * src/config/logger.ts
 * ─────────────────────────────────────────────────────────────────────────────
 * Configuration Winston pour les logs applicatifs.
 * Formate les logs avec un timestamp ISO et des niveaux de couleur en dev.
 * ─────────────────────────────────────────────────────────────────────────────
 */

import winston from 'winston';
import { env } from './env';

const { combine, timestamp, printf, colorize, errors } = winston.format;

// Format personnalisé : [TIMESTAMP] [NIVEAU]: Message
const customFormat = printf(({ level, message, timestamp, stack }) => {
  if (stack) {
    return `[${timestamp}] ${level}: ${message}\n${stack}`;
  }
  return `[${timestamp}] ${level}: ${message}`;
});

export const logger = winston.createLogger({
  level: env.LOG_LEVEL,
  format: combine(
    errors({ stack: true }), // Permet de logger les stack traces des erreurs
    timestamp({ format: 'YYYY-MM-DD HH:mm:ss.SSS' }),
    env.NODE_ENV === 'development' ? colorize() : winston.format.uncolorize(),
    customFormat
  ),
  transports: [
    new winston.transports.Console(),
    // En production, on pourrait ajouter un transport File ou Datadog ici
  ],
});
