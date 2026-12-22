/**
 * lib/features/wallet/deposit_screen.dart
 * ─────────────────────────────────────────────────────────────────────────────
 * Écran d'instructions pour effectuer un dépôt via Lumicash ou Ecocash.
 * ─────────────────────────────────────────────────────────────────────────────
 */

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants.dart';
import '../../core/providers.dart';
import '../../core/utils/validators.dart';
import '../auth/auth_notifier.dart';
import 'wallet_notifier.dart';

class DepositScreen extends ConsumerStatefulWidget {
  const DepositScreen({Key? key}) : super(key: key);

  @override
  _DepositScreenState createState() => _DepositScreenState();
}

class _DepositScreenState extends ConsumerState<DepositScreen> {
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  String _reference = '';
  String _paymentMethod = 'lumicash';
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    final walletAddress = ref.read(walletProvider).walletAddress;
    _reference = ref.read(paymentServiceProvider).generateReference(walletAddress);
    final auth = ref.read(authProvider);
    _phoneController.text = auth.lumicashNumber ?? auth.phoneNumber ?? '';
    _saveReferenceLocal(_reference);
  }

  Future<void> _saveReferenceLocal(String reference) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('last_deposit_reference', reference);
  }

  @override
  void dispose() {
    _amountController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _copyToClipboard(String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$label copié au presse-papier')),
    );
  }

  Future<void> _soumettreDepot() async {
    final montantStr = _amountController.text.trim();
    final montantFBU = int.tryParse(montantStr);
    if (montantFBU == null || montantFBU < 100) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Montant minimum : 100 FBU'),
          backgroundColor: AppConstants.COULEUR_PERTE,
        ),
      );
      return;
    }

    final phone = _phoneController.text.trim();
    final phoneErr = AppValidators.validerTelephone(phone);
    if (phoneErr != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(phoneErr),
          backgroundColor: AppConstants.COULEUR_PERTE,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final walletAddress = ref.read(walletProvider).walletAddress;
      final success = await ref.read(paymentServiceProvider).initiateDeposit(
            walletAddress: walletAddress,
            montantInterne: montantFBU * 100,
            phoneNumber: phone,
            paymentMethod: _paymentMethod,
            referencePaiement: _reference,
          );

      if (success && mounted) {
        await ref.read(walletProvider.notifier).refreshSolde();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Demande de dépôt enregistrée ! Votre solde sera crédité après confirmation.',
            ),
            backgroundColor: Colors.green,
          ),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur : $e'),
            backgroundColor: AppConstants.COULEUR_PERTE,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final String numeroOperateur = _paymentMethod == 'lumicash'
        ? AppConstants.OPERATOR_LUMICASH_NUMBER
        : AppConstants.OPERATOR_ECOCASH_NUMBER;

    return Scaffold(
      backgroundColor: AppConstants.COULEUR_FOND,
      appBar: AppBar(
        title: const Text('FAIRE UN DÉPÔT'),
        backgroundColor: AppConstants.COULEUR_ACCENT,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'INSTRUCTIONS ${_paymentMethod.toUpperCase()}',
              style: const TextStyle(
                color: AppConstants.COULEUR_GAIN,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),

            // Sélecteur Lumicash / Ecocash
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'lumicash', label: Text('Lumicash')),
                ButtonSegment(value: 'ecocash', label: Text('Ecocash')),
              ],
              selected: {_paymentMethod},
              onSelectionChanged: (selection) {
                final auth = ref.read(authProvider);
                setState(() {
                  _paymentMethod = selection.first;
                  if (_paymentMethod == 'ecocash' &&
                      auth.ecocashNumber != null &&
                      auth.ecocashNumber!.isNotEmpty) {
                    _phoneController.text = auth.ecocashNumber!;
                  } else if (_paymentMethod == 'lumicash' &&
                      auth.lumicashNumber != null) {
                    _phoneController.text = auth.lumicashNumber!;
                  }
                });
              },
            ),
            const SizedBox(height: 20),

            _InstructionStep(
              step: '1',
              title: 'Numéro de réception opérateur',
              value: numeroOperateur,
              onCopy: () => _copyToClipboard(numeroOperateur, 'Numéro'),
            ),

            Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppConstants.COULEUR_ACCENT,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('2. Montant (minimum 100 FBU) :',
                      style: TextStyle(color: Colors.white70)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _amountController,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold),
                    decoration: const InputDecoration(
                      hintText: 'Ex: 5000',
                      hintStyle: TextStyle(color: Colors.white30),
                      suffixText: 'FBU',
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text('Votre numéro expéditeur :',
                      style: TextStyle(color: Colors.white70)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    style: const TextStyle(color: Colors.white, fontSize: 16),
                    decoration: const InputDecoration(
                      hintText: '+257 79 000 000',
                      hintStyle: TextStyle(color: Colors.white30),
                    ),
                  ),
                ],
              ),
            ),

            _InstructionStep(
              step: '3',
              title: 'Référence OBLIGATOIRE (en commentaire)',
              value: _reference,
              onCopy: () => _copyToClipboard(_reference, 'Référence'),
              isHighlight: true,
            ),

            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppConstants.COULEUR_PERTE.withOpacity(0.1),
                border:
                    Border.all(color: AppConstants.COULEUR_PERTE.withOpacity(0.5)),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'ATTENTION : Indiquez exactement cette référence en commentaire de votre virement. Votre solde sera crédité sous 15 minutes après confirmation.',
                style: TextStyle(color: Colors.white70),
              ),
            ),

            const SizedBox(height: 24),
            _isLoading
                ? const Center(child: CircularProgressIndicator())
                : ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppConstants.COULEUR_GAIN,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    onPressed: _soumettreDepot,
                    child: const Text(
                      'CONFIRMER LA DEMANDE DE DÉPÔT',
                      style: TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
          ],
        ),
      ),
    );
  }
}

class _InstructionStep extends StatelessWidget {
  final String step;
  final String title;
  final String value;
  final VoidCallback onCopy;
  final bool isHighlight;

  const _InstructionStep({
    required this.step,
    required this.title,
    required this.value,
    required this.onCopy,
    this.isHighlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppConstants.COULEUR_ACCENT,
        borderRadius: BorderRadius.circular(12),
        border: isHighlight ? Border.all(color: Colors.orange) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$step. $title', style: const TextStyle(color: Colors.white70)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  value,
                  style: TextStyle(
                    color: isHighlight ? Colors.orange : Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.0,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.copy, color: AppConstants.COULEUR_GAIN),
                onPressed: onCopy,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
