/**
 * src/middleware/rateLimiter.ts
 * ─────────────────────────────────────────────────────────────────────────────
 * Limiteurs de requêtes (100 req/15min global, 10 req/min admin).
 * ─────────────────────────────────────────────────────────────────────────────
 */

import rateLimit from 'express-rate-limit';

export const globalLimiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  max: 100,
  standardHeaders: true,
  legacyHeaders: false,
  handler: (_req, res) => {
    res.status(429).json({
      success: false,
      error: {
        code: 'RATE_LIMIT_EXCEEDED',
        message: 'Trop de requêtes, veuillez réessayer plus tard.',
        timestamp: new Date().toISOString(),
      },
    });
  },
});

export const adminLimiter = rateLimit({
  windowMs: 60 * 1000,
  max: 10,
  standardHeaders: true,
  legacyHeaders: false,
  handler: (_req, res) => {
    res.status(429).json({
      success: false,
      error: {
        code: 'RATE_LIMIT_EXCEEDED',
        message: 'Trop de requêtes administratives, veuillez ralentir.',
        timestamp: new Date().toISOString(),
      },
    });
  },
});
