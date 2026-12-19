// lib/features/auth/kyc_screen.dart
// ─────────────────────────────────────────────────────────────────────────────
// Écran KYC léger : nom complet + numéro Lumicash (Lumitel) + Ecocash (Econet).
// C'est ici que le joueur enregistre ses numéros de paiement mobile money.
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import 'auth_notifier.dart';
import 'auth_state.dart';

class KycScreen extends ConsumerStatefulWidget {
  const KycScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<KycScreen> createState() => _KycScreenState();
}

class _KycScreenState extends ConsumerState<KycScreen> {
  final _formKey        = GlobalKey<FormState>();
  final _nomCtrl        = TextEditingController();
  final _lumicashCtrl   = TextEditingController(text: '+257 ');
  final _ecocashCtrl    = TextEditingController();

  @override
  void dispose() {
    _nomCtrl.dispose();
    _lumicashCtrl.dispose();
    _ecocashCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    ref.listen<AuthState>(authProvider, (_, next) {
      if (next.step == AuthStep.connecte) {
        context.go('/');
      }
      if (next.messageErreur != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:         Text(next.messageErreur!),
            backgroundColor: AppConstants.COULEUR_PERTE,
            behavior:        SnackBarBehavior.floating,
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
        elevation:       0,
        title: const Text(
          'Informations de compte',
          style: TextStyle(color: AppConstants.COULEUR_TEXTE, fontSize: 18),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── En-tête explicatif ──
                Container(
                  padding:      const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color:        const Color(0xFF0D2A0D),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppConstants.COULEUR_GAIN.withOpacity(0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.info_outline,
                        color: AppConstants.COULEUR_GAIN,
                        size:  22,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Ces informations permettent de créditer votre compte '
                          'et d\'effectuer vos retraits via Lumicash (Lumitel) '
                          'ou Ecocash (Econet).',
                          style: TextStyle(
                            color:    AppConstants.COULEUR_TEXTE.withOpacity(0.85),
                            fontSize: 13,
                            height:   1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 32),

                // ── Nom complet ──
                _buildSectionLabel('Nom complet'),
                const SizedBox(height: 8),
                _buildTextField(
                  controller:  _nomCtrl,
                  hint:        'Ex: Jean-Pierre NZAMBIMANA',
                  prefixIcon:  Icons.person_outline,
                  inputType:   TextInputType.name,
                  capitalization: TextCapitalization.words,
                  validator: (v) {
                    if (v == null || v.trim().length < 3) {
                      return 'Entrez votre nom complet (minimum 3 caractères)';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 28),

                // ── Numéro Lumicash (Lumitel) — OBLIGATOIRE ──
                _buildSectionLabel('Numéro Lumicash — Lumitel', required: true),
                const SizedBox(height: 4),
                Text(
                  'Ce numéro recevra vos retraits en priorité.',
                  style: TextStyle(
                    color:    AppConstants.COULEUR_TEXTE.withOpacity(0.5),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 8),
                _buildTextField(
                  controller:   _lumicashCtrl,
                  hint:         '+257 79 000 000',
                  prefixIcon:   Icons.phone_outlined,
                  inputType:    TextInputType.phone,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[\+\d\s\-]')),
                  ],
                  borderColor: AppConstants.COULEUR_GAIN,
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return 'Le numéro Lumicash est obligatoire';
                    }
                    final clean = v.replaceAll(RegExp(r'\s'), '');
                    if (!RegExp(r'^\+?257\d{8}$').hasMatch(clean)) {
                      return 'Format attendu : +257 79 000 000 (Lumitel)';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 28),

                // ── Numéro Ecocash (Econet) — OPTIONNEL ──
                _buildSectionLabel('Numéro Ecocash — Econet', required: false),
                const SizedBox(height: 4),
                Text(
                  'Optionnel. Utilisé si vous n\'avez pas de Lumicash.',
                  style: TextStyle(
                    color:    AppConstants.COULEUR_TEXTE.withOpacity(0.5),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 8),
                _buildTextField(
                  controller:   _ecocashCtrl,
                  hint:         '+257 76 000 000  (optionnel)',
                  prefixIcon:   Icons.phone_outlined,
                  inputType:    TextInputType.phone,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[\+\d\s\-]')),
                  ],
                  borderColor: AppConstants.COULEUR_NEUTRE,
                  validator: (v) {
                    // Optionnel — valider uniquement si rempli
                    if (v != null && v.trim().isNotEmpty) {
                      final clean = v.replaceAll(RegExp(r'\s'), '');
                      if (!RegExp(r'^\+?257\d{8}$').hasMatch(clean)) {
                        return 'Format attendu : +257 76 000 000 (Econet)';
                      }
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 48),

                // ── Bouton Enregistrer ──
                SizedBox(
                  width:  double.infinity,
                  height: 58,
                  child: ElevatedButton(
                    onPressed: authState.chargement
                        ? null
                        : () {
                            if (_formKey.currentState!.validate()) {
                              ref.read(authProvider.notifier).soumettreKyc(
                                nomComplet:    _nomCtrl.text.trim(),
                                lumicashNumber: _lumicashCtrl.text
                                    .replaceAll(RegExp(r'\s'), ''),
                                ecocashNumber: _ecocashCtrl.text.trim().isEmpty
                                    ? null
                                    : _ecocashCtrl.text
                                        .replaceAll(RegExp(r'\s'), ''),
                              );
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
                    ),
                    child: authState.chargement
                        ? const SizedBox(
                            width:  24,
                            height: 24,
                            child: CircularProgressIndicator(
                              color:       Colors.black,
                              strokeWidth: 2.5,
                            ),
                          )
                        : const Text(
                            'ENREGISTRER ET JOUER',
                            style: TextStyle(
                              fontSize:    16,
                              fontWeight:  FontWeight.w900,
                              letterSpacing: 1.5,
                            ),
                          ),
                  ),
                ),

                const SizedBox(height: 16),

                // ── Mention sécurité ──
                Center(
                  child: Text(
                    '🔒 Vos informations sont sécurisées et ne sont\npartagées qu\'avec l\'opérateur du jeu.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color:    AppConstants.COULEUR_TEXTE.withOpacity(0.35),
                      fontSize: 12,
                      height:   1.5,
                    ),
                  ),
                ),

                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Widget helpers ──

  Widget _buildSectionLabel(String label, {bool required = false}) {
    return Row(
      children: [
        Text(
          label,
          style: const TextStyle(
            color:      AppConstants.COULEUR_TEXTE,
            fontSize:   15,
            fontWeight: FontWeight.w600,
          ),
        ),
        if (required) ...[
          const SizedBox(width: 4),
          const Text(
            '*',
            style: TextStyle(color: AppConstants.COULEUR_PERTE, fontSize: 16),
          ),
        ],
      ],
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData prefixIcon,
    TextInputType inputType = TextInputType.text,
    TextCapitalization capitalization = TextCapitalization.none,
    List<TextInputFormatter>? inputFormatters,
    Color? borderColor,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller:      controller,
      keyboardType:    inputType,
      textCapitalization: capitalization,
      inputFormatters: inputFormatters,
      style: const TextStyle(
        color:      AppConstants.COULEUR_TEXTE,
        fontSize:   16,
        fontWeight: FontWeight.w500,
      ),
      decoration: InputDecoration(
        hintText:  hint,
        hintStyle: TextStyle(
          color:    AppConstants.COULEUR_TEXTE.withOpacity(0.3),
          fontSize: 15,
        ),
        prefixIcon: Icon(prefixIcon, color: borderColor ?? AppConstants.COULEUR_GAIN),
        filled:     true,
        fillColor:  AppConstants.COULEUR_ACCENT,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide:   BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: borderColor ?? AppConstants.COULEUR_GAIN,
            width: 1.5,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppConstants.COULEUR_PERTE),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: AppConstants.COULEUR_PERTE,
            width: 1.5,
          ),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20, vertical: 18,
        ),
      ),
      validator: validator,
    );
  }
}
