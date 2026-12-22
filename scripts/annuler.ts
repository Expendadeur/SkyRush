<<<<<<< HEAD
import { ethers } from "hardhat";

async function main() {
  const contrat = await ethers.getContractAt("CrashGameFBU", process.env.CONTRACT_ADDRESS!);
  console.log("Avant :", await contrat.getEtatRound());

  const tx = await contrat.annulerRound();
  await tx.wait();

  console.log("Après :", await contrat.getEtatRound());
}

main().catch((e) => {
  console.error(e);
  process.exitCode = 1;
=======
import { ethers } from "hardhat";

async function main() {
  const contrat = await ethers.getContractAt("CrashGameFBU", process.env.CONTRACT_ADDRESS!);
  console.log("Avant :", await contrat.getEtatRound());

  const tx = await contrat.annulerRound();
  await tx.wait();

  console.log("Après :", await contrat.getEtatRound());
}

main().catch((e) => {
  console.error(e);
  process.exitCode = 1;
>>>>>>> 3ab9694 (ok)
});