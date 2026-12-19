// lib/features/history/history_notifier.dart
// ─────────────────────────────────────────────────────────────────────────────
// Notifier chargeant l'historique paginé des sessions + filtrage local.
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../features/auth/auth_notifier.dart';
import '../../models/session_model.dart';

enum HistoryFilter { toutes, gagnees, perdues }

class HistoryState {
  final List<SessionModel> sessions;
  final HistoryFilter filter;
  final int currentPage;
  final int totalSessions;
  final bool isLoading;
  final bool isLoadingMore;
  final String? errorMessage;

  const HistoryState({
    this.sessions = const [],
    this.filter = HistoryFilter.toutes,
    this.currentPage = 1,
    this.totalSessions = 0,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.errorMessage,
  });

  bool get hasMore => sessions.length < totalSessions;

  List<SessionModel> get filteredSessions {
    switch (filter) {
      case HistoryFilter.gagnees:
        return sessions.where((s) => s.aGagne).toList();
      case HistoryFilter.perdues:
        return sessions.where((s) => !s.aGagne).toList();
      case HistoryFilter.toutes:
        return sessions;
    }
  }

  HistoryState copyWith({
    List<SessionModel>? sessions,
    HistoryFilter? filter,
    int? currentPage,
    int? totalSessions,
    bool? isLoading,
    bool? isLoadingMore,
    String? errorMessage,
    bool clearError = false,
  }) {
    return HistoryState(
      sessions: sessions ?? this.sessions,
      filter: filter ?? this.filter,
      currentPage: currentPage ?? this.currentPage,
      totalSessions: totalSessions ?? this.totalSessions,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final historyProvider =
    StateNotifierProvider<HistoryNotifier, HistoryState>((ref) {
  return HistoryNotifier(ref);
});

class HistoryNotifier extends StateNotifier<HistoryState> {
  final Ref _ref;
  static const int _limit = 20;

  HistoryNotifier(this._ref) : super(const HistoryState()) {
    chargerPremierePage();
  }

  void setFilter(HistoryFilter filter) {
    state = state.copyWith(filter: filter);
  }

  Future<void> chargerPremierePage() async {
    final walletAddress = _ref.read(walletAddressProvider);
    if (walletAddress == null || walletAddress.isEmpty) return;

    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final apiService = _ref.read(apiServiceProvider);
      final response = await apiService.getPlayerSessions(
        walletAddress,
        page: 1,
        limit: _limit,
      );

      final List<dynamic> raw = response['data'] as List<dynamic>;
      final sessions = raw
          .map((e) => SessionModel.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      final total = (response['meta']?['total'] as num?)?.toInt() ?? sessions.length;

      state = state.copyWith(
        sessions: sessions,
        currentPage: 1,
        totalSessions: total,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Impossible de charger l\'historique : $e',
      );
    }
  }

  Future<void> chargerPageSuivante() async {
    if (state.isLoadingMore || !state.hasMore) return;
    final walletAddress = _ref.read(walletAddressProvider);
    if (walletAddress == null || walletAddress.isEmpty) return;

    state = state.copyWith(isLoadingMore: true);

    try {
      final nextPage = state.currentPage + 1;
      final apiService = _ref.read(apiServiceProvider);
      final response = await apiService.getPlayerSessions(
        walletAddress,
        page: nextPage,
        limit: _limit,
      );

      final List<dynamic> raw = response['data'] as List<dynamic>;
      final newSessions = raw
          .map((e) => SessionModel.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();

      state = state.copyWith(
        sessions: [...state.sessions, ...newSessions],
        currentPage: nextPage,
        isLoadingMore: false,
      );
    } catch (_) {
      state = state.copyWith(isLoadingMore: false);
    }
  }
}
