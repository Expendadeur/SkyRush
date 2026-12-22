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

  static int _toInt(dynamic v, [int fallback = 0]) {
    if (v == null) return fallback;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString()) ?? fallback;
  }

  factory RoundModel.fromJson(Map<String, dynamic> json) {
    return RoundModel(
      id: _toInt(json['id']),
      roundIdChain: _toInt(json['round_id_chain']),
      status: (json['status'] ?? 'attente').toString(),
      crashPointX100: json['crash_point_x100'] != null
          ? _toInt(json['crash_point_x100'])
          : null,
      seedHash: (json['seed_hash'] ?? '').toString(),
      nbJoueurs: _toInt(json['nb_joueurs']),
    );
  }
}
