/**
 * src/routes/sessions.ts
 * ─────────────────────────────────────────────────────────────────────────────
 * Routes API pour les sessions (historique des mises et gains).
 * ─────────────────────────────────────────────────────────────────────────────
 */

import { Router, Request, Response, NextFunction } from 'express';
import { z } from 'zod';
import { sessionService } from '../services/sessionService';

export const sessionsRouter = Router();

const walletSchema = z
  .string()
  .regex(/^0x[a-fA-F0-9]{40}$/, 'Adresse Ethereum invalide');

/**
 * GET /api/sessions/round/:roundDbId/active
 */
sessionsRouter.get('/round/:roundDbId/active', async (req: Request, res: Response, next: NextFunction) => {
  try {
    const roundDbId = z.coerce.number().int().positive().parse(req.params.roundDbId);
    const result = await sessionService.getActiveBetsForRound(roundDbId);

    res.json({
      success: true,
      data: result,
    });
  } catch (error) {
    next(error);
  }
});

/**
 * GET /api/sessions/:wallet
 */
sessionsRouter.get('/:wallet', async (req: Request, res: Response, next: NextFunction) => {
  try {
    const wallet = walletSchema.parse(req.params.wallet);
    const page = z.coerce.number().int().min(1).default(1).parse(req.query.page);
    const limit = z.coerce.number().int().min(1).max(100).default(20).parse(req.query.limit);

    const result = await sessionService.getPlayerSessions(wallet, page, limit);

    res.json({
      success: true,
      data: result.data,
      meta: {
        page,
        limit,
        total: result.total,
      },
    });
  } catch (error) {
    next(error);
  }
});
