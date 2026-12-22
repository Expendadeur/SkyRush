// lib/services/api_service.dart
// ─────────────────────────────────────────────────────────────────────────────
// Appels API REST vers le Backend Node.js.
// Méthodes génériques get/post + helpers spécifiques domaine.
// ─────────────────────────────────────────────────────────────────────────────

import 'package:dio/dio.dart';
import 'package:logger/logger.dart';

class ApiService {
  final Dio _dio;
  final Logger _logger;

  ApiService(this._dio, this._logger);

  // AJOUT : accepte {error: {message}}, {error: "..."} ou {message: "..."}
  String? _extraireMessage(dynamic data) {
    if (data is! Map) return null;
    final erreur = data['error'];
    if (erreur is Map) return erreur['message']?.toString();
    return (erreur ?? data['message'])?.toString();
  }

  // AJOUT : message lisible avec code HTTP et URL appelée
  String _messageErreur(DioException e) {
    final reponse = e.response;
    if (reponse == null) return e.message ?? 'Erreur réseau';
    final detail = _extraireMessage(reponse.data) ?? 'réponse non reconnue';
    _logger.e('Corps de la réponse : ${reponse.data}');
    return 'HTTP ${reponse.statusCode} ${reponse.realUri.path} : $detail';
  }

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? queryParams,
    Map<String, String>? headers,
  }) async {
    try {
      final response = await _dio.get(
        path,
        queryParameters: queryParams,
        options: headers != null ? Options(headers: headers) : null,
      );
      if (response.statusCode == 200 && response.data != null) {
        // MODIF : vérifie que la réponse est bien un objet JSON
        if (response.data is! Map) {
          throw Exception(
              'Réponse non JSON (${response.statusCode}) de ${response.realUri}');
        }
        if (response.data['success'] == true) {
          return response.data as Map<String, dynamic>;
        }
        final errMsg = _extraireMessage(response.data) ?? 'Erreur API'; // MODIF
        _logger.w('ApiService GET erreur logique: $errMsg');
        throw Exception(errMsg);
      }
      throw Exception('Réponse inattendue : ${response.statusCode}');
    } on DioException catch (e) {
      final msg = _messageErreur(e); // MODIF : lecture sûre de l'erreur
      _logger.e('ApiService GET DioException: $msg');
      throw Exception(msg);
    } catch (e) {
      _logger.e('ApiService GET Exception: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> post(
    String path,
    Map<String, dynamic> body, {
    Map<String, String>? headers,
  }) async {
    try {
      final response = await _dio.post(
        path,
        data: body,
        options: headers != null ? Options(headers: headers) : null,
      );
      if ((response.statusCode == 200 || response.statusCode == 201) &&
          response.data != null) {
        // MODIF : vérifie que la réponse est bien un objet JSON
        if (response.data is! Map) {
          throw Exception(
              'Réponse non JSON (${response.statusCode}) de ${response.realUri}');
        }
        if (response.data['success'] == true) {
          return response.data as Map<String, dynamic>;
        }
        final errMsg = _extraireMessage(response.data) ?? 'Erreur API'; // MODIF
        _logger.w('ApiService POST erreur logique: $errMsg');
        throw Exception(errMsg);
      }
      throw Exception('Réponse inattendue : ${response.statusCode}');
    } on DioException catch (e) {
      final msg = _messageErreur(e); // MODIF : lecture sûre de l'erreur
      _logger.e('ApiService POST DioException: $msg');
      throw Exception(msg);
    } catch (e) {
      _logger.e('ApiService POST Exception: $e');
      rethrow;
    }
  }

  // ── Utilisateurs & KYC ──

  Future<Map<String, dynamic>> initUser(String walletAddress) async {
    return post('/users/init', {'walletAddress': walletAddress});
  }

  Future<Map<String, dynamic>> soumettreKyc({
    required String walletAddress,
    required String phoneNumber,
    required String nomComplet,
    required String lumicashNumber,
    String? ecocashNumber,
  }) async {
    return post('/users/kyc', {
      'walletAddress': walletAddress,
      'phoneNumber': phoneNumber,
      'nomComplet': nomComplet,
      'lumicashNumber': lumicashNumber,
      if (ecocashNumber != null && ecocashNumber.isNotEmpty)
        'ecocashNumber': ecocashNumber,
    });
  }

  // ── Jeu & Rounds ──

  Future<Map<String, dynamic>> getCurrentRound() async {
    return get('/rounds/current');
  }

  Future<Map<String, dynamic>> getGameState() async {
    return get('/game/state');
  }

  Future<Map<String, dynamic>> getRecentRounds({int limit = 20}) async {
    return get('/rounds/history', queryParams: {'limit': '$limit'});
  }

  // AJOUT : état en direct du moteur de jeu
  Future<Map<String, dynamic>> getGameState() async {
    return get('/game/state');
  }

  Future<Map<String, dynamic>> getPlayerBalance(String walletAddress) async {
    return get('/game/player/$walletAddress');
  }

  Future<Map<String, dynamic>> placeBet({
    required String walletAddress,
    required int miseInterne,
    int autoCashoutX100 = 0,
  }) async {
    return post('/game/bet', {
      'walletAddress': walletAddress,
      'miseInterne': miseInterne,
      'autoCashoutX100': autoCashoutX100,
    });
  }

  Future<Map<String, dynamic>> cashout(String walletAddress) async {
    return post('/game/cashout', {'walletAddress': walletAddress});
  }

  // ── Historique & Transactions ──

  Future<Map<String, dynamic>> getPlayerSessions(
    String walletAddress, {
    int page = 1,
    int limit = 20,
  }) async {
    return get(
      '/sessions/$walletAddress',
      queryParams: {'page': '$page', 'limit': '$limit'},
    );
  }

  Future<Map<String, dynamic>> getPlayerTransactions(
    String walletAddress, {
    String? type,
    String? statut,
    int page = 1,
    int limit = 20,
  }) async {
    return get(
      '/transactions/$walletAddress',
      queryParams: {
        'page': '$page',
        'limit': '$limit',
        if (type != null) 'type': type,
        if (statut != null) 'statut': statut,
      },
    );
  }

  // ── Administration ──

  Future<Map<String, dynamic>> getHouseCapital() async {
    return get('/house/capital');
  }

  Future<Map<String, dynamic>> getHouseStats({int days = 7}) async {
    return get('/admin/stats/aggregated', queryParams: {'days': '$days'});
  }

  Future<Map<String, dynamic>> getPendingTransactions(String type) async {
    return get('/admin/transactions/pending', queryParams: {'type': type});
  }

  Future<Map<String, dynamic>> validateTransactionAdmin(int txId, {String? note}) async {
    return post('/admin/transactions/$txId/validate', {
      if (note != null && note.isNotEmpty) 'note': note,
    });
  }

  Future<Map<String, dynamic>> rejectTransactionAdmin(int txId, String raison) async {
    return post('/admin/transactions/$txId/reject', {'raison': raison});
  }

  Future<Map<String, dynamic>> injectCapitalAdmin(int montantInterne) async {
    return post('/admin/inject-capital', {'montantInterne': montantInterne});
  }

  Future<Map<String, dynamic>> startGameLoopAdmin() async {
    return post('/admin/game-loop/start', {});
  }

  Future<Map<String, dynamic>> stopGameLoopAdmin() async {
    return post('/admin/game-loop/stop', {});
  }
}