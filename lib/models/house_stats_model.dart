/**
 * lib/models/house_stats_model.dart
 * ─────────────────────────────────────────────────────────────────────────────
 * Modèle de données pour les statistiques globales de la maison.
 * Compatible avec GET /api/house/stats/today et GET /api/admin/stats/aggregated.
 * ─────────────────────────────────────────────────────────────────────────────
 */

class HouseStatsModel {
  final int capitalDebutInterne;
  final int capitalFinInterne;
  final int beneficeNetInterne;
  final int nbSessions;
  final int volumeTotalInterne;
  final int totalDepotsInterne;
  final int totalRetraitsInterne;

  HouseStatsModel({
    required this.capitalDebutInterne,
    required this.capitalFinInterne,
    required this.beneficeNetInterne,
    required this.nbSessions,
    required this.volumeTotalInterne,
    this.totalDepotsInterne = 0,
    this.totalRetraitsInterne = 0,
  });

  factory HouseStatsModel.fromJson(Map<String, dynamic> json) {
    return HouseStatsModel(
      capitalDebutInterne:
          int.tryParse((json['capital_debut_interne'] ?? 0).toString()) ?? 0,
      capitalFinInterne: int.tryParse(
              (json['capital_fin_interne'] ?? json['capital_courant_interne'] ?? 0)
                  .toString()) ??
          0,
      beneficeNetInterne: int.tryParse(
              (json['benefice_net_interne'] ?? json['total_benefice_net'] ?? 0)
                  .toString()) ??
          0,
      nbSessions:
          int.tryParse((json['nb_sessions'] ?? json['total_sessions'] ?? 0).toString()) ??
              0,
      volumeTotalInterne: int.tryParse(
              (json['volume_total_interne'] ?? json['total_volume'] ?? 0)
                  .toString()) ??
          0,
      totalDepotsInterne:
          int.tryParse((json['total_depots'] ?? json['montant_depots_interne'] ?? 0).toString()) ??
              0,
      totalRetraitsInterne: int.tryParse(
              (json['total_retraits'] ?? json['montant_retraits_interne'] ?? 0)
                  .toString()) ??
          0,
    );
  }
}
