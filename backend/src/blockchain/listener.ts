/**
 * src/blockchain/listener.ts
 * ─────────────────────────────────────────────────────────────────────────────
 * Écoute en continu les events du smart contract CrashGameFBU et synchronise
 * PostgreSQL + Socket.IO.
 * ─────────────────────────────────────────────────────────────────────────────
 */

import { ethers } from 'ethers';
import { logger } from '../config/logger';
import { query } from '../config/db';
import { getContractInstance, onProviderReconnect } from './provider';
import { CrashGameFBU_ABI } from './abi';
import { broadcastParams } from '../socket/gameSocket';
import { houseService } from '../services/houseService';
import { userService } from '../services/userService';
import { gameEngineService } from '../services/gameEngineService';

export function startBlockchainListener(): void {
  logger.info('Démarrage du listener blockchain...');
  try {
    setupContractEventListeners();
    onProviderReconnect(() => {
      logger.info('Réinscription des listeners blockchain suite à la reconnexion');
      setupContractEventListeners();
    });
  } catch (err) {
    logger.error('Impossible de démarrer le listener blockchain au lancement:', err);
  }
}

function setupContractEventListeners(): void {
  const contract = getContractInstance(CrashGameFBU_ABI);
  contract.removeAllListeners();

  // 1. JoueurCredite
  contract.on(
    'JoueurCredite',
    async (joueur: string, montantInterne: bigint, timestamp: bigint, event: ethers.EventLog) => {
      const wallet = joueur.toLowerCase();
      logger.info(`[Event] JoueurCredite: ${wallet} (+${montantInterne.toString()} centimes-FBU)`);
      try {
        await userService.getOrCreateUser(wallet);
        await query(
          `INSERT INTO transactions (wallet_address, type, montant_interne, statut, tx_hash, created_at, validated_at)
           VALUES ($1, 'depot', $2, 'valide', $3, to_timestamp($4), NOW())
           ON CONFLICT (tx_hash) DO NOTHING`,
          [wallet, Number(montantInterne), event.transactionHash, Number(timestamp)]
        );

        broadcastParams.notificationJoueur(wallet, 'success', 'Votre dépôt a été crédité avec succès !');
        broadcastParams.soldeMisAJour(wallet, 'Votre dépôt a été crédité avec succès !');
      } catch (err) {
        logger.error('Erreur SQL JoueurCredite:', err);
      }
    }
  );

  // 2. RoundOuvert
  contract.on(
    'RoundOuvert',
    async (roundId: bigint, seedHash: string, _timestamp: bigint) => {
      const id = Number(roundId);
      logger.info(`[Event] RoundOuvert: Round #${id} ouvert (phase ATTENTE)`);
      try {
        await query(
          `INSERT INTO rounds (round_id_chain, seed_hash, status, started_at)
           VALUES ($1, $2, 'attente', NOW())
           ON CONFLICT (round_id_chain) DO NOTHING`,
          [id, seedHash]
        );

        if (!gameEngineService.isRunning()) {
          broadcastParams.roundOuvert(id, seedHash, 10, true);
        }
      } catch (err) {
        logger.error('Erreur SQL RoundOuvert:', err);
      }
    }
  );

  // 3. MisePlacee
  contract.on(
    'MisePlacee',
    async (
      joueur: string,
      miseInterne: bigint,
      autoCashoutX100: bigint,
      roundId: bigint,
      _timestamp: bigint,
      event: ethers.EventLog
    ) => {
      const id = Number(roundId);
      const wallet = joueur.toLowerCase();
      logger.info(`[Event] MisePlacee: ${wallet} mise ${miseInterne.toString()} sur round #${id}`);
      try {
        await userService.getOrCreateUser(wallet);
        const roundDbRows = await query<{ id: number }>(
          `SELECT id FROM rounds WHERE round_id_chain = $1 LIMIT 1`,
          [id]
        );

        if (roundDbRows.length > 0) {
          const roundDbId = roundDbRows[0].id;
          const inserted = await query<{ id: number }>(
            `INSERT INTO sessions_log
               (round_db_id, round_id_chain, wallet_address, mise_interne, auto_cashout_x100, tx_hash_mise)
             VALUES ($1, $2, $3, $4, $5, $6)
             ON CONFLICT (round_id_chain, wallet_address) DO NOTHING
             RETURNING id`,
            [roundDbId, id, wallet, Number(miseInterne), Number(autoCashoutX100), event.transactionHash]
          );

          if (inserted.length > 0) {
            await query(
              `UPDATE rounds
               SET nb_joueurs = nb_joueurs + 1,
                   volume_total_interne = volume_total_interne + $1
               WHERE round_id_chain = $2`,
              [Number(miseInterne), id]
            );
          }
        }

        if (!gameEngineService.isRunning()) {
          broadcastParams.misePlacee(wallet, Number(miseInterne));
          broadcastParams.soldeMisAJour(wallet);
        }
      } catch (err) {
        logger.error('Erreur SQL MisePlacee:', err);
      }
    }
  );

  // 4. CashoutExecute
  contract.on(
    'CashoutExecute',
    async (
      joueur: string,
      gainInterne: bigint,
      _beneficeInterne: bigint,
      multiplicateurX100: bigint,
      roundId: bigint,
      _timestamp: bigint,
      event: ethers.EventLog
    ) => {
      const id = Number(roundId);
      const wallet = joueur.toLowerCase();
      logger.info(`[Event] CashoutExecute: ${wallet} à ${Number(multiplicateurX100) / 100}x`);
      try {
        await query(
          `UPDATE sessions_log
           SET cashout_x100 = $1, gain_interne = $2, a_gagne = true, settled = true, tx_hash_cashout = $3
           WHERE round_id_chain = $4 AND wallet_address = $5 AND settled = false`,
          [Number(multiplicateurX100), Number(gainInterne), event.transactionHash, id, wallet]
        );

        await query(
          `UPDATE rounds
           SET gains_joueurs_interne = gains_joueurs_interne + $1
           WHERE round_id_chain = $2`,
          [Number(gainInterne), id]
        );

        if (!gameEngineService.isRunning()) {
          broadcastParams.cashoutJoueur(wallet, Number(multiplicateurX100), Number(gainInterne));
          broadcastParams.soldeMisAJour(wallet, `Cashout réussi à ${(Number(multiplicateurX100) / 100).toFixed(2)}× !`);
        }
      } catch (err) {
        logger.error('Erreur SQL CashoutExecute:', err);
      }
    }
  );

  // 5. JoueurPerd
  contract.on(
    'JoueurPerd',
    async (joueur: string, miseInterne: bigint, roundId: bigint) => {
      const id = Number(roundId);
      const wallet = joueur.toLowerCase();
      logger.info(`[Event] JoueurPerd: ${wallet} perd ${miseInterne.toString()} sur round #${id}`);
      try {
        await query(
          `UPDATE sessions_log
           SET a_gagne = false, gain_interne = 0, settled = true
           WHERE round_id_chain = $1 AND wallet_address = $2 AND settled = false`,
          [id, wallet]
        );

        await query(
          `UPDATE rounds
           SET pertes_joueurs_interne = pertes_joueurs_interne + $1
           WHERE round_id_chain = $2`,
          [Number(miseInterne), id]
        );
      } catch (err) {
        logger.error('Erreur SQL JoueurPerd:', err);
      }
    }
  );

  // 6. CrashSurvenu
  contract.on(
    'CrashSurvenu',
    async (roundId: bigint, crashPointX100: bigint, seedRevele: string) => {
      const id = Number(roundId);
      logger.info(`[Event] CrashSurvenu: Round #${id} crashé à ${Number(crashPointX100) / 100}x`);
      try {
        const updatedRounds = await query<{ volume_total_interne: string | number; nb_joueurs: number }>(
          `UPDATE rounds
           SET crash_point_x100 = $1, seed_revealed = $2, status = 'crashed', crashed_at = NOW()
           WHERE round_id_chain = $3
           RETURNING volume_total_interne, nb_joueurs`,
          [Number(crashPointX100), seedRevele, id]
        );

        if (updatedRounds.length > 0) {
          await houseService.incrementerSessionsJour(
            Number(updatedRounds[0].volume_total_interne),
            updatedRounds[0].nb_joueurs
          );
        }

        if (!gameEngineService.isRunning()) {
          broadcastParams.crash(id, Number(crashPointX100));
        }
      } catch (err) {
        logger.error('Erreur SQL CrashSurvenu:', err);
      }
    }
  );

  // 7. RetraitDemande
  contract.on(
    'RetraitDemande',
    async (joueur: string, montantInterne: bigint, _timestamp: bigint, event: ethers.EventLog) => {
      const wallet = joueur.toLowerCase();
      logger.info(`[Event] RetraitDemande: ${wallet} demande ${montantInterne.toString()}`);
      try {
        await userService.getOrCreateUser(wallet);
        await query(
          `INSERT INTO transactions (wallet_address, type, montant_interne, statut, tx_hash, created_at)
           VALUES ($1, 'retrait', $2, 'en_attente', $3, NOW())
           ON CONFLICT (tx_hash) DO NOTHING`,
          [wallet, Number(montantInterne), event.transactionHash]
        );
        broadcastParams.soldeMisAJour(wallet);
      } catch (err) {
        logger.error('Erreur SQL RetraitDemande:', err);
      }
    }
  );

  // 8. RetraitValide
  contract.on(
    'RetraitValide',
    async (joueur: string, montantInterne: bigint, _timestamp: bigint, event: ethers.EventLog) => {
      const wallet = joueur.toLowerCase();
      logger.info(`[Event] RetraitValide: ${montantInterne.toString()} pour ${wallet}`);
      try {
        await query(
          `UPDATE transactions
           SET statut = 'valide', validated_at = NOW(), tx_hash = $1
           WHERE id = (
             SELECT id FROM transactions
             WHERE wallet_address = $2 AND type = 'retrait' AND statut = 'en_attente'
             ORDER BY created_at DESC LIMIT 1
           )`,
          [event.transactionHash, wallet]
        );

        broadcastParams.notificationJoueur(wallet, 'success', 'Votre retrait a été traité et envoyé.');
        broadcastParams.soldeMisAJour(wallet, 'Votre retrait a été envoyé !');
      } catch (err) {
        logger.error('Erreur SQL RetraitValide:', err);
      }
    }
  );

  // 9. RetraitRejete
  contract.on(
    'RetraitRejete',
    async (joueur: string, montantRestitueInterne: bigint) => {
      const wallet = joueur.toLowerCase();
      logger.info(`[Event] RetraitRejete: ${montantRestitueInterne.toString()} restitué à ${wallet}`);
      try {
        await query(
          `UPDATE transactions
           SET statut = 'rejete', validated_at = NOW()
           WHERE id = (
             SELECT id FROM transactions
             WHERE wallet_address = $1 AND type = 'retrait' AND statut = 'en_attente'
             ORDER BY created_at DESC LIMIT 1
           )`,
          [wallet]
        );

        broadcastParams.notificationJoueur(wallet, 'error', 'Votre retrait a été rejeté et le montant a été restitué.');
        broadcastParams.soldeMisAJour(wallet, 'Retrait rejeté — solde restitué.');
      } catch (err) {
        logger.error('Erreur SQL RetraitRejete:', err);
      }
    }
  );

  // 10. CapitalMaisonMisAJour
  contract.on(
    'CapitalMaisonMisAJour',
    async (ancienCapital: bigint, nouveauCapital: bigint, raison: string) => {
      logger.debug(`[Event] CapitalMaisonMisAJour: ${ancienCapital.toString()} → ${nouveauCapital.toString()} (${raison})`);
      try {
        await houseService.upsertDailyStats(Number(ancienCapital), Number(nouveauCapital));
      } catch (err) {
        logger.error('Erreur SQL CapitalMaisonMisAJour:', err);
      }
    }
  );
}
