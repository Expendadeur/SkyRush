/**
 * src/services/gameEngineService.ts
 * ─────────────────────────────────────────────────────────────────────────────
 * Orchestrateur automatique du cycle de vie des rounds Crash Game FBU :
 *   Phase 1 : Génération seed + seedHash + calcul crashPointX100
 *   Phase 2 : ouvrirRound(seedHash) → attente des mises (10s)
 *   Phase 3 : demarrerVol() → ticks 100ms (e^(0.06*t)) + auto-cashouts + cashout manuel
 *   Phase 4 : declarerCrash(crashPointX100, seed)
 *   Phase 5 : Pause 5s minimum → nouveau_round
 * ─────────────────────────────────────────────────────────────────────────────
 */

import crypto from 'crypto';
import { ethers } from 'ethers';
import { env } from '../config/env';
import { logger } from '../config/logger';
import { query } from '../config/db';
import { CrashGameFBU_ABI } from '../blockchain/abi';
import { getOperatorContractInstance } from '../blockchain/provider';
import { broadcastParams } from '../socket/gameSocket';
import { userService } from './userService';

interface ActiveBetEntry {
  wallet: string;
  miseInterne: number;
  autoCashoutX100: number;
  cashedOut: boolean;
  cashingOut: boolean;
}

const PHASE_ATTENTE_MS = 10_000;
const ROUND_PAUSE_MS = 5_500; // >= 5s (ROUND_DELAY_SECONDS)
const TICK_INTERVAL_MS = 100;

export function calculerCrashPoint(seedHex: string): number {
  const hash = ethers.keccak256(seedHex);
  const h = BigInt(hash) % 10_000n;

  if (h < 3_000n) {
    return Number(100n + (h * 20n) / 3_000n);
  }
  if (h < 5_500n) {
    const r = h - 3_000n;
    return Number(120n + (r * 80n) / 2_500n);
  }
  if (h < 8_000n) {
    const r = h - 5_500n;
    return Number(200n + (r * 300n) / 2_500n);
  }
  if (h < 9_500n) {
    const r = h - 8_000n;
    return Number(500n + (r * 1_500n) / 1_500n);
  }
  const r = h - 9_500n;
  return Number(2_000n + (r * 8_000n) / 500n);
}

class GameEngineService {
  private running = false;
  private phase: 'inactif' | 'attente' | 'vol' | 'crashed' = 'inactif';
  private currentRoundId = 0;
  private currentSeed = '';
  private currentSeedHash = '';
  private targetCrashPointX100 = 100;
  private currentMultiX100 = 100;
  private volStartTime = 0;
  private tickTimer: NodeJS.Timeout | null = null;
  private nextPhaseTimer: NodeJS.Timeout | null = null;
  private activeBets = new Map<string, ActiveBetEntry>();
  private compteAReboursLance = false; // AJOUT : le vol attend la première mise

  // AJOUT : lance le compte à rebours une seule fois, à la première mise du round
  private lancerCompteARebours(): void {
    if (!this.running || this.phase !== 'attente' || this.compteAReboursLance) return;
    this.compteAReboursLance = true;
    broadcastParams.roundOuvert(this.currentRoundId, this.currentSeedHash, PHASE_ATTENTE_MS / 1000);
    this.nextPhaseTimer = setTimeout(() => {
      void this.startFlightPhase();
    }, PHASE_ATTENTE_MS);
  }

  public isRunning(): boolean {
    return this.running;
  }

  public getState() {
    return {
      running: this.running,
      phase: this.phase,
      roundId: this.currentRoundId,
      seedHash: this.currentSeedHash || null,
      multiplicateurX100: this.currentMultiX100,
      nbJoueurs: this.activeBets.size,
    };
  }

  public start(): void {
    if (this.running) return;
    if (!env.ADMIN_PRIVATE_KEY) {
      logger.warn('GameEngine non démarré : ADMIN_PRIVATE_KEY manquante.');
      return;
    }
    this.running = true;
    logger.info('🚀 Démarrage du moteur de jeu automatique CrashGame FBU');
    void this.runNextRound();
  }

  public stop(): void {
    this.running = false;
    if (this.tickTimer) {
      clearInterval(this.tickTimer);
      this.tickTimer = null;
    }
    if (this.nextPhaseTimer) {
      clearTimeout(this.nextPhaseTimer);
      this.nextPhaseTimer = null;
    }
    logger.info('🛑 Moteur de jeu automatique arrêté');
  }

