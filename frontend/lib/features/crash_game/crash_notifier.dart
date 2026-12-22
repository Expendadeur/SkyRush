// lib/features/crash_game/crash_notifier.dart
// ─────────────────────────────────────────────────────────────────────────────
// StateNotifier orchestrant toute la logique du jeu en temps réel.
// ─────────────────────────────────────────────────────────────────────────────

import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../features/auth/auth_notifier.dart';
import '../../features/wallet/wallet_notifier.dart';
import '../../models/player_bet_model.dart';
import 'crash_state.dart';

final crashGameProvider =
    StateNotifierProvider<CrashGameNotifier, CrashGameState>((ref) {
  final wallet = ref.watch(walletAddressProvider);
  return CrashGameNotifier(ref, wallet);
});

class CrashGameNotifier extends StateNotifier<CrashGameState> {
  final Ref _ref;
  final String? _walletAddress;
  StreamSubscription? _wsSubscription;
  Timer? _localTickTimer;
  Timer? _countdownTimer;
  DateTime? _volStartTime;

  CrashGameNotifier(this._ref, this._walletAddress) : super(CrashGameState()) {
    _initWebSocketListener();
    _loadInitialState();
  }

  int? _entier(dynamic v) => int.tryParse('${v ?? ''}');

  Future<void> _loadInitialState() async {
    try {
      final api = _ref.read(apiServiceProvider);

      // Charger l'état live du moteur de jeu (phase, roundId, mises actives, compte à rebours)
      final gameRes = await api.getGameState();
      final g = gameRes['data'] as Map<String, dynamic>?;

      // Charger miseMax depuis le contrat si dispo
      final miseMax = await _ref.read(blockchainServiceProvider).getMiseMax();

      RoundPhase initialPhase = state.phase;
      int roundId = state.roundId;
      String? seedHash = state.seedHash;
      bool attentePremierPari = false;
      int countdown = 0;
      List<PlayerBetModel> activeBets = [];

      if (g != null) {
        roundId = _entier(g['roundId']) ?? 0;
        seedHash = g['seedHash']?.toString();
        attentePremierPari = g['attentePremierPari'] == true;
        countdown = _entier(g['countdownSecondes']) ?? 0;

        final phaseStr = g['phase']?.toString();
        if (phaseStr == 'attente') initialPhase = RoundPhase.attente;
        if (phaseStr == 'vol') initialPhase = RoundPhase.vol;
        if (phaseStr == 'crashed') initialPhase = RoundPhase.crashed;

        final rawBets = g['activeBets'] as List<dynamic>? ?? [];
        activeBets = rawBets
            .map((b) => PlayerBetModel.fromJson(Map<String, dynamic>.from(b as Map)))
            .toList();
      }

      // Vérifier si ce joueur a déjà misé sur le round courant
      bool joueurAMise = false;
      int miseJoueurInterne = 0;
      if (_walletAddress != null && _walletAddress!.isNotEmpty) {
        try {
          final playerRes = await api.getPlayerBalance(_walletAddress!);
          final p = playerRes['data'] as Map<String, dynamic>?;
          if (p != null) {
            joueurAMise = p['aMiseCeRound'] == true;
            miseJoueurInterne = _entier(p['miseActiveInterne']) ?? 0;
          }
        } catch (_) {}
<<<<<<< HEAD
      }

      // AJOUT : retrouver si ce joueur a déjà encaissé sur ce round
      final moi = PlayerBetModel.anonymize(_walletAddress ?? '');
      final bool joueurACashout = activeBets
          .any((b) => b.walletAnonymise == moi && b.cashoutX100 != null);

      // FIX : rechargement des 20 derniers crashPoints (historique perdu au démarrage)
      List<int> crashes = state.historiqueCrashPoints;
      try {
        final histRes = await api.getRecentRounds(limit: 20);
        final rawHist = histRes['data'] as List<dynamic>? ?? [];
        crashes = rawHist
            .map((r) => _entier(r['crash_point_x100']))
            .whereType<int>()
            .toList();
      } catch (e) {
        debugPrint('Erreur chargement de l\'historique : $e');
      }

      state = state.copyWith(
        historiqueCrashPoints: crashes,
        joueurACashout: joueurACashout,
=======
      }

      state = state.copyWith(
>>>>>>> f905046 (correction)
        miseMaxInterne: miseMax,
        phase: initialPhase,
        roundId: roundId,
        seedHash: seedHash,
        attentePremierPari: attentePremierPari,
        countdownSecondes: countdown,
        miseActives: activeBets,
        joueurAMise: joueurAMise,
        miseJoueurInterne: miseJoueurInterne,
      );

      if (initialPhase == RoundPhase.attente &&
          !attentePremierPari &&
          countdown > 0) {
        _startCountdown(countdown);
      } else if (initialPhase == RoundPhase.vol) {
        _startLocalTicker();
      }
    } catch (e, pile) {
      debugPrint('Erreur chargement initial du jeu : $e\n$pile');
    }
  }

