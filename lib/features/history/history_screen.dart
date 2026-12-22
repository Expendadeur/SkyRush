// lib/features/history/history_screen.dart
// ─────────────────────────────────────────────────────────────────────────────
// Écran historique des parties jouées : liste paginée, filtres et statistiques.
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../core/utils/fbu_formatter.dart';
import '../../core/utils/multiplier_formatter.dart';
import '../../models/session_model.dart';
import 'history_notifier.dart';

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  final ScrollController _scrollCtrl = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollCtrl.position.pixels >=
        _scrollCtrl.position.maxScrollExtent - 200) {
      ref.read(historyProvider.notifier).chargerPageSuivante();
    }
  }

  @override
  Widget build(BuildContext context) {
    final histState = ref.watch(historyProvider);
    final sessions = histState.filteredSessions;

    return Scaffold(
      backgroundColor: AppConstants.COULEUR_FOND,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Historique des parties',
          style: TextStyle(
            color: AppConstants.COULEUR_TEXTE,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: AppConstants.COULEUR_GAIN),
            onPressed: () =>
                ref.read(historyProvider.notifier).chargerPremierePage(),
          ),
        ],
      ),
      body: histState.isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppConstants.COULEUR_GAIN),
            )
          : histState.errorMessage != null && histState.sessions.isEmpty
              ? _buildErreur(histState.errorMessage!)
              : histState.sessions.isEmpty
                  ? _buildVide()
                  : Column(
                      children: [
                        _buildStatsHeader(histState),
                        _buildFilterBar(histState.filter),
                        Expanded(
                          child: RefreshIndicator(
                            color: AppConstants.COULEUR_GAIN,
                            onRefresh: () => ref
                                .read(historyProvider.notifier)
                                .chargerPremierePage(),
                            child: sessions.isEmpty
                                ? ListView(
                                    children: const [
                                      SizedBox(height: 80),
                                      Center(
                                        child: Text(
                                          'Aucune session pour ce filtre.',
                                          style: TextStyle(color: Colors.white54),
                                        ),
                                      ),
                                    ],
                                  )
                                : ListView.builder(
                                    controller: _scrollCtrl,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 8,
                                    ),
                                    itemCount: sessions.length +
                                        (histState.isLoadingMore ? 1 : 0),
                                    itemBuilder: (context, index) {
                                      if (index == sessions.length) {
                                        return const Padding(
                                          padding: EdgeInsets.all(16),
                                          child: Center(
                                            child: CircularProgressIndicator(
                                              color: AppConstants.COULEUR_GAIN,
                                            ),
                                          ),
                                        );
                                      }
                                      return _buildSessionCard(sessions[index]);
                                    },
                                  ),
                          ),
                        ),
                      ],
                    ),
    );
  }

  Widget _buildFilterBar(HistoryFilter current) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          _filterChip('Toutes', HistoryFilter.toutes, current),
          const SizedBox(width: 8),
          _filterChip('Gagnées', HistoryFilter.gagnees, current),
          const SizedBox(width: 8),
          _filterChip('Perdues', HistoryFilter.perdues, current),
        ],
      ),
    );
  }

  Widget _filterChip(String label, HistoryFilter value, HistoryFilter current) {
    final selected = value == current;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: AppConstants.COULEUR_GAIN,
      backgroundColor: AppConstants.COULEUR_ACCENT,
      labelStyle: TextStyle(
        color: selected ? Colors.black : Colors.white70,
        fontWeight: FontWeight.bold,
      ),
      onSelected: (_) => ref.read(historyProvider.notifier).setFilter(value),
    );
  }

  Widget _buildStatsHeader(HistoryState state) {
    final loadedCount = state.sessions.length;
    final victoires = state.sessions.where((s) => s.aGagne).length;
    final totalMise =
        state.sessions.fold<int>(0, (sum, s) => sum + s.miseInterne);
    final totalGain =
        state.sessions.fold<int>(0, (sum, s) => sum + s.gainInterne);
    final benefice = totalGain - totalMise;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppConstants.COULEUR_ACCENT,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppConstants.COULEUR_GAIN.withOpacity(0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Résumé — ${state.totalSessions} parties ($loadedCount chargées)',
            style: const TextStyle(
              color: AppConstants.COULEUR_TEXTE,
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _statItem(
                'Victoires',
                '${loadedCount > 0 ? (victoires * 100 / loadedCount).toStringAsFixed(1) : '0.0'}%',
                AppConstants.COULEUR_GAIN,
              ),
              _statItem(
                'Total misé',
                FbuFormatter.format(totalMise),
                AppConstants.COULEUR_TEXTE,
              ),
              _statItem(
                'Bilan',
                '${benefice >= 0 ? '+' : '-'}${FbuFormatter.format(benefice.abs())}',
                benefice >= 0
                    ? AppConstants.COULEUR_GAIN
                    : AppConstants.COULEUR_PERTE,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: AppConstants.COULEUR_TEXTE.withOpacity(0.5),
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildSessionCard(SessionModel session) {
    final bool gagne = session.aGagne;
    final Color couleurEtat =
        gagne ? AppConstants.COULEUR_GAIN : AppConstants.COULEUR_PERTE;
    final String emojEtat = gagne ? '✅' : '💥';
    final String labelEtat = gagne ? 'CASHOUT' : 'CRASH';
    final int beneficeNet = session.gainInterne - session.miseInterne;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppConstants.COULEUR_ACCENT,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: couleurEtat.withOpacity(0.25),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: couleurEtat.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: Text(emojEtat, style: const TextStyle(fontSize: 22)),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      labelEtat,
                      style: TextStyle(
                        color: couleurEtat,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (session.cashoutX100 != null)
                      Text(
                        MultiplierFormatter.format(session.cashoutX100!),
                        style: const TextStyle(
                          color: AppConstants.COULEUR_NEUTRE,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    const Spacer(),
                    Text(
                      _formatDate(session.createdAt),
                      style: TextStyle(
                        color: AppConstants.COULEUR_TEXTE.withOpacity(0.45),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 16,
                  children: [
                    Text(
                      'Mise : ${FbuFormatter.format(session.miseInterne)}',
                      style: TextStyle(
                        color: AppConstants.COULEUR_TEXTE.withOpacity(0.65),
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      gagne
                          ? 'Gain : ${FbuFormatter.format(session.gainInterne)}'
                          : 'Perte : ${FbuFormatter.format(session.miseInterne)}',
                      style: TextStyle(
                        color: couleurEtat.withOpacity(0.85),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${beneficeNet >= 0 ? '+' : '-'}${FbuFormatter.format(beneficeNet.abs())}',
            style: TextStyle(
              color: couleurEtat,
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVide() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('🎮', style: TextStyle(fontSize: 56)),
          const SizedBox(height: 16),
          const Text(
            'Aucune partie jouée',
            style: TextStyle(
              color: AppConstants.COULEUR_TEXTE,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Votre historique apparaîtra ici\naprès votre première mise.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppConstants.COULEUR_TEXTE.withOpacity(0.5),
              fontSize: 14,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErreur(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline,
              color: AppConstants.COULEUR_PERTE, size: 48),
          const SizedBox(height: 16),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppConstants.COULEUR_PERTE,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () =>
                ref.read(historyProvider.notifier).chargerPremierePage(),
            icon: const Icon(Icons.refresh),
            label: const Text('Réessayer'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppConstants.COULEUR_GAIN,
              foregroundColor: Colors.black,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime dt) {
    return '${dt.day.toString().padLeft(2, '0')}/'
        '${dt.month.toString().padLeft(2, '0')} '
        '${dt.hour.toString().padLeft(2, '0')}:'
        '${dt.minute.toString().padLeft(2, '0')}';
  }
}
