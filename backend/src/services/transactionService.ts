/**
 * src/services/transactionService.ts
 * ─────────────────────────────────────────────────────────────────────────────
 * Logique métier pour les dépôts et retraits (transactions Lumicash/Ecocash + On-chain).
 * ─────────────────────────────────────────────────────────────────────────────
 */

import { query } from '../config/db';
import { env } from '../config/env';
import { logger } from '../config/logger';
import { CrashGameFBU_ABI } from '../blockchain/abi';
import { getOperatorContractInstance } from '../blockchain/provider';
import { lumitelService } from './lumitelService';
import { econetService } from './econetService';
import { userService } from './userService';
import { broadcastParams } from '../socket/gameSocket';

export interface TransactionRow {
  id: number;
  wallet_address: string;
  type: 'depot' | 'retrait';
  montant_interne: string | number;
  reference_paiement: string | null;
  statut: 'en_attente' | 'valide' | 'rejete' | 'annule';
  moyen_paiement: 'lumicash' | 'ecocash';
  numero_paiement: string | null;
  tx_hash: string | null;
  note_operateur: string | null;
  validated_by: string | null;
  created_at: Date;
  validated_at: Date | null;
}

// AJOUT : réservation atomique. Une seule requête peut obtenir la transaction.
// La colonne validated_by sert de verrou : aucune migration SQL nécessaire.
async function reserverTransaction(id: number): Promise<TransactionRow | null> {
  const rows = await query<TransactionRow>(
    `UPDATE transactions SET validated_by = 'en_cours'
     WHERE id = $1 AND statut = 'en_attente' AND validated_by IS NULL
     RETURNING *`,
    [id]
  );
  return rows[0] ?? null;
}

// AJOUT : on libère le verrou seulement si l'échec prouve que rien n'a été exécuté.
// Sinon (timeout, coupure réseau) la transaction reste bloquée pour vérification manuelle.
async function gererEchecOnChain(id: number, erreur: unknown): Promise<void> {
  const code = (erreur as { code?: string })?.code;
  if (code === 'CALL_EXCEPTION' || code === 'INSUFFICIENT_FUNDS') {
    await query(
      `UPDATE transactions SET validated_by = NULL WHERE id = $1 AND statut = 'en_attente'`,
      [id]
    );
  } else {
    logger.error(`Transaction #${id} : résultat on-chain incertain, à vérifier manuellement.`, erreur);
  }
}