  void _initWebSocketListener() {
    final wsService = _ref.read(websocketServiceProvider);
    wsService.connect();

    if (_walletAddress != null && _walletAddress!.isNotEmpty) {
      wsService.rejoindreRound(_walletAddress!);
    }

    _wsSubscription = wsService.eventStream.listen((payload) {
      final String event = payload['event'] as String;
      final Map<String, dynamic> d =
          Map<String, dynamic>.from(payload['data'] as Map);

      switch (event) {
        case 'round_ouvert':
          _handleRoundOuvert(d);
          break;
        case 'compte_a_rebours':
          _handleCompteARebours(d);
          break;
        case 'vol_demarre':
          _handleVolDemarre(d);
          break;
        case 'multiplicateur':
          _handleMultiplicateur(d);
          break;
        case 'cashout_joueur':
          _handleCashoutJoueur(d);
          break;
        case 'mise_placee':
          _handleMisePlacee(d);
          break;
        case 'crash':
          _handleCrash(d);
          break;
        case 'nouveau_round':
          _handleNouveauRound(d);
          break;
        case 'solde_mis_a_jour':
          _ref.read(walletProvider.notifier).refreshSolde();
          _verifierRefusMiseEnFile(d);
          break;
      }
    });
  }

  void _handleRoundOuvert(Map<String, dynamic> d) {
    final int newRoundId = _entier(d['roundId']) ?? state.roundId + 1;
    final bool sameAttenteRound =
        newRoundId == state.roundId && state.phase == RoundPhase.attente;

    // Évite qu'un event RoundOuvert retardé efface la mise du joueur déjà placée
    if (sameAttenteRound) {
      if (d['seedHash'] != null) {
        state = state.copyWith(seedHash: d['seedHash'].toString());
      }
      return;
    }

    _stopLocalTicker();
    _stopCountdown();
<<<<<<< HEAD
    final attente = (d['nbSecondesAttente'] as num?)?.toInt() ?? 10;
    final int nouveauId = (d['roundId'] as num?)?.toInt() ?? state.roundId + 1;

    // Même round déjà ouvert (le compte à rebours démarre à la 1re mise) :
    // on relance seulement le décompte, sans effacer les mises ni l'état du joueur.
    if (state.phase == RoundPhase.attente && nouveauId == state.roundId) {
      state = state.copyWith(countdownSecondes: attente);
      _startCountdown(attente);
      return;
    }

    // La mise demandée pendant le vol devient la mise de ce round
    final bool avaitFile = state.miseEnFileInterne > 0;

    // FIX : variable non déclarée. Le serveur attend la 1re mise avant de lancer
    // le décompte (événement compte_a_rebours) : true sauf indication contraire.
    final bool attentePremierPari = d['attentePremierPari'] != false;

    state = state.copyWith(
      phase: RoundPhase.attente,
      roundId: nouveauId,
=======
    final int attente = _entier(d['nbSecondesAttente']) ?? 10;
    final bool attentePremierPari = d['attentePremierPari'] == true;

    state = state.copyWith(
      phase: RoundPhase.attente,
      roundId: newRoundId,
>>>>>>> f905046 (correction)
      seedHash: d['seedHash']?.toString(),
      attentePremierPari: attentePremierPari,
      countdownSecondes: attentePremierPari ? 0 : attente,
      multiplicateurCourant: 1.0,
      joueurAMise: avaitFile,
      joueurACashout: false,
      miseJoueurInterne: avaitFile ? state.miseEnFileInterne : 0,
      autoCashoutJoueurX100: avaitFile ? state.autoEnFileX100 : 0,
      miseEnFileInterne: 0,
      autoEnFileX100: 0,
      miseActives: [],
      crashPointX100: null,
      messageErreur: null,
    );

    if (!attentePremierPari && attente > 0) {
      _startCountdown(attente);
    }
  }

  void _handleCompteARebours(Map<String, dynamic> d) {
    if (state.phase != RoundPhase.attente) return;
    final int attente = _entier(d['nbSecondesAttente']) ?? 10;
    _stopCountdown();
    state = state.copyWith(
      attentePremierPari: false,
      countdownSecondes: attente,
    );
    _startCountdown(attente);
  }

  void _handleVolDemarre(Map<String, dynamic> d) {
    _stopCountdown();
    state = state.copyWith(
      phase: RoundPhase.vol,
      attentePremierPari: false,
      countdownSecondes: 0,
    );
    _startLocalTicker();
  }

  void _handleMultiplicateur(Map<String, dynamic> d) {
    if (state.phase != RoundPhase.vol) return;
    final int valeurX100 = _entier(d['valeurX100']) ?? 100;
    final double multi = valeurX100 / 100.0;

    double gainPotentiel = 0.0;
    if (state.joueurAMise && !state.joueurACashout) {
      gainPotentiel = state.miseJoueurInterne * multi;
    }

    state = state.copyWith(
      multiplicateurCourant: multi,
      gainPotentielCourant: gainPotentiel,
    );
  }

  void _handleCrash(Map<String, dynamic> d) {
    _stopLocalTicker();
    _stopCountdown();
    final int crashPoint = _entier(d['crashPointX100']) ?? 100;

    final newHistory = List<int>.from(state.historiqueCrashPoints)
      ..insert(0, crashPoint);
    if (newHistory.length > 20) newHistory.removeLast();

    state = state.copyWith(
      phase: RoundPhase.crashed,
      crashPointX100: crashPoint,
      multiplicateurCourant: crashPoint / 100.0,
      historiqueCrashPoints: newHistory,
      gainPotentielCourant: 0.0,
    );
  }

<<<<<<< HEAD
  void _handleMisePlacee(Map<String, dynamic> d) {
    final newBet = PlayerBetModel.fromJson(d);
    _upsertActiveBet(newBet);
  }

  // FIX : méthode manquante. Ajoute la mise ou remplace celle du même wallet
  // (pas de doublon).
  void _upsertActiveBet(PlayerBetModel newBet) {
    final updatedBets = List<PlayerBetModel>.from(state.miseActives);
    final index = updatedBets
        .indexWhere((b) => b.walletAnonymise == newBet.walletAnonymise);
    if (index >= 0) {
      updatedBets[index] = newBet;
=======
  void _upsertActiveBet(PlayerBetModel newBet) {
    final existingIdx = state.miseActives.indexWhere(
      (b) => b.walletAnonymise.toLowerCase() == newBet.walletAnonymise.toLowerCase(),
    );
    final updatedBets = List<PlayerBetModel>.from(state.miseActives);
    if (existingIdx >= 0) {
      updatedBets[existingIdx] = newBet;
>>>>>>> f905046 (correction)
    } else {
      updatedBets.add(newBet);
    }
    state = state.copyWith(miseActives: updatedBets);
  }

  void _handleMisePlacee(Map<String, dynamic> d) {
    final newBet = PlayerBetModel.fromJson(d);
    _upsertActiveBet(newBet);
  }

  void _handleCashoutJoueur(Map<String, dynamic> d) {
    final String wallet = (d['wallet'] ?? d['walletAnonymise']).toString().toLowerCase();
    final int multiX100 = _entier(d['multiplicateurX100']) ?? 100;
    final int gain = _entier(d['gainInterne']) ?? 0;

    final updatedBets = state.miseActives.map((b) {
      if (b.walletAnonymise.toLowerCase() == wallet) {
        return b.copyWith(cashoutX100: multiX100, gainInterne: gain);
      }
      return b;
    }).toList();

    bool isMe = false;
    if (_walletAddress != null && _walletAddress!.isNotEmpty) {
      isMe = PlayerBetModel.anonymize(_walletAddress!) == wallet;
    }

    state = state.copyWith(
      miseActives: updatedBets,
      joueurACashout: isMe ? true : state.joueurACashout,
    );
  }

  void _handleNouveauRound(Map<String, dynamic> d) {
    _stopCountdown();
    final int delai = _entier(d['delaiSecondes']) ?? 5;
    state = state.copyWith(
      phase: RoundPhase.inactif,
      attentePremierPari: false,
      countdownSecondes: delai,
      multiplicateurCourant: 1.0,
      joueurAMise: false,
      joueurACashout: false,
      miseJoueurInterne: 0,
      autoCashoutJoueurX100: 0,
      miseActives: [],
      crashPointX100: null,
      messageErreur: null,
    );
  }

  void _startCountdown(int seconds) {
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || state.phase != RoundPhase.attente) {
        timer.cancel();
        return;
      }
      final next = state.countdownSecondes - 1;
      if (next <= 0) {
        state = state.copyWith(countdownSecondes: 0);
        timer.cancel();
      } else {
        state = state.copyWith(countdownSecondes: next);
      }
    });
  }

