// lib/features/auth/login_screen.dart
// ─────────────────────────────────────────────────────────────────────────────
// Écran de saisie du numéro de téléphone (étape 1 du flux auth).
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import 'auth_notifier.dart';
import 'auth_state.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animCtrl;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _fadeAnim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.12),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut));
    _animCtrl.forward();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    ref.listen<AuthState>(authProvider, (previous, next) {
      // MODIF : après Google, on va directement au KYC ou à l'accueil
      if (next.step == AuthStep.kycRequis) {
        context.go('/auth/kyc');
      } else if (next.step == AuthStep.connecte) {
        context.go('/');
      }
      if (next.messageErreur != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next.messageErreur!),
            backgroundColor: AppConstants.COULEUR_PERTE,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    });

    return Scaffold(
      backgroundColor: AppConstants.COULEUR_FOND,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0D1F0D), Color(0xFF0D0D0D)],
          ),
        ),
        child: SafeArea(
          child: FadeTransition(
            opacity: _fadeAnim,
            child: SlideTransition(
              position: _slideAnim,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 28.0),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: constraints.maxHeight),
                      child: IntrinsicHeight(
                        child: Column( // MODIF : plus de formulaire
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              const SizedBox(height: 48),
                              ClipOval(
                                child: Image.asset(
                                  'assets/icon/icone.jpg',
                                  width: 96,
                                  height: 96,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              const SizedBox(height: 16),
                              const Text(
                                'SKYRush',
                                style: TextStyle(
                                  color: AppConstants.COULEUR_GAIN,
                                  fontSize: 28,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 4,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Jeu en ligne — Burundi',
                                style: TextStyle(
                                  color: AppConstants.COULEUR_TEXTE.withOpacity(0.5),
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 48),
                              const Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  'Connexion',
                                  style: TextStyle(
                                    color: AppConstants.COULEUR_TEXTE,
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  'Connectez-vous avec votre compte Google pour continuer.', // MODIF
                                  style: TextStyle(
                                    color: AppConstants.COULEUR_TEXTE.withOpacity(0.6),
                                    fontSize: 14,
                                    height: 1.5,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 28),
                              // MODIF : bouton Google à la place du numéro + SMS
                              SizedBox(
                                width: double.infinity,
                                height: 58,
                                child: ElevatedButton.icon(
                                  onPressed: authState.chargement
                                      ? null
                                      : () => ref
                                          .read(authProvider.notifier)
                                          .connecterAvecGoogle(),
                                  icon: authState.chargement
                                      ? const SizedBox(
                                          width: 24,
                                          height: 24,
                                          child: CircularProgressIndicator(
                                            color: Colors.black,
                                            strokeWidth: 2.5,
                                          ),
                                        )
                                      : const Icon(Icons.account_circle),
                                  label: const Text(
                                    'CONTINUER AVEC GOOGLE',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 1,
                                    ),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppConstants.COULEUR_GAIN,
                                    foregroundColor: Colors.black,
                                    disabledBackgroundColor:
                                        AppConstants.COULEUR_GAIN.withOpacity(0.3),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    elevation: 4,
                                  ),
                                ),
                              ),
                              const Spacer(),
                              const SizedBox(height: 24),
                              Padding(
                                padding: const EdgeInsets.only(bottom: 24.0),
                                child: Text(
                                  'En vous connectant, vous acceptez les conditions\nd\'utilisation. Réservé aux personnes de 18 ans et plus.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: AppConstants.COULEUR_TEXTE.withOpacity(0.35),
                                    fontSize: 12,
                                    height: 1.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}