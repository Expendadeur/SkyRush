/**
 * lib/features/admin/admin_auth.dart
 * ─────────────────────────────────────────────────────────────────────────────
 * Écran de connexion sécurisé pour l'opérateur (vérifie X-Admin-Key côté API).
 * ─────────────────────────────────────────────────────────────────────────────
 */

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import 'admin_notifier.dart';
import 'admin_screen.dart';

class AdminAuthScreen extends ConsumerStatefulWidget {
  const AdminAuthScreen({Key? key}) : super(key: key);

  @override
  _AdminAuthScreenState createState() => _AdminAuthScreenState();
}

class _AdminAuthScreenState extends ConsumerState<AdminAuthScreen> {
  final TextEditingController _passwordController = TextEditingController();

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  void _login() {
    ref.read(adminProvider.notifier).authenticate(_passwordController.text);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(adminProvider);

    if (state.isAuthenticated) {
      return const AdminScreen();
    }

    return Scaffold(
      backgroundColor: AppConstants.COULEUR_FOND,
      appBar: AppBar(
        title: const Text('ADMINISTRATION'),
        backgroundColor: AppConstants.COULEUR_ACCENT,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/'),
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.security, size: 80, color: Colors.orange),
              const SizedBox(height: 24),
              if (state.messageErreur != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16.0),
                  child: Text(
                    state.messageErreur!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppConstants.COULEUR_PERTE),
                  ),
                ),
              TextField(
                controller: _passwordController,
                obscureText: true,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Clé administrateur (ADMIN_API_KEY)',
                  prefixIcon: Icon(Icons.lock, color: Colors.grey),
                ),
                onSubmitted: (_) => _login(),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  onPressed: state.chargement ? null : _login,
                  child: state.chargement
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            color: Colors.black,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          'ACCÉDER AU PANEL',
                          style: TextStyle(
                            color: Colors.black,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}
