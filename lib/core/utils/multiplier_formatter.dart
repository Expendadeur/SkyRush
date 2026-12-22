/**
 * lib/core/utils/multiplier_formatter.dart
 * ─────────────────────────────────────────────────────────────────────────────
 * Formatage des multiplicateurs internes (x100) en string.
 * ─────────────────────────────────────────────────────────────────────────────
 */

class MultiplierFormatter {
  /// Convertit une valeur x100 (ex: 247) en string affichable "2.47×"
  static String format(int valeurX100) {
    final double realValue = valeurX100 / 100.0;
    return '${realValue.toStringAsFixed(2)}×';
  }

  /// Formatage d'une valeur double brute "2.47×"
  static String formatDouble(double value) {
    return '${value.toStringAsFixed(2)}×';
  }

  /// Parse un input utilisateur en entier x100 (ex: "2.47" -> 247)
  static int parse(String userInput) {
    try {
      final double value = double.parse(userInput.replaceAll(',', '.'));
      return (value * 100).round();
    } catch (e) {
      return 0;
    }
  }
}
