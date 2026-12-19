/**
 * src/services/houseService.ts
 * ─────────────────────────────────────────────────────────────────────────────
 * Logique métier pour les statistiques globales de la maison (Admin).
 * ─────────────────────────────────────────────────────────────────────────────
 */

import { query } from '../config/db';
import { logger } from '../config/logger';

export const houseService = {
  /**
   * Récupère les stats d'une journée précise (par défaut aujourd'hui).
   */
  async getDailyStats(date?: string) {
    const targetDate = date || new Date().toISOString().split('T')[0];

    const rows = await query(
      `SELECT * FROM house_stats WHERE date = $1 LIMIT 1`,
      [targetDate]
    );

    return rows.length > 0 ? rows[0] : null;
  },

  /**
   * Récupère les statistiques agrégées sur les X derniers jours.
   */
  async getAggregatedStats(days: number = 7) {
    const rows = await query(
      `SELECT
         COALESCE(SUM(benefice_net_interne), 0)        AS total_benefice_net,
         COALESCE(SUM(nb_sessions), 0)                 AS total_sessions,
         COALESCE(SUM(volume_total_interne), 0)        AS total_volume,
         COALESCE(SUM(montant_depots_interne), 0)      AS total_depots,
         COALESCE(SUM(montant_retraits_interne), 0)    AS total_retraits,
         COALESCE(SUM(nb_joueurs_uniques), 0)          AS total_joueurs_uniques,
         COALESCE(
           (SELECT capital_fin_interne FROM house_stats ORDER BY date DESC LIMIT 1),
           0
         )                                             AS capital_courant_interne
       FROM house_stats
       WHERE date >= CURRENT_DATE - (INTERVAL '1 day' * $1)`,
      [days]
    );

    return rows[0];
  },

  /**
   * Insert ou met à jour les stats de la maison pour la date courante.
   * Appelée par le listener blockchain sur l'event CapitalMaisonMisAJour.
   */
  async upsertDailyStats(ancienCapital: number, nouveauCapital: number) {
    try {
      await query(
        `INSERT INTO house_stats (date, capital_debut_interne, capital_fin_interne)
         VALUES (CURRENT_DATE, $1, $2)
         ON CONFLICT (date) DO UPDATE
           SET capital_fin_interne = $2,
               updated_at          = NOW()`,
        [ancienCapital > 0 ? ancienCapital : nouveauCapital, nouveauCapital]
      );
    } catch (err) {
      logger.error('Erreur houseService.upsertDailyStats :', err);
      throw err;
    }
  },

  /**
   * Incrémente les compteurs de session et de volume pour la journée.
   * Appelée après chaque round crashé.
   */
  async incrementerSessionsJour(volumeRoundInterne: number, nbJoueurs: number) {
    try {
      const latest = await query<{ capital_fin_interne: string | number }>(
        `SELECT capital_fin_interne FROM house_stats ORDER BY date DESC LIMIT 1`
      );
      const lastCap = latest.length > 0 ? Number(latest[0].capital_fin_interne) : 0;

      await query(
        `INSERT INTO house_stats
           (date, capital_debut_interne, capital_fin_interne, nb_sessions,
            nb_joueurs_uniques, volume_total_interne)
         VALUES (CURRENT_DATE, $3, $3, 1, $2, $1)
         ON CONFLICT (date) DO UPDATE
           SET nb_sessions           = house_stats.nb_sessions + 1,
               nb_joueurs_uniques    = house_stats.nb_joueurs_uniques + $2,
               volume_total_interne  = house_stats.volume_total_interne + $1,
               updated_at            = NOW()`,
        [volumeRoundInterne, nbJoueurs, lastCap]
      );
    } catch (err) {
      logger.error('Erreur houseService.incrementerSessionsJour :', err);
      throw err;
    }
  },

  /**
   * Récupère l'historique des stats sur les X derniers jours.
   */
  async getStatHistory(days: number = 30) {
    const rows = await query(
      `SELECT date,
              COALESCE(benefice_net_interne, 0) AS benefice_net_interne,
              COALESCE(nb_sessions, 0)          AS nb_sessions,
              COALESCE(volume_total_interne, 0) AS volume_total_interne
       FROM house_stats
       WHERE date >= CURRENT_DATE - (INTERVAL '1 day' * $1)
       ORDER BY date ASC`,
      [days]
    );
    return rows;
  },
};
