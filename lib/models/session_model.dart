/**
 * lib/models/session_model.dart
 * ─────────────────────────────────────────────────────────────────────────────
 * Modèle de données de l'historique complet d'une session de jeu (BDD).
 * ─────────────────────────────────────────────────────────────────────────────
 */

class SessionModel {
  final int id;
  final int roundIdChain;
  final int miseInterne;
  final int? cashoutX100;
  final bool aGagne;
  final int gainInterne;
  final DateTime createdAt;

  SessionModel({
    required this.id,
    required this.roundIdChain,
    required this.miseInterne,
    this.cashoutX100,
    required this.aGagne,
    required this.gainInterne,
    required this.createdAt,
  });

  factory SessionModel.fromJson(Map<String, dynamic> json) {
    return SessionModel(
      id: json['id'] ?? 0,
      roundIdChain: json['round_id_chain'] ?? 0,
      miseInterne: int.tryParse(json['mise_interne'].toString()) ?? 0,
      cashoutX100: json['cashout_x100'],
      aGagne: json['a_gagne'] ?? false,
      gainInterne: int.tryParse(json['gain_interne'].toString()) ?? 0,
      createdAt: json['created_at'] != null 
          ? DateTime.parse(json['created_at']) 
          : DateTime.now(),
    );
  }
}
