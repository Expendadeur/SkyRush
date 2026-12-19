/**
 * src/services/sessionService.ts
 * ─────────────────────────────────────────────────────────────────────────────
 * Logique métier pour l'historique des sessions de jeu des joueurs.
 * ─────────────────────────────────────────────────────────────────────────────
 */

import { query } from '../config/db';

export const sessionService = {
  /**
   * Récupère l'historique paginé des sessions d'un joueur.
   */
  async getPlayerSessions(walletAddress: string, page: number = 1, limit: number = 20) {
    const offset = (page - 1) * limit;
    const address = walletAddress.toLowerCase();

    const rows = await query(
      `SELECT s.*, r.crash_point_x100
       FROM sessions_log s
       JOIN rounds r ON s.round_db_id = r.id
       WHERE s.wallet_address = $1
       ORDER BY s.created_at DESC
       LIMIT $2 OFFSET $3`,
      [address, limit, offset]
    );

    const countResult = await query<{ total: string }>(
      `SELECT COUNT(*) AS total
       FROM sessions_log
       WHERE wallet_address = $1`,
      [address]
    );

    return {
      data: rows,
      total: parseInt(countResult[0].total, 10),
    };
  },

  /**
   * Récupère les mises actives pour le round en cours.
   */
  async getActiveBetsForRound(roundDbId: number) {
    return query(
      `SELECT wallet_address, mise_interne, auto_cashout_x100, cashout_x100, a_gagne
       FROM sessions_log
       WHERE round_db_id = $1
       ORDER BY mise_interne DESC`,
      [roundDbId]
    );
  },
};
