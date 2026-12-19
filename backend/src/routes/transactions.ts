/**
 * src/routes/transactions.ts
 * ─────────────────────────────────────────────────────────────────────────────
 * Routes API pour les dépôts, retraits et webhooks Mobile Money.
 * ─────────────────────────────────────────────────────────────────────────────
 */

import crypto from 'crypto';
import { Router, Request, Response, NextFunction } from 'express';
import { z } from 'zod';
import { transactionService } from '../services/transactionService';
import { env } from '../config/env';
import { AppError } from '../middleware/errorHandler';

export const transactionsRouter = Router();

const walletSchema = z
  .string()
  .regex(/^0x[a-fA-F0-9]{40}$/, 'Adresse Ethereum invalide');

const depotSchema = z.object({
  walletAddress: walletSchema,
  montantInterne: z.number().int().min(10_000, 'Montant minimum 100 FBU (10 000 centimes)'),
  moyenPaiement: z.enum(['lumicash', 'ecocash']),
  phoneNumber: z.string().min(8).max(20),
  referencePaiement: z.string().min(6).max(100).optional(),
});

const withdrawSchema = z.object({
  walletAddress: walletSchema,
  montantInterne: z.number().int().min(10_000, 'Montant minimum 100 FBU (10 000 centimes)'),
  moyenPaiement: z.enum(['lumicash', 'ecocash']),
  phoneNumber: z.string().min(8).max(20),
});

function verifyWebhookSecret(req: Request, expectedSecret?: string): void {
  if (!expectedSecret) {
    throw new AppError('Webhook désactivé : secret non configuré', 503, 'WEBHOOK_DISABLED');
  }
  const provided = req.header('X-Webhook-Secret') || '';
  const a = Buffer.from(provided, 'utf8');
  const b = Buffer.from(expectedSecret, 'utf8');
  if (a.length !== b.length || !crypto.timingSafeEqual(a, b)) {
    throw new AppError('Signature webhook invalide', 401, 'INVALID_WEBHOOK_SIGNATURE');
  }
}

/**
 * GET /api/transactions/:wallet
 */
transactionsRouter.get('/:wallet', async (req: Request, res: Response, next: NextFunction) => {
  try {
    const wallet = walletSchema.parse(req.params.wallet);
    const type = z.enum(['depot', 'retrait']).optional().parse(req.query.type);
    const statut = z
      .enum(['en_attente', 'valide', 'rejete', 'annule'])
      .optional()
      .parse(req.query.statut);
    const page = z.coerce.number().int().min(1).default(1).parse(req.query.page);
    const limit = z.coerce.number().int().min(1).max(100).default(20).parse(req.query.limit);

    const result = await transactionService.getPlayerTransactions(wallet, type, statut, page, limit);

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

/**
 * POST /api/transactions/depot
 */
transactionsRouter.post('/depot', async (req: Request, res: Response, next: NextFunction) => {
  try {
    const body = depotSchema.parse(req.body);
    const transaction = await transactionService.creerDemandeDepot(
      body.walletAddress,
      body.montantInterne,
      body.moyenPaiement,
      body.phoneNumber,
      body.referencePaiement
    );

    res.status(201).json({
      success: true,
      data: transaction,
    });
  } catch (error) {
    next(error);
  }
});

/**
 * POST /api/transactions/withdraw
 */
transactionsRouter.post('/withdraw', async (req: Request, res: Response, next: NextFunction) => {
  try {
    const body = withdrawSchema.parse(req.body);
    const transaction = await transactionService.creerDemandeRetrait(
      body.walletAddress,
      body.montantInterne,
      body.moyenPaiement,
      body.phoneNumber
    );

    res.status(201).json({
      success: true,
      data: transaction,
    });
  } catch (error) {
    next(error);
  }
});

/**
 * POST /api/transactions/webhook/lumitel
 */
transactionsRouter.post('/webhook/lumitel', async (req: Request, res: Response, next: NextFunction) => {
  try {
    verifyWebhookSecret(req, env.LUMITEL_WEBHOOK_SECRET);
    const body = z
      .object({
        reference_id: z.string().min(1),
        status: z.string().min(1),
        transaction_hash: z.string().optional(),
      })
      .parse(req.body);

    const updated = await transactionService.validerViaWebhook(
      body.reference_id,
      body.status,
      body.transaction_hash
    );

    res.json({ success: true, data: updated });
  } catch (error) {
    next(error);
  }
});

/**
 * POST /api/transactions/webhook/econet
 */
transactionsRouter.post('/webhook/econet', async (req: Request, res: Response, next: NextFunction) => {
  try {
    verifyWebhookSecret(req, env.ECONET_WEBHOOK_SECRET);
    const body = z
      .object({
        transactionId: z.string().min(1),
        status: z.string().min(1),
        txHash: z.string().optional(),
      })
      .parse(req.body);

    const updated = await transactionService.validerViaWebhook(
      body.transactionId,
      body.status,
      body.txHash
    );

    res.json({ success: true, data: updated });
  } catch (error) {
    next(error);
  }
});
