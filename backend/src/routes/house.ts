/**
 * src/routes/house.ts
 * ─────────────────────────────────────────────────────────────────────────────
 * Routes API pour le capital et les statistiques de la maison.
 * ─────────────────────────────────────────────────────────────────────────────
 */

import { Router, Request, Response, NextFunction } from 'express';
import { z } from 'zod';
import { houseService } from '../services/houseService';
import { CrashGameFBU_ABI } from '../blockchain/abi';
import { getReadContractInstance } from '../blockchain/provider';
import { env } from '../config/env';

export const houseRouter = Router();

/**
 * GET /api/house/capital
 */
houseRouter.get('/capital', async (_req: Request, res: Response, next: NextFunction) => {
  try {
    let capitalOnChainInterne: number | null = null;
    if (env.CONTRACT_ADDRESS !== '0x0000000000000000000000000000000000000000') {
      try {
        const contract = getReadContractInstance(CrashGameFBU_ABI);
        capitalOnChainInterne = Number(await contract.totalHouseCapital());
      } catch {
        capitalOnChainInterne = null;
      }
    }

    const todayStats = await houseService.getDailyStats();
    res.json({
      success: true,
      data: {
        capitalOnChainInterne,
        capitalDbInterne: todayStats ? Number(todayStats.capital_fin_interne) : 0,
      },
    });
  } catch (error) {
    next(error);
  }
});

/**
 * GET /api/house/stats/today
 */
houseRouter.get('/stats/today', async (_req: Request, res: Response, next: NextFunction) => {
  try {
    const stats = await houseService.getDailyStats();
    res.json({
      success: true,
      data: stats,
    });
  } catch (error) {
    next(error);
  }
});

/**
 * GET /api/house/stats?date=YYYY-MM-DD
 */
houseRouter.get('/stats', async (req: Request, res: Response, next: NextFunction) => {
  try {
    const date = z
      .string()
      .regex(/^\d{4}-\d{2}-\d{2}$/, 'Format date attendu : YYYY-MM-DD')
      .optional()
      .parse(req.query.date);

    const stats = await houseService.getDailyStats(date);
    res.json({
      success: true,
      data: stats,
    });
  } catch (error) {
    next(error);
  }
});
