/**
 * src/types/round.types.ts
 * ─────────────────────────────────────────────────────────────────────────────
 * Types TypeScript pour la table rounds et la logique de jeu.
 * ─────────────────────────────────────────────────────────────────────────────
 */

export type RoundStatus = 'attente' | 'vol' | 'crashed';

export interface Round {
  id: number;
  round_id_chain: number;
  seed_hash: string;
  seed_revealed: string | null;
  crash_point_x100: number | null;
  status: RoundStatus;
  nb_joueurs: number;
  volume_total_interne: number;
  pertes_joueurs_interne: number;
  gains_joueurs_interne: number;
  benefice_maison_interne?: number; // GENERATED ALWAYS AS (pertes - gains)
  started_at: Date | null;
  crashed_at: Date | null;
  created_at: Date;
}
