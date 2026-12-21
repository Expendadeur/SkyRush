// lib/app/app.dart
// ─────────────────────────────────────────────────────────────────────────────
// Widget Racine MaterialApp configuré avec GoRouter (via routerProvider) et Riverpod.
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'router.dart';
import 'theme.dart';

class CrashGameApp extends ConsumerWidget {
  const CrashGameApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Le router est lu depuis routerProvider pour bénéficier du refreshListenable auth
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title:                  'SkyRush',
      theme:                  appTheme,
      routerConfig:           router,
      debugShowCheckedModeBanner: false,
    );
  }
}
