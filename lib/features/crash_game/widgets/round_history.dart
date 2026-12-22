/**
 * lib/features/crash_game/widgets/round_history.dart
 * ─────────────────────────────────────────────────────────────────────────────
 * Liste horizontale affichant l'historique des derniers CrashPoints.
 * ─────────────────────────────────────────────────────────────────────────────
 */

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/multiplier_formatter.dart';
import '../crash_notifier.dart';

class RoundHistory extends ConsumerWidget {
  const RoundHistory({Key? key}) : super(key: key);

  Color _getChipColor(int crashPointX100) {
    if (crashPointX100 < 150) return const Color(0xFF8B0000); // Rouge foncé
    if (crashPointX100 < 200) return const Color(0xFFFF6600); // Orange
    return const Color(0xFF006400); // Vert foncé
  }

  Color _getTextColor(int crashPointX100) {
    if (crashPointX100 < 150) return const Color(0xFFFF9999);
    if (crashPointX100 < 200) return Colors.white;
    return const Color(0xFF99FF99);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(crashGameProvider.select((s) => s.historiqueCrashPoints));

    if (history.isEmpty) {
      return const SizedBox(height: 32);
    }

    return SizedBox(
      height: 32,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        reverse: false, // Les plus récents sont au début de la liste (index 0)
        itemCount: history.length,
        itemBuilder: (context, index) {
          final int valX100 = history[index];
          
          return Container(
            margin: const EdgeInsets.symmetric(horizontal: 4.0),
            padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 4.0),
            decoration: BoxDecoration(
              color: _getChipColor(valX100),
              borderRadius: BorderRadius.circular(16.0),
            ),
            alignment: Alignment.center,
            child: Text(
              MultiplierFormatter.format(valX100),
              style: TextStyle(
                color: _getTextColor(valX100),
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          );
        },
      ),
    );
  }
}
