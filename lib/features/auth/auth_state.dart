// lib/features/auth/auth_state.dart
// ─────────────────────────────────────────────────────────────────────────────
// Définit tous les états possibles de l'authentification.
// ─────────────────────────────────────────────────────────────────────────────

enum AuthStep {
  nonConnecte,
  saisieNumero,
  attenteOtp,
  kycRequis,
  connecte,
}

class AuthState {
  final AuthStep step;
  final String? phoneNumber;
  final String? lumicashNumber;
  final String? ecocashNumber;
  final String? nomComplet;
  final String? verificationId;
  final String? walletAddress;
  final String? messageErreur;
  final bool chargement;

  const AuthState({
    this.step = AuthStep.nonConnecte,
    this.phoneNumber,
    this.lumicashNumber,
    this.ecocashNumber,
    this.nomComplet,
    this.verificationId,
    this.walletAddress,
    this.messageErreur,
    this.chargement = false,
  });

  AuthState copyWith({
    AuthStep? step,
    String? phoneNumber,
    String? lumicashNumber,
    String? ecocashNumber,
    String? nomComplet,
    String? verificationId,
    String? walletAddress,
    String? messageErreur,
    bool? chargement,
    bool clearErreur = false,
    bool clearVerifId = false,
  }) {
    return AuthState(
      step: step ?? this.step,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      lumicashNumber: lumicashNumber ?? this.lumicashNumber,
      ecocashNumber: ecocashNumber ?? this.ecocashNumber,
      nomComplet: nomComplet ?? this.nomComplet,
      verificationId: clearVerifId ? null : (verificationId ?? this.verificationId),
      walletAddress: walletAddress ?? this.walletAddress,
      messageErreur: clearErreur ? null : (messageErreur ?? this.messageErreur),
      chargement: chargement ?? this.chargement,
    );
  }

  bool get estConnecte => step == AuthStep.connecte;

  @override
  String toString() =>
      'AuthState(step: $step, phone: $phoneNumber, wallet: $walletAddress)';
}
