/**
 * src/services/userService.ts
 * ─────────────────────────────────────────────────────────────────────────────
 * Logique métier pour la gestion des utilisateurs (joueurs et KYC).
 * ─────────────────────────────────────────────────────────────────────────────
 */

import { query } from '../config/db';

export interface UserRecord {
  id: number;
  wallet_address: string;
  phone_number: string | null;
  lumicash_number: string | null;
  ecocash_number: string | null;
  nom_complet: string | null;
  kyc_status: 'en_attente' | 'verifie' | 'rejete';
  is_banned: boolean;
  ban_raison: string | null;
  sessions_jouees: number;
  total_mise_interne: string | number;
  total_gain_interne: string | number;
  created_at: Date;
  updated_at: Date;
}

export const userService = {
  /**
   * Récupère ou crée un utilisateur à partir de son adresse wallet.
   */
  async getOrCreateUser(walletAddress: string): Promise<UserRecord> {
    const address = walletAddress.toLowerCase();

    const existing = await query<UserRecord>(
      'SELECT * FROM users WHERE wallet_address = $1 LIMIT 1',
      [address]
    );

    if (existing.length > 0) {
      return existing[0];
    }

    const created = await query<UserRecord>(
      `INSERT INTO users (wallet_address, kyc_status, is_banned, sessions_jouees, total_mise_interne, total_gain_interne)
       VALUES ($1, 'en_attente', false, 0, 0, 0)
       ON CONFLICT (wallet_address) DO UPDATE SET updated_at = NOW()
       RETURNING *`,
      [address]
    );

    return created[0];
  },

  async getUserByWallet(walletAddress: string): Promise<UserRecord | null> {
    const rows = await query<UserRecord>(
      'SELECT * FROM users WHERE wallet_address = $1 LIMIT 1',
      [walletAddress.toLowerCase()]
    );
    return rows.length > 0 ? rows[0] : null;
  },

  /**
   * Met à jour le numéro de téléphone et l'état KYC (crée l'utilisateur si absent).
   */
  async updatePhoneAndKYC(
    walletAddress: string,
    phone: string,
    lumicashNumber?: string,
    nomComplet?: string,
    ecocashNumber?: string
  ): Promise<UserRecord> {
    const address = walletAddress.toLowerCase();
    await this.getOrCreateUser(address);

    const result = await query<UserRecord>(
      `UPDATE users
       SET phone_number    = $1,
           lumicash_number = COALESCE($2, lumicash_number),
           nom_complet     = COALESCE($3, nom_complet),
           ecocash_number  = COALESCE($4, ecocash_number),
           kyc_status      = 'en_attente'
       WHERE wallet_address = $5
       RETURNING *`,
      [phone, lumicashNumber ?? null, nomComplet ?? null, ecocashNumber ?? null, address]
    );

    return result[0];
  },

  async updateKycStatus(
    walletAddress: string,
    kycStatus: 'en_attente' | 'verifie' | 'rejete'
  ): Promise<UserRecord | null> {
    const result = await query<UserRecord>(
      `UPDATE users SET kyc_status = $1 WHERE wallet_address = $2 RETURNING *`,
      [kycStatus, walletAddress.toLowerCase()]
    );
    return result.length > 0 ? result[0] : null;
  },

  /**
   * Bannit ou débannit un utilisateur (Accès admin).
   */
  async banUser(walletAddress: string, raison: string, banned: boolean = true): Promise<boolean> {
    await query(
      `UPDATE users
       SET is_banned = $1, ban_raison = $2
       WHERE wallet_address = $3`,
      [banned, banned ? raison : null, walletAddress.toLowerCase()]
    );
    return true;
  },
};
