/**
 * lib/features/crash_game/widgets/bet_panel.dart
 * ─────────────────────────────────────────────────────────────────────────────
 * Panneau de contrôle des mises et de l'auto-cashout avec validation complète.
 * ─────────────────────────────────────────────────────────────────────────────
 */

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants.dart';
import '../../../core/utils/fbu_formatter.dart';
import '../../../core/utils/multiplier_formatter.dart';
import '../../../core/utils/validators.dart';
import '../../wallet/wallet_notifier.dart';
import '../crash_notifier.dart';
import '../crash_state.dart';

class BetPanel extends ConsumerStatefulWidget {
  const BetPanel({Key? key}) : super(key: key);

  @override
  _BetPanelState createState() => _BetPanelState();
}

class _BetPanelState extends ConsumerState<BetPanel> {
  final TextEditingController _miseController = TextEditingController(text: '100');
  final TextEditingController _autoCashoutController = TextEditingController();

  @override
  void dispose() {
    _miseController.dispose();
    _autoCashoutController.dispose();
    super.dispose();
  }

  void _addMise(int montantFBU) {
    final int current = int.tryParse(_miseController.text.trim()) ?? 0;
    setState(() {
      _miseController.text = (current + montantFBU).toString();
    });
  }

  void _setMaxMise(int soldeInterne, int miseMaxInterne) {
    final int maxAutoriseInterne = math.min(soldeInterne, miseMaxInterne);
    final int maxFBU = math.max(100, maxAutoriseInterne ~/ 100);
    setState(() {
      _miseController.text = maxFBU.toString();
    });
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppConstants.COULEUR_PERTE,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _onMiser(CrashGameState state, int soldeInterne) {
    // MODIF : miser à tout moment ; hors attente, la mise part au round suivant
    final bool enAttente = state.phase == RoundPhase.attente;
    if (state.miseEnFileInterne > 0 || (enAttente && state.joueurAMise)) return;

    final int miseFBU = int.tryParse(_miseController.text.trim()) ?? 0;
    final int miseInterne = miseFBU * 100;

    final String? miseErr = AppValidators.validerMise(
      miseInterne,
      soldeInterne,
      state.miseMaxInterne,
    );
    if (miseErr != null) {
      _showError(miseErr);
      return;
    }

    int autoCashoutX100 = 0;
    final String autoText = _autoCashoutController.text.trim();
    if (autoText.isNotEmpty) {
      autoCashoutX100 = MultiplierFormatter.parse(autoText);
      final String? autoErr = AppValidators.validerAutoCashout(autoCashoutX100);
      if (autoErr != null) {
        _showError(autoErr);
        return;
      }
    }

    ref.read(crashGameProvider.notifier).placerMise(miseInterne, autoCashoutX100);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(crashGameProvider);
    final walletState = ref.watch(walletProvider);
    // MODIF : bloqué seulement par les propres mises de ce joueur
    final bool enAttente = state.phase == RoundPhase.attente;
    final bool enFile = state.miseEnFileInterne > 0;
    final bool dejaMise = enAttente && state.joueurAMise;
    final bool canBet = !enFile && !dejaMise && !state.chargement;
    final int? miseSaisieFbu = int.tryParse(_miseController.text.trim());

    String buttonLabel;
<<<<<<< HEAD
    if (enFile) {
      buttonLabel = 'PROCHAIN ROUND (${FbuFormatter.format(state.miseEnFileInterne)})';
    } else if (dejaMise) {
      buttonLabel = 'MISE PLACÉE (${FbuFormatter.format(state.miseJoueurInterne)})';
=======
    if (state.joueurAMise) {
      buttonLabel = state.phase == RoundPhase.vol
          ? 'EN VOL — CLIQUEZ SUR RÉCUPÉRER CI-DESSUS'
          : 'MISE PLACÉE (${FbuFormatter.format(state.miseJoueurInterne)}) • RÉCUPÉRER AU VOL';
>>>>>>> f905046 (correction)
    } else if (miseSaisieFbu != null && miseSaisieFbu > 0) {
      buttonLabel = enAttente
          ? 'MISER ${FbuFormatter.format(miseSaisieFbu * 100)}'
          : 'MISER (ROUND SUIVANT)';
    } else {
      buttonLabel = 'ENTRER UNE MISE';
    }

    return Container(
      padding: const EdgeInsets.all(14.0),
      decoration: BoxDecoration(
        color: AppConstants.COULEUR_ACCENT,
        borderRadius: BorderRadius.circular(16.0),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _miseController,
                  keyboardType: TextInputType.number,
                  enabled: canBet,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(color: Colors.white, fontSize: 18),
                  decoration: const InputDecoration(
                    labelText: 'Mise (FBU)',
                    labelStyle: TextStyle(color: Colors.grey),
                    suffixText: 'FBU',
                    suffixStyle: TextStyle(color: Colors.grey),
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _autoCashoutController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  enabled: canBet,
                  style: const TextStyle(color: Colors.white, fontSize: 18),
                  decoration: InputDecoration(
                    labelText: 'Auto-Cashout',
                    labelStyle: const TextStyle(color: Colors.grey),
                    hintText: 'Ex: 2.00',
                    hintStyle: const TextStyle(color: Colors.grey),
                    suffixText: '×',
                    suffixStyle: const TextStyle(color: Colors.grey),
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.clear, color: Colors.grey),
                      onPressed: canBet
                          ? () => setState(() => _autoCashoutController.clear())
                          : null,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _FastButton(
                label: '+100',
                onPressed: canBet ? () => _addMise(100) : null,
              ),
              _FastButton(
                label: '+500',
                onPressed: canBet ? () => _addMise(500) : null,
              ),
              _FastButton(
                label: '+1000',
                onPressed: canBet ? () => _addMise(1000) : null,
              ),
              _FastButton(
                label: 'MAX',
                onPressed: canBet
                    ? () => _setMaxMise(
                          walletState.soldeInterne,
                          state.miseMaxInterne,
                        )
                    : null,
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    (enFile || dejaMise) ? Colors.grey : AppConstants.COULEUR_GAIN,
                disabledBackgroundColor: Colors.grey.shade800,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: canBet
                  ? () => _onMiser(state, walletState.soldeInterne)
                  : null,
              child: state.chargement
                  ? const CircularProgressIndicator(color: Colors.black)
                  : Text(
                      buttonLabel,
                      style: const TextStyle(
                        color: Colors.black,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
          )
        ],
      ),
    );
  }
}

class _FastButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;

  const _FastButton({required this.label, this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.white,
            side: BorderSide(color: Colors.grey.shade700),
            padding: const EdgeInsets.symmetric(vertical: 8),
          ),
          onPressed: onPressed,
          child: Text(label, style: const TextStyle(fontSize: 12)),
        ),
      ),
    );
  }
}
