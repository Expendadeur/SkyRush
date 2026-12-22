/**
 * src/blockchain/provider.ts
 * ─────────────────────────────────────────────────────────────────────────────
 * Providers HTTP & WebSocket ethers.js (v6) résilients + signer opérateur.
 * ─────────────────────────────────────────────────────────────────────────────
 */

import { ethers, JsonRpcProvider, WebSocketProvider } from 'ethers';
import { env } from '../config/env';
import { logger } from '../config/logger';

let wsProvider: WebSocketProvider | null = null;
let rpcProvider: JsonRpcProvider | null = null;
const RECONNECT_DELAY_MS = 5000;
let isReconnecting = false;

const resubscribeCallbacks: (() => void)[] = [];

export function onProviderReconnect(cb: () => void): void {
  resubscribeCallbacks.push(cb);
}

export function getRpcProvider(): JsonRpcProvider {
  if (!rpcProvider) {
    rpcProvider = new ethers.JsonRpcProvider(env.RPC_URL, env.CHAIN_ID);
  }
  return rpcProvider;
}

export function getWebSocketProvider(): WebSocketProvider {
  if (wsProvider) {
    return wsProvider;
  }

  logger.info('Initialisation de la connexion WebSocket RPC');
  wsProvider = new ethers.WebSocketProvider(env.WS_RPC_URL, env.CHAIN_ID);

  const socket = wsProvider.websocket as unknown as {
    on?: (event: string, listener: (...args: unknown[]) => void) => void;
  };

  if (socket && typeof socket.on === 'function') {
    socket.on('close', (code: unknown) => {
      logger.warn(`WebSocketProvider fermé (code ${String(code)}). Tentative de reconnexion...`);
      void handleReconnection();
    });

    socket.on('error', (err: unknown) => {
      logger.error('Erreur WebSocketProvider:', err);
      void handleReconnection();
    });
  }

  return wsProvider;
}

async function handleReconnection(): Promise<void> {
  if (isReconnecting) return;
  isReconnecting = true;

  if (wsProvider) {
    try {
      await wsProvider.destroy();
    } catch {
      // Ignorer les erreurs de destruction sur socket déjà fermé
    }
    wsProvider = null;
  }

  logger.info(`Reconnexion RPC dans ${RECONNECT_DELAY_MS / 1000} secondes...`);

  setTimeout(() => {
    try {
      logger.info('Tentative de reconnexion WebSocketProvider...');
      getWebSocketProvider();

      for (const cb of resubscribeCallbacks) {
        try {
          cb();
        } catch (err) {
          logger.error('Erreur lors de la ré-inscription après reconnexion:', err);
        }
      }
    } catch (err) {
      logger.error('Échec reconnexion WebSocketProvider:', err);
    } finally {
      isReconnecting = false;
    }
  }, RECONNECT_DELAY_MS);
}

/**
 * Retourne une instance du contrat en lecture seule / listener events.
 */
export function getContractInstance(abi: ethers.InterfaceAbi): ethers.Contract {
  const provider = getWebSocketProvider();
  return new ethers.Contract(env.CONTRACT_ADDRESS, abi, provider);
}

/**
 * Retourne une instance du contrat en lecture via HTTP RPC (sans dépendre du WS).
 */
export function getReadContractInstance(abi: ethers.InterfaceAbi): ethers.Contract {
  return new ethers.Contract(env.CONTRACT_ADDRESS, abi, getRpcProvider());
}

/**
 * Retourne une instance du contrat signée par l'opérateur (owner).
 * Lève une erreur explicite si ADMIN_PRIVATE_KEY n'est pas configurée.
 */
let operatorSigner: ethers.NonceManager | null = null;

/** À appeler après un échec d'envoi : le prochain nonce est relu sur la blockchain. */
export function resetOperatorNonce(): void {
  operatorSigner?.reset();
}

export function getOperatorContractInstance(abi: ethers.InterfaceAbi): ethers.Contract {
  if (!env.ADMIN_PRIVATE_KEY) {
    throw new Error('ADMIN_PRIVATE_KEY non configurée sur le backend.');
  }
  // Un seul signer partagé : plusieurs transactions peuvent partir sans attendre
  // la précédente, avec des nonces qui se suivent.
  if (!operatorSigner) {
    operatorSigner = new ethers.NonceManager(new ethers.Wallet(env.ADMIN_PRIVATE_KEY, getRpcProvider()));
  }
  return new ethers.Contract(env.CONTRACT_ADDRESS, abi, operatorSigner);
}
