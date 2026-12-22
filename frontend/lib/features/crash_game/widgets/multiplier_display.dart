/**
 * lib/features/crash_game/widgets/multiplier_display.dart
 * ─────────────────────────────────────────────────────────────────────────────
 * Affiche le multiplicateur courant au centre de l'écran (rouge au crash)
 * ainsi que l'attente du premier pari ou le compte à rebours avant décollage.
 * ─────────────────────────────────────────────────────────────────────────────
 */

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants.dart';
import '../../../core/utils/multiplier_formatter.dart';
import '../crash_notifier.dart';
import '../crash_state.dart';

class MultiplierDisplay extends ConsumerWidget {
  const MultiplierDisplay({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(crashGameProvider);

    if (state.phase == RoundPhase.inactif) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            state.countdownSecondes > 0
                ? 'PROCHAIN ROUND DANS ${state.countdownSecondes}s'
                : 'EN ATTENTE DU PROCHAIN ROUND...',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 18,
              fontWeight: FontWeight.w400,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 12),
          const CircularProgressIndicator(color: AppConstants.COULEUR_GAIN),
        ],
      );
    }

    if (state.phase == RoundPhase.attente) {
      if (state.attentePremierPari || state.countdownSecondes <= 0) {
        return const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'PLACEZ VOS MISES',
              style: TextStyle(
                color: AppConstants.COULEUR_GAIN,
                fontSize: 20,
                fontWeight: FontWeight.bold,
                letterSpacing: 3,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'En attente du 1er pari pour décoller',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 13,
              ),
            ),
          ],
        );
      }

      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'DÉCOLLAGE DANS',
            style: TextStyle(
              color: AppConstants.COULEUR_GAIN,
              fontSize: 16,
              fontWeight: FontWeight.bold,
              letterSpacing: 3,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${state.countdownSecondes}s',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 48,
              fontWeight: FontWeight.w900,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      );
    }

    final bool isCrashed = state.phase == RoundPhase.crashed;
    final Color textColor =
        isCrashed ? AppConstants.COULEUR_PERTE : Colors.white;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isCrashed)
          const Text(
            'CRASHED!',
            style: TextStyle(
              color: AppConstants.COULEUR_PERTE,
              fontSize: 20,
              fontWeight: FontWeight.bold,
              letterSpacing: 3,
            ),
          ),
        Text(
          MultiplierFormatter.formatDouble(state.multiplicateurCourant),
          style: TextStyle(
            color: textColor,
            fontSize: 56,
            fontWeight: FontWeight.w900,
            fontFeatures: const [FontFeature.tabularFigures()],
            shadows: isCrashed
                ? []
                : [
                    Shadow(
                      color: AppConstants.COULEUR_GAIN.withOpacity(0.55),
                      blurRadius: 20,
                    )
                  ],
          ),
        ),
      ],
    );
  }
}
