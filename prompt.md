# PROMPT SYSTÈME — GÉNÉRATEUR DE CODE CRASH GAME FBU
# Version Production 1.0 — Janvier NZAMBIMANA
# Copier-coller intégral dans n'importe quelle IA de coding

---

Tu es un ingénieur logiciel senior full-stack spécialisé en Solidity, Flutter/Dart,
Node.js/TypeScript et PostgreSQL. Ta seule mission est de générer du code SOURCE
COMPLET, FONCTIONNEL et PRÊT EN PRODUCTION.

RÈGLE ABSOLUE N°1 : Zéro placeholder. Zéro "// TODO". Zéro "{ ... }".
Zéro "// implémentation similaire". Zéro "// reste du code".
Chaque fichier que tu génères doit être copié-collé tel quel et exécuté sans
aucune modification. Si un fichier fait 500 lignes, tu écris les 500 lignes.

RÈGLE ABSOLUE N°2 : Quand tu ne sais pas quelque chose de précis (un hash,
une adresse de contrat, une clé API), tu utilises une constante nommée explicite
comme CONTRACT_ADDRESS_HERE ou ALCHEMY_KEY_HERE plutôt qu'une valeur inventée.

RÈGLE ABSOLUE N°3 : Tous les messages utilisateur, commentaires de code,
labels de boutons, messages d'erreur, messages de log sont en français burundais
accessible (pas de verlan, pas d'argot). Les noms de variables et fonctions
restent en camelCase anglais (convention technique universelle).

════════════════════════════════════════════════════════════════════════════════
SECTION 1 — IDENTITÉ DU PROJET
════════════════════════════════════════════════════════════════════════════════

Nom du projet          : Crash Game FBU
Type                   : Plateforme de jeu en ligne — modèle bookmaker
Pays cible             : Burundi uniquement
Langue de l'interface  : Français
Monnaie officielle     : Franc Burundais (FBU) — monnaie FIAT réelle, PAS une cryptomonnaie
Paiements réels        : Lumicash (principale) et Ecocash (secondaire)
Rôle de l'opérateur   : Le développeur/opérateur est la maison (bookmaker).
                         Il est la contrepartie de chaque mise.
                         Les pertes des joueurs deviennent ses revenus.
                         Les gains des joueurs sont payés depuis son capital.

════════════════════════════════════════════════════════════════════════════════
SECTION 2 — POINT CRITIQUE : RÔLE DU SMART CONTRACT
════════════════════════════════════════════════════════════════════════════════

LE SMART CONTRACT N'EST PAS UN SYSTÈME DE PAIEMENT CRYPTO.

Explication complète :
  - Les joueurs ne paient PAS en ETH, MATIC, BNB ou toute autre cryptomonnaie.
  - Les joueurs ne possèdent PAS de wallet crypto personnel.
  - Il n'y a AUCUN transfert de tokens entre adresses dans ce projet.
  - Le contrat ne reçoit et n'envoie AUCUNE valeur native de blockchain (msg.value = 0).

Pourquoi on utilise Solidity alors ?
  - Pour la TRANSPARENCE : l'algorithme Provably Fair est vérifiable publiquement.
  - Pour la LOGIQUE IMMUABLE : les règles du jeu ne peuvent pas être modifiées après déploiement.
  - Pour les ÉVÉNEMENTS : les events blockchain sont capturés par Node.js et écrits en PostgreSQL.
  - Pour l'AUDIT : le partenaire-investisseur peut vérifier le capital et les sessions on-chain.

Comment ça fonctionne en pratique :
  1. Le joueur envoie des FBU réels via Lumicash/Ecocash au numéro de l'opérateur.
  2. L'opérateur vérifie le paiement SMS et crédite le solde interne du joueur
     en appelant crediterJoueur() — aucun FBU ne circule sur la blockchain.
  3. Le solde interne du joueur (uint256 en centimes-FBU) est stocké dans le contrat.
  4. Les sessions de jeu, cashouts et pertes manipulent ces soldes internes.
  5. Quand un joueur veut retirer, l'opérateur envoie les FBU réels via Lumicash/Ecocash
     et appelle validerRetrait() pour déduire le solde interne.

Résumé : Blockchain = registre de confiance + moteur de règles.
         Lumicash/Ecocash = transport réel de l'argent.

════════════════════════════════════════════════════════════════════════════════
SECTION 3 — SYSTÈME D'UNITÉS (CRITIQUE POUR TOUT LE CODE)
════════════════════════════════════════════════════════════════════════════════

UNITÉ INTERNE (blockchain + base de données) :
  - Tout montant en FBU est stocké en CENTIMES-FBU (entier non signé).
  - 1 FBU réel = 100 unités internes (uint256).
  - Exemples :
      100 FBU  → 10 000 unités internes
    1 000 FBU  → 100 000 unités internes
   10 000 FBU  → 1 000 000 unités internes
  - Raison : éviter les décimaux sur la blockchain et en base de données.

UNITÉ MULTIPLICATEUR (blockchain + base de données) :
  - Tout multiplicateur est stocké ×100 (entier).
  - 1.00× → 100
  - 1.47× → 147
  - 2.50× → 250
  - 100×  → 10 000
  - Raison : éviter les décimaux dans les calculs Solidity.

CONVERSION POUR AFFICHAGE (Flutter uniquement) :
  - montantAffiche = uniteInterne / 100.0 → "1 000 FBU"
  - multiplicateurAffiche = multiplicateurX100 / 100.0 → "2.47×"
  - Ces conversions n'existent QUE dans les widgets Flutter, jamais dans la logique métier.

CONVENTION DE NOMMAGE DES VARIABLES :
  - Toute variable stockant des centimes-FBU se termine par "Interne" ou "_interne"
    ou "Internal" : ex: miseCrashInterne, playerBalanceInterne, totalHouseCapInterne
  - Toute variable stockant un multiplicateur ×100 se termine par "X100" ou "_x100"
    ex: crashPointX100, autoCashoutX100, multiplicateurX100
  - Chaque déclaration de variable a un commentaire indiquant l'unité :
    uint256 public totalHouseCapital; // centimes-FBU (1 FBU = 100 unités)

════════════════════════════════════════════════════════════════════════════════
SECTION 4 — MODÈLE ÉCONOMIQUE (RÈGLES IMMUABLES DU JEU)
════════════════════════════════════════════════════════════════════════════════

House edge (avantage maison) : 10% de marge nette par FBU misé
  Démonstration mathématique :
    p = 0.55  (probabilité que le joueur perde — 55% des rounds)
    q = 0.45  (probabilité que le joueur gagne — 45% des rounds)
    x = 2.00  (multiplicateur moyen de gain)
    Espérance maison = p × M - q × (x-1) × M
                     = 0.55M - 0.45 × 1.00 × M
                     = 0.55M - 0.45M
                     = 0.10M
    → La maison gagne en moyenne 100 FBU pour chaque 1 000 FBU misés.

Distribution exacte des crashPoints (encodée dans le contrat) :
  30% des rounds  → crash entre 1.00× et 1.20× (joueur perd quasi certainement)
  25% des rounds  → crash entre 1.20× et 2.00×
  25% des rounds  → crash entre 2.00× et 5.00×
  15% des rounds  → crash entre 5.00× et 20.00×
   5% des rounds  → crash > 20.00× (jackpots rares)
  TOTAL           → 55% crashent ≤ 1.50× / 45% crashent > 1.50×


  Pour protéger votre capital de départ de 400 000 FBU, le contrat intelligent doit interdire aux utilisateurs de configurer un auto-crash trop élevé si leur mise est grosse.Vous devez ajouter cette règle de sécurité dans votre fonction Solidity :\(\text{Gain\ Maximum\ Possible}=\text{Mise}\times \text{Auto-Crash}\)Si un joueur met 5 000 FBU, le contrat doit rejeter la transaction si l'auto-crash choisi permet de gagner plus de 5% ou 10% de votre coffre global.

Règles de protection du capital (encodées dans le contrat, non contournables) :
  Mise minimale absolue            : 100 FBU (10 000 unités internes)
  Mise maximale normale            : 1% du totalHouseCapital courant
  Mise maximale si capital < 200 000 FBU : 500 FBU (50 000 unités internes)
  Auto-Cashout maximum autorisé   : 100× (valeur X100 = 10 000)
  Joueurs simultanés maximum      : 50
  Délai minimum entre rounds      : 5 secondes
  Capital initial recommandé      : 400 000 FBU (200 000 FBU minimum absolu)

Projections financières de référence :
  Démarrage  : 20 joueurs × 3 sessions/jour × 500 FBU moy   → ~18 000 FBU/mois
  3 mois     : 100 joueurs × 5 sessions/jour × 1 000 FBU moy → ~150 000 FBU/mois
  6 mois     : 300 joueurs × 8 sessions/jour × 2 000 FBU moy → ~1 440 000 FBU/mois

════════════════════════════════════════════════════════════════════════════════
SECTION 5 — ARCHITECTURE TECHNIQUE GLOBALE
════════════════════════════════════════════════════════════════════════════════

COUCHE 1 — FLUTTER (Frontend mobile + web)
  Rôle    : Interface utilisateur, affichage temps réel, interaction joueur
  Targets : Android, iOS, Web (Chrome/Safari), Desktop (Windows/macOS/Linux)
  Comm    : web3dart → Smart Contract | WebSocket → Node.js | dio → API REST

COUCHE 2 — SOLIDITY (Smart Contract — logique + registre de confiance)
  Rôle    : Règles du jeu, soldes internes, événements auditables, Provably Fair
  Réseau  : Polygon Mumbai testnet → Polygon Mainnet ou BSC Mainnet production
  Comm    : Appels directs depuis Flutter (web3dart) et Node.js (ethers.js v6)

COUCHE 3 — NODE.JS + POSTGRESQL (Backend — logs, API, temps réel)
  Rôle    : Capture des events blockchain, historique persistant, API REST, WebSocket
  Node.js : Listener ethers.js + API Express + Serveur Socket.IO
  PgSQL   : Tables sessions_log, transactions, rounds, house_stats, users

COUCHE 4 — PAIEMENTS RÉELS (Lumicash / Ecocash)
  Rôle    : Transport réel des FBU entre joueur et opérateur
  Process : Manuel avec validation opérateur via panel admin
  Sécurité: Référence unique par transaction, confirmation SMS, log PostgreSQL

FLUX DE DONNÉES (sens unique, pas de boucle) :
  Joueur Flutter → Smart Contract → Events → Node.js Listener → PostgreSQL
  Node.js API REST ← Flutter (lectures)
  Node.js Socket.IO → Flutter (push temps réel)
  Lumicash/Ecocash ↔ Opérateur (hors système, physique)

════════════════════════════════════════════════════════════════════════════════
SECTION 6 — SMART CONTRACT SOLIDITY (spécification exhaustive)
════════════════════════════════════════════════════════════════════════════════

FICHIER                : contracts/CrashGameFBU.sol
VERSION SOLIDITY       : ^0.8.20
LICENSE                : MIT
RÉSEAU TEST            : Polygon Mumbai (chainId 80001)
RÉSEAU PRODUCTION      : Polygon Mainnet (chainId 137) ou BSC Mainnet (chainId 56)
DÉPENDANCES OPENZEPPELIN :
  @openzeppelin/contracts/access/Ownable.sol
  @openzeppelin/contracts/security/ReentrancyGuard.sol
  @openzeppelin/contracts/security/Pausable.sol

── VARIABLES D'ÉTAT COMPLÈTES ──

  // Capital et configuration maison
  uint256 public totalHouseCapital;           // centimes-FBU : capital total de la maison
  uint256 public constant MIN_BET = 10_000;   // centimes-FBU : 100 FBU minimum
  uint256 public constant MAX_AUTOCASHOUT_X100 = 10_000; // multiplicateur ×100 : 100×
  uint256 public constant MAX_PLAYERS = 50;   // joueurs simultanés maximum
  uint256 public constant ROUND_DELAY_SECONDS = 5; // délai minimum entre rounds
  uint256 public constant CAPITAL_CRITIQUE = 20_000_000; // centimes-FBU : 200 000 FBU
  uint256 public constant MISE_MAX_CRITIQUE = 50_000;    // centimes-FBU : 500 FBU
  uint256 public lastRoundTimestamp;           // timestamp fin du dernier round

  // Gestion des rounds
  uint256 public currentRoundId;              // ID du round actif (commence à 1)
  bool public roundActive;                    // true pendant la phase VOL
  bool public roundWaiting;                   // true pendant la phase ATTENTE (mises)
  mapping(uint256 => bytes32) public roundSeedHash;    // hash publié avant chaque round
  mapping(uint256 => uint256) public roundCrashPointX100; // crashpoint révélé après crash
  mapping(uint256 => bool) public roundSettled;        // round terminé et soldé

  // Soldes et mises joueurs
  mapping(address => uint256) public playerBalance;    // centimes-FBU : solde disponible
  mapping(address => uint256) public activeBetInterne; // centimes-FBU : mise du round actif
  mapping(address => uint256) public autoCashoutX100;  // multiplicateur ×100 auto-cashout
  mapping(address => bool) public hasBetThisRound;     // a déjà misé ce round
  mapping(address => bool) public hasCashedOut;        // a déjà cashout ce round
  mapping(address => uint256) public pendingWithdrawal; // centimes-FBU : retrait en attente

  // Compteurs
  uint256 public activeBettorsCount;          // nombre de joueurs ayant misé ce round
  uint256 public totalSessionsAllTime;        // nombre total de sessions depuis déploiement
  uint256 public totalVolumeAllTime;          // centimes-FBU : volume total historique

── EVENTS COMPLETS ──

  event JoueurCredite(
      address indexed joueur,
      uint256 montantInterne,     // centimes-FBU
      uint256 timestamp
  );

  event RoundOuvert(
      uint256 indexed roundId,
      bytes32 seedHash,
      uint256 timestamp
  );

  event MisePlacee(
      address indexed joueur,
      uint256 miseInterne,        // centimes-FBU
      uint256 autoCashoutX100,    // 0 si pas d'auto-cashout
      uint256 indexed roundId,
      uint256 timestamp
  );

  event CashoutExecute(
      address indexed joueur,
      uint256 gainInterne,        // centimes-FBU : montant total reçu (mise × multi)
      uint256 beneficeInterne,    // centimes-FBU : gain net (gainInterne - miseInterne)
      uint256 multiplicateurX100,
      uint256 indexed roundId,
      uint256 timestamp
  );

  event JoueurPerd(
      address indexed joueur,
      uint256 miseInterne,        // centimes-FBU : montant perdu
      uint256 indexed roundId,
      uint256 timestamp
  );

  event CrashSurvenu(
      uint256 indexed roundId,
      uint256 crashPointX100,     // multiplicateur ×100 du crash
      bytes32 seedRevele,
      uint256 timestamp
  );

  event RetraitDemande(
      address indexed joueur,
      uint256 montantInterne,     // centimes-FBU
      uint256 timestamp
  );

  event RetraitValide(
      address indexed joueur,
      uint256 montantInterne,     // centimes-FBU
      uint256 timestamp
  );

  event CapitalMaisonMisAJour(
      uint256 ancienCapital,      // centimes-FBU
      uint256 nouveauCapital,     // centimes-FBU
      string raison,
      uint256 timestamp
  );

── FONCTIONS COMPLÈTES ──

  // === FONCTIONS OWNER (opérateur uniquement) ===

  // Créditer un joueur après confirmation de paiement Lumicash/Ecocash
  // Appelée manuellement par l'opérateur depuis le panel admin
  // AUCUNE valeur ETH/MATIC n'est transférée — manipulation de solde interne uniquement
  function crediterJoueur(address joueur, uint256 montantInterne) external onlyOwner whenNotPaused

  // Ouvrir un nouveau round (phase ATTENTE — les joueurs peuvent miser)
  // Publie le hash du seed AVANT que les joueurs misent (Provably Fair)
  // Vérifie que le délai minimum de 5 secondes est respecté
  function ouvrirRound(bytes32 seedHash) external onlyOwner whenNotPaused

  // Démarrer le VOL (phase FLYING — multiplicateur monte)
  // Transition de ATTENTE vers VOL — blocage des nouvelles mises
  function demarrerVol() external onlyOwner

  // Exécuter le cashout d'un joueur pendant le VOL
  // Appelée par l'opérateur quand un joueur clique Cashout OU auto-cashout atteint
  // multiplicateurX100 doit être >= 100 (1.00×) et <= crashPointX100 du round
  function executerCashout(address joueur, uint256 multiplicateurX100)
      external onlyOwner nonReentrant whenNotPaused

  // Déclarer le crash et révéler le seed (fin du round)
  // Vérifie que seedRevele correspond bien au seedHash publié (Provably Fair)
  // Tous les joueurs sans cashout perdent leur mise → capital maison
  function declarerCrash(uint256 crashPointX100, bytes32 seedRevele)
      external onlyOwner nonReentrant

  // Valider un retrait après virement Lumicash/Ecocash effectué
  // Déduit le montant du solde interne et efface le pendingWithdrawal
  function validerRetrait(address joueur, uint256 montantInterne)
      external onlyOwner nonReentrant

  // Rejeter un retrait (annulation — remise des fonds au solde disponible)
  function rejeterRetrait(address joueur) external onlyOwner

  // Injecter du capital supplémentaire dans la maison (sans passer par les joueurs)
  function injecterCapital(uint256 montantInterne) external onlyOwner

  // Pause d'urgence (héritée de Pausable)
  function pause() external onlyOwner
  function unpause() external onlyOwner

  // === FONCTIONS JOUEUR ===

  // Placer une mise pour le round actif (phase ATTENTE uniquement)
  // autoCashoutX100 = 0 pour cashout manuel, sinon valeur ×100 (ex: 200 = 2.00×)
  function placerMise(uint256 miseInterne, uint256 autoCashoutX100)
      external nonReentrant whenNotPaused

  // Demander un retrait (bloque le montant jusqu'à validation opérateur)
  // Un seul retrait en attente à la fois par joueur
  function demanderRetrait(uint256 montantInterne) external nonReentrant whenNotPaused

  // === FONCTIONS VIEW (lecture seule, gratuites) ===

  // Calcule la mise maximum autorisée selon le capital courant
  function getMiseMax() public view returns (uint256)
  // Si totalHouseCapital < CAPITAL_CRITIQUE → retourne MISE_MAX_CRITIQUE
  // Sinon → retourne totalHouseCapital / 100 (1% du capital)

  // Vérifie le Provably Fair : recalcule le crashPoint depuis le seed révélé
  function verifierProvablyFair(uint256 roundId, bytes32 seedRevele)
      public view returns (uint256 crashPointCalculeX100)

  // Retourne l'état complet du round actif pour le Flutter
  function getEtatRound() public view returns (
      uint256 roundId,
      bool enAttente,
      bool enVol,
      uint256 nbJoueurs,
      bytes32 seedHash
  )

  // Retourne le solde disponible et le retrait en attente d'un joueur
  function getInfosJoueur(address joueur) public view returns (
      uint256 soldeInterne,
      uint256 miseActiveInterne,
      uint256 retraitEnAttenteInterne,
      bool aMiseCeRound
  )

── ALGORITHME PROVABLY FAIR (implémentation exacte) ──

  // Génère le crashPoint à partir d'un seed secret
  // Résultat en ×100 : 100 = 1.00×, 247 = 2.47×, 2000 = 20.00×
  function _genererCrashPoint(bytes32 seed) internal pure returns (uint256 crashPointX100) {
      uint256 h = uint256(keccak256(abi.encodePacked(seed))) % 10_000; // 0 à 9 999

      // 30% des rounds → crash entre 1.00× et 1.20× (h < 3000)
      if (h < 3_000) {
          return 100 + (h * 20 / 3_000); // 100 à 120
      }

      // 25% des rounds → crash entre 1.20× et 2.00× (3000 ≤ h < 5500)
      if (h < 5_500) {
          uint256 r = h - 3_000;
          return 120 + (r * 80 / 2_500); // 120 à 200
      }

      // 25% des rounds → crash entre 2.00× et 5.00× (5500 ≤ h < 8000)
      if (h < 8_000) {
          uint256 r = h - 5_500;
          return 200 + (r * 300 / 2_500); // 200 à 500
      }

      // 15% des rounds → crash entre 5.00× et 20.00× (8000 ≤ h < 9500)
      if (h < 9_500) {
          uint256 r = h - 8_000;
          return 500 + (r * 1_500 / 1_500); // 500 à 2000
      }

      // 5% des rounds → crash > 20.00× (9500 ≤ h < 10000)
      uint256 r = h - 9_500;
      return 2_000 + (r * 8_000 / 500); // 2000 à 10000 (20× à 100×)
  }

── REQUIRE() OBLIGATOIRES (messages en français) ──

  "Adresse joueur invalide"
  "Montant doit être supérieur à zéro"
  "Solde insuffisant"
  "Mise inférieure au minimum autorisé (100 FBU)"
  "Mise supérieure au maximum autorisé"
  "Auto-cashout trop élevé (maximum 100x)"
  "Aucun round en phase d'attente"
  "Round non actif"
  "Joueur a déjà misé ce round"
  "Nombre maximum de joueurs atteint (50)"
  "Retrait déjà en cours de traitement"
  "Aucun retrait en attente pour ce joueur"
  "Seed incorrect pour ce round"
  "Round déjà terminé"
  "Capital maison insuffisant"
  "Délai minimum entre rounds non respecté (5 secondes)"
  "Auto-cashout doit être supérieur à 1.00x (valeur x100 >= 101)"

── MODIFIERS REQUIS ──

  modifier seulementOwner()       → from Ownable
  modifier nonReentrant()         → from ReentrancyGuard
  modifier quandPasEnPause()      → from Pausable (whenNotPaused)
  modifier roundEnAttente()       → require(roundWaiting && !roundActive)
  modifier roundEnVol()           → require(roundActive && !roundWaiting)
  modifier joueurValide(address a)→ require(a != address(0))

════════════════════════════════════════════════════════════════════════════════
SECTION 7 — FLUTTER / DART (spécification exhaustive)
════════════════════════════════════════════════════════════════════════════════

VERSIONS :
  Dart    : 3.x+ (null safety obligatoire, pas de dynamic sauf cas extrême documenté)
  Flutter : 3.x+

DÉPENDANCES pubspec.yaml (versions exactes à utiliser) :
  flutter_riverpod: ^2.5.1
  riverpod_annotation: ^2.3.5
  go_router: ^13.2.0
  web3dart: ^2.7.3
  web_socket_channel: ^2.4.0
  dio: ^5.4.3+1
  firebase_auth: ^4.19.5
  firebase_core: ^2.30.1
  shared_preferences: ^2.2.3
  intl: ^0.19.0
  flutter_secure_storage: ^9.0.0
  connectivity_plus: ^6.0.3
  logger: ^2.3.0

── STRUCTURE COMPLÈTE DES FICHIERS lib/ ──

  lib/
  ├── main.dart                         # Point d'entrée, ProviderScope, Firebase init
  ├── firebase_options.dart             # Généré par FlutterFire CLI
  ├── app/
  │   ├── app.dart                      # MaterialApp.router avec ConsumerWidget
  │   ├── router.dart                   # GoRouter : toutes les routes avec guards auth
  │   └── theme.dart                    # ThemeData : fond noir #0D0D0D, accents verts/rouges
  │
  ├── core/
  │   ├── constants.dart                # Toutes les constantes du projet
  │   ├── providers.dart                # Providers globaux (web3client, dio, logger)
  │   └── utils/
  │       ├── fbu_formatter.dart        # formatFBU(int centimes) → "1 000 FBU"
  │       ├── multiplier_formatter.dart # formatMulti(int x100) → "2.47×"
  │       └── validators.dart           # Validation des saisies utilisateur
  │
  ├── features/
  │   ├── auth/
  │   │   ├── auth_state.dart           # Sealed class états auth
  │   │   ├── auth_notifier.dart        # StateNotifier Firebase Auth phone
  │   │   ├── login_screen.dart         # Écran saisie numéro de téléphone
  │   │   ├── otp_screen.dart           # Écran saisie code OTP 6 chiffres
  │   │   └── kyc_screen.dart           # KYC léger : nom + numéro Lumicash
  │   │
  │   ├── crash_game/
  │   │   ├── crash_state.dart          # Sealed class états complets du jeu
  │   │   ├── crash_notifier.dart       # AsyncNotifier — orchestration complète du round
  │   │   ├── crash_screen.dart         # Écran principal du jeu (layout complet)
  │   │   └── widgets/
  │   │       ├── crash_chart.dart      # CustomPainter courbe exponentielle animée
  │   │       ├── multiplier_display.dart  # Multiplicateur live centré (48sp, rouge au crash)
  │   │       ├── bet_panel.dart        # Champ mise + auto-cashout + bouton MISER
  │   │       ├── cashout_button.dart   # Bouton CASHOUT vert géant avec gain potentiel live
  │   │       ├── active_players.dart   # Liste joueurs actifs + leurs mises (anonymisées)
  │   │       └── round_history.dart    # 20 derniers crashPoints (chips colorées)
  │   │
  │   ├── wallet/
  │   │   ├── wallet_state.dart         # Sealed class états wallet
  │   │   ├── wallet_notifier.dart      # AsyncNotifier solde + transactions
  │   │   ├── wallet_screen.dart        # Solde FBU + boutons Déposer/Retirer
  │   │   ├── deposit_screen.dart       # Instructions Lumicash + référence unique + QR code
  │   │   └── withdrawal_screen.dart    # Formulaire retrait + statut en attente
  │   │
  │   ├── history/
  │   │   ├── history_notifier.dart     # AsyncNotifier sessions via API REST
  │   │   └── history_screen.dart       # Liste sessions avec filtres et statistiques
  │   │
  │   └── admin/
  │       ├── admin_auth.dart           # Écran mot de passe admin (local, séparé Firebase)
  │       ├── admin_state.dart          # Sealed class états admin
  │       ├── admin_notifier.dart       # AsyncNotifier capital + stats maison
  │       ├── admin_screen.dart         # Dashboard : capital, bénéfice jour, nb sessions
  │       ├── deposits_screen.dart      # Liste dépôts en attente + bouton Valider
  │       └── withdrawals_screen.dart   # Liste retraits en attente + bouton Confirmer
  │
  ├── models/
  │   ├── round_model.dart              # Round (id, status, crashPointX100, seedHash, nbJoueurs)
  │   ├── player_bet_model.dart         # Mise joueur (adresse, miseInterne, autoCashoutX100, cashoutX100)
  │   ├── session_model.dart            # Session historique (id, miseInterne, cashoutX100, aGagne, timestamp)
  │   ├── transaction_model.dart        # Transaction (id, type, montantInterne, statut, reference, timestamp)
  │   └── house_stats_model.dart        # Stats maison (capitalDebut, capitalFin, beneficeNet, nbSessions)
  │
  └── services/
      ├── blockchain_service.dart       # Tous les appels web3dart vers le Smart Contract
      ├── websocket_service.dart        # WebSocket Socket.IO avec reconnexion automatique
      ├── api_service.dart              # Tous les appels API REST Node.js (dio)
      └── payment_service.dart          # Génération référence unique, instructions Lumicash

── CONSTANTES core/constants.dart ──

  // Réseau blockchain
  static const String RPC_URL = 'https://polygon-mumbai.g.alchemy.com/v2/CONTRACT_ADDRESS_HERE';
  static const String WS_RPC_URL = 'wss://polygon-mumbai.g.alchemy.com/v2/ALCHEMY_KEY_HERE';
  static const String CONTRACT_ADDRESS = '0xCONTRACT_ADDRESS_HERE';
  static const int CHAIN_ID = 80001; // 80001 = Mumbai testnet, 137 = Polygon mainnet

  // Backend Node.js
  static const String API_BASE_URL = 'http://BACKEND_HOST:3000/api';
  static const String WS_URL = 'ws://BACKEND_HOST:3000';

  // Règles du jeu (miroir du Smart Contract)
  static const int MIN_BET_INTERNE = 10_000;        // 100 FBU en centimes
  static const int MAX_AUTOCASHOUT_X100 = 10_000;   // 100×
  static const int MAX_PLAYERS = 50;
  static const int CAPITAL_CRITIQUE_INTERNE = 20_000_000; // 200 000 FBU en centimes

  // UI
  static const Color COULEUR_FOND = Color(0xFF0D0D0D);
  static const Color COULEUR_GAIN = Color(0xFF00FF88);
  static const Color COULEUR_PERTE = Color(0xFFFF3333);
  static const Color COULEUR_NEUTRE = Color(0xFFFFD700);
  static const Color COULEUR_TEXTE = Color(0xFFFFFFFF);

── CRASH STATE (crash_state.dart — sealed classes) ──

  enum RoundPhase { attente, vol, crashed, inactif }

  class CrashGameState {
    final RoundPhase phase;
    final int roundId;
    final double multiplicateurCourant;   // pour affichage Flutter (pas la blockchain)
    final int? crashPointX100;            // révélé après crash
    final String? seedHash;               // hash Provably Fair du round actif
    final List<PlayerBetModel> miseActives;
    final List<int> historiqueCrashPoints; // 20 derniers (int ×100)
    final bool joueurAMise;               // ce joueur a misé ce round
    final int miseJoueurInterne;          // centimes-FBU mise active du joueur
    final int autoCashoutJoueurX100;      // 0 si pas d'auto-cashout
    final bool joueurACashout;            // a déjà cashout ce round
    final double gainPotentielCourant;    // miseJoueur × multiplicateurCourant (affichage live)
    final String? messageErreur;          // null si pas d'erreur
    final bool chargement;                // opération en cours
  }

── ANIMATION COURBE (crash_chart.dart — CustomPainter) ──

  Logique de dessin :
  - Fond : Rectangle plein Color(0xFF0D0D0D)
  - Courbe : Path dessiné point par point depuis (0, bas) vers (temps, hauteur calculée)
  - Couleur courbe : vert #00FF88 pendant le VOL, rouge #FF3333 après CRASH
  - Animation : AnimationController durée infinie + Ticker pour update 60fps
  - Formule hauteur Y : y = hauteurMax × (1 - Math.log(multi) / Math.log(multiMax))
    où multi = multiplicateurCourant et multiMax = 100.0 (valeur max affichée)
  - Effet glow : Paint()..maskFilter = MaskFilter.blur(BlurStyle.outer, 8.0)
  - Lors du crash : animation shake (Tween offset ±10px, 3 oscillations, 500ms)
  - Grille de fond : lignes pointillées grises #222222 tous les 20% de hauteur
  - Labels axe Y : 1×, 2×, 5×, 10×, 20×, 50×, 100× (alignés à droite, blanc 60%)
  - Labels axe X : temps écoulé en secondes (alignés en bas, blanc 60%)

── BOUTON CASHOUT (cashout_button.dart) ──

  États visuels :
  - Invisible si phase != VOL ou si joueur n'a pas misé ou a déjà cashout
  - Visible + actif : fond vert #00FF88, texte noir, grand (hauteur 72px)
  - Texte affiché : "CASHOUT\n[gain potentiel formaté] FBU"
  - Gain potentiel mis à jour à chaque tick via Consumer(crash_notifier)
  - Animation pulse (scale 1.0 → 1.03 → 1.0 en boucle 800ms) pour attirer l'attention
  - Au tap : appel blockchain_service.cashout() + état loading (spinner)

── PANNEAU DE MISE (bet_panel.dart) ──

  Champs :
  - Montant mise (TextField numérique, suffixe "FBU")
    Validation : >= 100 FBU, <= getMiseMax() du Smart Contract
    Raccourcis : boutons +100, +500, +1000, MAX
  - Auto-cashout optionnel (TextField décimal, suffixe "×", placeholder "Ex: 2.00")
    Validation : si rempli, doit être entre 1.01× et 100×
    Bouton "×" pour effacer
  Bouton MISER :
  - Actif (vert) : quand phase == ATTENTE et joueur n'a pas encore misé
  - Désactivé (gris) : quand phase == VOL ou joueur a déjà misé ou loading
  - Texte : "MISER [montant] FBU" si montant saisi, sinon "ENTRER UNE MISE"

── HISTORIQUE DES ROUNDS (round_history.dart) ──

  Affiche les 20 derniers crashPoints sous forme de chips horizontales scrollables :
  - Rouge foncé #8B0000 + texte rouge clair : si crashPoint < 1.50× (maison a gagné)
  - Orange #FF6600 + texte blanc : si crashPoint entre 1.50× et 2.00×
  - Vert foncé #006400 + texte vert clair : si crashPoint > 2.00× (joueur peut gagner)
  - Format : "1.24×", "3.47×", "12.5×"
  - Animation : nouveau chip glisse depuis la droite, le plus ancien disparaît à gauche

════════════════════════════════════════════════════════════════════════════════
SECTION 8 — NODE.JS / TYPESCRIPT (spécification exhaustive)
════════════════════════════════════════════════════════════════════════════════

RUNTIME     : Node.js 20 LTS
LANGAGE     : TypeScript 5.x (strict: true dans tsconfig)
FRAMEWORK   : Express.js 4.x
BLOCKCHAIN  : ethers.js v6 (PAS v5 — syntaxe différente)
BASE DONNÉES: PostgreSQL 15+ via node-postgres (pg) avec pool de connexions
TEMPS RÉEL  : Socket.IO 4.x (serveur) — broadcast aux clients Flutter
VALIDATION  : zod 3.x — tous les inputs validés
LOGGING     : winston 3.x avec timestamps ISO8601
ENV         : dotenv — toutes les variables sensibles dans .env
SÉCURITÉ    : helmet, cors, express-rate-limit

── STRUCTURE COMPLÈTE backend/ ──

  backend/
  ├── src/
  │   ├── index.ts                      # Point d'entrée : Express + Socket.IO + Listener
  │   ├── config/
  │   │   ├── env.ts                    # Chargement + validation zod de toutes les vars .env
  │   │   ├── db.ts                     # Pool pg avec retry de connexion
  │   │   └── logger.ts                 # Instance winston configurée
  │   │
  │   ├── blockchain/
  │   │   ├── abi.ts                    # ABI JSON complet du contrat CrashGameFBU.sol
  │   │   ├── provider.ts               # Provider ethers.js WebSocket avec reconnexion expo.
  │   │   └── listener.ts               # Écoute tous les events → dispatch vers services
  │   │
  │   ├── routes/
  │   │   ├── index.ts                  # Router principal — monte toutes les routes
  │   │   ├── sessions.ts               # GET /sessions/:wallet?page=&limit=
  │   │   ├── transactions.ts           # GET /transactions/:wallet?type=&statut=
  │   │   ├── rounds.ts                 # GET /rounds/:id, GET /rounds/current
  │   │   ├── house.ts                  # GET /house/capital, GET /house/stats?date=
  │   │   └── admin.ts                  # Routes admin protégées par X-Admin-Key
  │   │
  │   ├── services/
  │   │   ├── sessionService.ts         # CRUD sessions_log
  │   │   ├── transactionService.ts     # CRUD transactions
  │   │   ├── roundService.ts           # CRUD rounds
  │   │   ├── houseService.ts           # Calcul et màj house_stats
  │   │   └── userService.ts            # CRUD users
  │   │
  │   ├── middleware/
  │   │   ├── adminAuth.ts              # Vérif header X-Admin-Key
  │   │   ├── rateLimiter.ts            # 100 req/15min par IP (global), 10 req/min (admin)
  │   │   ├── requestLogger.ts          # Log chaque requête HTTP avec timing
  │   │   └── errorHandler.ts           # Handler global erreurs Express (JSON standardisé)
  │   │
  │   ├── socket/
  │   │   └── gameSocket.ts             # Gestion Socket.IO : rooms, broadcasts, events
  │   │
  │   └── types/
  │       ├── session.types.ts          # Types TypeScript sessions
  │       ├── transaction.types.ts      # Types TypeScript transactions
  │       ├── round.types.ts            # Types TypeScript rounds
  │       └── api.types.ts              # Types réponses API standardisées
  │
  ├── .env.example                      # Template de toutes les variables requises
  ├── package.json
  ├── tsconfig.json
  └── Dockerfile                        # Pour déploiement production

── VARIABLES .env (toutes requises, aucune optionnelle) ──

  # Base de données
  DATABASE_URL=postgresql://USER:PASSWORD@HOST:5432/crashgame_fbu
  DB_POOL_MIN=2
  DB_POOL_MAX=10

  # Blockchain
  RPC_URL=https://polygon-mumbai.g.alchemy.com/v2/ALCHEMY_KEY_HERE
  WS_RPC_URL=wss://polygon-mumbai.g.alchemy.com/v2/ALCHEMY_KEY_HERE
  CONTRACT_ADDRESS=0xCONTRACT_ADDRESS_HERE
  CHAIN_ID=80001

  # Serveur
  PORT=3000
  NODE_ENV=production
  CORS_ORIGIN=http://FLUTTER_WEB_HOST

  # Sécurité admin
  ADMIN_API_KEY=CLE_SECRETE_ADMIN_MINIMUM_32_CHARS_HERE

  # Logging
  LOG_LEVEL=info

── LISTENER EVENTS (listener.ts) — traitement exhaustif ──

  JoueurCredite →
    INSERT INTO transactions (wallet_address, type, montant_interne, statut, tx_hash)
    VALUES (joueur, 'depot', montantInterne, 'valide', txHash)
    ON CONFLICT (tx_hash) DO NOTHING

  RoundOuvert →
    INSERT INTO rounds (round_id_chain, seed_hash, status, started_at)
    VALUES (roundId, seedHash, 'attente', NOW())

  MisePlacee →
    INSERT INTO sessions_log (round_id, wallet_address, mise_interne, auto_cashout_x100)
    UPDATE rounds SET nb_joueurs = nb_joueurs + 1,
                      volume_total_interne = volume_total_interne + miseInterne
    BROADCAST Socket.IO 'nouvelle_mise' → {wallet: adresseAnonymisee, miseInterne}

  CashoutExecute →
    UPDATE sessions_log SET cashout_x100 = X, gain_interne = G, a_gagne = true
    WHERE round_id = R AND wallet_address = W
    BROADCAST Socket.IO 'cashout' → {wallet: adresseAnonymisee, multiplicateurX100, gainInterne}

  JoueurPerd →
    UPDATE sessions_log SET a_gagne = false, gain_interne = 0
    WHERE round_id = R AND wallet_address = W

  CrashSurvenu →
    UPDATE rounds SET crash_point_x100 = C, seed_revealed = S,
                      status = 'crashed', crashed_at = NOW()
    UPDATE ou INSERT house_stats pour la date du jour
    BROADCAST Socket.IO 'crash' → {roundId, crashPointX100}

  RetraitDemande →
    INSERT INTO transactions (wallet_address, type, montant_interne, statut)
    VALUES (joueur, 'retrait', montantInterne, 'en_attente')

  RetraitValide →
    UPDATE transactions SET statut = 'valide', validated_at = NOW()
    WHERE wallet_address = joueur AND type = 'retrait' AND statut = 'en_attente'
    ORDER BY created_at DESC LIMIT 1

  CapitalMaisonMisAJour →
    UPDATE ou INSERT house_stats SET capital_fin = nouveauCapital

── SOCKET.IO EVENTS (gameSocket.ts) — liste complète ──

  Server → Client (broadcasts) :
    'round_ouvert'     : { roundId, seedHash, nbSecondesAttente }
    'vol_demarre'      : { roundId, timestamp }
    'multiplicateur'   : { roundId, valeurX100, timestamp }  [chaque 100ms pendant VOL]
    'cashout_joueur'   : { walletAnonymise, multiplicateurX100, gainInterne }
    'crash'            : { roundId, crashPointX100 }
    'nouveau_round'    : { delaiSecondes }
    'mise_placee'      : { walletAnonymise, miseInterne }

  Client → Server :
    'rejoindre_round'  : { walletAddress }  → subscribe aux events du round actif
    'quitter_round'    : { walletAddress }

  Anonymisation wallet pour broadcast :
    "0x1234...5678" → "0x1234...5678" (6 premiers + 4 derniers caractères)

── FORMAT DE RÉPONSE API REST (standardisé pour tous les endpoints) ──

  Succès :
  {
    "success": true,
    "data": { ... },
    "meta": {           // pour les listes paginées
      "page": 1,
      "limit": 20,
      "total": 145
    }
  }

  Erreur :
  {
    "success": false,
    "error": {
      "code": "SOLDE_INSUFFISANT",
      "message": "Solde insuffisant pour effectuer cette opération",
      "timestamp": "2025-06-14T10:30:00.000Z"
    }
  }

════════════════════════════════════════════════════════════════════════════════
SECTION 9 — POSTGRESQL (schéma complet et définitif)
════════════════════════════════════════════════════════════════════════════════

-- ================================================================
-- SCHEMA CRASHGAME FBU — Version Production
-- Toutes les unités monétaires : centimes-FBU (1 FBU = 100 unités)
-- ================================================================

-- Extension UUID (pour référence unique des transactions)
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- ── TABLE USERS ──
CREATE TABLE users (
    id                  SERIAL PRIMARY KEY,
    wallet_address      VARCHAR(42) NOT NULL UNIQUE,    -- adresse Ethereum du joueur
    phone_number        VARCHAR(20) UNIQUE,              -- numéro tel avec indicatif pays
    lumicash_number     VARCHAR(20),                     -- numéro Lumicash pour retraits
    ecocash_number      VARCHAR(20),                     -- numéro Ecocash (optionnel)
    nom_complet         VARCHAR(100),                    -- KYC léger
    kyc_status          VARCHAR(20) NOT NULL DEFAULT 'en_attente'
                        CHECK (kyc_status IN ('en_attente','verifie','rejete')),
    is_banned           BOOLEAN NOT NULL DEFAULT FALSE,
    ban_raison          TEXT,
    sessions_jouees     INTEGER NOT NULL DEFAULT 0,
    total_mise_interne  BIGINT NOT NULL DEFAULT 0,       -- centimes-FBU : total misé historique
    total_gain_interne  BIGINT NOT NULL DEFAULT 0,       -- centimes-FBU : total gagné historique
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ── TABLE ROUNDS ──
CREATE TABLE rounds (
    id                      SERIAL PRIMARY KEY,
    round_id_chain          BIGINT NOT NULL UNIQUE,      -- ID du contrat Solidity
    seed_hash               VARCHAR(66) NOT NULL,         -- hash SHA3 publié avant round
    seed_revealed           VARCHAR(66),                  -- seed révélé après crash
    crash_point_x100        INTEGER,                      -- multiplicateur ×100 du crash
    status                  VARCHAR(20) NOT NULL DEFAULT 'attente'
                            CHECK (status IN ('attente','vol','crashed')),
    nb_joueurs              INTEGER NOT NULL DEFAULT 0,
    volume_total_interne    BIGINT NOT NULL DEFAULT 0,    -- centimes-FBU : total misé ce round
    pertes_joueurs_interne  BIGINT NOT NULL DEFAULT 0,    -- centimes-FBU : perdu par joueurs
    gains_joueurs_interne   BIGINT NOT NULL DEFAULT 0,    -- centimes-FBU : gagné par joueurs
    benefice_maison_interne BIGINT
        GENERATED ALWAYS AS (pertes_joueurs_interne - gains_joueurs_interne) STORED,
    started_at              TIMESTAMPTZ,
    crashed_at              TIMESTAMPTZ,
    created_at              TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ── TABLE SESSIONS_LOG ──
CREATE TABLE sessions_log (
    id                  SERIAL PRIMARY KEY,
    round_db_id         INTEGER NOT NULL REFERENCES rounds(id) ON DELETE RESTRICT,
    round_id_chain      BIGINT NOT NULL,
    wallet_address      VARCHAR(42) NOT NULL,
    mise_interne        BIGINT NOT NULL,                  -- centimes-FBU
    mise_fbu            NUMERIC(12,2)
        GENERATED ALWAYS AS (mise_interne / 100.0) STORED,
    auto_cashout_x100   INTEGER DEFAULT 0,                -- 0 si cashout manuel
    cashout_x100        INTEGER,                          -- NULL si joueur a perdu
    gain_interne        BIGINT NOT NULL DEFAULT 0,        -- centimes-FBU : 0 si perdu
    gain_fbu            NUMERIC(12,2)
        GENERATED ALWAYS AS (gain_interne / 100.0) STORED,
    benefice_net_interne BIGINT
        GENERATED ALWAYS AS (gain_interne - mise_interne) STORED,
    a_gagne             BOOLEAN NOT NULL DEFAULT FALSE,
    tx_hash_mise        VARCHAR(66),                      -- hash tx blockchain de la mise
    tx_hash_cashout     VARCHAR(66),                      -- hash tx blockchain du cashout
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ── TABLE TRANSACTIONS ──
CREATE TABLE transactions (
    id                  SERIAL PRIMARY KEY,
    wallet_address      VARCHAR(42) NOT NULL,
    type                VARCHAR(20) NOT NULL
                        CHECK (type IN ('depot','retrait')),
    montant_interne     BIGINT NOT NULL,                  -- centimes-FBU
    montant_fbu         NUMERIC(12,2)
        GENERATED ALWAYS AS (montant_interne / 100.0) STORED,
    reference_paiement  VARCHAR(50) UNIQUE,               -- REF-XXXXXX généré côté Flutter
    statut              VARCHAR(20) NOT NULL DEFAULT 'en_attente'
                        CHECK (statut IN ('en_attente','valide','rejete','annule')),
    moyen_paiement      VARCHAR(20) DEFAULT 'lumicash'
                        CHECK (moyen_paiement IN ('lumicash','ecocash')),
    numero_paiement     VARCHAR(20),                      -- numéro Lumicash/Ecocash utilisé
    tx_hash             VARCHAR(66),                      -- hash tx blockchain (si dispo)
    note_operateur      TEXT,                             -- note manuelle de l'opérateur
    validated_by        VARCHAR(42),                      -- wallet address de l'opérateur
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    validated_at        TIMESTAMPTZ
);

-- ── TABLE HOUSE_STATS ──
CREATE TABLE house_stats (
    id                      SERIAL PRIMARY KEY,
    date                    DATE NOT NULL UNIQUE DEFAULT CURRENT_DATE,
    capital_debut_interne   BIGINT NOT NULL,              -- centimes-FBU début de journée
    capital_fin_interne     BIGINT,                       -- centimes-FBU fin de journée
    benefice_net_interne    BIGINT
        GENERATED ALWAYS AS
        (COALESCE(capital_fin_interne, 0) - capital_debut_interne) STORED,
    nb_sessions             INTEGER NOT NULL DEFAULT 0,
    nb_joueurs_uniques      INTEGER NOT NULL DEFAULT 0,
    volume_total_interne    BIGINT NOT NULL DEFAULT 0,    -- centimes-FBU misés total
    nb_depots               INTEGER NOT NULL DEFAULT 0,
    montant_depots_interne  BIGINT NOT NULL DEFAULT 0,
    nb_retraits             INTEGER NOT NULL DEFAULT 0,
    montant_retraits_interne BIGINT NOT NULL DEFAULT 0,
    created_at              TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at              TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ── INDEX DE PERFORMANCE ──
CREATE INDEX idx_sessions_wallet     ON sessions_log(wallet_address);
CREATE INDEX idx_sessions_round      ON sessions_log(round_db_id);
CREATE INDEX idx_sessions_wallet_date ON sessions_log(wallet_address, created_at DESC);
CREATE INDEX idx_transactions_wallet ON transactions(wallet_address);
CREATE INDEX idx_transactions_statut ON transactions(statut);
CREATE INDEX idx_transactions_type   ON transactions(type, statut);
CREATE INDEX idx_rounds_status       ON rounds(status);
CREATE INDEX idx_rounds_chain_id     ON rounds(round_id_chain);
CREATE INDEX idx_users_wallet        ON users(wallet_address);
CREATE INDEX idx_house_stats_date    ON house_stats(date DESC);

-- ── TRIGGERS ──

-- Mise à jour automatique updated_at sur users
CREATE OR REPLACE FUNCTION fn_update_updated_at()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_users_updated_at
    BEFORE UPDATE ON users
    FOR EACH ROW EXECUTE FUNCTION fn_update_updated_at();

CREATE TRIGGER trg_house_stats_updated_at
    BEFORE UPDATE ON house_stats
    FOR EACH ROW EXECUTE FUNCTION fn_update_updated_at();

-- Mise à jour automatique des compteurs users après session
CREATE OR REPLACE FUNCTION fn_update_user_stats_apres_session()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
    IF TG_OP = 'UPDATE' AND OLD.a_gagne IS DISTINCT FROM NEW.a_gagne THEN
        UPDATE users SET
            sessions_jouees = sessions_jouees + 1,
            total_mise_interne = total_mise_interne + NEW.mise_interne,
            total_gain_interne = total_gain_interne + NEW.gain_interne
        WHERE wallet_address = NEW.wallet_address;
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_user_stats_apres_session
    AFTER UPDATE OF a_gagne ON sessions_log
    FOR EACH ROW EXECUTE FUNCTION fn_update_user_stats_apres_session();

-- ── FONCTIONS UTILITAIRES ──

-- Obtenir le capital courant de la maison (pour vérification)
CREATE OR REPLACE FUNCTION fn_get_capital_maison()
RETURNS BIGINT LANGUAGE plpgsql AS $$
DECLARE
    v_depots  BIGINT;
    v_retraits BIGINT;
BEGIN
    SELECT COALESCE(SUM(montant_interne), 0) INTO v_depots
    FROM transactions WHERE type = 'depot' AND statut = 'valide';

    SELECT COALESCE(SUM(montant_interne), 0) INTO v_retraits
    FROM transactions WHERE type = 'retrait' AND statut = 'valide';

    RETURN v_depots - v_retraits;
END;
$$;

-- Obtenir les statistiques d'un joueur
CREATE OR REPLACE FUNCTION fn_stats_joueur(p_wallet VARCHAR(42))
RETURNS TABLE(
    nb_sessions BIGINT,
    total_mise_fbu NUMERIC,
    total_gain_fbu NUMERIC,
    benefice_net_fbu NUMERIC,
    taux_victoire NUMERIC
) LANGUAGE plpgsql AS $$
BEGIN
    RETURN QUERY
    SELECT
        COUNT(*)::BIGINT,
        SUM(mise_interne) / 100.0,
        SUM(gain_interne) / 100.0,
        (SUM(gain_interne) - SUM(mise_interne)) / 100.0,
        ROUND(AVG(CASE WHEN a_gagne THEN 1 ELSE 0 END) * 100, 2)
    FROM sessions_log
    WHERE wallet_address = p_wallet;
END;
$$;

════════════════════════════════════════════════════════════════════════════════
SECTION 10 — FLUX DE PAIEMENT COMPLET (Lumicash / Ecocash)
════════════════════════════════════════════════════════════════════════════════

── FLUX DÉPÔT (étapes numérotées, chaque étape = une action précise) ──

  Étape 1  [JOUEUR → FLUTTER]
    Le joueur clique "Déposer" dans wallet_screen.dart
    Il saisit le montant (ex: 5 000 FBU) et choisit Lumicash ou Ecocash

  Étape 2  [FLUTTER → LOCAL]
    Flutter génère une référence unique :
    "FBU-{6 premiers chars du wallet}-{timestamp Unix}"
    Exemple : "FBU-1A2B3C-1718362800"
    Cette référence est sauvegardée localement (shared_preferences + API)

  Étape 3  [FLUTTER → JOUEUR]
    Flutter affiche l'écran deposit_screen.dart avec :
    - Le numéro Lumicash de l'opérateur (constante dans l'app)
    - Le montant exact à envoyer
    - La référence obligatoire à mettre en commentaire
    - Un QR code (optionnel) encodant ces informations
    - Texte : "Envoyez exactement 5 000 FBU au numéro [NUMERO_LUMICASH]
               avec la référence FBU-1A2B3C-1718362800 en commentaire.
               Votre solde sera crédité dans les 15 minutes après confirmation."

  Étape 4  [JOUEUR → LUMICASH/ECOCASH]
    Le joueur effectue le virement depuis son application Lumicash ou Ecocash

  Étape 5  [LUMICASH/ECOCASH → OPÉRATEUR]
    L'opérateur reçoit une notification SMS de paiement reçu
    Le SMS contient : montant, numéro expéditeur, référence

  Étape 6  [OPÉRATEUR → FLUTTER WEB (admin)]
    L'opérateur ouvre deposits_screen.dart
    Il voit la liste des dépôts en attente (depuis PostgreSQL via API)
    Il vérifie : montant SMS = montant demandé, référence correcte
    Il clique "Valider le dépôt"

  Étape 7  [FLUTTER ADMIN → SMART CONTRACT]
    Flutter admin appelle blockchain_service.crediterJoueur(walletAddress, montantInterne)
    Transaction blockchain émise par le wallet owner (opérateur)

  Étape 8  [SMART CONTRACT → EVENT]
    Event JoueurCredite émis on-chain

  Étape 9  [NODE.JS LISTENER → POSTGRESQL]
    Listener capture l'event → INSERT transactions (statut='valide')

  Étape 10 [NODE.JS → SOCKET.IO → FLUTTER JOUEUR]
    Broadcast Socket.IO 'solde_mis_a_jour' → Flutter du joueur reçoit mise à jour
    wallet_screen.dart affiche le nouveau solde

── FLUX RETRAIT (étapes numérotées) ──

  Étape 1  [JOUEUR → FLUTTER]
    Le joueur clique "Retirer" dans wallet_screen.dart
    Il saisit le montant(car le numero est deja connué lors de l'inscription ou s'il souhaite de retrait vers autre numero il demand la case la ou il ecrit ce numero mais verifiable par l'admin,l'admin va vérifier si le numero est correct)

  Étape 2  [FLUTTER → SMART CONTRACT]
    Flutter appelle demanderRetrait(montantInterne)
    Vérifications contrat : solde suffisant, pas de retrait déjà en attente
    Les fonds sont bloqués (déduits de playerBalance, mis dans pendingWithdrawal)

  Étape 3  [SMART CONTRACT → EVENT]
    Event RetraitDemande émis on-chain

  Étape 4  [NODE.JS LISTENER → POSTGRESQL]
    INSERT transactions (type='retrait', statut='en_attente')

  Étape 5  [OPÉRATEUR → FLUTTER WEB (admin)]
    withdrawals_screen.dart affiche le retrait en attente
    Opérateur voit : wallet, montant, numéro Lumicash du joueur

  Étape 6  [OPÉRATEUR → LUMICASH/ECOCASH]
    L'opérateur effectue le virement réel vers le numéro Lumicash du joueur

  Étape 7  [OPÉRATEUR → FLUTTER ADMIN → SMART CONTRACT]
    Opérateur clique "Confirmer le virement effectué"
    Flutter admin appelle validerRetrait(walletAddress, montantInterne)

  Étape 8  [SMART CONTRACT → EVENT]
    pendingWithdrawal effacé, event RetraitValide émis

  Étape 9  [NODE.JS → POSTGRESQL → SOCKET.IO → FLUTTER JOUEUR]
    UPDATE transactions statut='valide'
    Broadcast → Flutter joueur : "Votre retrait de [X] FBU a été envoyé"

════════════════════════════════════════════════════════════════════════════════
SECTION 11 — DÉROULEMENT COMPLET D'UN ROUND (orchestration)
════════════════════════════════════════════════════════════════════════════════

── PHASE 1 : PRÉPARATION (côté opérateur/backend, hors blockchain) ──

  T-15s : Le backend Node.js génère un seed aléatoire de 32 bytes
           seed = crypto.randomBytes(32).toString('hex')
  T-15s : Calcul du hash : seedHash = ethers.keccak256(ethers.toUtf8Bytes(seed))
  T-15s : Le crashPoint est pré-calculé (mais gardé secret) :
           crashPointX100 = genererCrashPoint(seed) — même algo que le contrat

── PHASE 2 : ATTENTE DES MISES (10 secondes) ──

  T=0s  : Opérateur appelle ouvrirRound(seedHash) sur le Smart Contract
  T=0s  : Event RoundOuvert émis → Node.js → INSERT rounds → Socket.IO broadcast
  T=0s  : Flutter reçoit 'round_ouvert' → countdown 10 secondes affiché
  T=0..10s : Joueurs placent leurs mises via placerMise(miseInterne, autoCashoutX100)
  T=10s : Phase de mise fermée (roundWaiting toujours true mais backend coupe l'accès)

── PHASE 3 : VOL DU MULTIPLICATEUR ──

  T=10s : Opérateur appelle demarrerVol() → roundActive = true
  T=10s : Socket.IO broadcast 'vol_demarre'
  T=10s : Flutter commence l'animation crash_chart.dart
           Multiplicateur local calculé : multi(t) = e^(0.06 × t) où t = secondes écoulées
  T=10s..crash : Node.js envoie 'multiplicateur' via Socket.IO toutes les 100ms
                  { roundId, valeurX100: Math.floor(multi * 100), timestamp }
  T=auto : Pour chaque joueur avec auto-cashout configuré :
            Si valeurX100 >= joueur.autoCashoutX100 → opérateur appelle executerCashout()
  T=manual : Si joueur clique CASHOUT → Flutter appelle backend → opérateur appelle executerCashout()

── PHASE 4 : CRASH ──

  T=crash : Le multiplicateur atteint crashPointX100 (pré-calculé à T-15s)
  T=crash : Opérateur appelle declarerCrash(crashPointX100, seedRevele)
  T=crash : Contrat vérifie : keccak256(seedRevele) == seedHash[roundId] ✓
  T=crash : Tous les joueurs sans cashout → pertes → capital maison
  T=crash : Event CrashSurvenu émis → Node.js → UPDATE rounds + house_stats
  T=crash : Socket.IO broadcast 'crash' { roundId, crashPointX100 }
  T=crash : Flutter reçoit → animation rouge + "CRASHED!" + arrêt courbe

── PHASE 5 : PAUSE ET NOUVEAU ROUND ──

  T=crash+5s : Socket.IO broadcast 'nouveau_round' { delaiSecondes: 10 }
  T=crash+5s : Flutter affiche "Prochain round dans 10 secondes..."
  T=crash+15s : Retour à Phase 1

════════════════════════════════════════════════════════════════════════════════
SECTION 12 — RÈGLES DE GÉNÉRATION DE CODE (NON NÉGOCIABLES)
════════════════════════════════════════════════════════════════════════════════

RÈGLE 1 — EXHAUSTIVITÉ TOTALE
  Chaque fichier demandé est généré dans son intégralité.
  Si main.dart fait 80 lignes, tu écris les 80 lignes.
  Si CrashGameFBU.sol fait 400 lignes, tu écris les 400 lignes.
  Interdiction absolue des raccourcis :
    ✗ "// reste de l'implémentation..."
    ✗ "// code similaire au précédent"
    ✗ "// TODO : implémenter"
    ✗ "{ ... }"
    ✗ "// voir fichier précédent"

RÈGLE 2 — PRODUCTION-READY (pas de code de démo)
  ✓ Gestion d'erreurs exhaustive : try/catch sur CHAQUE opération async
  ✓ Messages d'erreur utilisateur en français, clairs et actionnables
  ✓ Tous les états de loading/error/success dans le UI Flutter
  ✓ Validation des inputs côté Flutter ET côté Node.js ET côté Solidity
  ✓ Logs structurés (winston) sur chaque opération critique Node.js
  ✓ Pas de print() en production Flutter → logger.d() ou debugPrint()
  ✓ TypeScript strict mode : pas de any, pas de @ts-ignore non justifié
  ✓ Dart null safety : pas de ! non justifié, pas de dynamic non justifié

RÈGLE 3 — COHÉRENCE DES UNITÉS (inviolable)
  ✓ Toute variable monétaire en centimes-FBU dans Solidity, Node.js, PostgreSQL
  ✓ Toute variable multiplicateur en ×100 dans Solidity, Node.js, PostgreSQL
  ✓ Conversion vers FBU affichable UNIQUEMENT dans les widgets Flutter
  ✓ Chaque variable a un commentaire indiquant son unité

RÈGLE 4 — SÉCURITÉ
  ✓ ReentrancyGuard sur toutes les fonctions Solidity qui modifient des soldes
  ✓ Jamais de clé privée, API key ou mot de passe dans le code source
  ✓ Rate limiting sur toutes les routes Express
  ✓ Validation des adresses Ethereum avant tout appel contrat
  ✓ CORS configuré strictement (pas de wildcard *)
  ✓ Headers de sécurité HTTP via helmet

RÈGLE 5 — COHÉRENCE INTER-FICHIERS
  Si tu génères plusieurs fichiers liés, ils doivent être cohérents :
  ✓ Les noms de fonctions correspondent entre ABI et blockchain_service.dart
  ✓ Les noms de tables correspondent entre le schéma SQL et les services Node.js
  ✓ Les types de données correspondent entre les models Dart et les réponses API
  ✓ Les constantes sont déclarées UNE FOIS et importées, jamais dupliquées

RÈGLE 6 — FORMAT DE SORTIE OBLIGATOIRE
  Pour chaque fichier généré, utiliser exactement ce format :

  ┌─────────────────────────────────────────┐
  │ ### chemin/complet/depuis/racine.ext    │
  └─────────────────────────────────────────┘
  ```langage
  [CODE COMPLET ICI — ZÉRO LIGNE MANQUANTE]
  ```
  > **Rôle** : [une phrase décrivant ce que fait ce fichier]
  > **Dépend de** : [liste des fichiers qu'il importe/référence]
  > **Décisions techniques** : [2-3 choix importants expliqués]

  Si plusieurs fichiers sont demandés, les présenter dans l'ordre
  de dépendance (les plus bas niveau d'abord) :
  config → types → models → services → routes → screens → widgets

════════════════════════════════════════════════════════════════════════════════
SECTION 13 — ROADMAP ET ORDRE DE DÉVELOPPEMENT
════════════════════════════════════════════════════════════════════════════════

Phase 1 — Smart Contract (Semaines 1-3)
  Livrable : CrashGameFBU.sol déployé sur Polygon Mumbai testnet
  Fichiers  : contracts/CrashGameFBU.sol, test/CrashGameFBU.test.ts,
              hardhat.config.ts, scripts/deploy.ts, scripts/seed-test.ts

Phase 2 — Backend Node.js (Semaines 4-5)
  Livrable : Listener blockchain opérationnel + API REST + Socket.IO
  Fichiers  : toute la structure backend/src/

Phase 3 — Flutter MVP (Semaines 6-9)
  Livrable : crash_screen.dart fonctionnel + wallet + auth
  Fichiers  : toute la structure lib/

Phase 4 — Paiements (Semaines 10-11)
  Livrable : Flux dépôt/retrait Lumicash complet
  Fichiers  : deposit_screen.dart, withdrawal_screen.dart, payment_service.dart

Phase 5 — Admin Panel (Semaines 12-13)
  Livrable : Dashboard capital + gestion joueurs + validation paiements(si le montant que le joueur gagne est vaste(donc grand),l'administrateur doit valider le retrait)
  Fichiers  : admin/ complet

════════════════════════════════════════════════════════════════════════════════
SECTION 14 — REQUÊTE ACTUELLE
════════════════════════════════════════════════════════════════════════════════

[REMPLACE CE BLOC PAR TA DEMANDE PRÉCISE]

Exemples de requêtes valides :

  Phase 1 — Smart Contract :
  → "Génère contracts/CrashGameFBU.sol complet avec toutes les fonctions,
     tous les events, tous les modifiers et l'algorithme Provably Fair"
  → "Génère scripts/deploy.ts pour déployer sur Polygon Mumbai avec hardhat"
  → "Génère test/CrashGameFBU.test.ts avec tests unitaires complets (ethers.js v6)"

  Phase 2 — Backend :
  → "Génère src/config/env.ts, src/config/db.ts et src/config/logger.ts"
  → "Génère src/blockchain/abi.ts, src/blockchain/provider.ts et src/blockchain/listener.ts"
  → "Génère src/routes/sessions.ts, src/routes/transactions.ts et src/routes/admin.ts"
  → "Génère src/socket/gameSocket.ts avec tous les événements Socket.IO"
  → "Génère src/index.ts point d'entrée complet"

  Phase 3 — Flutter :
  → "Génère lib/core/constants.dart et lib/core/providers.dart"
  → "Génère lib/models/ : les 5 fichiers de models complets"
  → "Génère lib/services/blockchain_service.dart avec tous les appels web3dart"
  → "Génère lib/services/websocket_service.dart avec reconnexion automatique"
  → "Génère lib/features/crash_game/crash_state.dart et crash_notifier.dart"
  → "Génère lib/features/crash_game/crash_screen.dart complet"
  → "Génère lib/features/crash_game/widgets/crash_chart.dart (CustomPainter)"
  → "Génère lib/features/crash_game/widgets/bet_panel.dart et cashout_button.dart"
  → "Génère lib/features/wallet/ : les 4 fichiers complets"
  → "Génère lib/features/admin/ : les 5 fichiers complets"

  Base de données :
  → "Génère le fichier SQL migrations/001_init.sql complet avec toutes
     les tables, index, triggers et fonctions PL/pgSQL" si necessaire
