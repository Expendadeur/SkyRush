// lib/features/auth/otp_screen.dart
// ─────────────────────────────────────────────────────────────────────────────
// Écran de saisie du code OTP à 6 chiffres reçu par SMS Firebase.
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import 'auth_notifier.dart';
import 'auth_state.dart';

class OtpScreen extends ConsumerStatefulWidget {
  const OtpScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  final List<TextEditingController> _ctrls =
      List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _foci = List.generate(6, (_) => FocusNode());

  @override
  void dispose() {
    for (final c in _ctrls) {
      c.dispose();
    }
    for (final f in _foci) {
      f.dispose();
    }
    super.dispose();
  }

  String get _codeComplet => _ctrls.map((c) => c.text).join();

  void _onChiffreSaisi(int index, String value) {
    if (value.length == 1 && index < 5) {
      _foci[index + 1].requestFocus();
    } else if (value.isEmpty && index > 0) {
      _foci[index - 1].requestFocus();
    }
    if (_codeComplet.length == 6) {
      _soumettre();
    }
  }

  void _soumettre() {
    final code = _codeComplet;
    if (code.length != 6) return;
    ref.read(authProvider.notifier).verifierOtp(code);
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    ref.listen<AuthState>(authProvider, (previous, next) {
      if (next.step == AuthStep.kycRequis) {
        context.go('/auth/kyc');
      } else if (next.step == AuthStep.connecte) {
        context.go('/');
      }
      if (next.messageErreur != null) {
        for (final c in _ctrls) {
          c.clear();
        }
        _foci[0].requestFocus();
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
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppConstants.COULEUR_TEXTE),
          onPressed: () => context.go('/auth/login'),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 24),
              const Text('📱', style: TextStyle(fontSize: 56)),
              const SizedBox(height: 20),
              const Text(
                'Vérification SMS',
                style: TextStyle(
                  color: AppConstants.COULEUR_TEXTE,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Entrez le code à 6 chiffres\nenvoyé au ${authState.phoneNumber ?? "votre téléphone"}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppConstants.COULEUR_TEXTE.withOpacity(0.6),
                  fontSize: 15,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 40),

              // ── Champs OTP 6 cases responsives (sans overflow horizontal) ──
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(6, (index) {
                  return Expanded(
                    child: Container(
                      height: 60,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      child: TextFormField(
                        controller: _ctrls[index],
                        focusNode: _foci[index],
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        maxLength: 1,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        style: const TextStyle(
                          color: AppConstants.COULEUR_GAIN,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                        decoration: InputDecoration(
                          counterText: '',
                          contentPadding: EdgeInsets.zero,
                          filled: true,
                          fillColor: AppConstants.COULEUR_ACCENT,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AppConstants.COULEUR_GAIN,
                              width: 2,
                            ),
                          ),
                        ),
                        onChanged: (value) => _onChiffreSaisi(index, value),
                      ),
                    ),
                  );
                }),
              ),

              const SizedBox(height: 36),
              SizedBox(
                width: double.infinity,
                height: 58,
                child: ElevatedButton(
                  onPressed: authState.chargement ? null : _soumettre,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppConstants.COULEUR_GAIN,
                    foregroundColor: Colors.black,
                    disabledBackgroundColor:
                        AppConstants.COULEUR_GAIN.withOpacity(0.3),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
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
                          'VÉRIFIER LE CODE',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.5,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 24),
              TextButton(
                onPressed: authState.chargement
                    ? null
                    : () {
                        if (authState.phoneNumber != null) {
                          ref
                              .read(authProvider.notifier)
                              .envoyerSms(authState.phoneNumber!);
                        }
                      },
                child: Text(
                  'Vous n\'avez pas reçu le code ? Renvoyer',
                  style: TextStyle(
                    color: AppConstants.COULEUR_NEUTRE.withOpacity(0.8),
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
