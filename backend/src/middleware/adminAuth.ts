/**
 * src/middleware/adminAuth.ts
 * ─────────────────────────────────────────────────────────────────────────────
 * Middleware d'authentification pour les routes protégées du panel Admin.
 * Comparaison en temps constant via crypto.timingSafeEqual.
 * ─────────────────────────────────────────────────────────────────────────────
 */

import crypto from 'crypto';
import { Request, Response, NextFunction } from 'express';
import { env } from '../config/env';

export function requireAdmin(req: Request, res: Response, next: NextFunction) {
  const adminKey = req.header('X-Admin-Key');

  if (!adminKey) {
    return res.status(401).json({
      success: false,
      error: {
        code: 'UNAUTHORIZED',
        message: 'Clé administrateur manquante',
        timestamp: new Date().toISOString(),
      },
    });
  }

  const provided = Buffer.from(adminKey, 'utf8');
  const expected = Buffer.from(env.ADMIN_API_KEY, 'utf8');
  const isValid =
    provided.length === expected.length &&
    crypto.timingSafeEqual(provided, expected);

  if (!isValid) {
    return res.status(403).json({
      success: false,
      error: {
        code: 'FORBIDDEN',
        message: 'Clé administrateur invalide',
        timestamp: new Date().toISOString(),
      },
    });
  }

  next();
}
