/**
 * lib/core/utils/fbu_formatter.dart
 * ─────────────────────────────────────────────────────────────────────────────
 * Formatage des montants internes en FBU lisibles.
 * ─────────────────────────────────────────────────────────────────────────────
 */

import 'package:intl/intl.dart';

class FbuFormatter {
  static final _numberFormat = NumberFormat.decimalPattern('fr');

  /// Convertit les centimes-FBU (int) en string formaté "1 000 FBU"
  /// Exemple: 100000 -> "1 000 FBU"
  static String format(int centimesInterne) {
    final double fbuValue = centimesInterne / 100.0;
    // On enlève les décimales si ce sont des entiers parfaits
    if (fbuValue == fbuValue.toInt()) {
      return '${_numberFormat.format(fbuValue.toInt())} FBU';
    }
    return '${_numberFormat.format(fbuValue)} FBU';
  }

  /// Convertit une entrée utilisateur (String) en centimes-FBU (int)
  /// Exemple: "1000" -> 100000
  static int parse(String userInput) {
    try {
      final double value = double.parse(userInput.replaceAll(' ', '').replaceAll(',', '.'));
      return (value * 100).round();
    } catch (e) {
      return 0;
    }
  }
}
