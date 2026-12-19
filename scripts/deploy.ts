import { ethers, network } from "hardhat";
import { formatUnits } from "ethers";
import { mkdirSync, writeFileSync } from "fs";
import { join } from "path";
import { CAPITAL_INITIAL_INTERNE } from "../hardhat.config";

async function main() {
  const [deployer] = await ethers.getSigners();

  console.log("====================================================");
  console.log("🚀 Déploiement du Smart Contract CrashGameFBU");
  console.log("====================================================");
  console.log("Réseau           :", network.name);
  console.log("Compte déployeur :", deployer.address);

  const balance = await ethers.provider.getBalance(deployer.address);
  console.log("Solde initial    :", formatUnits(balance, 18), "POL");
  console.log(
    "Capital initial  :",
    (Number(CAPITAL_INITIAL_INTERNE) / 100).toLocaleString(),
    "FBU (",
    CAPITAL_INITIAL_INTERNE.toString(),
    "centimes)"
  );

  console.log("\n⏳ Déploiement en cours...");

  const CrashGameFBU = await ethers.getContractFactory("CrashGameFBU");
  const crashGame = await CrashGameFBU.deploy(CAPITAL_INITIAL_INTERNE);
  await crashGame.waitForDeployment();

  const contractAddress = await crashGame.getAddress();
  const deploymentsDir = join(__dirname, "..", "deployments");
  mkdirSync(deploymentsDir, { recursive: true });
  const deploymentPath = join(deploymentsDir, `${network.name}.json`);
  writeFileSync(
    deploymentPath,
    JSON.stringify(
      {
        network: network.name,
        chainId: network.config.chainId ?? null,
        contractAddress,
        deployer: deployer.address,
        capitalInitialInterne: CAPITAL_INITIAL_INTERNE.toString(),
        deployedAt: new Date().toISOString(),
      },
      null,
      2
    )
  );

  console.log("\n✅ Contrat déployé avec succès !");
  console.log("Adresse du contrat :", contractAddress);
  console.log("Fichier enregistré :", deploymentPath);
  console.log("====================================================");
  console.log("⚠️ N'oubliez pas de :");
  console.log("1. Mettre à jour CONTRACT_ADDRESS dans backend/.env");
  console.log("2. Mettre à jour CONTRACT_ADDRESS dans frontend/lib/core/constants.dart");
  console.log(
    `3. Vérifier le contrat : npx hardhat verify --network ${network.name} ${contractAddress} ${CAPITAL_INITIAL_INTERNE.toString()}`
  );
  console.log("====================================================");
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
