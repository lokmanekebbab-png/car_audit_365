import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/maintenance/deadlines.dart';
import 'package:caraudit/maintenance/fuel_stats.dart';
import 'package:caraudit/maintenance/maintenance_model.dart';
import 'package:caraudit/maintenance/maintenance_repository.dart';
import 'package:caraudit/maintenance/vehicle_care.dart';
import 'package:caraudit/ui/maintenance/garage_paywall.dart';
import 'package:flutter_test/flutter_test.dart';

const vin = 'VF1EXEMPLE0000000';

Expense fill(DateTime d, int km, double l, int da,
        {bool full = true, FuelEnergy e = FuelEnergy.essence}) =>
    Expense(
        id: '$km',
        vin: vin,
        kind: ExpenseKind.fuel,
        date: d,
        amount: da,
        liters: l,
        mileage: km,
        fullTank: full,
        energy: e);

MaintenanceEntry entry(MaintenanceType t, DateTime d, int km) =>
    MaintenanceEntry(
        id: '${t.code}$km',
        vin: vin,
        uid: 'u1',
        type: t,
        date: d,
        mileage: km,
        status: ModerationStatus.approved);

void main() {
  group('consommation', () {
    test('plein à plein, partiels compris', () {
      final s = computeFuelStats([
        fill(DateTime(2026, 1, 1), 10000, 40, 1880),
        fill(DateTime(2026, 1, 10), 10300, 10, 470, full: false),
        fill(DateTime(2026, 1, 20), 10600, 26, 1222),
      ]);
      final e = s.byEnergy[FuelEnergy.essence]!;
      expect(e.segments, hasLength(1));
      // 36 L sur 600 km = 6 L/100.
      expect(e.avgLPer100, closeTo(6.0, .001));
      expect(e.avgDaPer100, closeTo((470 + 1222) / 6, .01));
      expect(s.totalAmount, 1880 + 470 + 1222);
      expect(s.fills, 3);
      expect(s.kmPerMonth, closeTo(600 / 19 * 30.4, .1));
    });

    test('alerte quand la consommation monte de 15 % ou plus', () {
      final s = computeFuelStats([
        fill(DateTime(2026, 1, 1), 0, 40, 1880),
        fill(DateTime(2026, 1, 15), 500, 30, 1410), // 6
        fill(DateTime(2026, 2, 1), 1000, 30, 1410), // 6
        fill(DateTime(2026, 2, 15), 1500, 36, 1692), // 7,2 = +20 %
      ]);
      expect(s.drifting, isNotNull);
      expect(s.drifting!.lastDrift, closeTo(.2, .001));
      final ok = computeFuelStats([
        fill(DateTime(2026, 1, 1), 0, 40, 1880),
        fill(DateTime(2026, 1, 15), 500, 30, 1410),
        fill(DateTime(2026, 2, 1), 1000, 30, 1410),
        fill(DateTime(2026, 2, 15), 1500, 31, 1457),
      ]);
      expect(ok.drifting, isNull);
    });

    test('GPL suivi à part et économie calculée', () {
      final s = computeFuelStats([
        fill(DateTime(2026, 1, 1), 0, 40, 1880),
        fill(DateTime(2026, 1, 15), 500, 35, 1645), // essence 7 L, 329 DA/100
        fill(DateTime(2026, 1, 2), 100, 40, 480, e: FuelEnergy.gpl),
        fill(DateTime(2026, 1, 20), 600, 45, 540, e: FuelEnergy.gpl),
      ], cardFuel: 'GPL');
      expect(
          s.byEnergy.keys, containsAll([FuelEnergy.essence, FuelEnergy.gpl]));
      expect(s.byEnergy[FuelEnergy.gpl]!.avgLPer100, closeTo(9, .001));
      // (329 - 108) DA/100 km × 500 km.
      expect(s.lpgSavings, closeTo((329 - 108) * 5, 1));
    });

    test('ignore les relevés impossibles et les pleins sans kilométrage', () {
      final s = computeFuelStats([
        fill(DateTime(2026, 1, 1), 1000, 40, 1880),
        fill(DateTime(2026, 1, 2), 1005, 40, 1880), // 5 km : rejeté
        Expense(
            id: 'x',
            vin: vin,
            kind: ExpenseKind.fuel,
            date: DateTime(2026, 1, 3),
            amount: 1000),
      ]);
      expect(s.byEnergy[FuelEnergy.essence]!.segments, isEmpty);
      expect(s.totalAmount, 1880 * 2 + 1000);
    });

    test('mois glissants', () {
      final s = computeFuelStats([fill(DateTime(2026, 11, 3), 0, 20, 940)]);
      final m = s.lastMonths(DateTime(2026, 12, 16));
      expect(m.map((e) => e.key).toList(),
          ['2026-07', '2026-08', '2026-09', '2026-10', '2026-11', '2026-12']);
      expect(m[4].value, 940);
    });

    test('un plein garde litres, compteur et énergie', () {
      final x = fill(DateTime(2026, 3, 1), 54000, 32.5, 1528, full: false);
      final y = Expense.fromMap('a', x.toMap());
      expect(y.liters, 32.5);
      expect(y.mileage, 54000);
      expect(y.fullTank, isFalse);
      expect(y.energy, FuelEnergy.essence);
      expect(y.pricePerLiter, closeTo(47.0, .1));
      // Une ancienne dépense sans ces champs reste lisible.
      final old = Expense.fromMap('b', {
        'vin': vin,
        'kind': 'fuel',
        'date': DateTime(2025, 1, 1),
        'amount': 2000
      });
      expect(old.isFill, isFalse);
      expect(old.fullTank, isTrue);
    });

    test('énergies proposées selon la fiche', () {
      expect(FuelEnergy.choicesFor('Diesel'), [FuelEnergy.diesel]);
      expect(FuelEnergy.choicesFor('GPL').first, FuelEnergy.gpl);
      expect(FuelEnergy.forCard('Diesel'), FuelEnergy.diesel);
    });
  });

  group('santé', () {
    final now = DateTime(2026, 12, 16);
    HealthReport h(List<MaintenanceEntry> e,
        {List<CareCheck> checks = const [],
        List<Expense> exp = const [],
        int? km,
        int? year}) {
      final stats = computeStats(e, exp, currentKm: km, today: now);
      return computeHealth(
          entries: e,
          stats: stats,
          fuel: computeFuelStats(exp),
          card: VehicleCard(vin: vin, createdAt: now, year: year),
          checks: checks,
          today: now);
    }

    test('voiture bien entretenue : bonne note', () {
      final r = h(
          [
            entry(MaintenanceType.oil, DateTime(2026, 10, 1), 80000),
            entry(MaintenanceType.timing, DateTime(2024, 5, 1), 60000),
            entry(MaintenanceType.battery, DateTime(2024, 1, 1), 55000),
            entry(MaintenanceType.tires, DateTime(2025, 1, 1), 65000),
          ],
          km: 82000,
          year: 2018,
          checks: [
            CareCheck(
                date: DateTime(2026, 12, 1),
                items: {for (final i in kCheckItems) i.code: CheckState.ok})
          ]);
      expect(r.score, greaterThanOrEqualTo(90));
      expect(r.areas.every((a) => a.known), isTrue);
      expect(r.advice.where((a) => a.level == AdviceLevel.urgent), isEmpty);
      expect(r.nextCheck, DateTime(2026, 12, 31));
    });

    test('vidange en retard et point « à réparer » font baisser la note', () {
      final r = h(
          [
            entry(MaintenanceType.oil, DateTime(2025, 6, 1), 70000),
          ],
          km: 84000,
          year: 2022,
          checks: [
            CareCheck(
                date: DateTime(2026, 12, 10),
                items: const {'brake_feel': CheckState.bad})
          ]);
      final engine = r.areas.firstWhere((a) => a.area == CareArea.engine);
      final brakes = r.areas.firstWhere((a) => a.area == CareArea.brakes);
      expect(engine.score, lessThan(100));
      expect(brakes.score, lessThanOrEqualTo(65));
      expect(r.advice.first.level, AdviceLevel.urgent);
      expect(r.advice.map((a) => a.title), contains('Vidange à faire'));
      expect(r.score, lessThan(90));
    });

    test('pneus sous-gonflés et batterie faible détectés par les mesures', () {
      final c = CareCheck(
          date: DateTime(2026, 12, 10),
          pressures: const [1.8, 2.2, 2.2, 2.2],
          recFront: 2.2,
          recRear: 2.2,
          batteryVolts: 12.0);
      expect(c.lowPressure, isTrue);
      expect(c.effective['tyre_pressure'], CheckState.watch);
      expect(c.effective['battery_start'], CheckState.bad);
      final r = h(const [], checks: [c]);
      expect(r.advice.map((a) => a.title),
          containsAll(['Pneus sous-gonflés', 'Batterie faible ({v} V)']));
      final back = CareCheck.fromMap(c.toMap());
      expect(back.pressures, c.pressures);
      expect(back.batteryVolts, 12.0);
    });

    test('âge : batterie, pneus et distribution signalés', () {
      final r = h(const [], km: 120000, year: 2015);
      final titles = r.advice.map((a) => a.title).toList();
      expect(titles, contains('Courroie de distribution'));
      expect(titles, contains('Batterie de {n} ans ou plus'));
      expect(titles, contains('Pneus de {n} ans ou plus'));
      expect(titles, contains('Note ta dernière vidange'));
      expect(titles, contains('Fais ton premier contrôle'));
    });

    test('hausse de consommation signalée dans la santé', () {
      final r = h(const [], exp: [
        fill(DateTime(2026, 1, 1), 0, 40, 1880),
        fill(DateTime(2026, 1, 15), 500, 30, 1410),
        fill(DateTime(2026, 2, 1), 1000, 30, 1410),
        fill(DateTime(2026, 2, 15), 1500, 38, 1786),
      ]);
      expect(r.advice.map((a) => a.title),
          contains('Consommation en hausse de {p} %'));
    });

    test(
        'contrôles enregistrés dans l\'espace privé, les plus récents d\'abord',
        () async {
      final repo = MemoryGarageRepository();
      await repo.addCareCheck('u1', vin, CareCheck(date: DateTime(2026, 1, 1)));
      await repo.addCareCheck('u1', vin, CareCheck(date: DateTime(2026, 2, 1)));
      final l = await repo.careChecks('u1', vin);
      expect(l.first.date, DateTime(2026, 2, 1));
      await repo.deleteVehicle('u1', vin);
      expect(await repo.careChecks('u1', vin), isEmpty);
    });

    test('fin d\'essai : rappels J-7, J-3 et dernier jour à 9 h', () {
      final p = TrialReminders.plan(DateTime(2027, 1, 15, 14),
          tr: (s, [a]) => s, now: DateTime(2027, 1, 10, 12));
      expect(p.map((r) => r.at).toList(),
          [DateTime(2027, 1, 12, 9), DateTime(2027, 1, 15, 9)]);
    });

    test('abonnement : le véhicule + un autre sans abonnement', () {
      final q = GarageQuota(paidUntil: {
        'B': DateTime.now().add(const Duration(days: 100))
      });
      VehicleCard c(String v) => VehicleCard(vin: v, createdAt: now);
      expect(subscriptionVins('A', [c('A'), c('B'), c('C'), c('D')], q),
          ['A', 'C']);
      expect(subscriptionVins('A', [c('A')], q), ['A']);
    });

    test('rappel mensuel 30 jours après le contrôle à 9 h', () {
      expect(CareReminders.nextAt(DateTime(2026, 12, 16, 18)),
          DateTime(2027, 1, 15, 9));
    });
  });

  test('tous les textes du carnet santé / consommation sont traduits', () {
    final texts = <String>{
      for (final a in CareArea.values) a.label,
      for (final s in CheckState.values) s.label,
      for (final i in kCheckItems) ...[i.label, i.how],
      for (final g in kCareGuides) ...[g.title, ...g.tips],
      for (final e in FuelEnergy.values) e.label,
      'Très bon état',
      'Bon état',
      'À surveiller',
      'Entretien nécessaire',
      'Essai gratuit terminé',
      'Véhicules inclus :',
      'Essai gratuit : encore {n} jour(s)',
      'Essai terminé · lecture seule · {price}/an',
      "Dernier jour d'essai du carnet",
      'Essai du carnet : encore {n} jours',
      "Carnet d'entretien : {n} véhicule(s), 1 an",
      'Paiement réussi ! Ton carnet est actif jusqu’au {date}.',
    };
    // Conseils générés.
    final now = DateTime(2026, 12, 16);
    final r = computeHealth(
        entries: [entry(MaintenanceType.oil, DateTime(2024, 1, 1), 1000)],
        stats: computeStats(const [], const [], currentKm: 200000, today: now),
        card: VehicleCard(vin: vin, createdAt: now, year: 2010),
        checks: [
          CareCheck(
              date: now,
              items: const {'rust': CheckState.watch, 'lights': CheckState.bad},
              pressures: const [1.5, null, null, null],
              recFront: 2.2,
              batteryVolts: 12.1)
        ],
        today: now);
    for (final a in r.advice) {
      texts
        ..add(a.title)
        ..add(a.body);
    }
    final missing = [
      for (final t in texts)
        for (final l in [AppLang.ar, AppLang.en, AppLang.zh])
          if (trIn(l, t) == t) '$l: $t'
    ];
    expect(missing, isEmpty, reason: missing.join('\n'));
  });
}
