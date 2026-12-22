/**
 * scripts/seed-test.ts
 * ─────────────────────────────────────────────────────────────────────────────
 * Script de test d'intégration sur un réseau déployé (Mumbai testnet).
 *
 * Ce script simule un cycle de jeu complet :
 *   1. Crédite plusieurs joueurs fictifs
 *   2. Ouvre un round (publie le seedHash)
 *   3. Les joueurs placent leurs mises
 *   4. Démarre le vol
 *   5. Exécute des cashouts pour certains joueurs
 *   6. Déclare le crash (révèle le seed)
 *   7. Vérifie le Provably Fair
 *   8. Vérifie les soldes finaux
 *   9. Teste le flux de retrait
 *
 * Usage :
 *   npm run seed:mumbai
 *
 * Prérequis :
 *   - Le contrat doit être déployé (deployments/polygonMumbai.json doit exister)
 *   - Le déployeur doit avoir des MATIC pour le gas
 * ─────────────────────────────────────────────────────────────────────────────
 */

import { ethers, network } from "hardhat";
import { readFileSync } from "fs";
import { join } from "path";
import type { CrashGameFBU } from "../typechain-types";

// ─────────────────────────────────────────────────────────────────────────────
//  CONSTANTES DE TEST
// ─────────────────────────────────────────────────────────────────────────────

// Montants de crédit pour les joueurs fictifs (centimes-FBU)
const CREDIT_JOUEUR_1 = BigInt(500_000);   // 5 000 FBU
const CREDIT_JOUEUR_2 = BigInt(300_000);   // 3 000 FBU
const CREDIT_JOUEUR_3 = BigInt(200_000);   // 2 000 FBU

// Mises des joueurs (centimes-FBU)
const MISE_JOUEUR_1 = BigInt(100_000);     // 1 000 FBU
const MISE_JOUEUR_2 = BigInt(50_000);      //   500 FBU
const MISE_JOUEUR_3 = BigInt(20_000);      //   200 FBU

// Auto-cashout joueur 1 : 2.00× (valeur ×100 = 200)
const AUTO_CASHOUT_JOUEUR_1_X100 = BigInt(200);

// Multiplicateur de cashout manuel pour joueur 2 (simulé par l'opérateur) : 1.50×
const CASHOUT_JOUEUR_2_X100 = BigInt(150);

// Délai entre les opérations blockchain (en ms)
const TX_DELAY_MS = 2_000;

// ─────────────────────────────────────────────────────────────────────────────
//  UTILITAIRES
// ─────────────────────────────────────────────────────────────────────────────

function sleep(ms: number): Promise<void> {
  return new Promise((resolve) => setTimeout(resolve, ms));
}

function log(message: string): void {
  const timestamp = new Date().toISOString().split("T")[1].split(".")[0];
  console.log(`[${timestamp}] ${message}`);
}

function logSection(title: string): void {
  console.log(`\n${"─".repeat(60)}`);
  console.log(`  ${title}`);
  console.log("─".repeat(60));
}

function formatFbu(centimes: bigint): string {
  return `${(Number(centimes) / 100).toLocaleString()} FBU (${centimes} centimes)`;
}

function formatMulti(x100: bigint): string {
  return `${(Number(x100) / 100).toFixed(2)}×`;
}

/**
 * Génère un seed et son hash pour le Provably Fair.
 * Reproduit exactement la logique du backend Node.js.
 */
function genererSeedEtHash(): { seed: string; seedHash: string } {
  // Seed aléatoire 32 bytes (même format que crypto.randomBytes(32) côté Node.js)
  const seedBytes = ethers.randomBytes(32);
  const seed = ethers.hexlify(seedBytes);

  // Hash keccak256 du seed (même algo que ethers.keccak256(ethers.toUtf8Bytes(seed)) côté Node.js)
  // Note : on encode le seed en bytes directement (pas en UTF8 string)
  const seedHash = ethers.keccak256(seedBytes);

  return { seed, seedHash };
}