  void _stopCountdown() {
    _countdownTimer?.cancel();
    _countdownTimer = null;
  }

  void _startLocalTicker() {
    _volStartTime = DateTime.now();
    _localTickTimer = Timer.periodic(
      const Duration(milliseconds: 16),
      (_) {
        if (state.phase != RoundPhase.vol) {
          _stopLocalTicker();
          return;
        }
        final t = DateTime.now().difference(_volStartTime!).inMilliseconds / 1000.0;
        final multi = _exponentialMultiplier(t);

        double gainPotentiel = 0.0;
        if (state.joueurAMise && !state.joueurACashout) {
          gainPotentiel = state.miseJoueurInterne * multi;
        }

        state = state.copyWith(
          multiplicateurCourant: multi,
          gainPotentielCourant: gainPotentiel,
        );
      },
    );
  }

  void _stopLocalTicker() {
    _localTickTimer?.cancel();
    _localTickTimer = null;
    _volStartTime = null;
  }

  double _exponentialMultiplier(double t) {
    final raw = math.exp(0.06 * t);
    return raw < 1.0 ? 1.0 : raw;
  }

  // ── ACTIONS JOUEUR ──

  // Une mise en file refusée au moment de l'ouverture du round (message ciblé sur ce wallet)
  void _verifierRefusMiseEnFile(Map<String, dynamic> d) {
    final wallet = _ref.read(walletAddressProvider)?.toLowerCase();
    if (wallet == null || !state.joueurAMise) return;
    final texte = d.toString().toLowerCase();
    if (texte.contains('refusée') && texte.contains(wallet)) {
      state = state.copyWith(
        joueurAMise: false,
        miseJoueurInterne: 0,
        autoCashoutJoueurX100: 0,
        messageErreur: 'Votre mise pour ce round a été refusée.',
      );
    }
  }

<<<<<<< HEAD
  Future<void> placerMise(int montantInterne, int autoCashoutX100) async {
    final bool enAttente = state.phase == RoundPhase.attente;
    if (state.miseEnFileInterne > 0) return;
    if (enAttente && state.joueurAMise) return;

=======
>>>>>>> f905046 (correction)
    final wallet = _walletAddress;
    if (wallet == null || wallet.isEmpty) {
      state = state.copyWith(messageErreur: 'Portefeuille non initialisé.');
      return;
    }

    state = state.copyWith(chargement: true, messageErreur: null);

    try {
      final res = await _ref.read(apiServiceProvider).placeBet(
            walletAddress: wallet,
            miseInterne: montantInterne,
            autoCashoutX100: autoCashoutX100,
          );

<<<<<<< HEAD
      final dynamic data = res['data'];
      final bool serveurEnFile = data is Map && data['enFile'] == true;

      if (!enAttente || serveurEnFile) {
        // Mise pour le prochain round : le joueur peut continuer à regarder le vol
        state = state.copyWith(
          miseEnFileInterne: montantInterne,
          autoEnFileX100: autoCashoutX100,
          chargement: false,
        );
      } else {
        state = state.copyWith(
          joueurAMise: true,
          miseJoueurInterne: montantInterne,
          autoCashoutJoueurX100: autoCashoutX100,
          chargement: false,
        );
      }
=======
      _upsertActiveBet(
        PlayerBetModel(
          walletAnonymise: PlayerBetModel.anonymize(wallet),
          miseInterne: montantInterne,
          autoCashoutX100: autoCashoutX100,
        ),
      );

      state = state.copyWith(
        joueurAMise: true,
        miseJoueurInterne: montantInterne,
        autoCashoutJoueurX100: autoCashoutX100,
        chargement: false,
      );
>>>>>>> f905046 (correction)
      _ref.read(walletProvider.notifier).refreshSolde();
    } catch (e) {
      state = state.copyWith(
        chargement: false,
        messageErreur: 'Échec de la mise : ${_parseError(e)}',
      );
    }
  }

