/**
 * src/socket/gameSocket.ts
 * ─────────────────────────────────────────────────────────────────────────────
 * Gestionnaire Socket.IO temps réel (rooms, broadcasts, notifications joueur).
 * ─────────────────────────────────────────────────────────────────────────────
 */

import { Server, Socket } from 'socket.io';
import { logger } from '../config/logger';

let ioInstance: Server | null = null;
const activeConnections = new Map<string, string>();

export function initGameSocket(io: Server): void {
  ioInstance = io;

  io.on('connection', (socket: Socket) => {
    logger.debug(`Nouveau client connecté: ${socket.id}`);

    socket.on('rejoindre_round', (data: { walletAddress?: string }) => {
      socket.join('active_round');
      if (data?.walletAddress) {
        const wallet = data.walletAddress.toLowerCase();
        activeConnections.set(socket.id, wallet);
        logger.debug(`Joueur ${wallet} (${socket.id}) a rejoint active_round`);
      }
    });

    socket.on('quitter_round', () => {
      socket.leave('active_round');
      const wallet = activeConnections.get(socket.id);
      logger.debug(`Joueur ${wallet ?? socket.id} a quitté active_round`);
    });

    socket.on('disconnect', () => {
      activeConnections.delete(socket.id);
      logger.debug(`Client déconnecté: ${socket.id}`);
    });
  });

  logger.info('Module Socket.IO initialisé');
}

export function anonymizeWallet(wallet: string): string {
  if (!wallet || wallet.length < 10) return wallet;
  return `${wallet.substring(0, 6)}...${wallet.substring(wallet.length - 4)}`;
}

export const broadcastParams = {
  roundOuvert(
    roundId: number,
    seedHash: string,
    nbSecondesAttente: number = 10,
    attentePremierPari: boolean = false
  ): void {
    ioInstance?.to('active_round').emit('round_ouvert', {
      roundId,
      seedHash,
      nbSecondesAttente,
      attentePremierPari,
    });
  },

  compteARebours(roundId: number, nbSecondesAttente: number = 10): void {
    ioInstance?.to('active_round').emit('compte_a_rebours', {
      roundId,
      nbSecondesAttente,
    });
  },

  volDemarre(roundId: number): void {
    ioInstance?.to('active_round').emit('vol_demarre', {
      roundId,
      timestamp: Date.now(),
    });
  },

  multiplicateur(roundId: number, valeurX100: number): void {
    ioInstance?.to('active_round').emit('multiplicateur', {
      roundId,
      valeurX100,
      timestamp: Date.now(),
    });
  },

  cashoutJoueur(wallet: string, multiplicateurX100: number, gainInterne: number): void {
    ioInstance?.to('active_round').emit('cashout_joueur', {
      walletAnonymise: anonymizeWallet(wallet),
      multiplicateurX100,
      gainInterne,
      timestamp: Date.now(),
    });
  },

  crash(roundId: number, crashPointX100: number): void {
    ioInstance?.to('active_round').emit('crash', {
      roundId,
      crashPointX100,
    });
  },

  nouveauRound(delaiSecondes: number = 5): void {
    ioInstance?.to('active_round').emit('nouveau_round', {
      delaiSecondes,
    });
  },

  misePlacee(wallet: string, miseInterne: number): void {
    ioInstance?.to('active_round').emit('mise_placee', {
      walletAnonymise: anonymizeWallet(wallet),
      miseInterne,
      timestamp: Date.now(),
    });
  },

  notificationJoueur(wallet: string, type: string, message: string): void {
    const targetWallet = wallet.toLowerCase();
    for (const [socketId, activeWallet] of activeConnections.entries()) {
      if (activeWallet === targetWallet) {
        ioInstance?.to(socketId).emit('notification', { type, message });
      }
    }
  },

  soldeMisAJour(wallet: string, message?: string): void {
    const targetWallet = wallet.toLowerCase();
    for (const [socketId, activeWallet] of activeConnections.entries()) {
      if (activeWallet === targetWallet) {
        ioInstance?.to(socketId).emit('solde_mis_a_jour', {
          walletAddress: targetWallet,
          message: message ?? 'Votre solde a été mis à jour.',
          timestamp: Date.now(),
        });
      }
    }
  },
};
