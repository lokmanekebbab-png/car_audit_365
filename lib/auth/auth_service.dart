import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Utilisateur connecté (compte Google via Firebase).
class AppUser {
  final String uid;
  final String? name;
  final String? email;
  final String? photoUrl;
  const AppUser({required this.uid, this.name, this.email, this.photoUrl});

  String get displayName =>
      (name != null && name!.trim().isNotEmpty) ? name! : (email ?? '');
}

enum AuthFailure { cancelled, network, notConfigured, unknown }

class AuthException implements Exception {
  final AuthFailure reason;
  final String? detail;
  const AuthException(this.reason, [this.detail]);
  @override
  String toString() => 'AuthException($reason, $detail)';
}

/// Connexion. Implémentée avec Firebase + Google ; remplaçable en test.
abstract class AuthService {
  /// false si Firebase n'est pas configuré (google-services.json absent).
  bool get available;
  AppUser? get currentUser;
  Stream<AppUser?> userChanges();
  Future<AppUser> signInWithGoogle();
  Future<void> signOut();

  /// Jeton d'identité Firebase pour le serveur CarAudit365 (null : déconnecté).
  Future<String?> idToken();
}

/// Démarre Firebase. Renvoie false (sans planter) si le projet Firebase
/// n'est pas encore relié à l'application.
Future<bool> initFirebase() async {
  try {
    await Firebase.initializeApp();
    return true;
  } catch (e) {
    debugPrint('Firebase indisponible : $e');
    return false;
  }
}

class FirebaseAuthService implements AuthService {
  FirebaseAuthService(this.available);

  @override
  final bool available;

  final _google = GoogleSignIn(scopes: const ['email']);

  static AppUser? _map(User? u) => u == null
      ? null
      : AppUser(
          uid: u.uid,
          name: u.displayName,
          email: u.email,
          photoUrl: u.photoURL);

  @override
  AppUser? get currentUser =>
      available ? _map(FirebaseAuth.instance.currentUser) : null;

  @override
  Stream<AppUser?> userChanges() => available
      ? FirebaseAuth.instance.authStateChanges().map(_map)
      : Stream.value(null);

  @override
  Future<AppUser> signInWithGoogle() async {
    if (!available) throw const AuthException(AuthFailure.notConfigured);
    try {
      final account = await _google.signIn();
      if (account == null) throw const AuthException(AuthFailure.cancelled);
      final tokens = await account.authentication;
      final cred = GoogleAuthProvider.credential(
          idToken: tokens.idToken, accessToken: tokens.accessToken);
      final res = await FirebaseAuth.instance.signInWithCredential(cred);
      final user = _map(res.user)!;
      await UserProfileStore.save(user,
          isNew: res.additionalUserInfo?.isNewUser ?? false);
      return user;
    } on AuthException {
      rethrow;
    } on FirebaseAuthException catch (e) {
      throw AuthException(
          e.code == 'network-request-failed'
              ? AuthFailure.network
              : AuthFailure.unknown,
          e.code);
    } catch (e) {
      final s = '$e';
      // ApiException 10 = SHA-1 / package non déclarés dans Firebase.
      if (s.contains('ApiException: 10')) {
        throw AuthException(AuthFailure.notConfigured, s);
      }
      if (s.contains('network_error') || s.contains('ApiException: 7')) {
        throw AuthException(AuthFailure.network, s);
      }
      if (s.contains('sign_in_canceled') || s.contains('ApiException: 12501')) {
        throw const AuthException(AuthFailure.cancelled);
      }
      throw AuthException(AuthFailure.unknown, s);
    }
  }

  @override
  Future<String?> idToken() async {
    if (!available) return null;
    return FirebaseAuth.instance.currentUser?.getIdToken();
  }

  @override
  Future<void> signOut() async {
    if (!available) return;
    try {
      await _google.signOut();
    } catch (_) {}
    await FirebaseAuth.instance.signOut();
  }
}

/// Fiche utilisateur dans Firestore : users/{uid}.
/// Pas de données sensibles : nom, e-mail, photo et dates.
class UserProfileStore {
  static Future<void> save(AppUser u, {bool isNew = false}) async {
    try {
      final doc = FirebaseFirestore.instance.collection('users').doc(u.uid);
      await doc.set({
        'name': u.name,
        'email': u.email,
        'photoUrl': u.photoUrl,
        'provider': 'google',
        'lastLoginAt': FieldValue.serverTimestamp(),
        if (isNew) 'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      // Firestore pas encore activé : la connexion reste valable.
      debugPrint('Profil Firestore non enregistré : $e');
    }
  }
}

/// Choix « Continuer sans compte », mémorisé sur le téléphone.
class GuestMode {
  static const _k = 'auth_guest';
  static Future<bool> get() async =>
      (await SharedPreferences.getInstance()).getBool(_k) ?? false;
  static Future<void> set(bool v) async =>
      (await SharedPreferences.getInstance()).setBool(_k, v);
}

/// Remplacé dans main() une fois Firebase démarré.
final authServiceProvider =
    Provider<AuthService>((ref) => FirebaseAuthService(false));

final authUserProvider = StreamProvider<AppUser?>((ref) {
  final s = ref.watch(authServiceProvider);
  return s.userChanges();
});
