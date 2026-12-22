/**
 * lib/models/player_bet_model.dart
 * ─────────────────────────────────────────────────────────────────────────────
 * Modèle local pour une mise active d'un joueur dans le round courant.
 * Utilisé principalement pour le broadcast WebSocket.
 * ─────────────────────────────────────────────────────────────────────────────
 */

class PlayerBetModel {
  final String walletAnonymise;
  final int miseInterne;
  final int? autoCashoutX100;
  final int? cashoutX100; // Null si pas encore cashout
  final int? gainInterne; // Null si pas encore cashout

  PlayerBetModel({
    required this.walletAnonymise,
    required this.miseInterne,
    this.autoCashoutX100,
    this.cashoutX100,
    this.gainInterne,
  });

  // AJOUT : même format qu'anonymizeWallet() côté serveur
  static String anonymize(String wallet) {
    final w = wallet.toLowerCase();
    if (w.length < 10) return w;
    return '${w.substring(0, 6)}...${w.substring(w.length - 4)}';
  }

  factory PlayerBetModel.fromJson(Map<String, dynamic> json) {
    return PlayerBetModel(
      walletAnonymise: json['walletAnonymise'] ?? json['wallet_address'] ?? 'Unknown',
      miseInterne: json['miseInterne'] ?? json['mise_interne'] ?? 0,
      autoCashoutX100: json['autoCashoutX100'] ?? json['auto_cashout_x100'],
      cashoutX100: json['cashoutX100'] ?? json['cashout_x100'],
      gainInterne: json['gainInterne'] ?? json['gain_interne'],
    );
  }

  // Permet de mettre à jour un objet immuable lors d'un cashout
  PlayerBetModel copyWith({
    int? cashoutX100,
    int? gainInterne,
  }) {
    return PlayerBetModel(
      walletAnonymise: this.walletAnonymise,
      miseInterne: this.miseInterne,
      autoCashoutX100: this.autoCashoutX100,
      cashoutX100: cashoutX100 ?? this.cashoutX100,
      gainInterne: gainInterne ?? this.gainInterne,
    );
  }
}