  /**
   * Place une mise au nom d'un joueur via le wallet opérateur (sans wallet crypto joueur).
   */
  public async placerMiseJoueur(
    walletAddress: string,
    miseInterne: number,
    autoCashoutX100: number
  ) {
    if (this.phase !== 'attente') {
      throw new Error("Les mises ne sont acceptées que pendant la phase d'attente.");
    }

    const wallet = walletAddress.toLowerCase();
    const user = await userService.getOrCreateUser(wallet);
    if (user.is_banned) {
      throw new Error('Compte suspendu.');
    }
    if (this.activeBets.has(wallet)) {
      throw new Error('Vous avez déjà placé une mise sur ce round.');
    }

    const contract = getOperatorContractInstance(CrashGameFBU_ABI);
    const tx = await contract.placerMisePour(
      wallet,
      BigInt(miseInterne),
      BigInt(autoCashoutX100)
    );
    const receipt = await tx.wait();

    this.activeBets.set(wallet, {
      wallet,
      miseInterne,
      autoCashoutX100,
      cashedOut: false,
      cashingOut: false,
    });
    this.lancerCompteARebours(); // AJOUT

    return {
      roundId: this.currentRoundId,
      txHash: receipt?.hash ?? tx.hash,
      miseInterne,
      autoCashoutX100,
    };
  }

  /**
   * Enregistre une mise directe (pour synchronisation si le joueur a signé lui-même on-chain).
   */
  public registerExternalBet(wallet: string, miseInterne: number, autoCashoutX100: number): void {
    const key = wallet.toLowerCase();
    if (!this.activeBets.has(key)) {
      this.activeBets.set(key, {
        wallet: key,
        miseInterne,
        autoCashoutX100,
        cashedOut: false,
        cashingOut: false,
      });
      this.lancerCompteARebours(); // AJOUT
    }
  }

  /**
   * Exécute un cashout manuel demandé par le joueur pendant la phase VOL.
   */
  public async cashoutManuel(walletAddress: string) {
    if (this.phase !== 'vol') {
      throw new Error("Impossible d'encaisser : aucun vol actif.");
    }

    const wallet = walletAddress.toLowerCase();
    const bet = this.activeBets.get(wallet);
    if (!bet) {
      throw new Error('Aucune mise active pour ce joueur sur ce round.');
    }
    if (bet.cashedOut || bet.cashingOut) {
      throw new Error('Cashout déjà effectué ou en cours.');
    }

    const multiX100 = Math.max(100, this.currentMultiX100);
    if (multiX100 >= this.targetCrashPointX100) {
      throw new Error('Trop tard, le round vient de crasher.');
    }

    return this.executeCashoutOnChain(bet, multiX100);
  }

  private async executeCashoutOnChain(bet: ActiveBetEntry, multiX100: number) {
    bet.cashingOut = true;
    try {
      const contract = getOperatorContractInstance(CrashGameFBU_ABI);
      const tx = await contract.executerCashout(bet.wallet, BigInt(multiX100));
      const receipt = await tx.wait();
      bet.cashedOut = true;
      return {
        roundId: this.currentRoundId,
        multiplicateurX100: multiX100,
        gainInterne: Math.floor((bet.miseInterne * multiX100) / 100),
        txHash: receipt?.hash ?? tx.hash,
      };
    } finally {
      bet.cashingOut = false;
    }
  }

  private async runNextRound(): Promise<void> {
    if (!this.running) return;

    try {
      this.activeBets.clear();
      this.currentMultiX100 = 100;
      this.compteAReboursLance = false; // AJOUT

      // Phase 1 : Génération Provably Fair
      const seedBytes = crypto.randomBytes(32);
      this.currentSeed = `0x${seedBytes.toString('hex')}`;
      this.currentSeedHash = ethers.keccak256(this.currentSeed);
      this.targetCrashPointX100 = calculerCrashPoint(this.currentSeed);

      // Phase 2 : Ouverture du round on-chain
      const contract = getOperatorContractInstance(CrashGameFBU_ABI);
      const txOuvrir = await contract.ouvrirRound(this.currentSeedHash);
      await txOuvrir.wait();

      const chainRoundId = Number(await contract.currentRoundId());
      this.currentRoundId = chainRoundId;
      this.phase = 'attente';

      await query(
        `INSERT INTO rounds (round_id_chain, seed_hash, status, started_at)
         VALUES ($1, $2, 'attente', NOW())
         ON CONFLICT (round_id_chain) DO NOTHING`,
        [chainRoundId, this.currentSeedHash]
      );

      broadcastParams.roundOuvert(chainRoundId, this.currentSeedHash, PHASE_ATTENTE_MS / 1000);
      logger.info(
        `[GameEngine] Round #${chainRoundId} ouvert (crash prévu: ${(this.targetCrashPointX100 / 100).toFixed(2)}x)`
      );

      // MODIF : plus de départ automatique, voir lancerCompteARebours()
    } catch (error) {
      logger.error('[GameEngine] Erreur lors de l\'ouverture du round :', error);
      this.phase = 'inactif';
      if (this.running) {
        this.nextPhaseTimer = setTimeout(() => void this.runNextRound(), 5000);
      }
    }
  }

