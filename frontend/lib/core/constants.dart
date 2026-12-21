/**
 * lib/core/constants.dart
 * ─────────────────────────────────────────────────────────────────────────────
 * Toutes les constantes du projet CrashGame FBU.
 * Utilise --dart-define en production pour surcharger URLs et adresses.
 * ─────────────────────────────────────────────────────────────────────────────
 */

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

class AppConstants {
  // ── Réseau Blockchain ──
  static const String RPC_URL = String.fromEnvironment(
    'RPC_URL',
    defaultValue: 'https://polygon-amoy.g.alchemy.com/v2/alch_Kdvfo5vafVexnPW9bms7P',
  );
  static const String WS_RPC_URL = String.fromEnvironment(
    'WS_RPC_URL',
    defaultValue: 'wss://polygon-amoy.g.alchemy.com/v2/alch_Kdvfo5vafVexnPW9bms7P',
  );
  static const String CONTRACT_ADDRESS = String.fromEnvironment(
    'CONTRACT_ADDRESS',
    defaultValue: '0x2F6bC0a3b6bdd0A65B83D80a40e103a3de030571',
  );
  static const int CHAIN_ID = int.fromEnvironment('CHAIN_ID', defaultValue: 80002);

  // ── Backend Node.js ──
  static const String _apiBaseEnv = String.fromEnvironment('API_BASE_URL', defaultValue: 'https://skyrush-yldr.onrender.com/api'); // MODIF : ajout de /api
  static const String _wsBaseEnv = String.fromEnvironment('WS_URL', defaultValue: '');

  static String get API_BASE_URL {
    if (_apiBaseEnv.isNotEmpty) return _apiBaseEnv;
    return kIsWeb ? 'https://skyrush-yldr.onrender.com/api' : 'https://skyrush-yldr.onrender.com/api';
  }

  static String get WS_URL {
    if (_wsBaseEnv.isNotEmpty) return _wsBaseEnv;
    return 'wss://skyrush-yldr.onrender.com'; // MODIF : serveur Render (avant : adresse d'émulateur)
  }

  // ── Numéros Opérateur Mobile Money (Burundi) ──
  static const String OPERATOR_LUMICASH_NUMBER = String.fromEnvironment(
    'OPERATOR_LUMICASH',
    defaultValue: '+257 79 000 000',
  );
  static const String OPERATOR_ECOCASH_NUMBER = String.fromEnvironment(
    'OPERATOR_ECOCASH',
    defaultValue: '+257 76 000 000',
  );

  // ── Règles du jeu (miroir du Smart Contract) ──
  static const int MIN_BET_INTERNE = 10000;            // 100 FBU en centimes
  static const int MAX_AUTOCASHOUT_X100 = 10000;       // 100×
  static const int MAX_PLAYERS = 50;
  static const int CAPITAL_CRITIQUE_INTERNE = 20000000; // 200 000 FBU en centimes
  static const int MISE_MAX_CRITIQUE_INTERNE = 50000;  // 500 FBU en centimes

  // ── UI (Couleurs) ──
  static const Color COULEUR_FOND = Color(0xFF0D0D0D);
  static const Color COULEUR_GAIN = Color(0xFF00FF88);
  static const Color COULEUR_PERTE = Color(0xFFFF3333);
  static const Color COULEUR_NEUTRE = Color(0xFFFFD700);
  static const Color COULEUR_TEXTE = Color(0xFFFFFFFF);
  static const Color COULEUR_ACCENT = Color(0xFF2B2B2B);
}