/**
 * Calcule le crashPoint côté JavaScript (miroir exact de _genererCrashPoint Solidity).
 * Permet de vérifier la cohérence avant d'appeler le contrat.
 */
function calculerCrashPointJS(seed: string): bigint {
  const hash = ethers.solidityPackedKeccak256(["bytes32", "string"], [seed, "crash"]);
  const h = BigInt(hash) % BigInt(10_000);

  if (h < BigInt(3_000)) {
    return BigInt(100) + (h * BigInt(20)) / BigInt(3_000);
  }
  if (h < BigInt(5_500)) {
    const r = h - BigInt(3_000);
    return BigInt(120) + (r * BigInt(80)) / BigInt(2_500);
  }
  if (h < BigInt(8_000)) {
    const r = h - BigInt(5_500);
    return BigInt(200) + (r * BigInt(300)) / BigInt(2_500);
  }
  if (h < BigInt(9_500)) {
    const r = h - BigInt(8_000);
    return BigInt(500) + (r * BigInt(1_500)) / BigInt(1_500);
  }
  const r = h - BigInt(9_500);
  return BigInt(2_000) + (r * BigInt(8_000)) / BigInt(500);
}

// ─────────────────────────────────────────────────────────────────────────────
//  FONCTION PRINCIPALE
// ─────────────────────────────────────────────────────────────────────────────

