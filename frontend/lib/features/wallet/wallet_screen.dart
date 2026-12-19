/**
 * lib/features/wallet/wallet_screen.dart
 * ─────────────────────────────────────────────────────────────────────────────
 * Écran principal du portefeuille (solde live, actions Déposer/Retirer, historique).
 * ─────────────────────────────────────────────────────────────────────────────
 */

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/utils/fbu_formatter.dart';
import 'wallet_notifier.dart';

class WalletScreen extends ConsumerWidget {
  const WalletScreen({Key? key}) : super(key: key);

  Color _statutColor(String statut) {
    switch (statut) {
      case 'valide':
        return AppConstants.COULEUR_GAIN;
      case 'rejete':
      case 'annule':
        return AppConstants.COULEUR_PERTE;
      default:
        return Colors.orange;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(walletProvider);

    return Scaffold(
      backgroundColor: AppConstants.COULEUR_FOND,
      appBar: AppBar(
        title: const Text('MON PORTEFEUILLE'),
        backgroundColor: AppConstants.COULEUR_ACCENT,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.read(walletProvider.notifier).refreshSolde(),
          ),
        ],
      ),
      body: state.chargement && state.soldeInterne == 0
          ? const Center(
              child: CircularProgressIndicator(color: AppConstants.COULEUR_GAIN))
          : RefreshIndicator(
              color: AppConstants.COULEUR_GAIN,
              onRefresh: () => ref.read(walletProvider.notifier).refreshSolde(),
              child: ListView(
                padding: const EdgeInsets.all(16.0),
                children: [
                  // Carte du solde
                  Container(
                    padding: const EdgeInsets.all(24.0),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF1E1E1E), Color(0xFF2B2B2B)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16.0),
                      border: Border.all(
                        color: AppConstants.COULEUR_GAIN.withOpacity(0.5),
                      ),
                    ),
                    child: Column(
                      children: [
                        const Text(
                          'SOLDE DISPONIBLE',
                          style: TextStyle(color: Colors.white54, letterSpacing: 2),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          FbuFormatter.format(state.soldeInterne),
                          style: const TextStyle(
                            color: AppConstants.COULEUR_GAIN,
                            fontSize: 38,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (state.retraitEnAttenteInterne > 0) ...[
                          const SizedBox(height: 16),
                          const Divider(color: Colors.white24),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Retrait en attente :',
                                  style: TextStyle(color: Colors.white70)),
                              Text(
                                FbuFormatter.format(state.retraitEnAttenteInterne),
                                style: const TextStyle(
                                  color: Colors.orange,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ]
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Actions
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppConstants.COULEUR_GAIN,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                          icon: const Icon(Icons.download, color: Colors.black),
                          label: const Text(
                            'DÉPOSER',
                            style: TextStyle(
                                color: Colors.black, fontWeight: FontWeight.bold),
                          ),
                          onPressed: () => context.push('/wallet/deposit'),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white54),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                          icon: const Icon(Icons.upload),
                          label: const Text('RETIRER',
                              style: TextStyle(fontWeight: FontWeight.bold)),
                          onPressed: () => context.push('/wallet/withdraw'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),

                  const Text(
                    'HISTORIQUE DES TRANSACTIONS',
                    style: TextStyle(
                      color: Colors.white70,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 12),

                  if (state.transactionsHistorique.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: AppConstants.COULEUR_ACCENT,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'Aucune transaction enregistrée pour le moment.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white54),
                      ),
                    )
                  else
                    ...state.transactionsHistorique.map((tx) {
                      final isDepot = tx.type == 'depot';
                      return Card(
                        color: AppConstants.COULEUR_ACCENT,
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor:
                                (isDepot ? AppConstants.COULEUR_GAIN : Colors.orange)
                                    .withOpacity(0.15),
                            child: Icon(
                              isDepot ? Icons.arrow_downward : Icons.arrow_upward,
                              color:
                                  isDepot ? AppConstants.COULEUR_GAIN : Colors.orange,
                            ),
                          ),
                          title: Text(
                            '${isDepot ? "Dépôt" : "Retrait"} (${tx.moyenPaiement.toUpperCase()})',
                            style: const TextStyle(
                                color: Colors.white, fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            tx.referencePaiement ?? '#${tx.id}',
                            style: const TextStyle(
                                color: Colors.white54, fontSize: 12),
                          ),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                FbuFormatter.format(tx.montantInterne),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                tx.statut.toUpperCase(),
                                style: TextStyle(
                                  color: _statutColor(tx.statut),
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                ],
              ),
            ),
    );
  }
}
