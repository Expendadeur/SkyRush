/**
 * lib/features/wallet/withdrawal_screen.dart
 * ─────────────────────────────────────────────────────────────────────────────
 * Formulaire de demande de retrait vers Lumicash/Ecocash.
 * Pré-remplit le numéro enregistré au KYC tout en permettant la modification.
 * ─────────────────────────────────────────────────────────────────────────────
 */

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/utils/fbu_formatter.dart';
import '../../core/utils/validators.dart';
import '../auth/auth_notifier.dart';
import 'wallet_notifier.dart';

class WithdrawalScreen extends ConsumerStatefulWidget {
  const WithdrawalScreen({Key? key}) : super(key: key);

  @override
  _WithdrawalScreenState createState() => _WithdrawalScreenState();
}

class _WithdrawalScreenState extends ConsumerState<WithdrawalScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  String _paymentMethod = 'lumicash';

  @override
  void initState() {
    super.initState();
    final auth = ref.read(authProvider);
    _phoneController.text = auth.lumicashNumber ?? auth.phoneNumber ?? '';
  }

  @override
  void dispose() {
    _amountController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _soumettreRetrait() async {
    if (!_formKey.currentState!.validate()) return;

    final state = ref.read(walletProvider);
    final montantFBU = int.parse(_amountController.text.trim());
    final montantInterne = montantFBU * 100;

    if (montantInterne > state.soldeInterne) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Solde insuffisant pour ce retrait'),
          backgroundColor: AppConstants.COULEUR_PERTE,
        ),
      );
      return;
    }

    final success = await ref.read(walletProvider.notifier).initierRetrait(
          montantInterne,
          _phoneController.text.trim(),
          _paymentMethod,
        );

    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Demande de retrait enregistrée'),
          backgroundColor: AppConstants.COULEUR_GAIN,
        ),
      );
      context.pop();
    } else if (mounted) {
      final err = ref.read(walletProvider).messageErreur ?? 'Échec du retrait';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(err),
          backgroundColor: AppConstants.COULEUR_PERTE,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(walletProvider);

    return Scaffold(
      backgroundColor: AppConstants.COULEUR_FOND,
      appBar: AppBar(
        title: const Text('FAIRE UN RETRAIT'),
        backgroundColor: AppConstants.COULEUR_ACCENT,
      ),
      body: state.chargement
          ? const Center(
              child: CircularProgressIndicator(color: AppConstants.COULEUR_GAIN))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Solde disponible : ${FbuFormatter.format(state.soldeInterne)}',
                      style:
                          const TextStyle(color: Colors.white70, fontSize: 16),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 32),
                    TextFormField(
                      controller: _amountController,
                      keyboardType: TextInputType.number,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Montant à retirer (FBU)',
                        labelStyle: TextStyle(color: Colors.grey),
                        suffixText: 'FBU',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Saisissez un montant';
                        }
                        final int? montant = int.tryParse(value.trim());
                        if (montant == null || montant < 1000) {
                          return 'Minimum 1000 FBU';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 24),
                    DropdownButtonFormField<String>(
                      initialValue: _paymentMethod,
                      dropdownColor: AppConstants.COULEUR_ACCENT,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Réseau de retrait',
                        labelStyle: TextStyle(color: Colors.grey),
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(
                            value: 'lumicash', child: Text('Lumicash')),
                        DropdownMenuItem(
                            value: 'ecocash', child: Text('Ecocash')),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          final auth = ref.read(authProvider);
                          setState(() {
                            _paymentMethod = val;
                            if (val == 'ecocash' &&
                                auth.ecocashNumber != null &&
                                auth.ecocashNumber!.isNotEmpty) {
                              _phoneController.text = auth.ecocashNumber!;
                            } else if (val == 'lumicash' &&
                                auth.lumicashNumber != null) {
                              _phoneController.text = auth.lumicashNumber!;
                            }
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 24),
                    TextFormField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        labelText: 'Numéro $_paymentMethod',
                        labelStyle: const TextStyle(color: Colors.grey),
                        hintText: 'Ex: +257 79 000 000',
                        hintStyle: const TextStyle(color: Colors.white30),
                        border: const OutlineInputBorder(),
                      ),
                      validator: AppValidators.validerTelephone,
                    ),
                    const SizedBox(height: 40),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppConstants.COULEUR_GAIN,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      onPressed: _soumettreRetrait,
                      child: const Text(
                        'CONFIRMER LE RETRAIT',
                        style: TextStyle(
                            color: Colors.black, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
