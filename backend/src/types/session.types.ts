/**
 * src/types/session.types.ts
 * ─────────────────────────────────────────────────────────────────────────────
 * Types TypeScript pour la table sessions_log.
 * ─────────────────────────────────────────────────────────────────────────────
 */

export interface SessionLog {
  id: number;
  round_db_id: number;
  round_id_chain: number;
  wallet_address: string;
  mise_interne: number;
  mise_fbu?: number; // GENERATED ALWAYS
  auto_cashout_x100: number; // 0 si cashout manuel
  cashout_x100: number | null;
  gain_interne: number;
  gain_fbu?: number; // GENERATED ALWAYS
  benefice_net_interne?: number; // GENERATED ALWAYS
  a_gagne: boolean;
  tx_hash_mise: string | null;
  tx_hash_cashout: string | null;
  created_at: Date;
}
