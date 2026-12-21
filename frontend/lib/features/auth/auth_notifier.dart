// lib/features/auth/auth_notifier.dart
// ─────────────────────────────────────────────────────────────────────────────
// StateNotifier gérant le flux complet d'authentification Firebase Phone Auth.
// ─────────────────────────────────────────────────────────────────────────────

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart'; // AJOUT : connexion Google
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web3dart/crypto.dart';

import '../../core/providers.dart';
import 'auth_state.dart';

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref);
});

final walletAddressProvider = Provider<String?>((ref) {
  return ref.watch(authProvider).walletAddress;
});

final estConnecteProvider = Provider<bool>((ref) {
  return ref.watch(authProvider).estConnecte;
});

class AuthNotifier extends StateNotifier<AuthState> {
  final Ref _ref;
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;

  // AJOUT : initialisation unique exigée par google_sign_in 7.x
  Future<void>? _initGoogle;

  Future<void> _initialiserGoogle() async {
    try {
      // Sur Android, le serverClientId est lu depuis google-services.json
      await (_initGoogle ??= GoogleSignIn.instance.initialize());
    } catch (_) {
      _initGoogle = null; // permet de réessayer
      rethrow;
    }
  }

  AuthNotifier(this._ref) : super(const AuthState()) {
    _verifierSessionExistante();
  }

  Future<void> _verifierSessionExistante() async {
    final user = _firebaseAuth.currentUser;
    if (user == null) {
      state = const AuthState(step: AuthStep.nonConnecte);
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final savedWallet = prefs.getString('wallet_address') ?? _deriveWalletFromUid(user.uid);
    await prefs.setString('wallet_address', savedWallet);
    final kycDone = prefs.getBool('kyc_done') ?? false;

    state = AuthState(
      step: kycDone ? AuthStep.connecte : AuthStep.kycRequis,
      walletAddress: savedWallet,
      phoneNumber: user.phoneNumber ?? prefs.getString('phone_number'),
      lumicashNumber: prefs.getString('lumicash_number'),
      ecocashNumber: prefs.getString('ecocash_number'),
      nomComplet: prefs.getString('nom_complet'),
    );
  }

  // AJOUT : connexion avec un compte Google (remplace le SMS dans l'interface)
  Future<void> connecterAvecGoogle() async {
    state = state.copyWith(chargement: true, clearErreur: true);

    try {
      await _initialiserGoogle();
      final compte = await GoogleSignIn.instance.authenticate();
      final credential = GoogleAuthProvider.credential(
        idToken: compte.authentication.idToken,
      );
      await _authentifierAvecCredential(credential);
    } on GoogleSignInException catch (e) {
      final annule = e.code == GoogleSignInExceptionCode.canceled;
      state = state.copyWith(
        chargement: false,
        // Android signale aussi "canceled" si le SHA-1 est mal configuré
        messageErreur: annule
            ? 'Connexion Google annulée.'
            : 'Échec de la connexion Google : ${e.description ?? e.code.name}',
      );
    } on FirebaseAuthException catch (e) {
      state = state.copyWith(
        chargement: false,
        messageErreur: 'Échec de la connexion : ${e.message}',
      );
    } catch (e) {
      state = state.copyWith(
        chargement: false,
        messageErreur: 'Erreur inattendue : $e',
      );
    }
  }

  // Conservé : authentification SMS, non appelée par l'écran de connexion
  Future<void> envoyerSms(String phoneNumber) async {
    state = state.copyWith(chargement: true, clearErreur: true);

    try {
      await _firebaseAuth.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        timeout: const Duration(seconds: 60),
        verificationCompleted: (PhoneAuthCredential credential) async {
          await _authentifierAvecCredential(credential);
        },
        verificationFailed: (FirebaseAuthException e) {
          String msg;
          switch (e.code) {
            case 'invalid-phone-number':
              msg = 'Numéro de téléphone invalide. Exemple correct : +257 79 123456';
              break;
            case 'too-many-requests':
              msg = 'Trop de tentatives. Veuillez patienter avant de réessayer.';
              break;
            case 'quota-exceeded':
              msg = 'Quota SMS dépassé. Contactez l\'opérateur.';
              break;
            default:
              msg = 'Échec de l\'envoi du SMS : ${e.message}';
          }
          state = state.copyWith(chargement: false, messageErreur: msg);
        },
        codeSent: (String verificationId, int? resendToken) {
          state = state.copyWith(
            step: AuthStep.attenteOtp,
            phoneNumber: phoneNumber,
            verificationId: verificationId,
            chargement: false,
          );
        },
        codeAutoRetrievalTimeout: (_) {},
      );
    } catch (e) {
      state = state.copyWith(
        chargement: false,
        messageErreur: 'Erreur inattendue lors de l\'envoi du SMS : $e',
      );
    }
  }

