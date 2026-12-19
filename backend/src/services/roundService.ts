/**
 * src/services/roundService.ts
 * ─────────────────────────────────────────────────────────────────────────────
 * Logique métier pour la gestion des rounds (Historique et Round Courant).
 * ─────────────────────────────────────────────────────────────────────────────
 */

import { query } from '../config/db';
import { Round } from '../types/round.types';

export const roundService = {
  /**
   * Récupère le round actif (en attente ou en vol).
   */
  async getCurrentRound(): Promise<Round | null> {
    const rows = await query<Round>(`
      SELECT * FROM rounds
      WHERE status IN ('attente', 'vol')
      ORDER BY created_at DESC
      LIMIT 1
    `);
    return rows.length > 0 ? rows[0] : null;
  },

  /**
   * Récupère l'historique des derniers rounds crashés.
   */
  async getRecentCrashes(limit: number = 20): Promise<Round[]> {
    return query<Round>(
      `SELECT * FROM rounds
       WHERE status = 'crashed'
       ORDER BY crashed_at DESC
       LIMIT $1`,
      [limit]
    );
  },

  /**
   * Récupère les détails d'un round spécifique par son ID chain.
   */
  async getRoundByChainId(chainId: number): Promise<Round | null> {
    const rows = await query<Round>(
      `SELECT * FROM rounds WHERE round_id_chain = $1 LIMIT 1`,
      [chainId]
    );
    return rows.length > 0 ? rows[0] : null;
  },
};
