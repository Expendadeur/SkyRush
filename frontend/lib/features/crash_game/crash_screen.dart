/**
 * lib/features/crash_game/crash_screen.dart
 * ─────────────────────────────────────────────────────────────────────────────
 * Écran principal du jeu (Layout complet, solde live et navigation).
 * ─────────────────────────────────────────────────────────────────────────────
 */

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/utils/fbu_formatter.dart';
import '../auth/auth_notifier.dart';
import '../wallet/wallet_notifier.dart';
import 'crash_notifier.dart';
import 'crash_state.dart';
import 'widgets/active_players.dart';
import 'widgets/bet_panel.dart';
import 'widgets/cashout_button.dart';
import 'widgets/crash_chart.dart';
import 'widgets/multiplier_display.dart';

class CrashScreen extends ConsumerWidget {
  const CrashScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(crashGameProvider);
    final walletState = ref.watch(walletProvider);

    ref.listen(crashGameProvider.select((s) => s.messageErreur),
        (previous, String? next) {
      if (next != null && next.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next),
            backgroundColor: AppConstants.COULEUR_PERTE,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    });

    final String? shortSeed = (state.seedHash != null && state.seedHash!.length > 14)
        ? '${state.seedHash!.substring(0, 10)}...${state.seedHash!.substring(state.seedHash!.length - 4)}'
        : state.seedHash;

    return Scaffold(
      backgroundColor: AppConstants.COULEUR_FOND,
      appBar: AppBar(
        title: const Text(
          'SKYFBU',
          style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.5),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          tooltip: 'Historique',
          icon: const Icon(Icons.history, color: Colors.white70),
          onPressed: () => context.push('/history'),
        ),
        actions: [
          Center(
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => context.push('/wallet'),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppConstants.COULEUR_ACCENT,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppConstants.COULEUR_GAIN.withOpacity(0.45),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.account_balance_wallet,
                      size: 16,
                      color: AppConstants.COULEUR_GAIN,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      FbuFormatter.format(walletState.soldeInterne),
                      style: const TextStyle(
                        color: AppConstants.COULEUR_GAIN,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: Colors.white70),
            color: AppConstants.COULEUR_ACCENT,
            onSelected: (value) {
              if (value == 'wallet') context.push('/wallet');
              if (value == 'history') context.push('/history');
              if (value == 'admin') context.push('/admin');
              if (value == 'logout') {
                ref.read(authProvider.notifier).deconnecter();
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'wallet',
                child: Text('Mon Portefeuille',
                    style: TextStyle(color: Colors.white)),
              ),
              PopupMenuItem(
                value: 'history',
                child: Text('Historique des parties',
                    style: TextStyle(color: Colors.white)),
              ),
              PopupMenuItem(
                value: 'admin',
                child: Text('Panel Opérateur',
                    style: TextStyle(color: Colors.orange)),
              ),
              PopupMenuItem(
                value: 'logout',
                child: Text('Déconnexion',
                    style: TextStyle(color: AppConstants.COULEUR_PERTE)),
              ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Column(
                  children: [
                    // Badge Provably Fair + numéro de round
                    if (state.roundId > 0)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 4),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Round #${state.roundId}',
                              style: const TextStyle(
                                color: Colors.white54,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (shortSeed != null)
                              Text(
                                'Provably Fair: $shortSeed',
                                style: const TextStyle(
                                  color: Colors.white38,
                                  fontSize: 11,
                                  fontFamily: 'monospace',
                                ),
                              ),
                          ],
                        ),
                      ),

                    // Courbe de vol
                    SizedBox(
                      height: (constraints.maxHeight * 0.34).clamp(190.0, 320.0),
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: CrashChart(
                              currentMultiplier: state.multiplicateurCourant,
                              phase: state.phase,
                            ),
                          ),
                          const Center(child: MultiplierDisplay()),
                        ],
                      ),
                    ),

                    // Bouton RÉCUPÉRER (affiché en vol dès que le joueur a misé)
                    const CashoutButton(),

                    // Panneau de Mise (masqué en vol si le joueur a déjà misé pour mettre RÉCUPÉRER en avant)
                    if (!(state.phase == RoundPhase.vol && state.joueurAMise))
                      const Padding(
                        padding: EdgeInsets.symmetric(
                            horizontal: 16.0, vertical: 8.0),
                        child: BetPanel(),
                      ),

                    // Liste des joueurs actifs
                    const SizedBox(
                      height: 220,
                      child: ActivePlayersList(),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
