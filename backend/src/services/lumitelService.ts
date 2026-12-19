/**
 * src/services/lumitelService.ts
 * ─────────────────────────────────────────────────────────────────────────────
 * Intégration de l'API Lumicash (Lumitel Burundi) via fetch natif Node 20.
 * ─────────────────────────────────────────────────────────────────────────────
 */

import { env } from '../config/env';
import { logger } from '../config/logger';

export const lumitelService = {
  /**
   * Initie une demande de paiement Push USSD (C2B) sur le téléphone du joueur.
   */
  async requestPayment(phoneNumber: string, amountFbu: number, reference: string): Promise<unknown> {
    if (!env.LUMITEL_API_KEY || !env.LUMITEL_MERCHANT_ID) {
      throw new Error('Identifiants API Lumitel non configurés.');
    }

    try {
      logger.info(`Lumitel: Demande de paiement initiée pour ${phoneNumber} (Ref: ${reference})`);

      const response = await fetch(`${env.LUMITEL_API_URL}/c2b/v1/payment/request`, {
        method: 'POST',
        headers: {
          Authorization: `Bearer ${env.LUMITEL_API_KEY}`,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          merchant_id: env.LUMITEL_MERCHANT_ID,
          customer_number: phoneNumber,
          amount: amountFbu.toString(),
          currency: 'FBU',
          reference_id: reference,
          description: `Dépôt Crash Game FBU - Ref: ${reference}`,
          callback_url: `${env.API_BASE_URL}/api/transactions/webhook/lumitel`,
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
      logger.error(`Erreur API Lumitel (requestPayment): ${msg}`);
      throw new Error('Impossible de contacter Lumicash pour le moment.');
    }
  },

  /**
   * Envoie de l'argent depuis le compte marchand vers le joueur (B2C Retrait).
   */
  async disburseFunds(phoneNumber: string, amountFbu: number, reference: string): Promise<unknown> {
    if (!env.LUMITEL_API_KEY || !env.LUMITEL_MERCHANT_ID) {
      throw new Error('Identifiants API Lumitel non configurés.');
    }

    try {
      logger.info(`Lumitel: Envoi de fonds (Retrait) vers ${phoneNumber} (Ref: ${reference})`);

      const response = await fetch(`${env.LUMITEL_API_URL}/b2c/v1/transfer`, {
        method: 'POST',
        headers: {
          Authorization: `Bearer ${env.LUMITEL_API_KEY}`,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          merchant_id: env.LUMITEL_MERCHANT_ID,
          recipient_number: phoneNumber,
          amount: amountFbu.toString(),
          currency: 'FBU',
          reference_id: reference,
          description: `Retrait Crash Game FBU - Ref: ${reference}`,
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
      logger.error(`Erreur API Lumitel (disburseFunds): ${msg}`);
      throw new Error('Échec du transfert Lumicash.');
    }
  },
};
