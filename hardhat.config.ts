import { HardhatUserConfig, subtask } from "hardhat/config";
import { TASK_COMPILE_SOLIDITY_GET_SOLC_BUILD } from "hardhat/builtin-tasks/task-names";
import "@nomicfoundation/hardhat-toolbox";
import * as dotenv from "dotenv";

dotenv.config();

subtask(TASK_COMPILE_SOLIDITY_GET_SOLC_BUILD, async ({ solcVersion }: { solcVersion: string }, _hre, runSuper) => {
  if (solcVersion === "0.8.26") {
    return {
      compilerPath: require.resolve("solc/soljson.js"),
      isSolcJs: true,
      version: "0.8.26",
      longVersion: "0.8.26+commit.8a97fa7a.Emscripten.clang",
    };
  }
  return runSuper();
});

// ── Validation des variables d'environnement requises ──────────────────────
// En production, ces variables DOIVENT être définies dans le fichier .env
// En test local, les valeurs par défaut permettent de faire tourner les tests
const rawPrivateKey = (process.env.DEPLOYER_PRIVATE_KEY || "").trim();
const isValidPrivateKey = /^(0x)?[a-fA-F0-9]{64}$/.test(rawPrivateKey);
const NETWORK_ACCOUNTS = isValidPrivateKey
  ? [rawPrivateKey.startsWith("0x") ? rawPrivateKey : `0x${rawPrivateKey}`]
  : [];

const ALCHEMY_API_KEY = process.env.ALCHEMY_API_KEY || "ALCHEMY_API_KEY_HERE";
const POLYGONSCAN_API_KEY = process.env.POLYGONSCAN_API_KEY || "";
const BSCSCAN_API_KEY = process.env.BSCSCAN_API_KEY || "";

// ── Capital initial pour le déploiement ───────────────────────────────────
// 400 000 FBU = 40 000 000 centimes-FBU (recommandé)
// 200 000 FBU = 20 000 000 centimes-FBU (minimum absolu)
export const CAPITAL_INITIAL_INTERNE = BigInt(40_000_000); // 400 000 FBU

const config: HardhatUserConfig = {
  // ── Compilateur Solidity ────────────────────────────────────────────────
  solidity: {
    version: "0.8.26",
    settings: {
      optimizer: {
        enabled: true,
        runs: 200,
      },
      viaIR: false,
    },
  },

  // ── Réseaux de déploiement ──────────────────────────────────────────────
  networks: {
    // Réseau local Hardhat (tests automatiques)
    hardhat: {
      chainId: 31337,
      // Simule un bloc toutes les 2 secondes pour les tests de timing
      mining: {
        auto: true,
        interval: 0,
      },
    },

    // Réseau local standalone (Hardhat node)
    localhost: {
      url: "http://127.0.0.1:8545",
      chainId: 31337,
    },

    // Polygon amoy Testnet (Phase 1 — Tests)
    amoy: {
      url: `https://polygon-amoy.g.alchemy.com/v2/${ALCHEMY_API_KEY}`,
      accounts: NETWORK_ACCOUNTS,
      chainId: 80002,
      gasPrice: 100_000_000_000, // 100 gwei
      gas: 3_000_000,
      // Nombre de confirmations avant de considérer la tx comme définitive
      timeout: 120_000, // 2 minutes
    },

    // Polygon Mainnet (Production recommandée)
    polygon: {
      url: `https://polygon-mainnet.g.alchemy.com/v2/${ALCHEMY_API_KEY}`,
      accounts: NETWORK_ACCOUNTS,
      chainId: 137,
      gasPrice: 50_000_000_000, // 50 gwei
      gas: 3_000_000,
      timeout: 120_000,
    },

    // BSC Mainnet (Alternative production)
    bsc: {
      url: "https://bsc-dataseed1.binance.org/",
      accounts: NETWORK_ACCOUNTS,
      chainId: 56,
      gasPrice: 5_000_000_000, // 5 gwei
      gas: 3_000_000,
      timeout: 120_000,
    },
  },

  // ── Vérification des contrats sur les explorers ─────────────────────────
  etherscan: {
    apiKey: {
      polygonMumbai: POLYGONSCAN_API_KEY,
      polygon: POLYGONSCAN_API_KEY,
      bsc: BSCSCAN_API_KEY,
    },
    customChains: [
      {
        network: "polygonMumbai",
        chainId: 80001,
        urls: {
          apiURL: "https://api-testnet.polygonscan.com/api",
          browserURL: "https://mumbai.polygonscan.com",
        },
      },
    ],
  },

  // ── Rapport de gas (activé via REPORT_GAS=true) ─────────────────────────
  gasReporter: {
    enabled: process.env.REPORT_GAS === "true",
    currency: "USD",
    coinmarketcap: process.env.COINMARKETCAP_API_KEY || "",
    outputFile: "gas-report.txt",
    noColors: true,
    excludeContracts: [],
    src: "./contracts",
  },

  // ── Couverture des tests ─────────────────────────────────────────────────
  // Exécuter avec : npx hardhat coverage
  paths: {
    sources: "./contracts",
    tests: "./test",
    cache: "./cache",
    artifacts: "./artifacts",
  },

  // ── TypeChain — génération des types TypeScript ──────────────────────────
  typechain: {
    outDir: "typechain-types",
    target: "ethers-v6",
  },

  // ── Mocha — configuration des tests ─────────────────────────────────────
  mocha: {
    timeout: 120_000, // 2 minutes par test (important pour les tests async)
  },
};

export default config;