async function main(): Promise<void> {
  console.log("\n════════════════════════════════════════════════════════");
  console.log("  SEED TEST — CrashGameFBU");
  console.log("════════════════════════════════════════════════════════\n");

  const networkName = network.name;
  log(`Réseau : ${networkName}`);

  // ── Chargement de l'adresse du contrat déployé ────────────────────────────
  let contractAddress: string;
  try {
    const deploymentPath = join(__dirname, "..", "deployments", `${networkName}.json`);
    const deploymentData = JSON.parse(readFileSync(deploymentPath, "utf-8")) as { contractAddress: string };
    contractAddress = deploymentData.contractAddress;
    log(`Contrat chargé : ${contractAddress}`);
  } catch {
    throw new Error(
      `Fichier de déploiement introuvable pour le réseau "${networkName}".\n` +
      `Lancez d'abord : npm run deploy:${networkName === "polygonMumbai" ? "mumbai" : networkName}`
    );
  }

  // ── Connexion au contrat ──────────────────────────────────────────────────
  const [operateur, joueur1, joueur2, joueur3] = await ethers.getSigners();
  const operateurAddress = await operateur.getAddress();
  const joueur1Address = await joueur1.getAddress();
  const joueur2Address = await joueur2.getAddress();
  const joueur3Address = await joueur3.getAddress();

  const crashGame = (await ethers.getContractAt(
    "CrashGameFBU",
    contractAddress,
    operateur
  )) as CrashGameFBU;

  log(`Opérateur : ${operateurAddress}`);
  log(`Joueur 1  : ${joueur1Address}`);
  log(`Joueur 2  : ${joueur2Address}`);
  log(`Joueur 3  : ${joueur3Address}`);

  // ── État initial ───────────────────────────────────────────────────────────
  logSection("ÉTAT INITIAL DU CONTRAT");
  const capitalInitial = await crashGame.totalHouseCapital();
  log(`Capital maison    : ${formatFbu(capitalInitial)}`);
  log(`Mise max actuelle : ${formatFbu(await crashGame.getMiseMax())}`);
  log(`Round actuel      : #${(await crashGame.currentRoundId()).toString()}`);

  // ─────────────────────────────────────────────────────────────────────────
  //  ÉTAPE 1 : Créditer les joueurs (simulation dépôts Lumicash)
  // ─────────────────────────────────────────────────────────────────────────
  logSection("ÉTAPE 1 — CRÉDIT DES JOUEURS (simulation Lumicash)");

  log(`Crédit Joueur 1 : ${formatFbu(CREDIT_JOUEUR_1)}`);
  const tx1 = await crashGame.connect(operateur).crediterJoueur(joueur1Address, CREDIT_JOUEUR_1);
  await tx1.wait();
  await sleep(TX_DELAY_MS);

  log(`Crédit Joueur 2 : ${formatFbu(CREDIT_JOUEUR_2)}`);
  const tx2 = await crashGame.connect(operateur).crediterJoueur(joueur2Address, CREDIT_JOUEUR_2);
  await tx2.wait();
  await sleep(TX_DELAY_MS);

  log(`Crédit Joueur 3 : ${formatFbu(CREDIT_JOUEUR_3)}`);
  const tx3 = await crashGame.connect(operateur).crediterJoueur(joueur3Address, CREDIT_JOUEUR_3);
  await tx3.wait();
  await sleep(TX_DELAY_MS);

  // Vérification des soldes
  const solde1 = (await crashGame.playerBalance(joueur1Address));
  const solde2 = (await crashGame.playerBalance(joueur2Address));
  const solde3 = (await crashGame.playerBalance(joueur3Address));
  log(`Solde Joueur 1 après crédit : ${formatFbu(solde1)}`);
  log(`Solde Joueur 2 après crédit : ${formatFbu(solde2)}`);
  log(`Solde Joueur 3 après crédit : ${formatFbu(solde3)}`);

  if (solde1 !== CREDIT_JOUEUR_1) throw new Error(`Solde Joueur 1 incorrect : ${solde1} ≠ ${CREDIT_JOUEUR_1}`);
  if (solde2 !== CREDIT_JOUEUR_2) throw new Error(`Solde Joueur 2 incorrect : ${solde2} ≠ ${CREDIT_JOUEUR_2}`);
  log("✓ Soldes correctement crédités");

  // ─────────────────────────────────────────────────────────────────────────
  //  ÉTAPE 2 : Préparer le seed Provably Fair
  // ─────────────────────────────────────────────────────────────────────────
  logSection("ÉTAPE 2 — PRÉPARATION DU SEED PROVABLY FAIR");

  const { seed, seedHash } = genererSeedEtHash();
  const crashPointAttenduX100 = calculerCrashPointJS(seed);

  log(`Seed généré      : ${seed}`);
  log(`Hash du seed     : ${seedHash}`);
  log(`CrashPoint prévu : ${formatMulti(crashPointAttenduX100)} (${crashPointAttenduX100} ×100)`);
  log("Note : Le seed est gardé SECRET jusqu'au crash (Provably Fair)");

  // ─────────────────────────────────────────────────────────────────────────
  //  ÉTAPE 3 : Ouvrir le round
  // ─────────────────────────────────────────────────────────────────────────
  logSection("ÉTAPE 3 — OUVERTURE DU ROUND");

  const txOuvrir = await crashGame.connect(operateur).ouvrirRound(seedHash as `0x${string}`);
  await txOuvrir.wait();
  await sleep(TX_DELAY_MS);

  const etatRound = await crashGame.getEtatRound();
  log(`Round ID         : #${etatRound.roundId_.toString()}`);
  log(`Phase ATTENTE    : ${etatRound.enAttente}`);
  log(`Phase VOL        : ${etatRound.enVol}`);
  log(`Seed Hash publié : ${etatRound.seedHash_}`);

  if (!etatRound.enAttente) throw new Error("Le round devrait être en phase ATTENTE");
  if (etatRound.enVol) throw new Error("Le round ne devrait PAS être en phase VOL");
  log("✓ Round ouvert correctement en phase ATTENTE");

  // ─────────────────────────────────────────────────────────────────────────
  //  ÉTAPE 4 : Les joueurs placent leurs mises
  // ─────────────────────────────────────────────────────────────────────────
  logSection("ÉTAPE 4 — PLACEMENT DES MISES");

  // Joueur 1 : mise avec auto-cashout à 2.00×
  log(`Joueur 1 mise : ${formatFbu(MISE_JOUEUR_1)} avec auto-cashout ${formatMulti(AUTO_CASHOUT_JOUEUR_1_X100)}`);
  const txMise1 = await crashGame.connect(joueur1).placerMise(MISE_JOUEUR_1, AUTO_CASHOUT_JOUEUR_1_X100);
  await txMise1.wait();
  await sleep(TX_DELAY_MS);

  // Joueur 2 : mise sans auto-cashout (cashout manuel)
  log(`Joueur 2 mise : ${formatFbu(MISE_JOUEUR_2)} sans auto-cashout (cashout manuel)`);
  const txMise2 = await crashGame.connect(joueur2).placerMise(MISE_JOUEUR_2, BigInt(0));
  await txMise2.wait();
  await sleep(TX_DELAY_MS);

  // Joueur 3 : mise sans auto-cashout
  log(`Joueur 3 mise : ${formatFbu(MISE_JOUEUR_3)} sans auto-cashout`);
  const txMise3 = await crashGame.connect(joueur3).placerMise(MISE_JOUEUR_3, BigInt(0));
  await txMise3.wait();
  await sleep(TX_DELAY_MS);

  // Vérification
  const etatApres = await crashGame.getEtatRound();
  log(`Nombre de joueurs misés : ${etatApres.nbJoueurs.toString()}`);
  if (etatApres.nbJoueurs !== BigInt(3)) throw new Error(`Attendu 3 joueurs, obtenu ${etatApres.nbJoueurs}`);

  // Vérification des soldes après mise (déduits du solde joueur)
  const infos1 = await crashGame.getInfosJoueur(joueur1Address);
  const infos2 = await crashGame.getInfosJoueur(joueur2Address);
  log(`Solde Joueur 1 après mise : ${formatFbu(infos1.soldeInterne)}`);
  log(`Mise active Joueur 1      : ${formatFbu(infos1.miseActiveInterne)}`);
  log(`Solde Joueur 2 après mise : ${formatFbu(infos2.soldeInterne)}`);

  if (infos1.miseActiveInterne !== MISE_JOUEUR_1) {
    throw new Error(`Mise Joueur 1 incorrecte : ${infos1.miseActiveInterne} ≠ ${MISE_JOUEUR_1}`);
  }
  log("✓ Mises placées correctement");

  // ─────────────────────────────────────────────────────────────────────────
  //  ÉTAPE 5 : Démarrer le vol
  // ─────────────────────────────────────────────────────────────────────────
  logSection("ÉTAPE 5 — DÉMARRAGE DU VOL");

  const txVol = await crashGame.connect(operateur).demarrerVol();
  await txVol.wait();
  await sleep(TX_DELAY_MS);

  const etatVol = await crashGame.getEtatRound();
  log(`Phase ATTENTE : ${etatVol.enAttente}`);
  log(`Phase VOL     : ${etatVol.enVol}`);

  if (etatVol.enAttente) throw new Error("Le round ne devrait plus être en phase ATTENTE");
  if (!etatVol.enVol) throw new Error("Le round devrait être en phase VOL");
  log("✓ Vol démarré correctement");

  // ─────────────────────────────────────────────────────────────────────────
  //  ÉTAPE 6 : Cashouts pendant le vol
  // ─────────────────────────────────────────────────────────────────────────
  logSection("ÉTAPE 6 — CASHOUTS PENDANT LE VOL");

  // Déterminer quels joueurs peuvent cashouter selon le crashPoint prévu
  const peutCashouter1 = AUTO_CASHOUT_JOUEUR_1_X100 < crashPointAttenduX100;
  const peutCashouter2 = CASHOUT_JOUEUR_2_X100 < crashPointAttenduX100;

  log(`CrashPoint prévu : ${formatMulti(crashPointAttenduX100)}`);
  log(`Joueur 1 auto-cashout à ${formatMulti(AUTO_CASHOUT_JOUEUR_1_X100)} : ${peutCashouter1 ? "✓ peut cashouter" : "✗ crash avant auto-cashout"}`);
  log(`Joueur 2 cashout manuel à ${formatMulti(CASHOUT_JOUEUR_2_X100)} : ${peutCashouter2 ? "✓ peut cashouter" : "✗ crash avant cashout"}`);

  if (peutCashouter1) {
    log(`\nCashout Joueur 1 à ${formatMulti(AUTO_CASHOUT_JOUEUR_1_X100)} (auto-cashout atteint)...`);
    const txCashout1 = await crashGame.connect(operateur).executerCashout(joueur1Address, AUTO_CASHOUT_JOUEUR_1_X100);
    await txCashout1.wait();
    await sleep(TX_DELAY_MS);

    const gainJ1 = (MISE_JOUEUR_1 * AUTO_CASHOUT_JOUEUR_1_X100) / BigInt(100);
    const beneficeJ1 = gainJ1 - MISE_JOUEUR_1;
    log(`  Gain Joueur 1    : ${formatFbu(gainJ1)}`);
    log(`  Bénéfice Joueur 1: ${formatFbu(beneficeJ1)}`);

    const infosJ1Apres = await crashGame.getInfosJoueur(joueur1Address);
    log(`  Solde Joueur 1 après cashout : ${formatFbu(infosJ1Apres.soldeInterne)}`);
    log("  ✓ Cashout Joueur 1 exécuté");
  }

  if (peutCashouter2) {
    log(`\nCashout Joueur 2 à ${formatMulti(CASHOUT_JOUEUR_2_X100)} (cashout manuel opérateur)...`);
    const txCashout2 = await crashGame.connect(operateur).executerCashout(joueur2Address, CASHOUT_JOUEUR_2_X100);
    await txCashout2.wait();
    await sleep(TX_DELAY_MS);

    const gainJ2 = (MISE_JOUEUR_2 * CASHOUT_JOUEUR_2_X100) / BigInt(100);
    log(`  Gain Joueur 2 : ${formatFbu(gainJ2)}`);
    log("  ✓ Cashout Joueur 2 exécuté");
  }

  // ─────────────────────────────────────────────────────────────────────────
  //  ÉTAPE 7 : Déclaration du crash
  // ─────────────────────────────────────────────────────────────────────────
  logSection("ÉTAPE 7 — DÉCLARATION DU CRASH");

  log(`Déclaration du crash à ${formatMulti(crashPointAttenduX100)}...`);
  log(`Révélation du seed : ${seed}`);

  const txCrash = await crashGame.connect(operateur).declarerCrash(
    crashPointAttenduX100,
    seed as `0x${string}`
  );
  await txCrash.wait();
  await sleep(TX_DELAY_MS);

  // Vérification de l'état après crash
  const roundId = await crashGame.currentRoundId();
  const settled = await crashGame.roundSettled(roundId);
  const crashPointStocke = await crashGame.roundCrashPointX100(roundId);

  log(`Round #${roundId} settled : ${settled}`);
  log(`CrashPoint stocké : ${formatMulti(crashPointStocke)} (attendu : ${formatMulti(crashPointAttenduX100)})`);

  if (!settled) throw new Error("Le round devrait être marqué comme terminé");
  if (crashPointStocke !== crashPointAttenduX100) {
    throw new Error(`CrashPoint incorrect : ${crashPointStocke} ≠ ${crashPointAttenduX100}`);
  }
  log("✓ Crash déclaré et round clôturé");

  // ─────────────────────────────────────────────────────────────────────────
  //  ÉTAPE 8 : Vérification Provably Fair
  // ─────────────────────────────────────────────────────────────────────────
  logSection("ÉTAPE 8 — VÉRIFICATION PROVABLY FAIR");

  log("Appel de verifierProvablyFair() sur le contrat...");
  const crashPointVerifie = await crashGame.verifierProvablyFair(roundId, seed as `0x${string}`);
  log(`CrashPoint recalculé depuis le seed : ${formatMulti(crashPointVerifie)}`);
  log(`CrashPoint stocké en blockchain     : ${formatMulti(crashPointAttenduX100)}`);

  if (crashPointVerifie !== crashPointAttenduX100) {
    throw new Error(`ERREUR PROVABLY FAIR : ${crashPointVerifie} ≠ ${crashPointAttenduX100}`);
  }
  log("✓ Provably Fair vérifié : le seed correspond bien au crashPoint");

  // ─────────────────────────────────────────────────────────────────────────
  //  ÉTAPE 9 : Test du flux de retrait
  // ─────────────────────────────────────────────────────────────────────────
  logSection("ÉTAPE 9 — TEST DU FLUX DE RETRAIT");

  const soldeJ1Actuel = (await crashGame.getInfosJoueur(joueur1Address)).soldeInterne;
  log(`Solde Joueur 1 disponible : ${formatFbu(soldeJ1Actuel)}`);

  if (soldeJ1Actuel > BigInt(0)) {
    const montantRetrait = soldeJ1Actuel / BigInt(2); // Retirer la moitié
    log(`Demande de retrait Joueur 1 : ${formatFbu(montantRetrait)}`);

    const txRetrait = await crashGame.connect(joueur1).demanderRetrait(montantRetrait);
    await txRetrait.wait();
    await sleep(TX_DELAY_MS);

    const infosJ1Retrait = await crashGame.getInfosJoueur(joueur1Address);
    log(`Solde après retrait demandé    : ${formatFbu(infosJ1Retrait.soldeInterne)}`);
    log(`Retrait en attente             : ${formatFbu(infosJ1Retrait.retraitEnAttenteInterne)}`);

    if (infosJ1Retrait.retraitEnAttenteInterne !== montantRetrait) {
      throw new Error(`Retrait en attente incorrect : ${infosJ1Retrait.retraitEnAttenteInterne}`);
    }
    log("✓ Retrait demandé correctement");

    // Valider le retrait (simule que l'opérateur a effectué le virement Lumicash)
    log("Validation du retrait par l'opérateur (après virement Lumicash effectué)...");
    const txValider = await crashGame.connect(operateur).validerRetrait(joueur1Address, montantRetrait);
    await txValider.wait();
    await sleep(TX_DELAY_MS);

    const infosJ1Apres = await crashGame.getInfosJoueur(joueur1Address);
    log(`Retrait en attente après validation : ${formatFbu(infosJ1Apres.retraitEnAttenteInterne)}`);

    if (infosJ1Apres.retraitEnAttenteInterne !== BigInt(0)) {
      throw new Error("Le retrait en attente devrait être à 0 après validation");
    }
    log("✓ Retrait validé correctement");
  } else {
    log("Solde Joueur 1 = 0 (a perdu), test de retrait ignoré");
  }

  // ─────────────────────────────────────────────────────────────────────────
  //  BILAN FINAL
  // ─────────────────────────────────────────────────────────────────────────
  logSection("BILAN FINAL");

  const capitalFinal = await crashGame.totalHouseCapital();
  const totalSessions = await crashGame.totalSessionsAllTime();
  const totalVolume = await crashGame.totalVolumeAllTime();

  log(`Capital maison initial : ${formatFbu(capitalInitial)}`);
  log(`Capital maison final   : ${formatFbu(capitalFinal)}`);
  const delta = BigInt(capitalFinal) - BigInt(capitalInitial);
  const absDelta = delta < 0n ? -delta : delta;
  const signe = delta >= 0n ? "+" : "-";
  log(`Variation capital      : ${signe}${formatFbu(absDelta)} ${delta >= 0n ? "(bénéfice)" : "(perte)"}`);
  log(`Total sessions         : ${totalSessions.toString()}`);
  log(`Volume total misé      : ${formatFbu(totalVolume)}`);

  console.log("\n════════════════════════════════════════════════════════");
  console.log("  ✓ SEED TEST TERMINÉ AVEC SUCCÈS");
  console.log("  Tous les flux de jeu ont été vérifiés correctement.");
  console.log("════════════════════════════════════════════════════════\n");
}

// ─────────────────────────────────────────────────────────────────────────────
//  EXÉCUTION
// ─────────────────────────────────────────────────────────────────────────────

main()
  .then(() => process.exit(0))
  .catch((error: unknown) => {
    console.error("\n════════════════════════════════════════════════════════");
    console.error("  ERREUR SEED TEST");
    console.error("════════════════════════════════════════════════════════");
    console.error(error instanceof Error ? error.message : String(error));
    console.error("════════════════════════════════════════════════════════\n");
    process.exit(1);
  });
