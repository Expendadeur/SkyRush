/**
 * lib/features/wallet/wallet_state.dart
 * ─────────────────────────────────────────────────────────────────────────────
 * État immuable pour le portefeuille du joueur.
 * ─────────────────────────────────────────────────────────────────────────────
 */

import '../../models/transaction_model.dart';

class WalletState {
  final String walletAddress;
  final int soldeInterne;
  final int retraitEnAttenteInterne;
  final List<TransactionModel> transactionsHistorique;
  final bool chargement;
  final String? messageErreur;

  WalletState({
    this.walletAddress = '',
    this.soldeInterne = 0,
    this.retraitEnAttenteInterne = 0,
    this.transactionsHistorique = const [],
    this.chargement = false,
    this.messageErreur,
  });

  WalletState copyWith({
    String? walletAddress,
    int? soldeInterne,
    int? retraitEnAttenteInterne,
    List<TransactionModel>? transactionsHistorique,
    bool? chargement,
    String? messageErreur,
  }) {
    return WalletState(
      walletAddress: walletAddress ?? this.walletAddress,
      soldeInterne: soldeInterne ?? this.soldeInterne,
      retraitEnAttenteInterne: retraitEnAttenteInterne ?? this.retraitEnAttenteInterne,
      transactionsHistorique: transactionsHistorique ?? this.transactionsHistorique,
      chargement: chargement ?? this.chargement,
      messageErreur: messageErreur,
    );
  }
}