  private async startFlightPhase(): Promise<void> {
    if (!this.running) return;

    try {
      const contract = getOperatorContractInstance(CrashGameFBU_ABI);
      const txVol = await contract.demarrerVol();
      await txVol.wait();

      this.phase = 'vol';
      this.volStartTime = Date.now();
      this.currentMultiX100 = 100;

      await query(
        `UPDATE rounds SET status = 'vol' WHERE round_id_chain = $1`,
        [this.currentRoundId]
      );

      broadcastParams.volDemarre(this.currentRoundId);
      logger.info(`[GameEngine] Round #${this.currentRoundId} en VOL`);

      let crashing = false;
      this.tickTimer = setInterval(() => {
        if (!this.running || crashing || this.phase !== 'vol') return;

        const elapsedSec = (Date.now() - this.volStartTime) / 1000;
        const multi = Math.exp(0.06 * elapsedSec);
        const valeurX100 = Math.max(100, Math.floor(multi * 100));
        this.currentMultiX100 = valeurX100;

        if (valeurX100 >= this.targetCrashPointX100) {
          crashing = true;
          if (this.tickTimer) {
            clearInterval(this.tickTimer);
            this.tickTimer = null;
          }
          void this.triggerCrash();
          return;
        }

        broadcastParams.multiplicateur(this.currentRoundId, valeurX100);

        // Vérification des auto-cashouts
        for (const bet of this.activeBets.values()) {
          if (
            !bet.cashedOut &&
            !bet.cashingOut &&
            bet.autoCashoutX100 >= 101 &&
            valeurX100 >= bet.autoCashoutX100 &&
            bet.autoCashoutX100 < this.targetCrashPointX100
          ) {
            void this.executeCashoutOnChain(bet, bet.autoCashoutX100).catch((err) => {
              logger.error(`[GameEngine] Auto-cashout échoué pour ${bet.wallet}:`, err);
            });
          }
        }
      }, TICK_INTERVAL_MS);
    } catch (error) {
      logger.error('[GameEngine] Erreur démarrage du vol :', error);
      if (this.running) {
        this.nextPhaseTimer = setTimeout(() => void this.runNextRound(), 5000);
      }
    }
  }

  private async triggerCrash(): Promise<void> {
    try {
      this.phase = 'crashed';
      const contract = getOperatorContractInstance(CrashGameFBU_ABI);
      const txCrash = await contract.declarerCrash(
        BigInt(this.targetCrashPointX100),
        this.currentSeed
      );
      await txCrash.wait();

      await query(
        `UPDATE rounds
         SET crash_point_x100 = $1, seed_revealed = $2, status = 'crashed', crashed_at = NOW()
         WHERE round_id_chain = $3`,
        [this.targetCrashPointX100, this.currentSeed, this.currentRoundId]
      );

      broadcastParams.crash(this.currentRoundId, this.targetCrashPointX100);
      logger.info(
        `[GameEngine] Round #${this.currentRoundId} CRASHED à ${(this.targetCrashPointX100 / 100).toFixed(2)}x`
      );
    } catch (error) {
      logger.error('[GameEngine] Erreur declarerCrash :', error);
    } finally {
      if (this.running) {
        this.nextPhaseTimer = setTimeout(() => {
          broadcastParams.nouveauRound(Math.ceil(ROUND_PAUSE_MS / 1000));
          void this.runNextRound();
        }, ROUND_PAUSE_MS);
      }
    }
  }
}

export const gameEngineService = new GameEngineService();