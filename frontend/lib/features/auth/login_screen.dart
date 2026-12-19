// lib/features/auth/login_screen.dart
// ─────────────────────────────────────────────────────────────────────────────
// Écran de saisie du numéro de téléphone (étape 1 du flux auth).
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  final _formKey = GlobalKey<FormState>();
  final _phoneCtrl = TextEditingController(text: '+257 ');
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
    _phoneCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    ref.listen<AuthState>(authProvider, (previous, next) {
      if (next.step == AuthStep.attenteOtp) {
        context.go('/auth/otp');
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
                        child: Form(
                          key: _formKey,
                          child: Column(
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
                                'SKYFBU',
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
                                  'Entrez votre numéro de téléphone Burundais.\nVous recevrez un code SMS de vérification.',
                                  style: TextStyle(
                                    color: AppConstants.COULEUR_TEXTE.withOpacity(0.6),
                                    fontSize: 14,
                                    height: 1.5,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 28),
                              TextFormField(
                                controller: _phoneCtrl,
                                keyboardType: TextInputType.phone,
                                inputFormatters: [
                                  FilteringTextInputFormatter.allow(
                                      RegExp(r'[\+\d\s\-]')),
                                ],
                                style: const TextStyle(
                                  color: AppConstants.COULEUR_TEXTE,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 2,
                                ),
                                decoration: InputDecoration(
                                  labelText: 'Numéro de téléphone',
                                  hintText: '+257 79 123 456',
                                  labelStyle: TextStyle(
                                    color: AppConstants.COULEUR_GAIN.withOpacity(0.8),
                                  ),
                                  hintStyle: TextStyle(
                                    color: AppConstants.COULEUR_TEXTE.withOpacity(0.3),
                                  ),
                                  prefixIcon: const Icon(
                                    Icons.phone_android,
                                    color: AppConstants.COULEUR_GAIN,
                                  ),
                                  filled: true,
                                  fillColor: AppConstants.COULEUR_ACCENT,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: BorderSide.none,
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: const BorderSide(
                                      color: AppConstants.COULEUR_GAIN,
                                      width: 1.5,
                                    ),
                                  ),
                                  errorBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: const BorderSide(
                                      color: AppConstants.COULEUR_PERTE,
                                    ),
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 18,
                                  ),
                                ),
                                validator: (value) {
                                  if (value == null || value.trim().length < 8) {
                                    return 'Entrez un numéro de téléphone valide';
                                  }
                                  final clean =
                                      value.replaceAll(RegExp(r'\s'), '');
                                  if (!RegExp(r'^\+?257\d{8}$').hasMatch(clean)) {
                                    return 'Format attendu : +257 79 000 000';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 28),
                              SizedBox(
                                width: double.infinity,
                                height: 58,
                                child: ElevatedButton(
                                  onPressed: authState.chargement
                                      ? null
                                      : () {
                                          if (_formKey.currentState!.validate()) {
                                            final numero = _phoneCtrl.text
                                                .replaceAll(RegExp(r'\s'), '');
                                            ref
                                                .read(authProvider.notifier)
                                                .envoyerSms(numero);
                                          }
                                        },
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
                                  child: authState.chargement
                                      ? const SizedBox(
                                          width: 24,
                                          height: 24,
                                          child: CircularProgressIndicator(
                                            color: Colors.black,
                                            strokeWidth: 2.5,
                                          ),
                                        )
                                      : const Text(
                                          'RECEVOIR LE CODE SMS',
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: 1.5,
                                          ),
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
