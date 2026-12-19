/**
 * lib/features/wallet/wallet_notifier.dart
 * ─────────────────────────────────────────────────────────────────────────────
 * Notifier responsable du solde, des transactions et des retraits du joueur.
 * Synchronisé automatiquement avec authProvider et le WebSocket temps réel.
 * ─────────────────────────────────────────────────────────────────────────────
 */

import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../features/auth/auth_notifier.dart';
import '../../models/transaction_model.dart';
import 'wallet_state.dart';

final walletProvider = StateNotifierProvider<WalletNotifier, WalletState>((ref) {
  final walletAddress = ref.watch(walletAddressProvider) ?? '';
  return WalletNotifier(ref, walletAddress);
});

class WalletNotifier extends StateNotifier<WalletState> {
  final Ref _ref;
  StreamSubscription? _wsSub;

  WalletNotifier(this._ref, String walletAddress)
      : super(WalletState(walletAddress: walletAddress)) {
    if (walletAddress.isNotEmpty) {
      _initWallet();
    }
    _listenWebSocket();
  }

  void _listenWebSocket() {
    final ws = _ref.read(websocketServiceProvider);
    _wsSub = ws.eventStream.listen((payload) {
      final event = payload['event'] as String?;
      if (event == 'solde_mis_a_jour' || event == 'crash') {
        refreshSolde();
      }
    });
  }

  Future<void> _initWallet() async {
    state = state.copyWith(chargement: true);
    await refreshSolde();
    state = state.copyWith(chargement: false);
  }

  Future<void> refreshSolde() async {
    if (state.walletAddress.isEmpty) return;

    try {
      int solde = state.soldeInterne;
      int retraitEnAttente = state.retraitEnAttenteInterne;

      // Lecture via l'API backend (avec fallback direct web3dart)
      try {
        final res = await _ref.read(apiServiceProvider).getPlayerBalance(state.walletAddress);
        final data = res['data'] as Map<String, dynamic>?;
        if (data != null) {
          solde = (data['soldeInterne'] as num?)?.toInt() ?? solde;
          retraitEnAttente = (data['retraitEnAttenteInterne'] as num?)?.toInt() ?? retraitEnAttente;
        }
      } catch (_) {
        final infos =
            await _ref.read(blockchainServiceProvider).getInfosJoueur(state.walletAddress);
        if (infos != null) {
          solde = infos['soldeInterne'] as int;
          retraitEnAttente = infos['retraitEnAttenteInterne'] as int;
        }
      }

      List<TransactionModel> txs = state.transactionsHistorique;
      try {
        final txRes =
            await _ref.read(apiServiceProvider).getPlayerTransactions(state.walletAddress);
        final list = txRes['data'] as List<dynamic>? ?? [];
        txs = list
            .map((e) => TransactionModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      } catch (_) {
        // Conserve la liste existante en cas d'erreur transitoire
      }

      state = state.copyWith(
        soldeInterne: solde,
        retraitEnAttenteInterne: retraitEnAttente,
        transactionsHistorique: txs,
      );
    } catch (e) {
      state = state.copyWith(messageErreur: 'Impossible de rafraîchir le solde.');
    }
  }

  Future<bool> initierRetrait(
    int montantInterne,
    String phoneNumber,
    String methode,
  ) async {
    if (state.walletAddress.isEmpty) return false;
    state = state.copyWith(chargement: true);

    try {
      final successBackend =
          await _ref.read(paymentServiceProvider).registerWithdrawalRequest(
                walletAddress: state.walletAddress,
                montantInterne: montantInterne,
                phoneNumber: phoneNumber,
                paymentMethod: methode,
              );

      if (!successBackend) {
        throw Exception('Erreur serveur lors de la demande.');
      }

      await refreshSolde();
      state = state.copyWith(chargement: false);
      return true;
    } catch (e) {
      state = state.copyWith(chargement: false, messageErreur: e.toString());
      return false;
    }
  }

  @override
  void dispose() {
    _wsSub?.cancel();
    super.dispose();
  }
}
