/**
 * src/routes/index.ts
 * ─────────────────────────────────────────────────────────────────────────────
 * Routeur principal combinant toutes les sous-routes de l'API.
 * ─────────────────────────────────────────────────────────────────────────────
 */

import { Router } from 'express';
import { sessionsRouter } from './sessions';
import { transactionsRouter } from './transactions';
import { roundsRouter } from './rounds';
import { houseRouter } from './house';
import { usersRouter } from './users';
import { gameRouter } from './game';
import { adminRouter } from './admin';

const router = Router();

// Routes publiques (Joueurs)
router.use('/users', usersRouter);
router.use('/game', gameRouter);
router.use('/sessions', sessionsRouter);
router.use('/transactions', transactionsRouter);
router.use('/rounds', roundsRouter);
router.use('/house', houseRouter);

// Routes privées (Opérateur/Admin) protégées par X-Admin-Key
router.use('/admin', adminRouter);

export const apiRouter = router;
