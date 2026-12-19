/**
 * lib/core/utils/validators.dart
 * ─────────────────────────────────────────────────────────────────────────────
 * Fonctions de validation pour les formulaires de l'application.
 * Les messages d'erreur sont strictement en français.
 * ─────────────────────────────────────────────────────────────────────────────
 */

class AppValidators {
  /// Valide un numéro de téléphone local (Burundi) ou international basique
  static String? validerTelephone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return "Le numéro de téléphone est requis";
    }
    // Retire les espaces
    final String cleanValue = value.replaceAll(' ', '');
    // Regex très souple : autorise un + au début et des chiffres (min 8)
    final RegExp phoneRegExp = RegExp(r'^\+?[0-9]{8,15}$');
    if (!phoneRegExp.hasMatch(cleanValue)) {
      return "Format de numéro invalide";
    }
    return null;
  }

  /// Valide une mise en centimes-FBU (doit être >= au minimum)
  static String? validerMise(int miseInterne, int soldeInterne, int miseMaxInterne) {
    if (miseInterne < 10000) { // 100 FBU
      return "La mise minimum est de 100 FBU";
    }
    if (miseInterne > soldeInterne) {
      return "Solde insuffisant";
    }
    if (miseInterne > miseMaxInterne) {
      return "La mise dépasse le plafond autorisé";
    }
    return null;
  }

  /// Valide un Auto-Cashout x100 (entre 1.01x et 100x)
  static String? validerAutoCashout(int autoCashoutX100) {
    if (autoCashoutX100 < 101) { // 1.01x
      return "L'auto-cashout minimum est de 1.01×";
    }
    if (autoCashoutX100 > 10000) { // 100x
      return "L'auto-cashout maximum est de 100.00×";
    }
    return null;
  }
}
