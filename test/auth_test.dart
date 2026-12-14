import 'dart:async';

import 'package:caraudit/auth/auth_service.dart';
import 'package:caraudit/ui/email_auth_screen.dart';
import 'package:caraudit/ui/login_screen.dart';
import 'package:caraudit/ui/main/main_screen.dart';
import 'package:caraudit/ui/safety/fall_watcher.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeAuth implements AuthService {
  FakeAuth({this.fail});
  final AuthFailure? fail;
  final _ctrl = StreamController<AppUser?>.broadcast();
  AppUser? _user;
  int signIns = 0;

  @override
  bool get available => true;
  @override
  AppUser? get currentUser => _user;
  @override
  Stream<AppUser?> userChanges() => _ctrl.stream;
  @override
  Future<AppUser> signInWithGoogle() async {
    signIns++;
    if (fail != null) throw AuthException(fail!);
    _user = const AppUser(uid: 'u1', name: 'Luka', email: 'luka@example.com');
    _ctrl.add(_user);
    return _user!;
  }

  @override
  Future<AppUser> signInWithApple() async => signInWithGoogle();
  @override
  Future<AppUser> signInWithEmail(String email, String password) async =>
      throw const AuthException(AuthFailure.wrongPassword);
  @override
  Future<AppUser> registerWithEmail(
          String name, String email, String password) async =>
      throw const AuthException(AuthFailure.emailInUse);
  @override
  Future<void> sendPasswordReset(String email) async {}
  @override
  Future<String?> idToken() async => currentUser == null ? null : 'tok';

  @override
  Future<void> signOut() async {
    _user = null;
    _ctrl.add(null);
  }
}

Widget app(AuthService a) => ProviderScope(
      overrides: [authServiceProvider.overrideWithValue(a)],
      child: const MaterialApp(home: LoginScreen()),
    );

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FallWatcher.debugDisabled = true;
  });

  testWidgets('connexion Google réussie → accueil', (t) async {
    final auth = FakeAuth();
    await t.pumpWidget(app(auth));
    await t.tap(find.byKey(const Key('google-sign-in')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(auth.signIns, 1);
    expect(find.byType(MainScreen), findsOneWidget);
    expect(await GuestMode.get(), isFalse);
  });

  testWidgets('connexion annulée : on reste sur l\'écran', (t) async {
    final auth = FakeAuth(fail: AuthFailure.cancelled);
    await t.pumpWidget(app(auth));
    await t.tap(find.byKey(const Key('google-sign-in')));
    await t.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('erreur réseau : message affiché', (t) async {
    await t.pumpWidget(app(FakeAuth(fail: AuthFailure.network)));
    await t.tap(find.byKey(const Key('google-sign-in')));
    await t.pump();
    await t.pump();
    expect(find.byType(SnackBar), findsOneWidget);
  });

  testWidgets('sans compte → accueil et mode mémorisé', (t) async {
    await t.pumpWidget(app(FakeAuth()));
    await t.tap(find.byKey(const Key('guest')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(find.byType(MainScreen), findsOneWidget);
    expect(await GuestMode.get(), isTrue);
  });

  testWidgets('e-mail : bouton visible, mauvais mot de passe → message',
      (t) async {
    await t.pumpWidget(app(FakeAuth()));
    await t.tap(find.byKey(const Key('email-sign-in')));
    await t.pumpAndSettle();
    expect(find.byType(EmailAuthScreen), findsOneWidget);
    await t.enterText(find.byKey(const Key('email-address')), 'a@b.dz');
    await t.enterText(find.byKey(const Key('email-password')), 'motdepasse1');
    await t.ensureVisible(find.byKey(const Key('email-submit')));
    await t.tap(find.byKey(const Key('email-submit')));
    await t.pump();
    await t.pump();
    await t.pump();
    expect(find.byType(SnackBar), findsOneWidget);
  });
}
