// lib/main.dart
// ─────────────────────────────────────────────────────────────────────────────
// Point d'entrée principal de l'application Flutter.
// Initialise Firebase avant le lancement du ProviderScope Riverpod.
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';
import 'app/app.dart';

void main() async {
  // Garantir l'initialisation des bindings Flutter avant le code asynchrone
  WidgetsFlutterBinding.ensureInitialized();

  // Forcer l'orientation portrait uniquement (application mobile)
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Initialisation de Firebase (Auth SMS via Lumicash/Ecocash OTP)
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Lancement de l'application enveloppée dans un ProviderScope (Riverpod)
  runApp(
    const ProviderScope(
      child: CrashGameApp(),
    ),
  );
}