export const transactionService = {
  /**
   * Récupère l'historique paginé des transactions d'un joueur.
   */
  async getPlayerTransactions(
    walletAddress: string,
    type?: string,
    statut?: string,
    page: number = 1,
    limit: number = 20
  ) {
    const offset = (page - 1) * limit;
    const address = walletAddress.toLowerCase();

    let whereClause = `WHERE wallet_address = $1`;
    const params: (string | number)[] = [address];
    let paramIndex = 2;

    if (type) {
      whereClause += ` AND type = $${paramIndex++}`;
      params.push(type);
    }

    if (statut) {
      whereClause += ` AND statut = $${paramIndex++}`;
      params.push(statut);
    }

    const countResult = await query<{ total: string }>(
      `SELECT COUNT(*) AS total FROM transactions ${whereClause}`,
      params
    );

    const rows = await query<TransactionRow>(
      `SELECT * FROM transactions ${whereClause}
       ORDER BY created_at DESC
       LIMIT $${paramIndex++} OFFSET $${paramIndex}`,
      [...params, limit, offset]
    );

    return {
      data: rows,
      total: parseInt(countResult[0].total, 10),
    };
  },

  /**
   * Admin : Récupère toutes les transactions en attente (dépôts ou retraits).
   */
  async getPendingTransactions(type: 'depot' | 'retrait') {
    return query(
      `SELECT t.*, u.lumicash_number, u.ecocash_number, u.phone_number, u.nom_complet
       FROM transactions t
       LEFT JOIN users u ON t.wallet_address = u.wallet_address
       WHERE t.type = $1 AND t.statut = 'en_attente'
       ORDER BY t.created_at ASC`,
      [type]
    );
  },

  /**
   * Crée une demande de dépôt.
   * Si les clés API Lumitel/Econet sont configurées, déclenche le Push USSD ;
   * sinon la transaction reste 'en_attente' pour validation manuelle SMS par l'opérateur.
   */
  async creerDemandeDepot(
    walletAddress: string,
    montantInterne: number,
    moyenPaiement: 'lumicash' | 'ecocash',
    phoneNumber: string,
    referenceClient?: string
  ): Promise<TransactionRow> {
    const address = walletAddress.toLowerCase();
    await userService.getOrCreateUser(address);

    const timestampUnix = Math.floor(Date.now() / 1000);
    const shortWallet = address.replace(/^0x/i, '').substring(0, 6).toUpperCase().padEnd(6, '0');
    const reference = referenceClient || `FBU-${shortWallet}-${timestampUnix}`;

    const result = await query<TransactionRow>(
      `INSERT INTO transactions (wallet_address, type, montant_interne, reference_paiement, moyen_paiement, numero_paiement, statut)
       VALUES ($1, 'depot', $2, $3, $4, $5, 'en_attente')
       RETURNING *`,
      [address, montantInterne, reference, moyenPaiement, phoneNumber]
    );

    const montantFBU = Math.floor(montantInterne / 100);

    try {
      if (moyenPaiement === 'lumicash' && env.LUMITEL_API_KEY && env.LUMITEL_MERCHANT_ID) {
        await lumitelService.requestPayment(phoneNumber, montantFBU, reference);
      } else if (moyenPaiement === 'ecocash' && env.ECONET_API_KEY && env.ECONET_MERCHANT_CODE) {
        await econetService.requestPayment(phoneNumber, montantFBU, reference);
      } else {
        logger.info(`Dépôt ${reference} créé en attente de validation opérateur (${montantFBU} FBU via ${moyenPaiement}).`);
      }
    } catch (e: unknown) {
      const msg = e instanceof Error ? e.message : String(e);
      await query(
        `UPDATE transactions SET statut = 'annule', note_operateur = $1 WHERE reference_paiement = $2`,
        [msg, reference]
      );
      throw e;
    }

    return result[0];
  },

  /**
   * Crée une demande de retrait (et appelle demanderRetraitPour on-chain si configuré).
   */
  async creerDemandeRetrait(
    walletAddress: string,
    montantInterne: number,
    moyenPaiement: 'lumicash' | 'ecocash',
    phoneNumber: string
  ): Promise<TransactionRow> {
    const address = walletAddress.toLowerCase();
    const user = await userService.getOrCreateUser(address);

    if (user.is_banned) {
      throw new Error('Compte suspendu. Contactez le support.');
    }

    let txHash: string | null = null;
    if (env.ADMIN_PRIVATE_KEY) {
      const contract = getOperatorContractInstance(CrashGameFBU_ABI);
      const tx = await contract.demanderRetraitPour(address, BigInt(montantInterne));
      const receipt = await tx.wait();
      txHash = receipt?.hash ?? tx.hash;
    }

    const timestampUnix = Math.floor(Date.now() / 1000);
    const shortWallet = address.replace(/^0x/i, '').substring(0, 6).toUpperCase().padEnd(6, '0');
    const reference = `RET-${shortWallet}-${timestampUnix}`;

    const rows = await query<TransactionRow>(
      `INSERT INTO transactions (wallet_address, type, montant_interne, reference_paiement, moyen_paiement, numero_paiement, statut, tx_hash)
       VALUES ($1, 'retrait', $2, $3, $4, $5, 'en_attente', $6)
       ON CONFLICT (tx_hash) DO UPDATE SET numero_paiement = EXCLUDED.numero_paiement, moyen_paiement = EXCLUDED.moyen_paiement
       RETURNING *`,
      [address, montantInterne, reference, moyenPaiement, phoneNumber, txHash]
    );

    return rows[0];
  },

  /**
   * Webhook Mobile Money vérifié : crédite on-chain (si configuré) et valide en base.
   */
  async validerViaWebhook(reference: string, providerStatut: string, externalHash?: string) {
    logger.info(`Webhook reçu pour ${reference} : statut=${providerStatut}`);

    if (providerStatut === 'SUCCESS') {
      const pending = await query<TransactionRow>(
        `SELECT * FROM transactions WHERE reference_paiement = $1 AND statut = 'en_attente' LIMIT 1`,
        [reference]
      );
      if (pending.length === 0) return null;

      // MODIF : réservation avant le crédit on-chain
      const txRow = await reserverTransaction(pending[0].id);
      if (!txRow) return null;
      let onChainHash: string | null = externalHash ?? null;

      if (env.ADMIN_PRIVATE_KEY) {
        const contract = getOperatorContractInstance(CrashGameFBU_ABI);
        try { // AJOUT
          const tx = await contract.crediterJoueur(
            txRow.wallet_address,
            BigInt(txRow.montant_interne)
          );
          const receipt = await tx.wait();
          onChainHash = receipt?.hash ?? tx.hash;
        } catch (e) {
          await gererEchecOnChain(txRow.id, e);
          throw e;
        }
      }

      const updated = await query<TransactionRow>(
        `UPDATE transactions
         SET statut = 'valide', tx_hash = COALESCE($1, tx_hash), validated_at = NOW(), validated_by = 'webhook'
         WHERE id = $2 AND statut = 'en_attente'
         RETURNING *`,
        [onChainHash, txRow.id]
      );

      if (updated.length > 0) {
        broadcastParams.soldeMisAJour(txRow.wallet_address, 'Votre dépôt a été crédité !');
        return updated[0];
      }
      return null;
    }

    await query(
      `UPDATE transactions
       SET statut = 'rejete', note_operateur = 'Échec au niveau opérateur Mobile Money'
       WHERE reference_paiement = $1 AND statut = 'en_attente' AND validated_by IS NULL`, // MODIF
      [reference]
    );
    return null;
  },

  /**
   * Admin : Valider un dépôt ou un retrait en attente (avec exécution on-chain).
   */
  async validerTransactionAdmin(txId: number, noteOperateur?: string): Promise<TransactionRow> {
    const rows = await query<TransactionRow>(
      `SELECT * FROM transactions WHERE id = $1 LIMIT 1`,
      [txId]
    );
    if (rows.length === 0) {
      throw new Error('Transaction introuvable');
    }

    const txRow = rows[0];
    if (txRow.statut !== 'en_attente') {
      throw new Error(`Transaction déjà traitée (statut: ${txRow.statut})`);
    }

    // AJOUT : réservation avant tout appel on-chain (anti double paiement)
    if (!(await reserverTransaction(txId))) {
      throw new Error('Transaction déjà en cours de traitement (à vérifier si le blocage persiste)');
    }

    let onChainHash: string | null = txRow.tx_hash;

    try { // AJOUT
      if (env.ADMIN_PRIVATE_KEY) {
        const contract = getOperatorContractInstance(CrashGameFBU_ABI);
        if (txRow.type === 'depot') {
          const tx = await contract.crediterJoueur(
            txRow.wallet_address,
            BigInt(txRow.montant_interne)
          );
          const receipt = await tx.wait();
          onChainHash = receipt?.hash ?? tx.hash;
        } else {
          const tx = await contract.validerRetrait(
            txRow.wallet_address,
            BigInt(txRow.montant_interne)
          );
          const receipt = await tx.wait();
          onChainHash = receipt?.hash ?? tx.hash;
        }
      }
    } catch (e) {
      await gererEchecOnChain(txId, e);
      throw e;
    }

    const updated = await query<TransactionRow>(
      `UPDATE transactions
       SET statut = 'valide',
           tx_hash = COALESCE($1, tx_hash),
           note_operateur = COALESCE($2, note_operateur),
           validated_by = 'admin',
           validated_at = NOW()
       WHERE id = $3
       RETURNING *`,
      [onChainHash, noteOperateur ?? null, txId]
    );

    const msg =
      txRow.type === 'depot'
        ? 'Votre dépôt a été validé et crédité !'
        : 'Votre retrait a été envoyé sur votre compte Mobile Money !';
    broadcastParams.soldeMisAJour(txRow.wallet_address, msg);

    return updated[0];
  },

  /**
   * Admin : Rejeter un dépôt ou un retrait (restitue les fonds on-chain pour un retrait).
   */
  async rejeterTransactionAdmin(txId: number, raison: string): Promise<TransactionRow> {
    const rows = await query<TransactionRow>(
      `SELECT * FROM transactions WHERE id = $1 LIMIT 1`,
      [txId]
    );
    if (rows.length === 0) {
      throw new Error('Transaction introuvable');
    }

    const txRow = rows[0];
    if (txRow.statut !== 'en_attente') {
      throw new Error(`Transaction déjà traitée (statut: ${txRow.statut})`);
    }

    // AJOUT : réservation avant tout appel on-chain (anti double paiement)
    if (!(await reserverTransaction(txId))) {
      throw new Error('Transaction déjà en cours de traitement (à vérifier si le blocage persiste)');
    }

    try { // AJOUT
      if (txRow.type === 'retrait' && env.ADMIN_PRIVATE_KEY) {
        const contract = getOperatorContractInstance(CrashGameFBU_ABI);
        const tx = await contract.rejeterRetrait(txRow.wallet_address);
        await tx.wait();
      }
    } catch (e) {
      await gererEchecOnChain(txId, e);
      throw e;
    }

    const updated = await query<TransactionRow>(
      `UPDATE transactions
       SET statut = 'rejete',
           note_operateur = $1,
           validated_by = 'admin',
           validated_at = NOW()
       WHERE id = $2
       RETURNING *`,
      [raison, txId]
    );

    broadcastParams.soldeMisAJour(
      txRow.wallet_address,
      `Votre demande de ${txRow.type} a été rejetée : ${raison}`
    );

    return updated[0];
  },
};