  Future<void> cashout() async {
    if (state.phase != RoundPhase.vol ||
        state.joueurACashout ||
        !state.joueurAMise ||
        state.chargement) {
      return;
    }

    final wallet = _walletAddress;
    if (wallet == null || wallet.isEmpty) return;

    state = state.copyWith(chargement: true, messageErreur: null);

    try {
      await _ref.read(apiServiceProvider).cashout(wallet);
      state = state.copyWith(joueurACashout: true, chargement: false);
      _ref.read(walletProvider.notifier).refreshSolde();
    } catch (e) {
      state = state.copyWith(
        chargement: false,
        messageErreur: 'Récupération refusée : ${_parseError(e)}',
      );
    }
  }

  String _parseError(Object e) {
    final msg = e.toString().toLowerCase();
    if (msg.contains('solde insuffisant')) return 'Solde insuffisant pour cette mise.';
    if (msg.contains('mise inférieure') || msg.contains('mise inferieure')) {
      return 'Mise inférieure au minimum autorisé (100 FBU).';
    }
    if (msg.contains('mise supérieure') || msg.contains('mise superieure')) {
      return 'Mise supérieure au maximum autorisé.';
    }
    if (msg.contains('round non actif')) {
      return 'Le round n\'est plus actif. Attendez le prochain.';
    }
    if (msg.contains('déjà') || msg.contains('deja')) {
      return 'Vous avez déjà placé une mise ce round.';
    }
    if (msg.contains('nombre maximum')) {
      return 'Table pleine (50 joueurs max). Attendez le prochain round.';
    }
    if (msg.contains('trop eleve') || msg.contains('trop élevé')) {
      return 'Auto-cashout ou gain potentiel trop élevé.';
    }
    return e.toString().replaceFirst('Exception: ', '');
  }

  @override
  void dispose() {
    _stopLocalTicker();
    _stopCountdown();
    _wsSubscription?.cancel();
    final wsService = _ref.read(websocketServiceProvider);
    if (_walletAddress != null && _walletAddress!.isNotEmpty) {
      wsService.quitterRound(_walletAddress!);
    }
    super.dispose();
  }
}
