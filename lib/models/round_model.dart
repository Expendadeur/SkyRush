/**
 * lib/models/round_model.dart
 * ─────────────────────────────────────────────────────────────────────────────
 * Modèle de données d'un Round de jeu.
 * ─────────────────────────────────────────────────────────────────────────────
 */

class RoundModel {
  final int id;
  final int roundIdChain;
  final String status;
  final int? crashPointX100;
  final String seedHash;
  final int nbJoueurs;

  RoundModel({
    required this.id,
    required this.roundIdChain,
    required this.status,
    this.crashPointX100,
    required this.seedHash,
    required this.nbJoueurs,
  });

  factory RoundModel.fromJson(Map<String, dynamic> json) {
    return RoundModel(
      id: json['id'] ?? 0,
      roundIdChain: json['round_id_chain'] ?? 0,
      status: json['status'] ?? 'attente',
      crashPointX100: json['crash_point_x100'],
      seedHash: json['seed_hash'] ?? '',
      nbJoueurs: json['nb_joueurs'] ?? 0,
    );
  }
}
