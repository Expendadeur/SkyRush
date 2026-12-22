/**
 * lib/features/crash_game/widgets/active_players.dart
 * ─────────────────────────────────────────────────────────────────────────────
 * Liste des joueurs actifs avec leurs mises et cashouts (anonymisé).
 * ─────────────────────────────────────────────────────────────────────────────
 */

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants.dart';
import '../../../core/utils/fbu_formatter.dart';
import '../../../core/utils/multiplier_formatter.dart';
import '../crash_notifier.dart';

class ActivePlayersList extends ConsumerWidget {
  const ActivePlayersList({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final joueurs = ref.watch(crashGameProvider.select((s) => s.miseActives));

    return Container(
      color: AppConstants.COULEUR_ACCENT.withOpacity(0.5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Text(
              "${joueurs.length} JOUEURS",
              style: const TextStyle(
                color: Colors.white70,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const Divider(height: 1, color: Colors.white24),
          Expanded(
            child: ListView.builder(
              itemCount: joueurs.length,
              itemBuilder: (context, index) {
                final bet = joueurs[index];
                final bool hasCashedOut = bet.cashoutX100 != null;

                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                  color: hasCashedOut ? AppConstants.COULEUR_GAIN.withOpacity(0.1) : Colors.transparent,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Portefeuille anonymisé
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            bet.walletAnonymise,
                            style: const TextStyle(color: Colors.white, fontFamily: 'monospace'),
                          ),
                          Text(
                            '${bet.heure.hour.toString().padLeft(2, '0')}:'
                            '${bet.heure.minute.toString().padLeft(2, '0')}:'
                            '${bet.heure.second.toString().padLeft(2, '0')}',
                            style: const TextStyle(color: Colors.white38, fontSize: 10),
                          ),
                        ],
                      ),
                      // Mise
                      Text(
                        FbuFormatter.format(bet.miseInterne),
                        style: const TextStyle(color: Colors.white70),
                      ),
                      // Cashout et Gain
                      if (hasCashedOut) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppConstants.COULEUR_GAIN.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            MultiplierFormatter.format(bet.cashoutX100!),
                            style: const TextStyle(color: AppConstants.COULEUR_GAIN, fontWeight: FontWeight.bold),
                          ),
                        ),
                        Text(
                          FbuFormatter.format(bet.gainInterne!),
                          style: const TextStyle(color: AppConstants.COULEUR_GAIN, fontWeight: FontWeight.bold),
                        ),
                      ] else ...[
                        const Text("-", style: TextStyle(color: Colors.white38)),
                        const Text("-", style: TextStyle(color: Colors.white38)),
                      ]
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
