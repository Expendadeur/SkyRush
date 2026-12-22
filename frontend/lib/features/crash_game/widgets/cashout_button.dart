/**
 * lib/features/crash_game/widgets/cashout_button.dart
 * ─────────────────────────────────────────────────────────────────────────────
 * Bouton géant vert "RÉCUPÉRER" actif pendant le vol dès que le joueur a misé.
 * ─────────────────────────────────────────────────────────────────────────────
 */

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants.dart';
import '../../../core/utils/fbu_formatter.dart';
import '../crash_notifier.dart';
import '../crash_state.dart';

class CashoutButton extends ConsumerStatefulWidget {
  const CashoutButton({Key? key}) : super(key: key);

  @override
  _CashoutButtonState createState() => _CashoutButtonState();
}

class _CashoutButtonState extends ConsumerState<CashoutButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);

    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.03).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(crashGameProvider);

    if (!state.joueurAMise || state.phase != RoundPhase.vol) {
      return const SizedBox.shrink();
    }

    if (state.joueurACashout) {
      return Container(
        width: double.infinity,
        margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        padding: const EdgeInsets.symmetric(vertical: 14.0, horizontal: 16.0),
        decoration: BoxDecoration(
          color: AppConstants.COULEUR_GAIN.withOpacity(0.18),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppConstants.COULEUR_GAIN),
        ),
        child: const Text(
          '✅ GAINS RÉCUPÉRÉS !',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppConstants.COULEUR_GAIN,
            fontSize: 18,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.5,
          ),
        ),
      );
    }

    final int gainInterne = state.gainPotentielCourant.toInt();

    return ScaleTransition(
      scale: _scaleAnimation,
      child: Container(
        width: double.infinity,
        height: 76,
        margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppConstants.COULEUR_GAIN,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            elevation: 8,
          ),
          onPressed: state.chargement
              ? null
              : () => ref.read(crashGameProvider.notifier).cashout(),
          child: state.chargement
              ? const CircularProgressIndicator(color: Colors.black)
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'RÉCUPÉRER',
                      style: TextStyle(
                        color: Colors.black,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2,
                      ),
                    ),
                    Text(
                      FbuFormatter.format(gainInterne),
                      style: const TextStyle(
                        color: Colors.black87,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
