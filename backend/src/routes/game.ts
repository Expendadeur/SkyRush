/**
 * src/routes/game.ts
 * ─────────────────────────────────────────────────────────────────────────────
 * Routes API temps réel pour miser et effectuer un cashout manuel.
 * ─────────────────────────────────────────────────────────────────────────────
 */

import { Router, Request, Response, NextFunction } from 'express';
import { z } from 'zod';
import { gameEngineService } from '../services/gameEngineService';
import { CrashGameFBU_ABI } from '../blockchain/abi';
import { getReadContractInstance } from '../blockchain/provider';
import { env } from '../config/env';

export const gameRouter = Router();

const betSchema = z.object({
  walletAddress: z.string().regex(/^0x[a-fA-F0-9]{40}$/, 'Adresse Ethereum invalide'),
  miseInterne: z.number().int().min(10_000, 'Mise minimale 100 FBU (10 000 centimes)'),
  autoCashoutX100: z
    .number()
    .int()
    .refine((v) => v === 0 || (v >= 101 && v <= 10_000), {
      message: 'Auto-cashout doit être 0 (manuel) ou entre 101 (1.01x) et 10000 (100x)',
    })
    .default(0),
});

const cashoutSchema = z.object({
  walletAddress: z.string().regex(/^0x[a-fA-F0-9]{40}$/, 'Adresse Ethereum invalide'),
});

/**
 * GET /api/game/state
 */
gameRouter.get('/state', (_req: Request, res: Response) => {
  res.json({
    success: true,
    data: gameEngineService.getState(),
  });
});

/**
 * GET /api/game/player/:wallet
 * Lit le solde on-chain si le contrat est configuré, ou retourne 0.
 */
gameRouter.get('/player/:wallet', async (req: Request, res: Response, next: NextFunction) => {
  try {
    const wallet = z
      .string()
      .regex(/^0x[a-fA-F0-9]{40}$/, 'Adresse Ethereum invalide')
      .parse(req.params.wallet);

    if (env.CONTRACT_ADDRESS === '0x0000000000000000000000000000000000000000') {
      return res.json({
        success: true,
        data: {
          soldeInterne: 0,
          miseActiveInterne: 0,
          retraitEnAttenteInterne: 0,
          aMiseCeRound: false,
        },
      });
    }

    const contract = getReadContractInstance(CrashGameFBU_ABI);
    const infos = await contract.getInfosJoueur(wallet);

    res.json({
      success: true,
      data: {
        soldeInterne: Number(infos.soldeInterne),
        miseActiveInterne: Number(infos.miseActiveInterne),
        retraitEnAttenteInterne: Number(infos.retraitEnAttenteInterne),
        aMiseCeRound: Boolean(infos.aMiseCeRound),
      },
    });
  } catch (error) {
    next(error);
  }
});

/**
 * POST /api/game/bet
 */
gameRouter.post('/bet', async (req: Request, res: Response, next: NextFunction) => {
  try {
    const body = betSchema.parse(req.body);
    const result = await gameEngineService.placerMiseJoueur(
      body.walletAddress,
      body.miseInterne,
      body.autoCashoutX100
    );
    res.json({ success: true, data: result });
  } catch (error) {
    next(error);
  }
});

/**
 * POST /api/game/cashout
 */
gameRouter.post('/cashout', async (req: Request, res: Response, next: NextFunction) => {
  try {
    const body = cashoutSchema.parse(req.body);
    const result = await gameEngineService.cashoutManuel(body.walletAddress);
    res.json({ success: true, data: result });
  } catch (error) {
    next(error);
  }
});
