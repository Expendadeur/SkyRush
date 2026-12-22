/**
 * lib/features/admin/admin_notifier.dart
 * ─────────────────────────────────────────────────────────────────────────────
 * Logique métier de l'administration (auth X-Admin-Key, validation, capital).
 * ─────────────────────────────────────────────────────────────────────────────
 */

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers.dart';
import '../../models/house_stats_model.dart';
import '../../models/transaction_model.dart';
import 'admin_state.dart';

final adminProvider = StateNotifierProvider<AdminNotifier, AdminState>((ref) {
  return AdminNotifier(ref);
});

class AdminNotifier extends StateNotifier<AdminState> {
  final Ref _ref;

  AdminNotifier(this._ref) : super(AdminState());

  Future<void> authenticate(String adminKey) async {
    final trimmed = adminKey.trim();
    if (trimmed.isEmpty) {
      state = state.copyWith(messageErreur: 'Veuillez saisir la clé administrateur');
      return;
    }

    state = state.copyWith(chargement: true, messageErreur: null);
    _ref.read(adminApiKeyProvider.notifier).state = trimmed;

    try {
      await _ref.read(apiServiceProvider).getHouseStats(days: 7);
      state = state.copyWith(isAuthenticated: true, chargement: false, messageErreur: null);
      await refreshDashboard();
    } catch (e) {
      _ref.read(adminApiKeyProvider.notifier).state = null;
      state = state.copyWith(
        isAuthenticated: false,
        chargement: false,
        messageErreur: 'Clé administrateur refusée par le serveur',
      );
    }
  }

  Future<void> refreshDashboard() async {
    if (!state.isAuthenticated) return;
    state = state.copyWith(chargement: true);

    try {
      final api = _ref.read(apiServiceProvider);

      final statsRes = await api.getHouseStats(days: 1);
      final capitalRes = await api.getHouseCapital();
      final depotsRes = await api.getPendingTransactions('depot');
      final retraitsRes = await api.getPendingTransactions('retrait');

      final statsJson = statsRes['data'] as Map<String, dynamic>?;
      final capitalJson = capitalRes['data'] as Map<String, dynamic>?;
      final depotsRaw = depotsRes['data'] as List<dynamic>? ?? [];
      final retraitsRaw = retraitsRes['data'] as List<dynamic>? ?? [];

      final int capitalCoffre =
          (capitalJson?['capitalOnChainInterne'] as num?)?.toInt() ??
              (capitalJson?['capitalDbInterne'] as num?)?.toInt() ??
              0;

      // Vérifie l'état du moteur de jeu
      bool loopRunning = state.gameLoopRunning;
      try {
        final gameRes = await api.get('/game/state');
        loopRunning = (gameRes['data']?['running'] as bool?) ?? false;
      } catch (_) {}

      state = state.copyWith(
        chargement: false,
        capitalCoffreInterne: capitalCoffre,
        statsJour: statsJson != null ? HouseStatsModel.fromJson(statsJson) : null,
        depotsEnAttente: depotsRaw
            .map((e) => TransactionModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        retraitsEnAttente: retraitsRaw
            .map((e) => TransactionModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        gameLoopRunning: loopRunning,
        messageErreur: null,
      );
    } catch (e) {
      state = state.copyWith(
        chargement: false,
        messageErreur: 'Erreur de chargement des données : $e',
      );
    }
  }

  Future<void> validerDepot(int transactionId, String walletAddress, int montantInterne) async {
    state = state.copyWith(chargement: true);
    try {
      await _ref.read(apiServiceProvider).validateTransactionAdmin(transactionId);
      await refreshDashboard();
    } catch (e) {
      state = state.copyWith(
        chargement: false,
        messageErreur: 'Erreur validation dépôt : $e',
      );
    }
  }

  Future<void> rejeterTransaction(int transactionId, String raison) async {
    state = state.copyWith(chargement: true);
    try {
      await _ref.read(apiServiceProvider).rejectTransactionAdmin(transactionId, raison);
      await refreshDashboard();
    } catch (e) {
      state = state.copyWith(
        chargement: false,
        messageErreur: 'Erreur rejet transaction : $e',
      );
    }
  }

  Future<void> validerRetrait(int transactionId, String walletAddress, int montantInterne) async {
    state = state.copyWith(chargement: true);
    try {
      await _ref.read(apiServiceProvider).validateTransactionAdmin(transactionId);
      await refreshDashboard();
    } catch (e) {
      state = state.copyWith(
        chargement: false,
        messageErreur: 'Erreur validation retrait : $e',
      );
    }
  }

  Future<void> injecterCapital(int montantInterne) async {
    state = state.copyWith(chargement: true);
    try {
      await _ref.read(apiServiceProvider).injectCapitalAdmin(montantInterne);
      await refreshDashboard();
    } catch (e) {
      state = state.copyWith(
        chargement: false,
        messageErreur: 'Erreur injection capital : $e',
      );
    }
  }

  Future<void> toggleGameLoop() async {
    state = state.copyWith(chargement: true);
    try {
      final api = _ref.read(apiServiceProvider);
      if (state.gameLoopRunning) {
        await api.stopGameLoopAdmin();
      } else {
        await api.startGameLoopAdmin();
      }
      await refreshDashboard();
    } catch (e) {
      state = state.copyWith(
        chargement: false,
        messageErreur: 'Erreur moteur de jeu : $e',
      );
    }
  }

  void logout() {
    _ref.read(adminApiKeyProvider.notifier).state = null;
    state = AdminState();
  }
}
