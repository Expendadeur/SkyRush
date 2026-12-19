/**
 * src/routes/rounds.ts
 * ─────────────────────────────────────────────────────────────────────────────
 * Routes API pour les informations de rounds.
 * ─────────────────────────────────────────────────────────────────────────────
 */

import { Router, Request, Response, NextFunction } from 'express';
import { z } from 'zod';
import { roundService } from '../services/roundService';
import { AppError } from '../middleware/errorHandler';

export const roundsRouter = Router();

/**
 * GET /api/rounds/current
 */
roundsRouter.get('/current', async (_req: Request, res: Response, next: NextFunction) => {
  try {
    const round = await roundService.getCurrentRound();
    res.json({
      success: true,
      data: round,
    });
  } catch (error) {
    next(error);
  }
});

/**
 * GET /api/rounds/history
 */
roundsRouter.get('/history', async (req: Request, res: Response, next: NextFunction) => {
  try {
    const limit = z.coerce.number().int().min(1).max(100).default(20).parse(req.query.limit);
    const rounds = await roundService.getRecentCrashes(limit);
    res.json({
      success: true,
      data: rounds,
    });
  } catch (error) {
    next(error);
  }
});

/**
 * GET /api/rounds/:id
 */
roundsRouter.get('/:id', async (req: Request, res: Response, next: NextFunction) => {
  try {
    const roundId = z.coerce.number().int().positive().parse(req.params.id);
    const round = await roundService.getRoundByChainId(roundId);
    if (!round) {
      throw new AppError('Round introuvable', 404, 'ROUND_NOT_FOUND');
    }
    res.json({
      success: true,
      data: round,
    });
  } catch (error) {
    next(error);
  }
});
