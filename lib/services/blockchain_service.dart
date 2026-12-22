/**
 * lib/services/blockchain_service.dart
 * ─────────────────────────────────────────────────────────────────────────────
 * Communication directe avec le Smart Contract CrashGameFBU via web3dart.
 * ─────────────────────────────────────────────────────────────────────────────
 */

import 'package:web3dart/web3dart.dart';
import 'package:logger/logger.dart';

import '../core/constants.dart';

class BlockchainService {
  final Web3Client _web3client;
  final Logger _logger;

  DeployedContract? _contract;
  ContractFunction? _getMiseMax;
  ContractFunction? _getEtatRound;
  ContractFunction? _getInfosJoueur;
  ContractFunction? _totalHouseCapital;
  ContractFunction? _verifierProvablyFair;
  ContractFunction? _placerMise;
  ContractFunction? _demanderRetrait;

  BlockchainService(this._web3client, this._logger) {
    _initContract();
  }

  void _initContract() {
    if (AppConstants.CONTRACT_ADDRESS ==
            '0x0000000000000000000000000000000000000000' ||
        AppConstants.CONTRACT_ADDRESS.contains('CONTRACT_ADDRESS_HERE')) {
      _logger.w('CONTRACT_ADDRESS non configurée : mode lecture via API backend.');
      return;
    }

    try {
      const String abiJson = '''[
        {"inputs":[],"name":"getMiseMax","outputs":[{"internalType":"uint256","name":"","type":"uint256"}],"stateMutability":"view","type":"function"},
        {"inputs":[],"name":"totalHouseCapital","outputs":[{"internalType":"uint256","name":"","type":"uint256"}],"stateMutability":"view","type":"function"},
        {"inputs":[],"name":"getEtatRound","outputs":[{"internalType":"uint256","name":"roundId_","type":"uint256"},{"internalType":"bool","name":"enAttente","type":"bool"},{"internalType":"bool","name":"enVol","type":"bool"},{"internalType":"uint256","name":"nbJoueurs","type":"uint256"},{"internalType":"bytes32","name":"seedHash_","type":"bytes32"}],"stateMutability":"view","type":"function"},
        {"inputs":[{"internalType":"address","name":"joueur","type":"address"}],"name":"getInfosJoueur","outputs":[{"internalType":"uint256","name":"soldeInterne","type":"uint256"},{"internalType":"uint256","name":"miseActiveInterne","type":"uint256"},{"internalType":"uint256","name":"retraitEnAttenteInterne","type":"uint256"},{"internalType":"bool","name":"aMiseCeRound","type":"bool"}],"stateMutability":"view","type":"function"},
        {"inputs":[{"internalType":"uint256","name":"roundId","type":"uint256"},{"internalType":"bytes32","name":"seedRevele","type":"bytes32"}],"name":"verifierProvablyFair","outputs":[{"internalType":"uint256","name":"crashPointCalculeX100","type":"uint256"}],"stateMutability":"view","type":"function"},
        {"inputs":[{"internalType":"uint256","name":"miseInterne","type":"uint256"},{"internalType":"uint256","name":"autoCashoutX100_","type":"uint256"}],"name":"placerMise","outputs":[],"stateMutability":"nonpayable","type":"function"},
        {"inputs":[{"internalType":"uint256","name":"montantInterne","type":"uint256"}],"name":"demanderRetrait","outputs":[],"stateMutability":"nonpayable","type":"function"}
      ]''';

      final contractAddress = EthereumAddress.fromHex(AppConstants.CONTRACT_ADDRESS);

      _contract = DeployedContract(
        ContractAbi.fromJson(abiJson, 'CrashGameFBU'),
        contractAddress,
      );

      _getMiseMax = _contract!.function('getMiseMax');
      _getEtatRound = _contract!.function('getEtatRound');
      _getInfosJoueur = _contract!.function('getInfosJoueur');
      _totalHouseCapital = _contract!.function('totalHouseCapital');
      _verifierProvablyFair = _contract!.function('verifierProvablyFair');
      _placerMise = _contract!.function('placerMise');
      _demanderRetrait = _contract!.function('demanderRetrait');

      _logger.i('Smart Contract initialisé avec succès.');
    } catch (e) {
      _logger.e('Erreur initialisation Smart Contract: $e');
    }
  }

