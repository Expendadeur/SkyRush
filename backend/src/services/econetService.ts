/**
 * src/services/econetService.ts
 * ─────────────────────────────────────────────────────────────────────────────
 * Intégration de l'API Ecocash (Econet Burundi) via fetch natif Node 20.
 * ─────────────────────────────────────────────────────────────────────────────
 */

import { env } from '../config/env';
import { logger } from '../config/logger';

export const econetService = {
  /**
   * Initie une demande de paiement Push USSD sur le téléphone du joueur.
   */
  async requestPayment(phoneNumber: string, amountFbu: number, reference: string): Promise<unknown> {
    if (!env.ECONET_API_KEY || !env.ECONET_MERCHANT_CODE) {
      throw new Error('Identifiants API Econet non configurés.');
    }

    try {
      logger.info(`Econet: Demande de paiement initiée pour ${phoneNumber} (Ref: ${reference})`);

      const response = await fetch(`${env.ECONET_API_URL}/merchant/v1/pay`, {
        method: 'POST',
        headers: {
          Authorization: `Bearer ${env.ECONET_API_KEY}`,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          merchantCode: env.ECONET_MERCHANT_CODE,
          msisdn: phoneNumber,
          amount: amountFbu,
          transactionId: reference,
          narrative: 'Dépôt Crash Game FBU',
          callbackUrl: `${env.API_BASE_URL}/api/transactions/webhook/econet`,
        }),
        signal: AbortSignal.timeout(15000),
      });

      if (!response.ok) {
        const text = await response.text();
        throw new Error(`HTTP ${response.status}: ${text}`);
      }

      return await response.json();
    } catch (error: unknown) {
      const msg = error instanceof Error ? error.message : String(error);
      logger.error(`Erreur API Econet (requestPayment): ${msg}`);
      throw new Error('Impossible de contacter Ecocash pour le moment.');
    }
  },

  /**
   * Envoie de l'argent depuis le compte marchand vers le joueur (Retrait).
   */
  async disburseFunds(phoneNumber: string, amountFbu: number, reference: string): Promise<unknown> {
    if (!env.ECONET_API_KEY || !env.ECONET_MERCHANT_CODE) {
      throw new Error('Identifiants API Econet non configurés.');
    }

    try {
      logger.info(`Econet: Envoi de fonds (Retrait) vers ${phoneNumber} (Ref: ${reference})`);

      const response = await fetch(`${env.ECONET_API_URL}/merchant/v1/disburse`, {
        method: 'POST',
        headers: {
          Authorization: `Bearer ${env.ECONET_API_KEY}`,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          merchantCode: env.ECONET_MERCHANT_CODE,
          msisdn: phoneNumber,
          amount: amountFbu,
          transactionId: reference,
          narrative: 'Retrait Crash Game FBU',
        }),
        signal: AbortSignal.timeout(15000),
      });

      if (!response.ok) {
        const text = await response.text();
        throw new Error(`HTTP ${response.status}: ${text}`);
      }

      return await response.json();
    } catch (error: unknown) {
      const msg = error instanceof Error ? error.message : String(error);
      logger.error(`Erreur API Econet (disburseFunds): ${msg}`);
      throw new Error('Échec du transfert Ecocash.');
    }
  },
};