  Future<void> verifierOtp(String codeOtp) async {
    if (state.verificationId == null) {
      state = state.copyWith(messageErreur: 'Session expirée. Veuillez renvoyer le SMS.');
      return;
    }

    state = state.copyWith(chargement: true, clearErreur: true);

    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: state.verificationId!,
        smsCode: codeOtp,
      );
      await _authentifierAvecCredential(credential);
    } on FirebaseAuthException catch (e) {
      String msg;
      switch (e.code) {
        case 'invalid-verification-code':
          msg = 'Code OTP incorrect. Vérifiez le SMS reçu.';
          break;
        case 'session-expired':
          msg = 'Code expiré. Veuillez renvoyer le SMS.';
          break;
        default:
          msg = 'Échec de la vérification : ${e.message}';
      }
      state = state.copyWith(chargement: false, messageErreur: msg);
    } catch (e) {
      state = state.copyWith(
        chargement: false,
        messageErreur: 'Erreur inattendue : $e',
      );
    }
  }

  Future<void> _authentifierAvecCredential(AuthCredential credential) async { // MODIF : tout type de credential
    final userCredential = await _firebaseAuth.signInWithCredential(credential);
    final user = userCredential.user!;
    final walletAddress = _deriveWalletFromUid(user.uid);
    final phone = user.phoneNumber ?? state.phoneNumber;

    try {
      await _ref.read(apiServiceProvider).initUser(walletAddress);
    } catch (_) {
      // Non bloquant
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('wallet_address', walletAddress);
    if (phone != null) {
      await prefs.setString('phone_number', phone);
    }
    final kycDone = prefs.getBool('kyc_done') ?? false;

    state = state.copyWith(
      step: kycDone ? AuthStep.connecte : AuthStep.kycRequis,
      walletAddress: walletAddress,
      phoneNumber: phone,
      lumicashNumber: prefs.getString('lumicash_number'),
      ecocashNumber: prefs.getString('ecocash_number'),
      nomComplet: prefs.getString('nom_complet'),
      chargement: false,
      clearVerifId: true,
    );
  }

  Future<void> soumettreKyc({
    required String nomComplet,
    required String lumicashNumber,
    String? ecocashNumber,
  }) async {
    if (state.walletAddress == null) return;

    state = state.copyWith(chargement: true, clearErreur: true);

    try {
      await _ref.read(apiServiceProvider).soumettreKyc(
            walletAddress: state.walletAddress!,
            // MODIF : un compte Google peut donner un numéro vide (pas seulement null)
            phoneNumber: (state.phoneNumber?.length ?? 0) >= 8
                ? state.phoneNumber!
                : lumicashNumber,
            nomComplet: nomComplet,
            lumicashNumber: lumicashNumber,
            ecocashNumber: ecocashNumber,
          );

      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('kyc_done', true);
      await prefs.setString('nom_complet', nomComplet);
      await prefs.setString('lumicash_number', lumicashNumber);
      if (ecocashNumber != null && ecocashNumber.isNotEmpty) {
        await prefs.setString('ecocash_number', ecocashNumber);
      }

      state = state.copyWith(
        step: AuthStep.connecte,
        nomComplet: nomComplet,
        lumicashNumber: lumicashNumber,
        ecocashNumber: ecocashNumber,
        chargement: false,
      );
    } catch (e) {
      state = state.copyWith(
        chargement: false,
        messageErreur: 'Échec de l\'enregistrement KYC : $e',
      );
    }
  }

  Future<void> deconnecter() async {
    await _firebaseAuth.signOut();
    // AJOUT : permet de choisir un autre compte Google à la prochaine connexion
    try {
      await _initialiserGoogle();
      await GoogleSignIn.instance.signOut();
    } catch (_) {
      // Non bloquant : la session Firebase est déjà fermée
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('wallet_address');
    await prefs.remove('kyc_done');
    await prefs.remove('lumicash_number');
    await prefs.remove('ecocash_number');
    await prefs.remove('nom_complet');
    state = const AuthState(step: AuthStep.nonConnecte);
  }

  /// Dérive une adresse Ethereum valide (20 bytes keccak256) depuis l'UID Firebase.
  String _deriveWalletFromUid(String uid) {
    final hash = keccakUtf8('crashgame-fbu-wallet:$uid');
    final addressBytes = hash.sublist(12); // 20 derniers octets
    return bytesToHex(addressBytes, include0x: true);
  }
}