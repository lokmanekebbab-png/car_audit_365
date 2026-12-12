import 'package:caraudit/safety/fall_detector.dart';
import 'package:caraudit/safety/safety_service.dart';
import 'package:caraudit/ui/safety/incident_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Rejoue une série de mesures (m/s²) à 50 Hz.
int countAlerts(FallDetector d, List<double> samples, {DateTime? start}) {
  var t = start ?? DateTime(2026, 1, 1);
  var n = 0;
  for (final m in samples) {
    if (d.add(m, t)) n++;
    t = t.add(const Duration(milliseconds: 20));
  }
  return n;
}

List<double> rep(double v, int n) => List.filled(n, v);

void main() {
  group('FallDetector', () {
    test('chute libre puis impact = chute', () {
      final d = FallDetector();
      final s = [...rep(9.8, 20), ...rep(1.0, 10), ...rep(9.8, 5), 30.0, ...rep(9.8, 20)];
      expect(countAlerts(d, s), 1);
    });

    test('marche et secousses normales : rien', () {
      final d = FallDetector();
      final s = [for (var i = 0; i < 500; i++) i.isEven ? 14.0 : 6.0];
      expect(countAlerts(d, s), 0);
    });

    test('chute libre trop courte : rien', () {
      final d = FallDetector();
      final s = [...rep(9.8, 10), ...rep(1.0, 2), 30.0, ...rep(9.8, 10)];
      expect(countAlerts(d, s), 0);
    });

    test('impact trop tard après la chute libre : rien', () {
      final d = FallDetector();
      final s = [...rep(1.0, 10), ...rep(9.8, 60), 30.0];
      expect(countAlerts(d, s), 0);
    });

    test('choc violent seul (accident) = alerte', () {
      final d = FallDetector();
      expect(countAlerts(d, [...rep(9.8, 10), 70.0, ...rep(9.8, 10)]), 1);
    });

    test('pas de seconde alerte pendant le délai', () {
      final d = FallDetector();
      expect(countAlerts(d, [70.0, ...rep(9.8, 100), 70.0]), 1);
    });
  });

  group('Signalement', () {
    test('message bilingue avec position, VIN et pays', () {
      final msg = buildIncidentMessage(
        type: IncidentType.wanted,
        fix: GeoFix(36.7538, 3.0588, 12, DateTime(2026, 12, 12)),
        vin: 'VF1BB05CF26012345',
        vehicle: 'Renault Clio 2007',
        stolenCountries: const ['FR', 'ES'],
        now: DateTime(2026, 12, 12, 9, 5),
      );
      expect(msg, contains('ALERTE : véhicule signalé volé'));
      expect(msg, contains('تنبيه'));
      expect(msg, contains('https://maps.google.com/?q=36.753800,3.058800'));
      expect(msg, contains('VIN : VF1BB05CF26012345'));
      expect(msg, contains('FR, ES'));
      expect(msg, contains('12/12/2026 09:05'));
    });

    test('SMS court : 160 caractères, sans accents ni arabe', () {
      final sms = buildIncidentSms(
        type: IncidentType.theft,
        fix: GeoFix(36.35688, 6.64475, 22, DateTime(2026, 12, 12)),
        plate: '25-108-01750',
        details: "ils m’ont braqué et ils ont volé ma voiture près de la gare, une Clio grise, fuyant vers l'autoroute est-ouest à grande vitesse",
        now: DateTime(2026, 12, 12, 13, 4),
      );
      expect(sms.length, lessThanOrEqualTo(160));
      expect(sms, startsWith('VOL 12/12 13:04'));
      expect(sms, contains('Imm 25-108-01750'));
      expect(sms, contains('maps.google.com/?q=36.35688,6.64475'));
      expect(sms, contains("ils m'ont braque"));
      expect(RegExp(r'[^\x20-\x7E]').hasMatch(sms), isFalse);
    });

    test('sans position', () {
      final msg = buildIncidentMessage(type: IncidentType.accident);
      expect(msg, contains('indisponible'));
      expect(msg, isNot(contains('maps.google')));
    });

    test('lecture de la position Android', () {
      final ok = SafetyService.parseLocation(
          {'lat': 36.7, 'lng': 3.05, 'accuracy': 8.0, 'time': 0});
      expect(ok.fix!.lat, 36.7);
      expect(SafetyService.parseLocation({'error': 'denied'}).error,
          GeoError.denied);
      expect(SafetyService.parseLocation(null).error, GeoError.unavailable);
    });

    testWidgets('écran de signalement : appel au 17 via le composeur',
        (tester) async {
      final calls = <MethodCall>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('caraudit/safety'), (c) async {
        calls.add(c);
        return true;
      });
      await tester.pumpWidget(MaterialApp(
          home: IncidentScreen(
              debugLocation: GeoResult.ok(
                  GeoFix(36.75, 3.05, 10, DateTime(2026, 12, 12))))));
      expect(find.byKey(const Key('dial-1055')), findsOneWidget);
      await tester.tap(find.byKey(const Key('dial-17')));
      await tester.pump();
      expect(calls.single.method, 'dial');
      expect(calls.single.arguments['number'], '17');

      await tester.scrollUntilVisible(find.byKey(const Key('send-sms')), 300,
          scrollable: find.byType(Scrollable).first);
      await tester.tap(find.byKey(const Key('send-whatsapp')));
      await tester.pump();
      expect(calls.last.method, 'whatsapp');
      expect(calls.last.arguments['text'], contains('maps.google.com'));
      expect(calls.last.arguments['files'], isEmpty);

      await tester.tap(find.byKey(const Key('send-sms')));
      await tester.pump();
      expect(calls.last.method, 'sms');
      expect((calls.last.arguments['body'] as String).length, lessThanOrEqualTo(160));
    });
  });
}
