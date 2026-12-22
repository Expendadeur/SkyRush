/**
 * src/blockchain/abi.ts
 * ─────────────────────────────────────────────────────────────────────────────
 * ABI complet du contrat CrashGameFBU.sol (Events, Views, Fonctions Write).
 * ─────────────────────────────────────────────────────────────────────────────
 */

export const CrashGameFBU_ABI = [
  // ── Events ──
  "event CapitalMaisonMisAJour(uint256 ancienCapital, uint256 nouveauCapital, string raison, uint256 timestamp)",
  "event CashoutExecute(address indexed joueur, uint256 gainInterne, uint256 beneficeInterne, uint256 multiplicateurX100, uint256 indexed roundId, uint256 timestamp)",
  "event CrashSurvenu(uint256 indexed roundId, uint256 crashPointX100, bytes32 seedRevele, uint256 timestamp)",
  "event JoueurCredite(address indexed joueur, uint256 montantInterne, uint256 timestamp)",
  "event JoueurPerd(address indexed joueur, uint256 miseInterne, uint256 indexed roundId, uint256 timestamp)",
  "event MisePlacee(address indexed joueur, uint256 miseInterne, uint256 autoCashoutX100_, uint256 indexed roundId, uint256 timestamp)",
  "event RetraitDemande(address indexed joueur, uint256 montantInterne, uint256 timestamp)",
  "event RetraitRejete(address indexed joueur, uint256 montantRestitueInterne, uint256 timestamp)",
  "event RetraitValide(address indexed joueur, uint256 montantInterne, uint256 timestamp)",
  "event RoundOuvert(uint256 indexed roundId, bytes32 seedHash, uint256 timestamp)",
  "event RoundAnnule(uint256 indexed roundId, uint256 timestamp)",
  // ── Views ──
  "function getEtatRound() view returns (uint256 roundId_, bool enAttente, bool enVol, uint256 nbJoueurs, bytes32 seedHash_)",
  "function getInfosJoueur(address joueur) view returns (uint256 soldeInterne, uint256 miseActiveInterne, uint256 retraitEnAttenteInterne, bool aMiseCeRound)",
  "function getMiseMax() view returns (uint256 miseMax)",
  "function getActivesBettors() view returns (address[])",
  "function verifierProvablyFair(uint256 roundId, bytes32 seedRevele) view returns (uint256 crashPointCalculeX100)",
  "function currentRoundId() view returns (uint256)",
  "function roundActive() view returns (bool)",
  "function roundWaiting() view returns (bool)",
  "function totalHouseCapital() view returns (uint256)",
  "function playerBalance(address joueur) view returns (uint256)",
  "function pendingWithdrawal(address joueur) view returns (uint256)",
  "function activeBetInterne(address joueur) view returns (uint256)",
  "function autoCashoutX100(address joueur) view returns (uint256)",
  "function hasBetThisRound(address joueur) view returns (bool)",
  "function hasCashedOut(address joueur) view returns (bool)",
  "function totalSessionsAllTime() view returns (uint256)",
  "function totalVolumeAllTime() view returns (uint256)",

  // ── Fonctions Write (Owner / Opérateur) ──
  "function crediterJoueur(address joueur, uint256 montantInterne) external",
  "function injecterCapital(uint256 montantInterne) external",
  "function ouvrirRound(bytes32 seedHash) external",
  "function demarrerVol() external",
  "function executerCashout(address joueur, uint256 multiplicateurX100) external",
  "function declarerCrash(uint256 crashPointX100_, bytes32 seedRevele) external",
  "function validerRetrait(address joueur, uint256 montantInterne) external",
  "function rejeterRetrait(address joueur) external",
  "function placerMisePour(address joueur, uint256 miseInterne, uint256 autoCashoutX100_) external",
  "function demanderRetraitPour(address joueur, uint256 montantInterne) external",
  "function pause() external",
  "function unpause() external",
  "function annulerRound() external",
  // ── Fonctions Write (Joueur direct) ──
  "function placerMise(uint256 miseInterne, uint256 autoCashoutX100_) external",
  "function demanderRetrait(uint256 montantInterne) external"
];
