// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import "@openzeppelin/contracts/utils/Pausable.sol";

/**
 * @title CrashGameFBU
 * @notice Registre de confiance + moteur de règles pour le Crash Game FBU (Burundi).
 *         Les FBU circulent via Lumicash/Ecocash hors blockchain.
 *         Ce contrat gère uniquement les soldes internes (centimes-FBU) et les règles du jeu.
 * @dev    Déployé sur Polygon Mumbai (test) → Polygon Mainnet ou BSC Mainnet (prod).
 *         Aucune valeur native ETH/MATIC n'est transférée (msg.value toujours == 0).
 */
contract CrashGameFBU is Ownable, ReentrancyGuard, Pausable {

    // ══════════════════════════════════════════════════════════════════════════
    //  CONSTANTES
    // ══════════════════════════════════════════════════════════════════════════

    /// @dev Mise minimale absolue : 100 FBU = 10 000 centimes-FBU
    uint256 public constant MIN_BET = 10_000;

    /// @dev Auto-cashout maximum autorisé : 100× (valeur ×100 = 10 000)
    uint256 public constant MAX_AUTOCASHOUT_X100 = 10_000;

    /// @dev Nombre maximum de joueurs simultanés par round
    uint256 public constant MAX_PLAYERS = 50;

    /// @dev Délai minimum entre deux rounds en secondes
    uint256 public constant ROUND_DELAY_SECONDS = 5;

    /// @dev Seuil capital critique : 200 000 FBU = 20 000 000 centimes-FBU
    uint256 public constant CAPITAL_CRITIQUE = 20_000_000;

    /// @dev Mise maximale quand capital critique : 500 FBU = 50 000 centimes-FBU
    uint256 public constant MISE_MAX_CRITIQUE = 50_000;

    /// @dev Gain max autorisé = 5% du capital maison (protection coffre)
    uint256 public constant GAIN_MAX_POURCENTAGE = 5; // 5%

    // ══════════════════════════════════════════════════════════════════════════
    //  VARIABLES D'ÉTAT — Capital et configuration maison
    // ══════════════════════════════════════════════════════════════════════════

    /// @notice Capital propre total de la maison (contrepartie bookmaker). Unité : centimes-FBU (1 FBU = 100 unités)
    uint256 public totalHouseCapital;

    /// @notice Timestamp de fin du dernier round (pour délai minimum)
    uint256 public lastRoundTimestamp;

    // ══════════════════════════════════════════════════════════════════════════
    //  VARIABLES D'ÉTAT — Gestion des rounds
    // ══════════════════════════════════════════════════════════════════════════

    /// @notice ID du round actif (commence à 1, incrémenté à chaque ouverture)
    uint256 public currentRoundId;

    /// @notice true pendant la phase VOL (multiplicateur monte, cashout possible)
    bool public roundActive;

    /// @notice true pendant la phase ATTENTE (mises acceptées)
    bool public roundWaiting;

    /// @notice Hash du seed publié AVANT chaque round (Provably Fair)
    mapping(uint256 => bytes32) public roundSeedHash;

    /// @notice CrashPoint révélé après crash. Unité : multiplicateur ×100
    mapping(uint256 => uint256) public roundCrashPointX100;

    /// @notice true si le round est terminé et tous les soldes soldés
    mapping(uint256 => bool) public roundSettled;

    // ══════════════════════════════════════════════════════════════════════════
    //  VARIABLES D'ÉTAT — Soldes et mises joueurs
    // ══════════════════════════════════════════════════════════════════════════

    /// @notice Solde disponible d'un joueur. Unité : centimes-FBU
    mapping(address => uint256) public playerBalance;

    /// @notice Mise du round actif d'un joueur. Unité : centimes-FBU
    mapping(address => uint256) public activeBetInterne;

    /// @notice Auto-cashout configuré par le joueur. Unité : multiplicateur ×100 (0 = manuel)
    mapping(address => uint256) public autoCashoutX100;

    /// @notice true si le joueur a misé dans le round actif
    mapping(address => bool) public hasBetThisRound;

    /// @notice true si le joueur a déjà cashout dans le round actif
    mapping(address => bool) public hasCashedOut;

    /// @notice Montant bloqué en attente de retrait. Unité : centimes-FBU
    mapping(address => uint256) public pendingWithdrawal;

    // ══════════════════════════════════════════════════════════════════════════
    //  VARIABLES D'ÉTAT — Compteurs globaux
    // ══════════════════════════════════════════════════════════════════════════

    /// @notice Nombre de joueurs ayant misé dans le round actif
    uint256 public activeBettorsCount;

    /// @notice Nombre total de sessions depuis le déploiement
    uint256 public totalSessionsAllTime;

    /// @notice Volume total misé depuis le déploiement. Unité : centimes-FBU
    uint256 public totalVolumeAllTime;

    /// @notice Liste des adresses ayant misé dans le round actif (pour reset)
    address[] private _activeBettors;

    // ══════════════════════════════════════════════════════════════════════════
    //  EVENTS
    // ══════════════════════════════════════════════════════════════════════════

    event JoueurCredite(
        address indexed joueur,
        uint256 montantInterne,  // centimes-FBU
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
        uint256 autoCashoutX100_,   // 0 si cashout manuel
        uint256 indexed roundId,
        uint256 timestamp
    );

    event CashoutExecute(
        address indexed joueur,
        uint256 gainInterne,        // centimes-FBU : montant total reçu (mise × multi)
        uint256 beneficeInterne,    // centimes-FBU : gain net (gainInterne - miseInterne)
        uint256 multiplicateurX100, // multiplicateur ×100 au moment du cashout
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

    event RoundAnnule(uint256 indexed roundId, uint256 timestamp);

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

    event RetraitRejete(
        address indexed joueur,
        uint256 montantRestitueInterne, // centimes-FBU remis au solde
        uint256 timestamp
    );

    event CapitalMaisonMisAJour(
        uint256 ancienCapital,      // centimes-FBU
        uint256 nouveauCapital,     // centimes-FBU
        string raison,
        uint256 timestamp
    );

    // ══════════════════════════════════════════════════════════════════════════
    //  MODIFIERS
    // ══════════════════════════════════════════════════════════════════════════

    /// @dev Round doit être en phase ATTENTE (mises acceptées)
    modifier roundEnAttente() {
        require(roundWaiting && !roundActive, "Aucun round en phase d'attente");
        _;
    }

    /// @dev Round doit être en phase VOL (multiplicateur monte)
    modifier roundEnVol() {
        require(roundActive && !roundWaiting, "Round non actif");
        _;
    }

    /// @dev Adresse non nulle
    modifier joueurValide(address a) {
        require(a != address(0), "Adresse joueur invalide");
        _;
    }

    // ══════════════════════════════════════════════════════════════════════════
    //  CONSTRUCTEUR
    // ══════════════════════════════════════════════════════════════════════════

    /**
     * @param capitalInitialInterne Capital initial de la maison en centimes-FBU.
     *                              Recommandé : 40 000 000 (= 400 000 FBU).
     *                              Minimum absolu : 20 000 000 (= 200 000 FBU).
     */
    constructor(uint256 capitalInitialInterne) Ownable(msg.sender) {
        require(
            capitalInitialInterne >= CAPITAL_CRITIQUE,
            "Capital initial insuffisant (minimum 200 000 FBU)"
        );
        totalHouseCapital = capitalInitialInterne;
        currentRoundId = 0;
        lastRoundTimestamp = 0;

        emit CapitalMaisonMisAJour(
            0,
            capitalInitialInterne,
            "Initialisation du capital maison",
            block.timestamp
        );
    }

    // ══════════════════════════════════════════════════════════════════════════
    //  FONCTIONS OWNER — Gestion du capital et dépôts
    // ══════════════════════════════════════════════════════════════════════════

    /**
     * @notice Crédite le solde interne d'un joueur après confirmation Lumicash/Ecocash.
     * @dev    Appelée manuellement par l'opérateur depuis le panel admin ou backend.
     *         Aucune valeur ETH/MATIC n'est transférée.
     *         Le dépôt appartient au joueur (passif) et ne modifie pas le capital propre maison.
     * @param joueur          Adresse Ethereum du joueur à créditer
     * @param montantInterne  Montant en centimes-FBU (100 FBU = 10 000 unités)
     */
    function crediterJoueur(
        address joueur,
        uint256 montantInterne
    )
        external
        onlyOwner
        whenNotPaused
        joueurValide(joueur)
    {
        require(montantInterne > 0, "Montant doit etre superieur a zero");

        playerBalance[joueur] += montantInterne;

        emit JoueurCredite(joueur, montantInterne, block.timestamp);
    }

    /**
     * @notice Injecte du capital supplémentaire depuis l'opérateur (sans passer par un joueur).
     * @param montantInterne  Montant en centimes-FBU
     */
    function injecterCapital(uint256 montantInterne) external onlyOwner {
        require(montantInterne > 0, "Montant doit etre superieur a zero");

        uint256 ancienCapital = totalHouseCapital;
        totalHouseCapital += montantInterne;

        emit CapitalMaisonMisAJour(
            ancienCapital,
            totalHouseCapital,
            "Injection capital operateur",
            block.timestamp
        );
    }

    // ══════════════════════════════════════════════════════════════════════════
    //  FONCTIONS OWNER — Cycle de jeu
    // ══════════════════════════════════════════════════════════════════════════

    /**
     * @notice Ouvre un nouveau round (phase ATTENTE — les joueurs peuvent miser).
     * @dev    Réinitialise proprement les états du round précédent pour tous ses participants.
     *         Publie le seedHash AVANT que les joueurs misent (Provably Fair).
     *         Le délai minimum de ROUND_DELAY_SECONDS doit être respecté.
     * @param seedHash  Hash keccak256 du seed secret pré-calculé côté backend
     */
    function ouvrirRound(bytes32 seedHash) external onlyOwner whenNotPaused {
        require(!roundWaiting && !roundActive, "Un round est deja en cours");
        require(
            lastRoundTimestamp == 0 ||
                block.timestamp >= lastRoundTimestamp + ROUND_DELAY_SECONDS,
            "Delai minimum entre rounds non respecte (5 secondes)"
        );
        require(seedHash != bytes32(0), "Seed hash invalide");

        // Réinitialisation complète des états des parieurs du round précédent
        uint256 prevCount = _activeBettors.length;
        for (uint256 i = 0; i < prevCount; i++) {
            address prev = _activeBettors[i];
            hasBetThisRound[prev] = false;
            hasCashedOut[prev] = false;
            autoCashoutX100[prev] = 0;
            activeBetInterne[prev] = 0;
        }
        delete _activeBettors;

        currentRoundId += 1;
        roundWaiting = true;
        roundActive = false;
        activeBettorsCount = 0;

        roundSeedHash[currentRoundId] = seedHash;

        emit RoundOuvert(currentRoundId, seedHash, block.timestamp);
    }

    /**
     * @notice Démarre le VOL (phase FLYING — multiplicateur monte).
     * @dev    Transition de ATTENTE → VOL. Bloque les nouvelles mises.
     */
    function demarrerVol() external onlyOwner roundEnAttente {
        roundWaiting = false;
        roundActive = true;
    }

    /**
     * @notice Exécute le cashout d'un joueur pendant le VOL.
     * @dev    Appelée par l'opérateur quand le joueur clique Cashout OU quand
     *         l'auto-cashout est atteint.
     * @param joueur             Adresse du joueur
     * @param multiplicateurX100 Multiplicateur au moment du cashout (valeur ×100)
     */
    function executerCashout(
        address joueur,
        uint256 multiplicateurX100
    )
        external
        onlyOwner
        nonReentrant
        whenNotPaused
        roundEnVol
        joueurValide(joueur)
    {
        require(hasBetThisRound[joueur], "Ce joueur n'a pas mise ce round");
        require(!hasCashedOut[joueur], "Ce joueur a deja fait cashout ce round");
        require(multiplicateurX100 >= 100, "Multiplicateur doit etre superieur a 1.00x");
        require(multiplicateurX100 <= MAX_AUTOCASHOUT_X100, "Multiplicateur trop eleve (maximum 100x)");
        require(activeBetInterne[joueur] > 0, "Aucune mise active pour ce joueur");

        uint256 miseInterne = activeBetInterne[joueur];

        // Calcul du gain total : mise × multiplicateur / 100
        uint256 gainInterne = (miseInterne * multiplicateurX100) / 100;
        uint256 beneficeInterne = gainInterne - miseInterne;

        // Vérification que le capital propre de la maison couvre le bénéfice du joueur
        require(totalHouseCapital >= beneficeInterne, "Capital maison insuffisant");

        // Mise à jour des états du joueur
        hasCashedOut[joueur] = true;
        activeBetInterne[joueur] = 0;
        playerBalance[joueur] += gainInterne;

        // Déduction du bénéfice payé par le capital maison
        if (beneficeInterne > 0) {
            uint256 ancienCapital = totalHouseCapital;
            totalHouseCapital -= beneficeInterne;

            emit CapitalMaisonMisAJour(
                ancienCapital,
                totalHouseCapital,
                "Cashout joueur",
                block.timestamp
            );
        }

        emit CashoutExecute(
            joueur,
            gainInterne,
            beneficeInterne,
            multiplicateurX100,
            currentRoundId,
            block.timestamp
        );
    }

    /**
     * @notice Déclare le crash et révèle le seed (fin du round).
     * @dev    Vérifie que seedRevele correspond au seedHash publié ET que crashPointX100_
     *         correspond exactement à _genererCrashPoint(seedRevele) (Provably Fair).
     *         Tous les joueurs sans cashout perdent leur mise → créditée au capital maison.
     * @param crashPointX100_  CrashPoint révélé en multiplicateur ×100
     * @param seedRevele       Seed secret révélé (doit correspondre au hash publié)
     */
    function declarerCrash(
        uint256 crashPointX100_,
        bytes32 seedRevele
    )
        external
        onlyOwner
        nonReentrant
        roundEnVol
    {
        require(!roundSettled[currentRoundId], "Round deja termine");
        require(
            keccak256(abi.encodePacked(seedRevele)) == roundSeedHash[currentRoundId],
            "Seed incorrect pour ce round"
        );
        require(crashPointX100_ >= 100, "CrashPoint doit etre superieur a 1.00x");
        require(
            _genererCrashPoint(seedRevele) == crashPointX100_,
            "CrashPoint ne correspond pas au seed revele"
        );

        // Stockage du crashPoint révélé
        roundCrashPointX100[currentRoundId] = crashPointX100_;

        // Traitement des joueurs qui n'ont pas cashout → ils perdent leur mise
        uint256 pertesTotalesInterne = 0;
        uint256 nbParieursCount = _activeBettors.length;

        for (uint256 i = 0; i < nbParieursCount; i++) {
            address joueur = _activeBettors[i];

            if (hasBetThisRound[joueur] && !hasCashedOut[joueur]) {
                uint256 miseInterne = activeBetInterne[joueur];
                if (miseInterne > 0) {
                    pertesTotalesInterne += miseInterne;
                    activeBetInterne[joueur] = 0;

                    emit JoueurPerd(
                        joueur,
                        miseInterne,
                        currentRoundId,
                        block.timestamp
                    );
                }
            }
        }

        // Les pertes des joueurs rejoignent le capital propre de la maison
        if (pertesTotalesInterne > 0) {
            uint256 ancienCapital = totalHouseCapital;
            totalHouseCapital += pertesTotalesInterne;

            emit CapitalMaisonMisAJour(
                ancienCapital,
                totalHouseCapital,
                "Pertes joueurs round",
                block.timestamp
            );
        }

        // Marquer le round comme terminé
        roundSettled[currentRoundId] = true;
        roundActive = false;
        roundWaiting = false;
        lastRoundTimestamp = block.timestamp;

        // Mise à jour des statistiques globales
        totalSessionsAllTime += nbParieursCount;

        emit CrashSurvenu(
            currentRoundId,
            crashPointX100_,
            seedRevele,
            block.timestamp
        );
    }

    /**
     * @notice Annule le round en cours et rembourse les mises non encaissées.
     *         Issue de secours si le seed est perdu ou le vol interrompu.
     */
    function annulerRound() external onlyOwner nonReentrant {
        require(roundWaiting || roundActive, "Aucun round a annuler");

        uint256 n = _activeBettors.length;
        for (uint256 i = 0; i < n; i++) {
            address joueur = _activeBettors[i];
            uint256 mise = activeBetInterne[joueur];
            if (mise > 0) {
                activeBetInterne[joueur] = 0;
                playerBalance[joueur] += mise;
            }
        }

        roundSettled[currentRoundId] = true;
        roundWaiting = false;
        roundActive = false;
        lastRoundTimestamp = block.timestamp;

        emit RoundAnnule(currentRoundId, block.timestamp);
    }

    /**
     * @notice Valide un retrait après virement Lumicash/Ecocash effectué.
     * @dev    Efface pendingWithdrawal. Ne modifie pas totalHouseCapital car le solde
     *         retiré provient du solde propre du joueur (déjà isolé de totalHouseCapital).
     * @param joueur         Adresse du joueur
     * @param montantInterne Montant validé en centimes-FBU
     */
    function validerRetrait(
        address joueur,
        uint256 montantInterne
    )
        external
        onlyOwner
        nonReentrant
        joueurValide(joueur)
    {
        require(pendingWithdrawal[joueur] > 0, "Aucun retrait en attente pour ce joueur");
        require(
            pendingWithdrawal[joueur] == montantInterne,
            "Montant retrait ne correspond pas"
        );

        pendingWithdrawal[joueur] = 0;

        emit RetraitValide(joueur, montantInterne, block.timestamp);
    }

    /**
     * @notice Rejette un retrait et restitue les fonds au solde du joueur.
     * @param joueur Adresse du joueur
     */
    function rejeterRetrait(address joueur)
        external
        onlyOwner
        nonReentrant
        joueurValide(joueur)
    {
        require(pendingWithdrawal[joueur] > 0, "Aucun retrait en attente pour ce joueur");

        uint256 montantRestitue = pendingWithdrawal[joueur];
        pendingWithdrawal[joueur] = 0;
        playerBalance[joueur] += montantRestitue;

        emit RetraitRejete(joueur, montantRestitue, block.timestamp);
    }

    /**
     * @notice Pause d'urgence — bloque toutes les opérations whenNotPaused.
     */
    function pause() external onlyOwner {
        _pause();
    }

    /**
     * @notice Reprend les opérations après une pause.
     */
    function unpause() external onlyOwner {
        _unpause();
    }

    // ══════════════════════════════════════════════════════════════════════════
    //  FONCTIONS JOUEUR (directes et relayées par l'opérateur)
    // ══════════════════════════════════════════════════════════════════════════

    /**
     * @notice Place une mise pour le round actif (phase ATTENTE uniquement) par le joueur lui-même.
     * @param miseInterne      Montant de la mise en centimes-FBU
     * @param autoCashoutX100_ Multiplicateur auto-cashout ×100 (0 = manuel, min 101 sinon)
     */
    function placerMise(
        uint256 miseInterne,
        uint256 autoCashoutX100_
    )
        external
        nonReentrant
        whenNotPaused
        roundEnAttente
    {
        _placerMise(msg.sender, miseInterne, autoCashoutX100_);
    }

    /**
     * @notice Place une mise au nom d'un joueur sans wallet crypto (relais opérateur).
     * @param joueur           Adresse interne du joueur
     * @param miseInterne      Montant de la mise en centimes-FBU
     * @param autoCashoutX100_ Multiplicateur auto-cashout ×100 (0 = manuel, min 101 sinon)
     */
    function placerMisePour(
        address joueur,
        uint256 miseInterne,
        uint256 autoCashoutX100_
    )
        external
        onlyOwner
        nonReentrant
        whenNotPaused
        roundEnAttente
        joueurValide(joueur)
    {
        _placerMise(joueur, miseInterne, autoCashoutX100_);
    }

    function _placerMise(
        address joueur,
        uint256 miseInterne,
        uint256 autoCashoutX100_
    ) internal {
        require(!hasBetThisRound[joueur], "Joueur a deja mise ce round");
        require(activeBettorsCount < MAX_PLAYERS, "Nombre maximum de joueurs atteint (50)");
        require(miseInterne >= MIN_BET, "Mise inferieure au minimum autorise (100 FBU)");
        require(playerBalance[joueur] >= miseInterne, "Solde insuffisant");

        // Validation mise maximale
        uint256 miseMax = getMiseMax();
        require(miseInterne <= miseMax, "Mise superieure au maximum autorise");

        // Validation auto-cashout + protection coffre 5%
        if (autoCashoutX100_ > 0) {
            require(
                autoCashoutX100_ >= 101,
                "Auto-cashout doit etre superieur a 1.00x (valeur x100 >= 101)"
            );
            require(
                autoCashoutX100_ <= MAX_AUTOCASHOUT_X100,
                "Auto-cashout trop eleve (maximum 100x)"
            );

            // Protection coffre : gain potentiel net max <= 5% du capital maison
            uint256 gainPotentielMax = (miseInterne * autoCashoutX100_) / 100;
            uint256 limiteGainInterne = (totalHouseCapital * GAIN_MAX_POURCENTAGE) / 100;
            require(
                gainPotentielMax <= limiteGainInterne,
                "Gain potentiel trop eleve - reduit ta mise ou ton auto-cashout"
            );
        }

        // Déduction de la mise du solde joueur
        playerBalance[joueur] -= miseInterne;

        // Enregistrement de la mise
        activeBetInterne[joueur] = miseInterne;
        autoCashoutX100[joueur] = autoCashoutX100_;
        hasBetThisRound[joueur] = true;
        hasCashedOut[joueur] = false;
        activeBettorsCount += 1;
        totalVolumeAllTime += miseInterne;

        // Ajout à la liste des parieurs du round actif
        _activeBettors.push(joueur);

        emit MisePlacee(
            joueur,
            miseInterne,
            autoCashoutX100_,
            currentRoundId,
            block.timestamp
        );
    }

    /**
     * @notice Demande un retrait (bloque le montant jusqu'à validation opérateur).
     * @param montantInterne Montant à retirer en centimes-FBU
     */
    function demanderRetrait(uint256 montantInterne)
        external
        nonReentrant
        whenNotPaused
    {
        _demanderRetrait(msg.sender, montantInterne);
    }

    /**
     * @notice Demande un retrait au nom d'un joueur sans wallet crypto (relais opérateur).
     * @param joueur         Adresse interne du joueur
     * @param montantInterne Montant à retirer en centimes-FBU
     */
    function demanderRetraitPour(address joueur, uint256 montantInterne)
        external
        onlyOwner
        nonReentrant
        whenNotPaused
        joueurValide(joueur)
    {
        _demanderRetrait(joueur, montantInterne);
    }

    function _demanderRetrait(address joueur, uint256 montantInterne) internal {
        require(montantInterne > 0, "Montant doit etre superieur a zero");
        require(playerBalance[joueur] >= montantInterne, "Solde insuffisant");
        require(
            pendingWithdrawal[joueur] == 0,
            "Retrait deja en cours de traitement"
        );

        playerBalance[joueur] -= montantInterne;
        pendingWithdrawal[joueur] = montantInterne;

        emit RetraitDemande(joueur, montantInterne, block.timestamp);
    }

    // ══════════════════════════════════════════════════════════════════════════
    //  FONCTIONS VIEW — Lecture seule, gratuites
    // ══════════════════════════════════════════════════════════════════════════

    /**
     * @notice Calcule la mise maximum autorisée selon le capital courant.
     * @return miseMax Mise maximum en centimes-FBU
     */
    function getMiseMax() public view returns (uint256 miseMax) {
        if (totalHouseCapital < CAPITAL_CRITIQUE) {
            return MISE_MAX_CRITIQUE; // 500 FBU = 50 000 centimes-FBU
        }
        return totalHouseCapital / 100; // 1% du capital courant
    }

    /**
     * @notice Vérifie le Provably Fair : recalcule le crashPoint depuis le seed révélé.
     * @param roundId     ID du round à vérifier
     * @param seedRevele  Seed secret révélé après le crash
     * @return crashPointCalculeX100 CrashPoint recalculé en multiplicateur ×100
     */
    function verifierProvablyFair(
        uint256 roundId,
        bytes32 seedRevele
    )
        public
        view
        returns (uint256 crashPointCalculeX100)
    {
        require(roundSettled[roundId], "Round non encore termine");
        require(
            keccak256(abi.encodePacked(seedRevele)) == roundSeedHash[roundId],
            "Seed incorrect pour ce round"
        );

        uint256 crashPointCalcule = _genererCrashPoint(seedRevele);
        require(
            crashPointCalcule == roundCrashPointX100[roundId],
            "CrashPoint ne correspond pas au seed revele"
        );

        return crashPointCalcule;
    }

    /**
     * @notice Retourne l'état complet du round actif pour le Flutter.
     * @return roundId_    ID du round actif
     * @return enAttente   true si phase ATTENTE (mises acceptées)
     * @return enVol       true si phase VOL (multiplicateur monte)
     * @return nbJoueurs   Nombre de joueurs ayant misé
     * @return seedHash_   Hash Provably Fair du round actif
     */
    function getEtatRound()
        public
        view
        returns (
            uint256 roundId_,
            bool enAttente,
            bool enVol,
            uint256 nbJoueurs,
            bytes32 seedHash_
        )
    {
        return (
            currentRoundId,
            roundWaiting,
            roundActive,
            activeBettorsCount,
            roundSeedHash[currentRoundId]
        );
    }

    /**
     * @notice Retourne le solde et les infos d'un joueur.
     * @param joueur Adresse du joueur
     * @return soldeInterne            Solde disponible en centimes-FBU
     * @return miseActiveInterne       Mise du round actif en centimes-FBU (0 si aucune)
     * @return retraitEnAttenteInterne Retrait bloqué en centimes-FBU (0 si aucun)
     * @return aMiseCeRound            true si le joueur a misé dans le round actif
     */
    function getInfosJoueur(address joueur)
        public
        view
        joueurValide(joueur)
        returns (
            uint256 soldeInterne,
            uint256 miseActiveInterne,
            uint256 retraitEnAttenteInterne,
            bool aMiseCeRound
        )
    {
        return (
            playerBalance[joueur],
            activeBetInterne[joueur],
            pendingWithdrawal[joueur],
            hasBetThisRound[joueur]
        );
    }

    /**
     * @notice Retourne la liste des adresses des parieurs du round actif.
     */
    function getActivesBettors() public view returns (address[] memory) {
        return _activeBettors;
    }

    // ══════════════════════════════════════════════════════════════════════════
    //  ALGORITHME PROVABLY FAIR (implémentation exacte)
    // ══════════════════════════════════════════════════════════════════════════

    /**
     * @notice Génère le crashPoint à partir d'un seed secret.
     * @dev    Distribution exacte des crashPoints :
     *           30% → crash entre 1.00× et 1.20× (h < 3 000)
     *           25% → crash entre 1.20× et 2.00× (3 000 ≤ h < 5 500)
     *           25% → crash entre 2.00× et 5.00× (5 500 ≤ h < 8 000)
     *           15% → crash entre 5.00× et 20.00× (8 000 ≤ h < 9 500)
     *            5% → crash > 20.00× (9 500 ≤ h < 10 000)
     * @param seed Seed secret 32 bytes
     * @return crashPointX100_ CrashPoint en multiplicateur ×100
     */
    function _genererCrashPoint(bytes32 seed)
        internal
        pure
        returns (uint256 crashPointX100_)
    {
        // Ne JAMAIS utiliser keccak256(seed) seul : c'est le seedHash public.
        uint256 h = uint256(keccak256(abi.encodePacked(seed, "crash"))) % 10_000;

        if (h < 3_000) {
            return 100 + (h * 20 / 3_000); // 100 à 120
        }

        if (h < 5_500) {
            uint256 r = h - 3_000;
            return 120 + (r * 80 / 2_500); // 120 à 200
        }

        if (h < 8_000) {
            uint256 r = h - 5_500;
            return 200 + (r * 300 / 2_500); // 200 à 500
        }

        if (h < 9_500) {
            uint256 r = h - 8_000;
            return 500 + (r * 1_500 / 1_500); // 500 à 2000
        }

        uint256 r = h - 9_500;
        return 2_000 + (r * 8_000 / 500); // 2000 à 10000
    }
}