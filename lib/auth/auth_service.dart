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

enum AuthFailure {
  cancelled,
  network,
  notConfigured,
  unknown,
  // Connexion par e-mail
  invalidEmail,
  wrongPassword,
  emailInUse,
  weakPassword,
  tooManyRequests,
}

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

  /// « Continuer avec Apple » (Android et iPhone, via Firebase).
  Future<AppUser> signInWithApple();

  /// Connexion par e-mail et mot de passe (gratuit sur le plan Spark).
  Future<AppUser> signInWithEmail(String email, String password);

  /// Création de compte : envoie aussi l'e-mail de vérification.
  Future<AppUser> registerWithEmail(String name, String email, String password);

  /// E-mail « mot de passe oublié ».
  Future<void> sendPasswordReset(String email);

  Future<void> signOut();

  /// Jeton d'identité Firebase pour le serveur CarAudit365 (null : déconnecté).
  Future<String?> idToken();
}

/// Démarre Firebase. Renvoie false (sans planter) si le projet Firebase
/// n'est pas encore relié à l'application.
Future<bool> initFirebase() async {
  try {
    if (kIsWeb) {
      // Site web : Firebase a besoin de la configuration de l'« application
      // Web » du projet (Console Firebase > Paramètres > Vos applications),
      // passée au build : --dart-define=FIREBASE_WEB_API_KEY=… etc.
      final web = firebaseWebOptions();
      if (web == null) return false;
      await Firebase.initializeApp(options: web);
      return true;
    }
    await Firebase.initializeApp();
    return true;
  } catch (e) {
    debugPrint('Firebase indisponible : $e');
    return false;
  }
}

