import { expect } from "chai";
import { ethers } from "hardhat";
import { time } from "@nomicfoundation/hardhat-network-helpers";
import { anyValue } from "@nomicfoundation/hardhat-chai-matchers/withArgs";
import { CrashGameFBU } from "../typechain-types";
import { HardhatEthersSigner } from "@nomicfoundation/hardhat-ethers/signers";

function calculerCrashPointJS(seed: string): bigint {
  const hash = ethers.solidityPackedKeccak256(["bytes32", "string"], [seed, "crash"]);
  const h = BigInt(hash) % BigInt(10_000);
  if (h < 3_000n) return 100n + (h * 20n) / 3_000n;
  if (h < 5_500n) return 120n + ((h - 3_000n) * 80n) / 2_500n;
  if (h < 8_000n) return 200n + ((h - 5_500n) * 300n) / 2_500n;
  if (h < 9_500n) return 500n + ((h - 8_000n) * 1_500n) / 1_500n;
  return 2_000n + ((h - 9_500n) * 8_000n) / 500n;
}

describe("CrashGameFBU", function () {
  const CAPITAL_INITIAL = 40_000_000n; // 400 000 FBU
  let crashGame: CrashGameFBU;
  let owner: HardhatEthersSigner;
  let player1: HardhatEthersSigner;
  let player2: HardhatEthersSigner;

  function makeSeedWithMinCrash(minCrashX100: bigint): {
    seed: string;
    seedHash: string;
    crashPointX100: bigint;
  } {
    for (let i = 1; i < 500; i++) {
      const seed = ethers.keccak256(ethers.toUtf8Bytes(`seed_test_${i}`));
      const cp = calculerCrashPointJS(seed);
      if (cp >= minCrashX100) {
        return { seed, seedHash: ethers.keccak256(seed), crashPointX100: cp };
      }
    }
    throw new Error("Impossible de trouver un seed correspondant");
  }

  beforeEach(async function () {
    [owner, player1, player2] = await ethers.getSigners();
    const Factory = await ethers.getContractFactory("CrashGameFBU");
    crashGame = (await Factory.deploy(CAPITAL_INITIAL)) as CrashGameFBU;
    await crashGame.waitForDeployment();
  });

  describe("Initialisation", function () {
    it("Définit le owner et le capital initial correctement", async function () {
      expect(await crashGame.owner()).to.equal(owner.address);
      expect(await crashGame.totalHouseCapital()).to.equal(CAPITAL_INITIAL);
      expect(await crashGame.getMiseMax()).to.equal(CAPITAL_INITIAL / 100n); // 1% = 4 000 FBU
    });

    it("Refuse un capital initial inférieur au minimum critique (200 000 FBU)", async function () {
      const Factory = await ethers.getContractFactory("CrashGameFBU");
      await expect(Factory.deploy(19_999_999n)).to.be.revertedWith(
        "Capital initial insuffisant (minimum 200 000 FBU)"
      );
    });
  });

  describe("Gestion Financière & Dépôts/Retraits", function () {
    it("Seul l'owner peut injecter du capital ou créditer un joueur", async function () {
      await expect(
        crashGame.connect(player1).injecterCapital(100_000n)
      ).to.be.revertedWithCustomError(crashGame, "OwnableUnauthorizedAccount");

      await crashGame.injecterCapital(1_000_000n);
      expect(await crashGame.totalHouseCapital()).to.equal(CAPITAL_INITIAL + 1_000_000n);

      await expect(
        crashGame.connect(player1).crediterJoueur(player2.address, 50_000n)
      ).to.be.revertedWithCustomError(crashGame, "OwnableUnauthorizedAccount");

      await expect(crashGame.crediterJoueur(player1.address, 500_000n))
        .to.emit(crashGame, "JoueurCredite")
        .withArgs(player1.address, 500_000n, anyValue);

      expect(await crashGame.playerBalance(player1.address)).to.equal(500_000n);
      // Le dépôt joueur n'augmente pas le capital propre maison
      expect(await crashGame.totalHouseCapital()).to.equal(CAPITAL_INITIAL + 1_000_000n);
    });

    it("Gère demande, validation et rejet de retrait sans double déduction du capital maison", async function () {
      await crashGame.crediterJoueur(player1.address, 500_000n);

      // Rejet
      await expect(crashGame.connect(player1).demanderRetrait(200_000n))
        .to.emit(crashGame, "RetraitDemande")
        .withArgs(player1.address, 200_000n, anyValue);
      expect(await crashGame.playerBalance(player1.address)).to.equal(300_000n);
      expect(await crashGame.pendingWithdrawal(player1.address)).to.equal(200_000n);

      await expect(crashGame.rejeterRetrait(player1.address))
        .to.emit(crashGame, "RetraitRejete")
        .withArgs(player1.address, 200_000n, anyValue);
      expect(await crashGame.playerBalance(player1.address)).to.equal(500_000n);
      expect(await crashGame.pendingWithdrawal(player1.address)).to.equal(0n);

      // Validation via relais opérateur
      await crashGame.demanderRetraitPour(player1.address, 250_000n);
      await expect(crashGame.validerRetrait(player1.address, 250_000n))
        .to.emit(crashGame, "RetraitValide")
        .withArgs(player1.address, 250_000n, anyValue);

      expect(await crashGame.playerBalance(player1.address)).to.equal(250_000n);
      expect(await crashGame.pendingWithdrawal(player1.address)).to.equal(0n);
      expect(await crashGame.totalHouseCapital()).to.equal(CAPITAL_INITIAL);
    });
  });

  describe("Cycle de Jeu, Provably Fair & Multi-rounds", function () {
    beforeEach(async function () {
      await crashGame.crediterJoueur(player1.address, 1_000_000n); // 10 000 FBU
      await crashGame.crediterJoueur(player2.address, 1_000_000n); // 10 000 FBU
    });

    it("Protège le coffre contre un auto-cashout dépassant 5% du capital maison", async function () {
      const { seedHash } = makeSeedWithMinCrash(200n);
      await crashGame.ouvrirRound(seedHash);

      // Mise = 400 000 (4 000 FBU, max 1%), auto-cashout 10x -> gain potentiel 4 000 000 > 5% (2 000 000)
      await expect(
        crashGame.connect(player1).placerMise(400_000n, 1_000n)
      ).to.be.revertedWith("Gain potentiel trop eleve - reduit ta mise ou ton auto-cashout");

      // Mise = 100 000 (1 000 FBU), auto-cashout 2.00x -> gain 200 000 <= 2 000 000 OK
      await expect(crashGame.connect(player1).placerMise(100_000n, 200n))
        .to.emit(crashGame, "MisePlacee")
        .withArgs(player1.address, 100_000n, 200n, 1n, anyValue);
    });

    it("Exécute un round complet, vérifie Provably Fair, et permet un 2e round après 5s", async function () {
      const r1 = makeSeedWithMinCrash(250n);

      await expect(crashGame.ouvrirRound(r1.seedHash))
        .to.emit(crashGame, "RoundOuvert")
        .withArgs(1n, r1.seedHash, anyValue);

      // Player1 mise en direct, Player2 via relais opérateur
      await crashGame.connect(player1).placerMise(100_000n, 200n);
      await crashGame.placerMisePour(player2.address, 50_000n, 0n);

      await crashGame.demarrerVol();

      // Player1 cashout à 2.00x (gain = 200 000, bénéfice maison = -100 000)
      await expect(crashGame.executerCashout(player1.address, 200n))
        .to.emit(crashGame, "CashoutExecute")
        .withArgs(player1.address, 200_000n, 100_000n, 200n, 1n, anyValue);

      // Crash : Player2 perd sa mise (50 000 pour la maison)
      await expect(crashGame.declarerCrash(r1.crashPointX100, r1.seed))
        .to.emit(crashGame, "JoueurPerd")
        .withArgs(player2.address, 50_000n, 1n, anyValue)
        .and.to.emit(crashGame, "CrashSurvenu")
        .withArgs(1n, r1.crashPointX100, r1.seed, anyValue);

      // Vérification Provably Fair
      expect(await crashGame.verifierProvablyFair(1n, r1.seed)).to.equal(r1.crashPointX100);

      // Bilan soldes et capital maison : 40_000_000 - 100_000 + 50_000 = 39_950_000
      expect(await crashGame.playerBalance(player1.address)).to.equal(1_100_000n);
      expect(await crashGame.playerBalance(player2.address)).to.equal(950_000n);
      expect(await crashGame.totalHouseCapital()).to.equal(CAPITAL_INITIAL - 50_000n);

      // Délai 5s obligatoire
      const r2 = makeSeedWithMinCrash(100n);
      await expect(crashGame.ouvrirRound(r2.seedHash)).to.be.revertedWith(
        "Delai minimum entre rounds non respecte (5 secondes)"
      );

      await time.increase(5);
      await crashGame.ouvrirRound(r2.seedHash);

      // Les mêmes joueurs peuvent miser à nouveau au round 2 !
      await expect(crashGame.connect(player1).placerMise(10_000n, 0n))
        .to.emit(crashGame, "MisePlacee")
        .withArgs(player1.address, 10_000n, 0n, 2n, anyValue);
      await expect(crashGame.placerMisePour(player2.address, 10_000n, 0n))
        .to.emit(crashGame, "MisePlacee")
        .withArgs(player2.address, 10_000n, 0n, 2n, anyValue);
    });

    it("Refuse un faux crashPoint même avec le bon seed", async function () {
      const r1 = makeSeedWithMinCrash(100n);
      await crashGame.ouvrirRound(r1.seedHash);
      await crashGame.demarrerVol();

      const fakeCrash = r1.crashPointX100 + 1n;
      await expect(crashGame.declarerCrash(fakeCrash, r1.seed)).to.be.revertedWith(
        "CrashPoint ne correspond pas au seed revele"
      );
    });
  });

  describe("Sécurité & Pause", function () {
    it("Bloque les opérations quand le contrat est en pause", async function () {
      await crashGame.pause();
      await expect(crashGame.crediterJoueur(player1.address, 10_000n)).to.be.revertedWithCustomError(
        crashGame,
        "EnforcedPause"
      );
      await crashGame.unpause();
      await crashGame.crediterJoueur(player1.address, 10_000n);
      expect(await crashGame.playerBalance(player1.address)).to.equal(10_000n);
    });
  });
});
