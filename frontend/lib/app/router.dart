// lib/app/router.dart
// ─────────────────────────────────────────────────────────────────────────────
// Configuration GoRouter avec toutes les routes et les guards d'authentification.
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/auth_notifier.dart';
import '../features/auth/auth_state.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/otp_screen.dart';
import '../features/auth/kyc_screen.dart';
import '../features/crash_game/crash_screen.dart';
import '../features/wallet/wallet_screen.dart';
import '../features/wallet/deposit_screen.dart';
import '../features/wallet/withdrawal_screen.dart';
import '../features/history/history_screen.dart';
import '../features/admin/admin_auth.dart';
import '../features/admin/admin_screen.dart';
import '../features/admin/deposits_screen.dart';
import '../features/admin/withdrawals_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/',
    refreshListenable: _AuthListenable(ref),
    redirect: (context, routerState) {
      final authState = ref.read(authProvider);
      final path = routerState.matchedLocation;

      // Le panel Admin possède sa propre authentification (X-Admin-Key)
      if (path.startsWith('/admin')) {
        return null;
      }

      final routesPubliques = ['/auth/login', '/auth/otp', '/auth/kyc'];
      final estRouteAuth = routesPubliques.contains(path);

      // Si connecté Firebase mais KYC manquant → forcer /auth/kyc (AVANT !estConnecte)
      if (authState.step == AuthStep.kycRequis) {
        return path == '/auth/kyc' ? null : '/auth/kyc';
      }

      // Si pas connecté et tentative d'accéder à une route protégée
      if (!authState.estConnecte && !estRouteAuth) {
        return '/auth/login';
      }

      // Si déjà connecté et accès à une route auth → accueil
      if (authState.estConnecte && estRouteAuth) {
        return '/';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/auth/login',
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/auth/otp',
        name: 'otp',
        builder: (context, state) => const OtpScreen(),
      ),
      GoRoute(
        path: '/auth/kyc',
        name: 'kyc',
        builder: (context, state) => const KycScreen(),
      ),
      GoRoute(
        path: '/',
        name: 'crash',
        builder: (context, state) => const CrashScreen(),
      ),
      GoRoute(
        path: '/wallet',
        name: 'wallet',
        builder: (context, state) => const WalletScreen(),
        routes: [
          GoRoute(
            path: 'deposit',
            name: 'deposit',
            builder: (context, state) => const DepositScreen(),
          ),
          GoRoute(
            path: 'withdraw',
            name: 'withdraw',
            builder: (context, state) => const WithdrawalScreen(),
          ),
        ],
      ),
      GoRoute(
        path: '/history',
        name: 'history',
        builder: (context, state) => const HistoryScreen(),
      ),
      GoRoute(
        path: '/admin',
        name: 'admin-auth',
        builder: (context, state) => const AdminAuthScreen(),
        routes: [
          GoRoute(
            path: 'dashboard',
            name: 'admin-dashboard',
            builder: (context, state) => const AdminScreen(),
          ),
          GoRoute(
            path: 'deposits',
            name: 'admin-deposits',
            builder: (context, state) => const DepositsScreen(),
          ),
          GoRoute(
            path: 'withdrawals',
            name: 'admin-withdrawals',
            builder: (context, state) => const WithdrawalsScreen(),
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      backgroundColor: const Color(0xFF0D0D0D),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('😵', style: TextStyle(fontSize: 48)),
            const SizedBox(height: 16),
            const Text(
              'Page introuvable',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              state.uri.toString(),
              style: const TextStyle(color: Colors.grey, fontSize: 13),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => context.go('/'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00FF88),
                foregroundColor: Colors.black,
              ),
              child: const Text('Retour à l\'accueil'),
            ),
          ],
        ),
      ),
    ),
  );
});

class _AuthListenable extends ChangeNotifier {
  _AuthListenable(Ref ref) {
    ref.listen<AuthState>(authProvider, (_, __) => notifyListeners());
  }
}
