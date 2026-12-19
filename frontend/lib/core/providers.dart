/**
 * lib/core/providers.dart
 * ─────────────────────────────────────────────────────────────────────────────
 * Déclaration des providers globaux (Riverpod) de l'application.
 * ─────────────────────────────────────────────────────────────────────────────
 */

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import 'package:logger/logger.dart';
import 'package:http/http.dart' as http;
import 'package:web3dart/web3dart.dart';

import 'constants.dart';
import '../services/api_service.dart';
import '../services/blockchain_service.dart';
import '../services/websocket_service.dart';
import '../services/payment_service.dart';

// ── Clé Admin en mémoire (saisie lors de la connexion opérateur) ──
final adminApiKeyProvider = StateProvider<String?>((ref) => null);

// ── Logger Global ──
final loggerProvider = Provider<Logger>((ref) {
  return Logger(
    printer: PrettyPrinter(
      methodCount: 0,
      errorMethodCount: 5,
      lineLength: 80,
      colors: true,
      printEmojis: true,
      dateTimeFormat: DateTimeFormat.onlyTimeAndSinceStart,
    ),
  );
});

// ── Client HTTP (Dio) pour l'API REST ──
final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(BaseOptions(
    baseUrl: AppConstants.API_BASE_URL,
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 15),
    headers: {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    },
  ));

  dio.interceptors.add(InterceptorsWrapper(
    onRequest: (options, handler) {
      final adminKey = ref.read(adminApiKeyProvider);
      if (adminKey != null && adminKey.isNotEmpty) {
        options.headers['X-Admin-Key'] = adminKey;
      }
      ref.read(loggerProvider).d('API REQ: ${options.method} ${options.path}');
      return handler.next(options);
    },
    onError: (DioException e, handler) {
      ref.read(loggerProvider).e('API ERR: ${e.response?.statusCode} - ${e.message}');
      return handler.next(e);
    },
  ));

  return dio;
});

// ── Web3 Client (Ethers/Web3Dart) ──
final web3ClientProvider = Provider<Web3Client>((ref) {
  final httpClient = http.Client();
  return Web3Client(AppConstants.RPC_URL, httpClient);
});

// ── Services d'Infrastructure ──
final apiServiceProvider = Provider<ApiService>((ref) {
  return ApiService(ref.read(dioProvider), ref.read(loggerProvider));
});

final blockchainServiceProvider = Provider<BlockchainService>((ref) {
  return BlockchainService(ref.read(web3ClientProvider), ref.read(loggerProvider));
});

final websocketServiceProvider = Provider<WebsocketService>((ref) {
  return WebsocketService(ref.read(loggerProvider));
});

final paymentServiceProvider = Provider<PaymentService>((ref) {
  return PaymentService(ref.read(apiServiceProvider));
});
