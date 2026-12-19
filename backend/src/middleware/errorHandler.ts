/**
 * src/middleware/errorHandler.ts
 * ─────────────────────────────────────────────────────────────────────────────
 * Middleware Express global pour la capture et le formatage standardisé
 * des erreurs (ApiErrorResponse).
 * ─────────────────────────────────────────────────────────────────────────────
 */

import { Request, Response, NextFunction } from 'express';
import { ZodError } from 'zod';
import { logger } from '../config/logger';
import { env } from '../config/env';

export class AppError extends Error {
  public readonly status: number;
  public readonly code: string;

  constructor(message: string, status = 400, code = 'BAD_REQUEST') {
    super(message);
    this.status = status;
    this.code = code;
  }
}

export function errorHandler(err: unknown, req: Request, res: Response, _next: NextFunction) {
  logger.error(`Erreur sur ${req.method} ${req.originalUrl}:`, err);

  if (err instanceof ZodError) {
    return res.status(400).json({
      success: false,
      error: {
        code: 'VALIDATION_ERROR',
        message: err.issues.map((i) => `${i.path.join('.')}: ${i.message}`).join(', '),
        timestamp: new Date().toISOString(),
      },
    });
  }

  const appErr = err as { status?: number; code?: string; message?: string; stack?: string };
  const statusCode = appErr.status ?? 500;
  const message =
    statusCode === 500 && env.NODE_ENV === 'production'
      ? 'Erreur interne du serveur'
      : appErr.message || 'Erreur inconnue';

  res.status(statusCode).json({
    success: false,
    error: {
      code: appErr.code || 'INTERNAL_ERROR',
      message,
      timestamp: new Date().toISOString(),
      ...(env.NODE_ENV === 'development' && appErr.stack ? { details: appErr.stack } : {}),
    },
  });
}