/// Configuration Firebase du site web (valeurs publiques, non secrètes).
FirebaseOptions? firebaseWebOptions() {
  // Application Web « Site CarAudit365 » (créée le 2026-12-18).
  const apiKey = String.fromEnvironment('FIREBASE_WEB_API_KEY',
      defaultValue: 'AIzaSyCR31EN5O8GZInREex3Um6oLhuVDYXZPVM');
  const appId = String.fromEnvironment('FIREBASE_WEB_APP_ID',
      defaultValue: '1:20041720710:web:a778e9afef7870a3de4207');
  const sender = String.fromEnvironment('FIREBASE_WEB_SENDER_ID',
      defaultValue: '20041720710');
  const project = String.fromEnvironment('FIREBASE_PROJECT_ID',
      defaultValue: 'caraudit365');
  if (apiKey.isEmpty || appId.isEmpty) return null;
  return const FirebaseOptions(
    apiKey: apiKey,
    appId: appId,
    messagingSenderId: sender,
    projectId: project,
    authDomain: String.fromEnvironment('FIREBASE_WEB_AUTH_DOMAIN',
        defaultValue: '$project.firebaseapp.com'),
    storageBucket: '$project.firebasestorage.app',
    measurementId: String.fromEnvironment('FIREBASE_WEB_MEASUREMENT_ID',
        defaultValue: 'G-8Q7X87YJ1Q'),
  );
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
      if (kIsWeb) {
        // Site web : fenêtre Google ouverte par Firebase (pas de clé client).
        final res = await FirebaseAuth.instance
            .signInWithPopup(GoogleAuthProvider()..addScope('email'));
        final user = _map(res.user)!;
        await UserProfileStore.save(user,
            isNew: res.additionalUserInfo?.isNewUser ?? false);
        return user;
      }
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
          switch (e.code) {
            'network-request-failed' => AuthFailure.network,
            'popup-closed-by-user' ||
            'cancelled-popup-request' =>
              AuthFailure.cancelled,
            _ => AuthFailure.unknown,
          },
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
  Future<AppUser> signInWithApple() async {
    if (!available) throw const AuthException(AuthFailure.notConfigured);
    try {
      // iPhone : fenêtre Apple native. Android : page de connexion Apple
      // ouverte par Firebase (même compte Apple, même utilisateur).
      final provider = AppleAuthProvider()
        ..addScope('email')
        ..addScope('name');
      final res = kIsWeb
          ? await FirebaseAuth.instance.signInWithPopup(provider)
          : await FirebaseAuth.instance.signInWithProvider(provider);
      final user = _map(res.user)!;
      await UserProfileStore.save(user,
          isNew: res.additionalUserInfo?.isNewUser ?? false, provider: 'apple');
      return user;
    } on FirebaseAuthException catch (e) {
      throw AuthException(
          switch (e.code) {
            'network-request-failed' => AuthFailure.network,
            'canceled' ||
            'cancelled' ||
            'web-context-canceled' ||
            'web-context-cancelled' ||
            'user-cancelled' ||
            'popup-closed-by-user' ||
            'cancelled-popup-request' =>
              AuthFailure.cancelled,
            'operation-not-allowed' ||
            'invalid-credential' ||
            'missing-or-invalid-nonce' =>
              AuthFailure.notConfigured,
            _ => AuthFailure.unknown,
          },
          e.code);
    } catch (e) {
      final s = '$e';
      // iOS : 1001 = annulé ; 1000 = capacité « Sign in with Apple »
      // absente (compte Apple Developer requis).
      if (s.contains('1001') || s.contains('canceled')) {
        throw const AuthException(AuthFailure.cancelled);
      }
      if (s.contains('1000')) throw AuthException(AuthFailure.notConfigured, s);
      throw AuthException(AuthFailure.unknown, s);
    }
  }

  static AuthException _emailError(FirebaseAuthException e) => AuthException(
      switch (e.code) {
        'invalid-email' => AuthFailure.invalidEmail,
        'wrong-password' ||
        'invalid-credential' ||
        'user-not-found' ||
        'INVALID_LOGIN_CREDENTIALS' =>
          AuthFailure.wrongPassword,
        'email-already-in-use' => AuthFailure.emailInUse,
        'weak-password' => AuthFailure.weakPassword,
        'too-many-requests' => AuthFailure.tooManyRequests,
        'network-request-failed' => AuthFailure.network,
        'operation-not-allowed' => AuthFailure.notConfigured,
        _ => AuthFailure.unknown,
      },
      e.code);

  @override
  Future<AppUser> signInWithEmail(String email, String password) async {
    if (!available) throw const AuthException(AuthFailure.notConfigured);
    try {
      final res = await FirebaseAuth.instance
          .signInWithEmailAndPassword(email: email.trim(), password: password);
      final user = _map(res.user)!;
      await UserProfileStore.save(user, provider: 'email');
      return user;
    } on FirebaseAuthException catch (e) {
      throw _emailError(e);
    }
  }

  @override
  Future<AppUser> registerWithEmail(
      String name, String email, String password) async {
    if (!available) throw const AuthException(AuthFailure.notConfigured);
    try {
      final res = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: email.trim(), password: password);
      final u = res.user!;
      if (name.trim().isNotEmpty) await u.updateDisplayName(name.trim());
      try {
        await u.sendEmailVerification();
      } catch (_) {}
      await u.reload();
      final user = _map(FirebaseAuth.instance.currentUser ?? u)!;
      await UserProfileStore.save(user, isNew: true, provider: 'email');
      return user;
    } on FirebaseAuthException catch (e) {
      throw _emailError(e);
    }
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    if (!available) throw const AuthException(AuthFailure.notConfigured);
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      // Ne pas révéler si l'adresse a un compte.
      if (e.code == 'user-not-found') return;
      throw _emailError(e);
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
  static Future<void> save(AppUser u,
      {bool isNew = false, String provider = 'google'}) async {
    try {
      final doc = FirebaseFirestore.instance.collection('users').doc(u.uid);
      await doc.set({
        'name': u.name,
        'email': u.email,
        'photoUrl': u.photoUrl,
        'provider': provider,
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
