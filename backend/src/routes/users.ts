/**
 * src/routes/users.ts
 * ─────────────────────────────────────────────────────────────────────────────
 * Routes API pour l'initialisation des joueurs et la soumission KYC.
 * ─────────────────────────────────────────────────────────────────────────────
 */

import { Router, Request, Response, NextFunction } from 'express';
import { z } from 'zod';
import { userService } from '../services/userService';
import { AppError } from '../middleware/errorHandler';

export const usersRouter = Router();

const walletSchema = z
  .string()
  .regex(/^0x[a-fA-F0-9]{40}$/, 'Adresse Ethereum invalide');

const initSchema = z.object({
  walletAddress: walletSchema,
});

const kycSchema = z.object({
  walletAddress: walletSchema,
  phoneNumber: z.string().min(8).max(20),
  nomComplet: z.string().min(2).max(100),
  lumicashNumber: z.string().min(6).max(20),
  ecocashNumber: z.string().min(6).max(20).optional(),
});

/**
 * POST /api/users/init
 */
usersRouter.post('/init', async (req: Request, res: Response, next: NextFunction) => {
  try {
    const body = initSchema.parse(req.body);
    const user = await userService.getOrCreateUser(body.walletAddress);
    res.json({ success: true, data: user });
  } catch (error) {
    next(error);
  }
});

/**
 * POST /api/users/kyc
 */
usersRouter.post('/kyc', async (req: Request, res: Response, next: NextFunction) => {
  try {
    const body = kycSchema.parse(req.body);
    const user = await userService.updatePhoneAndKYC(
      body.walletAddress,
      body.phoneNumber,
      body.lumicashNumber,
      body.nomComplet,
      body.ecocashNumber
    );
    res.json({ success: true, data: user });
  } catch (error) {
    next(error);
  }
});

/**
 * GET /api/users/:wallet
 */
usersRouter.get('/:wallet', async (req: Request, res: Response, next: NextFunction) => {
  try {
    const wallet = walletSchema.parse(req.params.wallet);
    const user = await userService.getUserByWallet(wallet);
    if (!user) {
      throw new AppError('Utilisateur introuvable', 404, 'USER_NOT_FOUND');
    }
    res.json({ success: true, data: user });
  } catch (error) {
    next(error);
  }
});
