/**
 * src/types/transaction.types.ts
 * ─────────────────────────────────────────────────────────────────────────────
 * Types TypeScript pour la table transactions.
 * ─────────────────────────────────────────────────────────────────────────────
 */

export type TransactionType = 'depot' | 'retrait';
export type TransactionStatus = 'en_attente' | 'valide' | 'rejete' | 'annule';
export type PaymentMethod = 'lumicash' | 'ecocash';

export interface Transaction {
  id: number;
  wallet_address: string;
  type: TransactionType;
  montant_interne: number;
  montant_fbu?: number; // GENERATED ALWAYS
  reference_paiement: string | null;
  statut: TransactionStatus;
  moyen_paiement: PaymentMethod;
  numero_paiement: string | null;
  tx_hash: string | null;
  note_operateur: string | null;
  validated_by: string | null;
  created_at: Date;
  validated_at: Date | null;
}
