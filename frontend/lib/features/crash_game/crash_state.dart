/**
 * lib/features/crash_game/crash_state.dart
 * ─────────────────────────────────────────────────────────────────────────────
 * État immuable (State) du jeu Crash pour Riverpod.
 * ─────────────────────────────────────────────────────────────────────────────
 */

import '../../models/player_bet_model.dart';

enum RoundPhase { attente, vol, crashed, inactif }

class CrashGameState {
  final RoundPhase phase;
  final int roundId;
  final int countdownSecondes;
  final bool attentePremierPari;
  final double multiplicateurCourant;
  final int? crashPointX100;
  final String? seedHash;
  final List<PlayerBetModel> miseActives;
  final List<int> historiqueCrashPoints;
  final int miseMaxInterne;

  // État du joueur local
  final bool joueurAMise;
  final int miseJoueurInterne;
  final int autoCashoutJoueurX100;
  final bool joueurACashout;
  final double gainPotentielCourant;

  final String? messageErreur;
  final bool chargement;

  // AJOUT : attente de la première mise et mise en file pour le round suivant
  final bool attentePremierPari;
  final int miseEnFileInterne;
  final int autoEnFileX100;

  CrashGameState({
    this.phase = RoundPhase.inactif,
    this.roundId = 0,
    this.countdownSecondes = 0,
    this.attentePremierPari = false,
    this.multiplicateurCourant = 1.00,
    this.crashPointX100,
    this.seedHash,
    this.miseActives = const [],
    this.historiqueCrashPoints = const [],
    this.miseMaxInterne = 50000,
    this.joueurAMise = false,
    this.miseJoueurInterne = 0,
    this.autoCashoutJoueurX100 = 0,
    this.joueurACashout = false,
    this.gainPotentielCourant = 0.0,
    this.messageErreur,
    this.chargement = false,
    this.attentePremierPari = false, // AJOUT
    this.miseEnFileInterne = 0, // AJOUT
    this.autoEnFileX100 = 0, // AJOUT
  });

  CrashGameState copyWith({
    RoundPhase? phase,
    int? roundId,
    int? countdownSecondes,
    bool? attentePremierPari,
    double? multiplicateurCourant,
    int? crashPointX100,
    String? seedHash,
    List<PlayerBetModel>? miseActives,
    List<int>? historiqueCrashPoints,
    int? miseMaxInterne,
    bool? joueurAMise,
    int? miseJoueurInterne,
    int? autoCashoutJoueurX100,
    bool? joueurACashout,
    double? gainPotentielCourant,
    String? messageErreur,
    bool? chargement,
    bool? attentePremierPari, // AJOUT
    int? miseEnFileInterne, // AJOUT
    int? autoEnFileX100, // AJOUT
  }) {
    return CrashGameState(
      phase: phase ?? this.phase,
      roundId: roundId ?? this.roundId,
      countdownSecondes: countdownSecondes ?? this.countdownSecondes,
      attentePremierPari: attentePremierPari ?? this.attentePremierPari,
      multiplicateurCourant:
          multiplicateurCourant ?? this.multiplicateurCourant,
      crashPointX100: crashPointX100 ?? this.crashPointX100,
      seedHash: seedHash ?? this.seedHash,
      miseActives: miseActives ?? this.miseActives,
      historiqueCrashPoints:
          historiqueCrashPoints ?? this.historiqueCrashPoints,
      miseMaxInterne: miseMaxInterne ?? this.miseMaxInterne,
      joueurAMise: joueurAMise ?? this.joueurAMise,
      miseJoueurInterne: miseJoueurInterne ?? this.miseJoueurInterne,
      autoCashoutJoueurX100:
          autoCashoutJoueurX100 ?? this.autoCashoutJoueurX100,
      joueurACashout: joueurACashout ?? this.joueurACashout,
      gainPotentielCourant: gainPotentielCourant ?? this.gainPotentielCourant,
      messageErreur: messageErreur,
      chargement: chargement ?? this.chargement,
      attentePremierPari: attentePremierPari ?? this.attentePremierPari, // AJOUT
      miseEnFileInterne: miseEnFileInterne ?? this.miseEnFileInterne, // AJOUT
      autoEnFileX100: autoEnFileX100 ?? this.autoEnFileX100, // AJOUT
    );
  }
}
