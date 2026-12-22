/**
 * lib/models/transaction_model.dart
 * ─────────────────────────────────────────────────────────────────────────────
 * Modèle de données pour une transaction (Dépôt ou Retrait).
 * ─────────────────────────────────────────────────────────────────────────────
 */

class TransactionModel {
  final int id;
  final String walletAddress;
  final String type; // 'depot' ou 'retrait'
  final int montantInterne;
  final String statut; // 'en_attente', 'valide', 'rejete', 'annule'
  final String moyenPaiement; // 'lumicash' ou 'ecocash'
  final String? numeroPaiement;
  final String? referencePaiement;
  final DateTime createdAt;
  final DateTime? validatedAt;

  TransactionModel({
    required this.id,
    required this.walletAddress,
    required this.type,
    required this.montantInterne,
    required this.statut,
    this.moyenPaiement = 'lumicash',
    this.numeroPaiement,
    this.referencePaiement,
    required this.createdAt,
    this.validatedAt,
  });

  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    return TransactionModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      walletAddress: (json['wallet_address'] ?? json['walletAddress'] ?? '').toString(),
      type: (json['type'] ?? 'inconnu').toString(),
      montantInterne: int.tryParse(json['montant_interne'].toString()) ?? 0,
      statut: (json['statut'] ?? 'en_attente').toString(),
      moyenPaiement: (json['moyen_paiement'] ?? 'lumicash').toString(),
      numeroPaiement: json['numero_paiement']?.toString() ?? json['lumicash_number']?.toString(),
      referencePaiement: json['reference_paiement']?.toString(),
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'].toString())
          : DateTime.now(),
      validatedAt: json['validated_at'] != null
          ? DateTime.parse(json['validated_at'].toString())
          : null,
    );
  }
}
