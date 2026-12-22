/**
 * lib/models/session_model.dart
 * ─────────────────────────────────────────────────────────────────────────────
 * Modèle de données de l'historique complet d'une session de jeu (BDD).
 * Parse de façon sûre les BIGINT/NUMERIC renvoyés en String par PostgreSQL.
 * ─────────────────────────────────────────────────────────────────────────────
 */

class SessionModel {
  final int id;
  final int roundIdChain;
  final int miseInterne;
  final int? cashoutX100;
  final bool aGagne;
  final int gainInterne;
  final int? crashPointX100;
  final DateTime createdAt;

  SessionModel({
    required this.id,
    required this.roundIdChain,
    required this.miseInterne,
    this.cashoutX100,
    required this.aGagne,
    required this.gainInterne,
    this.crashPointX100,
    required this.createdAt,
  });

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

  static bool _toBool(dynamic v) {
    if (v is bool) return v;
    if (v is num) return v != 0;
    final s = v?.toString().toLowerCase();
    return s == 'true' || s == '1' || s == 't';
  }

  factory SessionModel.fromJson(Map<String, dynamic> json) {
    return SessionModel(
      id: _toInt(json['id']),
      roundIdChain: _toInt(json['round_id_chain']),
      miseInterne: _toInt(json['mise_interne']),
      cashoutX100: _toNullableInt(json['cashout_x100']),
      aGagne: _toBool(json['a_gagne']),
      gainInterne: _toInt(json['gain_interne']),
      crashPointX100: _toNullableInt(json['crash_point_x100']),
      createdAt: json['created_at'] != null
          ? (DateTime.tryParse(json['created_at'].toString())?.toLocal() ??
              DateTime.now())
          : DateTime.now(),
    );
  }
}
