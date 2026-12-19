/**
 * lib/features/admin/admin_screen.dart
 * ─────────────────────────────────────────────────────────────────────────────
 * Dashboard principal de l'administration :
 * Capital coffre, bénéfice, sessions, validation dépôts/retraits,
 * injection de capital et contrôle du moteur de jeu.
 * ─────────────────────────────────────────────────────────────────────────────
 */

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/utils/fbu_formatter.dart';
import 'admin_notifier.dart';

class AdminScreen extends ConsumerWidget {
  const AdminScreen({Key? key}) : super(key: key);

  void _showInjectCapitalDialog(BuildContext context, WidgetRef ref) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppConstants.COULEUR_ACCENT,
        title: const Text('Injecter du capital maison'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            labelText: 'Montant en FBU',
            hintText: 'Ex: 100000',
            suffixText: 'FBU',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              controller.dispose();
              Navigator.pop(ctx);
            },
            child: const Text('ANNULER', style: TextStyle(color: Colors.white70)),
          ),
          ElevatedButton(
            onPressed: () {
              final fbu = int.tryParse(controller.text.trim()) ?? 0;
              controller.dispose();
              Navigator.pop(ctx);
              if (fbu > 0) {
                ref.read(adminProvider.notifier).injecterCapital(fbu * 100);
              }
            },
            child: const Text('INJECTER'),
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
        title: const Text('DASHBOARD OPÉRATEUR'),
        backgroundColor: Colors.orange.shade900,
        actions: [
          IconButton(
            tooltip: 'Rafraîchir',
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.read(adminProvider.notifier).refreshDashboard(),
          ),
          IconButton(
            tooltip: 'Déconnexion admin',
            icon: const Icon(Icons.logout),
            onPressed: () => ref.read(adminProvider.notifier).logout(),
          ),
        ],
      ),
      body: state.chargement
          ? const Center(child: CircularProgressIndicator(color: Colors.orange))
          : RefreshIndicator(
              onRefresh: () => ref.read(adminProvider.notifier).refreshDashboard(),
              child: ListView(
                padding: const EdgeInsets.all(16.0),
                children: [
                  if (state.messageErreur != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppConstants.COULEUR_PERTE.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        state.messageErreur!,
                        style: const TextStyle(color: AppConstants.COULEUR_PERTE),
                      ),
                    ),

                  // Carte du Capital Maison
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: AppConstants.COULEUR_ACCENT,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.orange.shade700),
                    ),
                    child: Column(
                      children: [
                        const Text(
                          'CAPITAL MAISON (COFFRE)',
                          style: TextStyle(color: Colors.white54, letterSpacing: 1.5),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          FbuFormatter.format(state.capitalCoffreInterne > 0
                              ? state.capitalCoffreInterne
                              : (state.statsJour?.capitalFinInterne ?? 0)),
                          style: const TextStyle(
                            color: Colors.orange,
                            fontSize: 34,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Bénéfice du jour :',
                                style: TextStyle(color: Colors.white70)),
                            Text(
                              FbuFormatter.format(
                                  state.statsJour?.beneficeNetInterne ?? 0),
                              style: TextStyle(
                                color: (state.statsJour?.beneficeNetInterne ?? 0) >= 0
                                    ? AppConstants.COULEUR_GAIN
                                    : AppConstants.COULEUR_PERTE,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Sessions du jour :',
                                style: TextStyle(color: Colors.white70)),
                            Text(
                              '${state.statsJour?.nbSessions ?? 0}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Volume du jour :',
                                style: TextStyle(color: Colors.white70)),
                            Text(
                              FbuFormatter.format(
                                  state.statsJour?.volumeTotalInterne ?? 0),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Contrôles moteur & capital
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: state.gameLoopRunning
                                ? AppConstants.COULEUR_PERTE
                                : AppConstants.COULEUR_GAIN,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          icon: Icon(
                            state.gameLoopRunning ? Icons.stop : Icons.play_arrow,
                            color: Colors.black,
                          ),
                          label: Text(
                            state.gameLoopRunning ? 'STOP ROUNDS' : 'DÉMARRER ROUNDS',
                            style: const TextStyle(
                              color: Colors.black,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          onPressed: () =>
                              ref.read(adminProvider.notifier).toggleGameLoop(),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.orange,
                            side: const BorderSide(color: Colors.orange),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          icon: const Icon(Icons.add_circle_outline),
                          label: const Text(
                            'INJECTER CAPITAL',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          onPressed: () => _showInjectCapitalDialog(context, ref),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Navigation Dépôts/Retraits via GoRouter
                  ListTile(
                    tileColor: AppConstants.COULEUR_ACCENT,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    leading: const Icon(Icons.download, color: Colors.white),
                    title: const Text('Valider les Dépôts',
                        style: TextStyle(color: Colors.white)),
                    trailing: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(
                          color: Colors.red, shape: BoxShape.circle),
                      child: Text(
                        '${state.depotsEnAttente.length}',
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                    ),
                    onTap: () => context.push('/admin/deposits'),
                  ),
                  const SizedBox(height: 16),
                  ListTile(
                    tileColor: AppConstants.COULEUR_ACCENT,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    leading: const Icon(Icons.upload, color: Colors.white),
                    title: const Text('Valider les Retraits',
                        style: TextStyle(color: Colors.white)),
                    trailing: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(
                          color: Colors.red, shape: BoxShape.circle),
                      child: Text(
                        '${state.retraitsEnAttente.length}',
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                    ),
                    onTap: () => context.push('/admin/withdrawals'),
                  ),
                ],
              ),
            ),
    );
  }
}
