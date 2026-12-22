/**
 * lib/models/player_bet_model.dart
 * ─────────────────────────────────────────────────────────────────────────────
 * Modèle local pour une mise active d'un joueur dans le round courant.
 * ─────────────────────────────────────────────────────────────────────────────
 */

class PlayerBetModel {
  final String walletAnonymise;
  final int miseInterne;
  final int? autoCashoutX100;
  final int? cashoutX100;
  final int? gainInterne;

  PlayerBetModel({
    required this.walletAnonymise,
    required this.miseInterne,
    this.autoCashoutX100,
    this.cashoutX100,
    this.gainInterne,
  });

<<<<<<< HEAD
  // AJOUT : même format qu'anonymizeWallet() côté serveur
  static String anonymize(String wallet) {
    final w = wallet.toLowerCase();
    if (w.length < 10) return w;
    return '${w.substring(0, 6)}...${w.substring(w.length - 4)}';
=======
  static int _toInt(dynamic v, [int fallback = 0]) {
    if (v == null) return fallback;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString()) ?? fallback;
  }

  static int? _toNullableInt(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString());
  }

  static String anonymize(String wallet) {
    if (wallet.length < 10) return wallet;
    final lower = wallet.toLowerCase();
    return '${lower.substring(0, 6)}...${lower.substring(lower.length - 4)}';
>>>>>>> f905046 (correction)
  }

  factory PlayerBetModel.fromJson(Map<String, dynamic> json) {
    final rawWallet =
        (json['walletAnonymise'] ?? json['wallet_address'] ?? 'Inconnu')
            .toString();
    final formattedWallet = rawWallet.contains('...')
        ? rawWallet.toLowerCase()
        : anonymize(rawWallet);

    return PlayerBetModel(
      walletAnonymise: formattedWallet,
      miseInterne: _toInt(json['miseInterne'] ?? json['mise_interne']),
      autoCashoutX100:
          _toNullableInt(json['autoCashoutX100'] ?? json['auto_cashout_x100']),
      cashoutX100:
          _toNullableInt(json['cashoutX100'] ?? json['cashout_x100']),
      gainInterne:
          _toNullableInt(json['gainInterne'] ?? json['gain_interne']),
    );
  }

  PlayerBetModel copyWith({
    int? cashoutX100,
    int? gainInterne,
  }) {
    return PlayerBetModel(
      walletAnonymise: walletAnonymise,
      miseInterne: miseInterne,
      autoCashoutX100: autoCashoutX100,
      cashoutX100: cashoutX100 ?? this.cashoutX100,
      gainInterne: gainInterne ?? this.gainInterne,
    );
  }
}
