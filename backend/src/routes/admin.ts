/**
 * src/routes/admin.ts
 * ─────────────────────────────────────────────────────────────────────────────
 * Routes d'administration protégées par requireAdmin (X-Admin-Key) et adminLimiter.
 * ─────────────────────────────────────────────────────────────────────────────
 */

import { Router, Request, Response, NextFunction } from 'express';
import { z } from 'zod';
import { requireAdmin } from '../middleware/adminAuth';
import { adminLimiter } from '../middleware/rateLimiter';
import { transactionService } from '../services/transactionService';
import { houseService } from '../services/houseService';
import { userService } from '../services/userService';
import { gameEngineService } from '../services/gameEngineService';
import { CrashGameFBU_ABI } from '../blockchain/abi';
import { getOperatorContractInstance } from '../blockchain/provider';

export const adminRouter = Router();

adminRouter.use(adminLimiter);
adminRouter.use(requireAdmin);

/**
 * GET /api/admin/transactions/pending?type=depot|retrait
 */
adminRouter.get('/transactions/pending', async (req: Request, res: Response, next: NextFunction) => {
  try {
    const type = z.enum(['depot', 'retrait']).default('depot').parse(req.query.type);
    const txs = await transactionService.getPendingTransactions(type);

    res.json({
      success: true,
      data: txs,
    });
  } catch (error) {
    next(error);
  }
});

/**
 * POST /api/admin/transactions/:id/validate
 */
adminRouter.post('/transactions/:id/validate', async (req: Request, res: Response, next: NextFunction) => {
  try {
    const txId = z.coerce.number().int().positive().parse(req.params.id);
    const body = z.object({ note: z.string().max(500).optional() }).parse(req.body ?? {});
    const updated = await transactionService.validerTransactionAdmin(txId, body.note);
    res.json({ success: true, data: updated });
  } catch (error) {
    next(error);
  }
});

/**
 * POST /api/admin/transactions/:id/reject
 */
adminRouter.post('/transactions/:id/reject', async (req: Request, res: Response, next: NextFunction) => {
  try {
    const txId = z.coerce.number().int().positive().parse(req.params.id);
    const body = z
      .object({ raison: z.string().min(2).max(500).default('Rejeté par opérateur') })
      .parse(req.body ?? {});
    const updated = await transactionService.rejeterTransactionAdmin(txId, body.raison);
    res.json({ success: true, data: updated });
  } catch (error) {
    next(error);
  }
});

/**
 * GET /api/admin/stats/aggregated?days=7
 */
adminRouter.get('/stats/aggregated', async (req: Request, res: Response, next: NextFunction) => {
  try {
    const days = z.coerce.number().int().min(1).max(365).default(7).parse(req.query.days);
    const stats = await houseService.getAggregatedStats(days);

    res.json({
      success: true,
      data: stats,
    });
  } catch (error) {
    next(error);
  }
});

/**
 * POST /api/admin/inject-capital
 */
adminRouter.post('/inject-capital', async (req: Request, res: Response, next: NextFunction) => {
  try {
    const body = z.object({ montantInterne: z.number().int().positive() }).parse(req.body);
    const contract = getOperatorContractInstance(CrashGameFBU_ABI);
    const tx = await contract.injecterCapital(BigInt(body.montantInterne));
    const receipt = await tx.wait();

    res.json({
      success: true,
      data: {
        txHash: receipt?.hash ?? tx.hash,
        montantInterne: body.montantInterne,
      },
    });
  } catch (error) {
    next(error);
  }
});

/**
 * POST /api/admin/demarrer-vol
 */
adminRouter.post('/demarrer-vol', async (_req: Request, res: Response, next: NextFunction) => {
  try {
    const contract = getOperatorContractInstance(CrashGameFBU_ABI);
    const tx = await contract.demarrerVol();
    const receipt = await tx.wait();

    res.json({
      success: true,
      data: {
        txHash: receipt?.hash ?? tx.hash,
        message: 'Phase de vol démarrée avec succès.',
      },
    });
  } catch (error) {
    next(error);
  }
});

/**
 * POST /api/admin/pause & /api/admin/unpause
 */
adminRouter.post('/pause', async (_req: Request, res: Response, next: NextFunction) => {
  try {
    const contract = getOperatorContractInstance(CrashGameFBU_ABI);
    const tx = await contract.pause();
    const receipt = await tx.wait();
    res.json({ success: true, data: { txHash: receipt?.hash ?? tx.hash, paused: true } });
  } catch (error) {
    next(error);
  }
});

adminRouter.post('/unpause', async (_req: Request, res: Response, next: NextFunction) => {
  try {
    const contract = getOperatorContractInstance(CrashGameFBU_ABI);
    const tx = await contract.unpause();
    const receipt = await tx.wait();
    res.json({ success: true, data: { txHash: receipt?.hash ?? tx.hash, paused: false } });
  } catch (error) {
    next(error);
  }
});

/**
 * POST /api/admin/users/:wallet/ban
 */
adminRouter.post('/users/:wallet/ban', async (req: Request, res: Response, next: NextFunction) => {
  try {
    const wallet = z.string().regex(/^0x[a-fA-F0-9]{40}$/).parse(req.params.wallet);
    const body = z
      .object({ raison: z.string().min(2).max(500), banned: z.boolean().default(true) })
      .parse(req.body);
    await userService.banUser(wallet, body.raison, body.banned);
    res.json({ success: true, data: { walletAddress: wallet.toLowerCase(), isBanned: body.banned } });
  } catch (error) {
    next(error);
  }
});

/**
 * POST /api/admin/users/:wallet/kyc
 */
adminRouter.post('/users/:wallet/kyc', async (req: Request, res: Response, next: NextFunction) => {
  try {
    const wallet = z.string().regex(/^0x[a-fA-F0-9]{40}$/).parse(req.params.wallet);
    const body = z.object({ status: z.enum(['en_attente', 'verifie', 'rejete']) }).parse(req.body);
    const user = await userService.updateKycStatus(wallet, body.status);
    res.json({ success: true, data: user });
  } catch (error) {
    next(error);
  }
});

/**
 * Contrôle du moteur de jeu automatique
 */
adminRouter.post('/game-loop/start', (_req: Request, res: Response) => {
  gameEngineService.start();
  res.json({ success: true, data: gameEngineService.getState() });
});

adminRouter.post('/game-loop/stop', (_req: Request, res: Response) => {
  gameEngineService.stop();
  res.json({ success: true, data: gameEngineService.getState() });
});
