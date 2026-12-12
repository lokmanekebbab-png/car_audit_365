import 'package:caraudit/safety/safety_service.dart';
import 'package:caraudit/safety/sos.dart';
import 'package:caraudit/ui/safety/emergency_contact_screen.dart';
import 'package:caraudit/ui/safety/fall_alert_screen.dart';
import 'package:caraudit/ui/safety/incident_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _contact = EmergencyContact(
    name: 'Karim', phone: '+213661234567', consentAt: DateTime(2026, 12, 12));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('numéro du contact', () {
    test('numéros algériens et internationaux', () {
      expect(normalizePhone('0661 23 45 67'), '+213661234567');
      expect(normalizePhone('06.61.23.45.67'), '+213661234567');
      expect(normalizePhone('00213 661234567'), '+213661234567');
      expect(normalizePhone('+33 6 12 34 56 78'), '+33612345678');
      expect(normalizePhone('031 92 00 00'), '+21331920000');
      expect(normalizePhone('12'), isNull);
      expect(normalizePhone('+2130661234567'), isNull);
      expect(normalizePhone('abc'), isNull);
    });
  });

  group('SMS', () {
    test('alerte : position, lien des photos, texte sans accents', () {
      final s = buildSosSms(
          fix: GeoFix(36.365, 6.6147, 12.4, DateTime(2026)),
          photosUrl: 'https://x.dev/s/abc',
          now: DateTime(2026, 12, 12, 9, 5));
      expect(s, contains('09:05'));
      expect(s, contains('maps.google.com/?q=36.36500,6.61470'));
      expect(s, contains('+/- 12 m'));
      expect(s, contains('https://x.dev/s/abc'));
      expect(RegExp(r'[^\x20-\x7E]').hasMatch(s), isFalse);
      expect(s.length, lessThanOrEqualTo(306)); // 2 SMS au plus
    });

    test('simulation : SMS marqué TEST', () {
      final s = buildSosSms(
          fix: GeoFix(36.365, 6.6147, 12, DateTime(2026)),
          now: DateTime(2026, 12, 12, 9, 5),
          test: true);
      expect(s, startsWith('TEST CarAudit365, rien de grave.'));
      expect(s, isNot(contains('SOS')));
      expect(s, contains('maps.google.com'));
    });

    test('alerte sans position', () {
      expect(
          buildSosSms(now: DateTime(2026)), contains('Position indisponible'));
    });

    test('fausse alerte', () {
      expect(buildSosCancelSms(photosDeleted: true), contains('supprimees'));
      expect(buildSosCancelSms(), isNot(contains('photos')));
    });
  });

  group('déroulé de l\'alerte', () {
    late List<MethodCall> calls;
    late Map<String, Object?> answers;

    setUp(() {
      calls = [];
      answers = {
        'location': {
          'lat': 36.365,
          'lng': 6.6147,
          'accuracy': 10.0,
          'time': 0,
        },
        'capturePhotos': <String>[],
        'sendSms': 'sent',
        'sms': true,
      };
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(const MethodChannel('caraudit/safety'),
              (c) async {
        calls.add(c);
        return answers[c.method];
      });
    });

    test('SMS automatique avec la position', () async {
      final r = await const SosService().trigger(_contact);
      expect(r.delivery, SosDelivery.sent);
      final sms = calls.firstWhere((c) => c.method == 'sendSms');
      expect(sms.arguments['number'], '+213661234567');
      expect(sms.arguments['body'], contains('36.36500,6.61470'));
      expect(calls.map((c) => c.method), contains('capturePhotos'));
    });

    test('permission SMS refusée : SMS pré-rempli', () async {
      answers['sendSms'] = 'no_permission';
      final r = await const SosService().trigger(_contact);
      expect(r.delivery, SosDelivery.prefilled);
      expect(calls.last.method, 'sms');
      expect(calls.last.arguments['number'], '+213661234567');
    });

    test('simulation : SMS TEST envoyé au contact', () async {
      await const SosService().trigger(_contact, test: true);
      final sms = calls.lastWhere((c) => c.method == 'sendSms');
      expect(sms.arguments['body'], startsWith('TEST CarAudit365'));
    });

    test('photos désactivées : pas de caméra', () async {
      final c = EmergencyContact(
          name: 'K',
          phone: '+213661234567',
          photos: false,
          consentAt: DateTime(2026));
      await const SosService().trigger(c);
      expect(calls.map((c) => c.method), isNot(contains('capturePhotos')));
    });

    testWidgets('écran après chute : alerte envoyée puis « je vais bien »',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
          home: IncidentScreen(
              afterFall: true,
              initialType: IncidentType.accident,
              sosContact: _contact,
              sosService: const SosService())));
      await tester.pumpAndSettle();
      expect(
          find.descendant(
              of: find.byKey(const Key('sos-result')),
              matching: find.textContaining('Karim')),
          findsWidgets);
      await tester.tap(find.byKey(const Key('sos-cancel')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sos-cancelled')), findsOneWidget);
      expect(calls.where((c) => c.method == 'sendSms').last.arguments['body'],
          contains('fausse alerte'));
    });

    testWidgets('compte à rebours : annonce le contact', (tester) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 2.6;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(ProviderScope(
        overrides: [
          emergencyContactProvider.overrideWith((ref) =>
              EmergencyContactNotifier(autoLoad: false)..save(_contact)),
        ],
        child: const MaterialApp(home: FallAlertScreen()),
      ));
      await tester.pump();
      expect(tester.widget<Text>(find.byKey(const Key('fall-hint'))).data,
          contains('Karim'));
      await tester.tap(find.byType(OutlinedButton));
      await tester.pump();
      expect(calls.where((c) => c.method == 'sendSms'), isEmpty);
    });

    testWidgets('réglage du contact : consentement obligatoire',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 2.6;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      answers['sosPermissions'] = {
        'sms': true,
        'camera': true,
        'location': true
      };
      final container = ProviderContainer(overrides: [
        emergencyContactProvider
            .overrideWith((ref) => EmergencyContactNotifier(autoLoad: false)),
      ]);
      await tester.pumpWidget(UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: EmergencyContactScreen())));
      await tester.enterText(find.byKey(const Key('sos-name')), 'Karim');
      await tester.enterText(find.byKey(const Key('sos-phone')), '0661234567');
      await tester.scrollUntilVisible(find.byKey(const Key('sos-save')), 200,
          scrollable: find.byType(Scrollable).first);
      await tester.tap(find.byKey(const Key('sos-save')));
      await tester.pumpAndSettle();
      expect(container.read(emergencyContactProvider), isNull);

      await tester.pump(const Duration(seconds: 5)); // fin du message
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('sos-consent')));
      await tester.tap(find.byKey(const Key('sos-save')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.byKey(const Key('sos-invite')), 200,
          scrollable: find.byType(Scrollable).first);
      final c = container.read(emergencyContactProvider)!;
      expect(c.phone, '+213661234567');
      expect(calls.map((c) => c.method), contains('sosPermissions'));
      final conf = calls.lastWhere((c) => c.method == 'sosConfigure');
      expect(conf.arguments['background'], isTrue);
      expect(conf.arguments['phone'], '+213661234567');
      expect(conf.arguments['api'], startsWith('https://'));
      expect(find.byKey(const Key('sos-invite')), findsOneWidget);
      expect(find.byKey(const Key('sos-test')), findsOneWidget);
      expect(find.byKey(const Key('sos-test-bg')), findsOneWidget);

      // Suppression : la surveillance appli fermée s'arrête.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.byKey(const Key('sos-remove')), 200,
          scrollable: find.byType(Scrollable).first);
      await tester.tap(find.byKey(const Key('sos-remove')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('sos-remove-confirm')));
      await tester.pumpAndSettle();
      expect(container.read(emergencyContactProvider), isNull);
      expect(
          calls
              .lastWhere((c) => c.method == 'sosConfigure')
              .arguments['background'],
          isFalse);
    });
  });
}
