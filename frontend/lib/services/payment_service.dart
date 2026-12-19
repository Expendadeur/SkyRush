/**
 * lib/services/payment_service.dart
 * ─────────────────────────────────────────────────────────────────────────────
 * Génération de référence et gestion des paiements Lumicash/Ecocash.
 * ─────────────────────────────────────────────────────────────────────────────
 */

import 'dart:math';
import 'api_service.dart';

class PaymentService {
  final ApiService _apiService;

  PaymentService(this._apiService);

  /// Génère une référence de paiement unique.
  /// Format : "FBU-{6-chars-wallet}-{timestamp}"
  String generateReference(String walletAddress) {
    final cleaned = walletAddress.replaceFirst(RegExp(r'^0x', caseSensitive: false), '');
    final String shortWallet = cleaned.length >= 6
        ? cleaned.substring(0, 6).toUpperCase()
        : cleaned.toUpperCase().padRight(6, '0');
    final int timestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final int randomSalt = Random().nextInt(90) + 10;

    return 'FBU-$shortWallet-$timestamp$randomSalt';
  }

  /// Enregistre une demande de retrait auprès du backend (Lumicash / Ecocash).
  Future<bool> registerWithdrawalRequest({
    required String walletAddress,
    required int montantInterne,
    required String phoneNumber,
    required String paymentMethod,
  }) async {
    final response = await _apiService.post('/transactions/withdraw', {
      'walletAddress': walletAddress,
      'montantInterne': montantInterne,
      'phoneNumber': phoneNumber,
      'moyenPaiement': paymentMethod,
    });

    return response['success'] == true;
  }

  /// Initie une demande de dépôt.
  Future<bool> initiateDeposit({
    required String walletAddress,
    required int montantInterne,
    required String phoneNumber,
    required String paymentMethod,
    String? referencePaiement,
  }) async {
    final response = await _apiService.post('/transactions/depot', {
      'walletAddress': walletAddress,
      'montantInterne': montantInterne,
      'phoneNumber': phoneNumber,
      'moyenPaiement': paymentMethod,
      if (referencePaiement != null && referencePaiement.isNotEmpty)
        'referencePaiement': referencePaiement,
    });

    return response['success'] == true;
  }
}
