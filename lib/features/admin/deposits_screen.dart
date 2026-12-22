/**
 * lib/features/admin/deposits_screen.dart
 * ─────────────────────────────────────────────────────────────────────────────
 * Écran de validation et de rejet des dépôts Lumicash/Ecocash en attente.
 * ─────────────────────────────────────────────────────────────────────────────
 */

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../core/utils/fbu_formatter.dart';
import 'admin_notifier.dart';

class DepositsScreen extends ConsumerWidget {
  const DepositsScreen({Key? key}) : super(key: key);

  void _confirmerValidation(
    BuildContext context,
    WidgetRef ref,
    int id,
    String wallet,
    int montant,
    String? reference,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppConstants.COULEUR_ACCENT,
        title: const Text('Valider le dépôt ?'),
        content: Text(
          'Avez-vous bien reçu le paiement SMS pour la référence ${reference ?? "#$id"} ?\n\nMontant : ${FbuFormatter.format(montant)}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('ANNULER', style: TextStyle(color: Colors.white70)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: AppConstants.COULEUR_GAIN),
            onPressed: () {
              Navigator.pop(ctx);
              ref.read(adminProvider.notifier).validerDepot(id, wallet, montant);
            },
            child: const Text(
              'OUI, CRÉDITER',
              style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  void _confirmerRejet(BuildContext context, WidgetRef ref, int id) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppConstants.COULEUR_ACCENT,
        title: const Text('Rejeter le dépôt ?'),
        content: const Text(
          'Ce dépôt sera marqué comme rejeté et le joueur ne sera pas crédité.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('ANNULER', style: TextStyle(color: Colors.white70)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: AppConstants.COULEUR_PERTE),
            onPressed: () {
              Navigator.pop(ctx);
              ref
                  .read(adminProvider.notifier)
                  .rejeterTransaction(id, 'Paiement non confirmé');
            },
            child: const Text('REJETER', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(adminProvider);

    return Scaffold(
      backgroundColor: AppConstants.COULEUR_FOND,
      appBar: AppBar(
        title: const Text('DÉPÔTS EN ATTENTE'),
        backgroundColor: AppConstants.COULEUR_ACCENT,
      ),
      body: state.depotsEnAttente.isEmpty
          ? const Center(
              child: Text(
                'Aucun dépôt en attente',
                style: TextStyle(color: Colors.white54),
              ),
            )
          : ListView.builder(
              itemCount: state.depotsEnAttente.length,
              itemBuilder: (context, index) {
                final depot = state.depotsEnAttente[index];
                return Card(
                  color: AppConstants.COULEUR_ACCENT,
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              FbuFormatter.format(depot.montantInterne),
                              style: const TextStyle(
                                color: AppConstants.COULEUR_GAIN,
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                            ),
                            Text(
                              depot.moyenPaiement.toUpperCase(),
                              style: const TextStyle(
                                color: Colors.white70,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Wallet: ${depot.walletAddress}',
                          style: const TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                        if (depot.numeroPaiement != null)
                          Text(
                            'Numéro: ${depot.numeroPaiement}',
                            style: const TextStyle(color: Colors.white70, fontSize: 12),
                          ),
                        Text(
                          'Réf: ${depot.referencePaiement ?? 'Aucune'}',
                          style: const TextStyle(color: Colors.orange, fontSize: 12),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton(
                              onPressed: () =>
                                  _confirmerRejet(context, ref, depot.id),
                              child: const Text(
                                'REJETER',
                                style: TextStyle(color: AppConstants.COULEUR_PERTE),
                              ),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton(
                              onPressed: () => _confirmerValidation(
                                context,
                                ref,
                                depot.id,
                                depot.walletAddress,
                                depot.montantInterne,
                                depot.referencePaiement,
                              ),
                              child: const Text('VALIDER'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
