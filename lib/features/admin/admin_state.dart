/**
 * lib/features/admin/admin_state.dart
 * ─────────────────────────────────────────────────────────────────────────────
 * État immuable du Panel d'Administration.
 * ─────────────────────────────────────────────────────────────────────────────
 */

import '../../models/house_stats_model.dart';
import '../../models/transaction_model.dart';

class AdminState {
  final bool isAuthenticated;
  final int capitalCoffreInterne;
  final HouseStatsModel? statsJour;
  final List<TransactionModel> depotsEnAttente;
  final List<TransactionModel> retraitsEnAttente;
  final bool gameLoopRunning;
  final bool chargement;
  final String? messageErreur;

  AdminState({
    this.isAuthenticated = false,
    this.capitalCoffreInterne = 0,
    this.statsJour,
    this.depotsEnAttente = const [],
    this.retraitsEnAttente = const [],
    this.gameLoopRunning = false,
    this.chargement = false,
    this.messageErreur,
  });

  AdminState copyWith({
    bool? isAuthenticated,
    int? capitalCoffreInterne,
    HouseStatsModel? statsJour,
    List<TransactionModel>? depotsEnAttente,
    List<TransactionModel>? retraitsEnAttente,
    bool? gameLoopRunning,
    bool? chargement,
    String? messageErreur,
  }) {
    return AdminState(
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      capitalCoffreInterne: capitalCoffreInterne ?? this.capitalCoffreInterne,
      statsJour: statsJour ?? this.statsJour,
      depotsEnAttente: depotsEnAttente ?? this.depotsEnAttente,
      retraitsEnAttente: retraitsEnAttente ?? this.retraitsEnAttente,
      gameLoopRunning: gameLoopRunning ?? this.gameLoopRunning,
      chargement: chargement ?? this.chargement,
      messageErreur: messageErreur,
    );
  }
}
