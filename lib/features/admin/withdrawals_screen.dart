/**
 * lib/features/admin/withdrawals_screen.dart
 * ─────────────────────────────────────────────────────────────────────────────
 * Écran de validation et rejet des retraits (envoi réel d'argent).
 * ─────────────────────────────────────────────────────────────────────────────
 */

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../core/utils/fbu_formatter.dart';
import 'admin_notifier.dart';

class WithdrawalsScreen extends ConsumerWidget {
  const WithdrawalsScreen({Key? key}) : super(key: key);

  void _confirmerRetrait(
    BuildContext context,
    WidgetRef ref,
    int id,
    String wallet,
    int montant,
    String phone,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppConstants.COULEUR_ACCENT,
        title: const Text('Confirmer le virement ?'),
        content: Text(
          'Avez-vous bien envoyé l\'argent réel sur Lumicash/Ecocash à ce numéro ?\n\nNuméro : $phone\nMontant : ${FbuFormatter.format(montant)}',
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
              ref.read(adminProvider.notifier).validerRetrait(id, wallet, montant);
            },
            child: const Text(
              'OUI, CONFIRMER',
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
        title: const Text('Rejeter le retrait ?'),
        content: const Text(
          'Le montant bloqué sera restitué au solde du joueur on-chain.',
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
                  .rejeterTransaction(id, 'Numéro ou demande invalide');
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
        title: const Text('RETRAITS EN ATTENTE'),
        backgroundColor: AppConstants.COULEUR_ACCENT,
      ),
      body: state.retraitsEnAttente.isEmpty
          ? const Center(
              child: Text(
                'Aucun retrait en attente',
                style: TextStyle(color: Colors.white54),
              ),
            )
          : ListView.builder(
              itemCount: state.retraitsEnAttente.length,
              itemBuilder: (context, index) {
                final retrait = state.retraitsEnAttente[index];
                final phone = retrait.numeroPaiement ??
                    retrait.referencePaiement ??
                    'Inconnu';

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
                              FbuFormatter.format(retrait.montantInterne),
                              style: const TextStyle(
                                color: AppConstants.COULEUR_PERTE,
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                            ),
                            Text(
                              retrait.moyenPaiement.toUpperCase(),
                              style: const TextStyle(
                                color: Colors.white70,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Wallet: ${retrait.walletAddress}',
                          style: const TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                        Text(
                          'Numéro: $phone',
                          style: const TextStyle(
                            color: Colors.orange,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton(
                              onPressed: () =>
                                  _confirmerRejet(context, ref, retrait.id),
                              child: const Text(
                                'REJETER',
                                style: TextStyle(color: AppConstants.COULEUR_PERTE),
                              ),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.white),
                              onPressed: () => _confirmerRetrait(
                                context,
                                ref,
                                retrait.id,
                                retrait.walletAddress,
                                retrait.montantInterne,
                                phone,
                              ),
                              child: const Text('J\'AI PAYÉ'),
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
