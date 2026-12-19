/**
 * src/middleware/requestLogger.ts
 * ─────────────────────────────────────────────────────────────────────────────
 * Middleware loggant toutes les requêtes entrantes (Méthode, URL, IP, Temps).
 * ─────────────────────────────────────────────────────────────────────────────
 */

import { Request, Response, NextFunction } from 'express';
import { logger } from '../config/logger';

export function requestLogger(req: Request, res: Response, next: NextFunction) {
  const start = Date.now();
  const ip = req.ip || req.socket.remoteAddress;

  res.on('finish', () => {
    const duration = Date.now() - start;
    const msg = `${req.method} ${req.originalUrl} - ${res.statusCode} - ${duration}ms - IP: ${ip}`;
    
    if (res.statusCode >= 500) {
      logger.error(msg);
    } else if (res.statusCode >= 400) {
      logger.warn(msg);
    } else {
      logger.http(msg);
    }
  });

  next();
}