  // ── FONCTIONS VIEW ──

  Future<int> getMiseMax() async {
    if (_contract == null) return AppConstants.MISE_MAX_CRITIQUE_INTERNE;
    try {
      final result = await _web3client.call(
        contract: _contract!,
        function: _getMiseMax!,
        params: [],
      );
      return (result[0] as BigInt).toInt();
    } catch (e) {
      _logger.w('Erreur getMiseMax: $e');
      return AppConstants.MISE_MAX_CRITIQUE_INTERNE;
    }
  }

  Future<int?> getTotalHouseCapital() async {
    if (_contract == null) return null;
    try {
      final result = await _web3client.call(
        contract: _contract!,
        function: _totalHouseCapital!,
        params: [],
      );
      return (result[0] as BigInt).toInt();
    } catch (e) {
      _logger.w('Erreur totalHouseCapital: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>?> getEtatRound() async {
    if (_contract == null) return null;
    try {
      final result = await _web3client.call(
        contract: _contract!,
        function: _getEtatRound!,
        params: [],
      );
      return {
        'roundId': (result[0] as BigInt).toInt(),
        'enAttente': result[1] as bool,
        'enVol': result[2] as bool,
        'nbJoueurs': (result[3] as BigInt).toInt(),
      };
    } catch (e) {
      _logger.w('Erreur getEtatRound: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>?> getInfosJoueur(String walletAddress) async {
    if (_contract == null) return null;
    try {
      final address = EthereumAddress.fromHex(walletAddress);
      final result = await _web3client.call(
        contract: _contract!,
        function: _getInfosJoueur!,
        params: [address],
      );
      return {
        'soldeInterne': (result[0] as BigInt).toInt(),
        'miseActiveInterne': (result[1] as BigInt).toInt(),
        'retraitEnAttenteInterne': (result[2] as BigInt).toInt(),
        'aMiseCeRound': result[3] as bool,
      };
    } catch (e) {
      _logger.w('Erreur getInfosJoueur: $e');
      return null;
    }
  }

  Future<int?> verifierProvablyFair(int roundId, List<int> seedBytes32) async {
    if (_contract == null) return null;
    try {
      final result = await _web3client.call(
        contract: _contract!,
        function: _verifierProvablyFair!,
        params: [BigInt.from(roundId), seedBytes32],
      );
      return (result[0] as BigInt).toInt();
    } catch (e) {
      _logger.w('Erreur verifierProvablyFair: $e');
      return null;
    }
  }

  // ── FONCTIONS WRITE DIRECTES (si wallet client avec gas disponible) ──

  Future<String?> placerMise(
    EthPrivateKey credentials,
    int miseInterne,
    int autoCashoutX100,
  ) async {
    if (_contract == null) return null;
    try {
      final txHash = await _web3client.sendTransaction(
        credentials,
        Transaction.callContract(
          contract: _contract!,
          function: _placerMise!,
          parameters: [BigInt.from(miseInterne), BigInt.from(autoCashoutX100)],
        ),
        chainId: AppConstants.CHAIN_ID,
      );
      _logger.i('Mise placée on-chain. TxHash: $txHash');
      return txHash;
    } catch (e) {
      _logger.e('Erreur placerMise: $e');
      rethrow;
    }
  }

  Future<String?> demanderRetrait(
    EthPrivateKey credentials,
    int montantInterne,
  ) async {
    if (_contract == null) return null;
    try {
      final txHash = await _web3client.sendTransaction(
        credentials,
        Transaction.callContract(
          contract: _contract!,
          function: _demanderRetrait!,
          parameters: [BigInt.from(montantInterne)],
        ),
        chainId: AppConstants.CHAIN_ID,
      );
      _logger.i('Demande de retrait envoyée. TxHash: $txHash');
      return txHash;
    } catch (e) {
      _logger.e('Erreur demanderRetrait: $e');
      rethrow;
    }
  }
}
