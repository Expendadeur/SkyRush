/**
 * lib/services/websocket_service.dart
 * ─────────────────────────────────────────────────────────────────────────────
 * Connexion Socket.IO v4 (via web_socket_channel Engine.IO) avec reconnexion.
 * ─────────────────────────────────────────────────────────────────────────────
 */

import 'dart:async';
import 'dart:convert';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:logger/logger.dart';

import '../core/constants.dart';

class WebsocketService {
  final Logger _logger;
  WebSocketChannel? _channel;
  StreamSubscription? _subscription;

  final _eventController = StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get eventStream => _eventController.stream;

  bool _isConnected = false;
  bool _socketIoReady = false;
  String? _activeWallet;
  Timer? _reconnectTimer;

  WebsocketService(this._logger);

  void connect() {
    if (_isConnected) return;

    try {
      final wsUrl =
          Uri.parse('${AppConstants.WS_URL}/socket.io/?EIO=4&transport=websocket');
      _channel = WebSocketChannel.connect(wsUrl);
      _isConnected = true;

      _subscription = _channel!.stream.listen(
        (message) {
          _handleMessage(message.toString());
        },
        onDone: () {
          _logger.w('WebSocket déconnecté (onDone).');
          _isConnected = false;
          _socketIoReady = false;
          _scheduleReconnect();
        },
        onError: (error) {
          _logger.e('WebSocket Erreur: $error');
          _isConnected = false;
          _socketIoReady = false;
          _scheduleReconnect();
        },
      );

      _logger.i('Connexion WebSocket initiée.');
    } catch (e) {
      _logger.e('Exception lors de la connexion WS: $e');
      _isConnected = false;
      _socketIoReady = false;
      _scheduleReconnect();
    }
  }

  void _scheduleReconnect() {
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(const Duration(seconds: 3), () {
      _logger.i('Tentative de reconnexion WS...');
      connect();
    });
  }

  void _handleMessage(String rawMessage) {
    if (rawMessage.startsWith('0')) {
      // Engine.IO Open → connecte le namespace par défaut Socket.IO
      _channel?.sink.add('40');
      return;
    }

    if (rawMessage.startsWith('40')) {
      // Namespace Socket.IO prêt
      _socketIoReady = true;
      if (_activeWallet != null) {
        emit('rejoindre_round', {'walletAddress': _activeWallet});
      }
      return;
    }

    if (rawMessage == '2') {
      _channel?.sink.add('3');
      return;
    }

    if (rawMessage.startsWith('42')) {
      try {
        final payload = rawMessage.substring(2);
        final List<dynamic> parsed = jsonDecode(payload) as List<dynamic>;

        if (parsed.length >= 2) {
          final String eventName = parsed[0] as String;
          final Map<String, dynamic> eventData =
              Map<String, dynamic>.from(parsed[1] as Map);

          _eventController.add({
            'event': eventName,
            'data': eventData,
          });
        }
      } catch (e) {
        _logger.w('Erreur décodage payload Socket.IO : $e');
      }
    }
  }

  void rejoindreRound(String walletAddress) {
    _activeWallet = walletAddress.toLowerCase();
    if (_socketIoReady) {
      emit('rejoindre_round', {'walletAddress': _activeWallet});
    }
  }

  void quitterRound(String walletAddress) {
    if (_socketIoReady) {
      emit('quitter_round', {'walletAddress': walletAddress.toLowerCase()});
    }
    _activeWallet = null;
  }

  void emit(String event, Map<String, dynamic> data) {
    if (!_isConnected || _channel == null) return;
    try {
      final payload = jsonEncode([event, data]);
      _channel!.sink.add('42$payload');
    } catch (e) {
      _logger.e('Erreur lors du emit WS : $e');
    }
  }

  void disconnect() {
    _reconnectTimer?.cancel();
    _subscription?.cancel();
    _channel?.sink.close();
    _isConnected = false;
    _socketIoReady = false;
    _logger.i('WebSocket déconnecté manuellement.');
  }
}
