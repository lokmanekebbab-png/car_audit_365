import 'package:caraudit/ui/widgets/dz_plate_field.dart';
import 'package:caraudit/maintenance/deadlines.dart';
import 'package:caraudit/ui/maintenance/car_picker.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/maintenance/maintenance_model.dart';
import 'package:caraudit/maintenance/maintenance_repository.dart';
import 'dart:io';

import 'package:caraudit/maintenance/media_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart' show XFile;

MaintenanceEntry e(String id, DateTime d, int km,
        {String uid = 'u1',
        ModerationStatus s = ModerationStatus.approved,
        MaintenanceType t = MaintenanceType.oil}) =>
    MaintenanceEntry(
        id: id,
        vin: 'VF1BB05CF26012345',
        uid: uid,
        type: t,
        date: d,
        mileage: km,
        status: s);

void main() {
  test('validate rejects bad mileage, future date and long text', () {
    final now = DateTime.now();
    expect(MaintenanceEntry.validate(mileage: null, date: now), isNotNull);
    expect(MaintenanceEntry.validate(mileage: -1, date: now), isNotNull);
    expect(MaintenanceEntry.validate(mileage: 3000000, date: now), isNotNull);
    expect(
        MaintenanceEntry.validate(
            mileage: 1000, date: now.add(const Duration(days: 5))),
        isNotNull);
    expect(
        MaintenanceEntry.validate(mileage: 1000, date: now, notes: 'x' * 1001),
        isNotNull);
    expect(
        MaintenanceEntry.validate(mileage: 1000, date: now, garage: 'g' * 81),
        isNotNull);
    expect(MaintenanceEntry.validate(mileage: 120000, date: now, notes: 'ok'),
        isNull);
  });

  test('toMap / fromMap round trip keeps fields and has no personal data', () {
    final x = MaintenanceEntry(
        id: 'a',
        vin: 'VF1BB05CF26012345',
        uid: 'u1',
        type: MaintenanceType.accident,
        date: DateTime(2025, 3, 1),
        mileage: 98000,
        garage: 'Garage Sidi Mabrouk',
        cost: 45000,
        notes: 'Pare-choc avant',
        hasInvoice: true);
    final m = x.toMap();
    expect(m.keys.toSet(), {
      'vin',
      'uid',
      'type',
      'date',
      'mileage',
      'garage',
      'cost',
      'notes',
      'hasInvoice',
      'status',
      'parts',
      'labourCost',
      'durationHours',
      'warrantyMonths',
      'nextDueKm',
      'nextDueDate',
      'media',
      'verification'
    });
    expect(m.containsKey('plate'), isFalse);
    expect(m.containsKey('owner'), isFalse);
    final y = MaintenanceEntry.fromMap('a', m);
    expect(y.type, MaintenanceType.accident);
    expect(y.type.isIncident, isTrue);
    expect(y.mileage, 98000);
    expect(y.cost, 45000);
    expect(y.status, ModerationStatus.pending);
    expect(MaintenanceType.of('nope'), MaintenanceType.other);
  });

  test('mileageInconsistencies flags a decreasing odometer', () {
    final list = [
      e('1', DateTime(2022), 50000),
      e('2', DateTime(2023), 80000),
      e('3', DateTime(2024), 60000),
      e('4', DateTime(2025), 90000),
    ];
    expect(mileageInconsistencies(list).map((x) => x.id), ['3']);
    expect(mileageInconsistencies(list.sublist(0, 2)), isEmpty);
  });

  test('memory repository: others only see approved entries', () async {
    final repo = MemoryMaintenanceRepository([
      e('a', DateTime(2023), 1000),
      e('b', DateTime(2024), 2000, s: ModerationStatus.pending),
      e('c', DateTime(2024), 2500, uid: 'u2', s: ModerationStatus.pending),
    ]);
    expect((await repo.forVin('VF1BB05CF26012345')).map((x) => x.id), ['a']);
    expect((await repo.forVin('VF1BB05CF26012345', uid: 'u1')).map((x) => x.id),
        ['b', 'a']);
    final added = await repo.add(e('', DateTime(2025), 3000, uid: 'u2'));
    expect(added.status, ModerationStatus.pending);
    expect((await repo.mine('u2')).length, 2);
    await repo.delete(added);
    expect((await repo.mine('u2')).length, 1);
  });

  test('parts, media and verification survive a round trip', () {
    final x = MaintenanceEntry(
      id: 'p',
      vin: 'VF1BB05CF26012345',
      uid: 'u1',
      type: MaintenanceType.brakes,
      date: DateTime(2026, 10, 15),
      mileage: 78000,
      parts: [
        Part(
            name: 'Plaquettes avant',
            brand: 'Bosch',
            ref: '0986494',
            qty: 1,
            unitPrice: 6500,
            nextDueKm: 108000),
        const Part(name: 'Liquide de frein', qty: 2, unitPrice: 900),
      ],
      labourCost: 3000,
      media: [
        MediaItem(
            key: 'm/u1/VF1BB05CF26012345/p/abcdef0123456789-aaaaaa.jpg',
            video: false,
            phase: MediaPhase.before,
            category: 'Freinage',
            capturedAt: DateTime(2026, 10, 15, 9, 30),
            live: true,
            sha256: 'ab' * 32,
            size: 1000,
            lat: 36.36,
            lng: 6.61),
        MediaItem(
            key: 'm/u1/VF1BB05CF26012345/p/abcdef0123456789-bbbbbb.mp4',
            video: true,
            phase: MediaPhase.control,
            category: 'Bruit anormal',
            capturedAt: DateTime(2026, 10, 14),
            live: false,
            sha256: 'cd' * 32,
            size: 5000),
      ],
    );
    expect(x.partsCost, 6500 + 1800);
    expect(x.totalCost, 6500 + 1800 + 3000);
    final y = MaintenanceEntry.fromMap('p', x.toMap());
    expect(y.parts.length, 2);
    expect(y.parts.first.nextDueKm, 108000);
    expect(y.media.first.live, isTrue);
    expect(y.media.first.phase, MediaPhase.before);
    expect(y.media.last.video, isTrue);
    expect(y.media.last.live, isFalse);
    expect(y.photoCount, 1);
    expect(y.videoCount, 1);
    expect(y.verification, Verification.owner);
    expect(y.totalCost, 11300);
  });

  test('computeStats: counts, expenses, cost per km and next due', () {
    final now = DateTime(2026, 12, 12);
    final entries = [
      MaintenanceEntry(
          id: '1',
          vin: 'V',
          uid: 'u',
          type: MaintenanceType.oil,
          date: DateTime(2025, 12, 1),
          mileage: 70000,
          cost: 9000,
          nextDueKm: 80000),
      MaintenanceEntry(
          id: '2',
          vin: 'V',
          uid: 'u',
          type: MaintenanceType.brakes,
          date: DateTime(2026, 10, 15),
          mileage: 78000,
          labourCost: 3000,
          parts: const [
            Part(name: 'Plaquettes', unitPrice: 6500, nextDueKm: 108000)
          ]),
      MaintenanceEntry(
          id: '3',
          vin: 'V',
          uid: 'u',
          type: MaintenanceType.oil,
          date: DateTime(2026, 12, 1),
          mileage: 80000,
          cost: 10000,
          nextDueKm: 90000,
          nextDueDate: DateTime(2027, 12, 1)),
      MaintenanceEntry(
          id: '4',
          vin: 'V',
          uid: 'u',
          type: MaintenanceType.accident,
          date: DateTime(2026, 3, 1),
          mileage: 74000),
    ];
    final exp = [
      Expense(
          id: 'a',
          vin: 'V',
          kind: ExpenseKind.fuel,
          date: DateTime(2026, 11, 1),
          amount: 4000),
    ];
    final s = computeStats(entries, exp, currentKm: 81000, today: now);
    expect(s.routine, 2);
    expect(s.mechanical, 1);
    expect(s.incidents, 1);
    expect(s.lastKm, 81000);
    expect(s.totalWorkshop, 9000 + 9500 + 10000);
    expect(s.totalExpenses, 4000);
    expect(s.byCategory['Vidange'], 19000);
    expect(s.byCategory['Carburant'], 4000);
    expect(s.byYear[2026], 9500 + 10000 + 4000);
    // La vidange la plus récente remplace l'ancienne échéance.
    expect(s.due.first.label, 'Vidange');
    expect(s.due.first.kmLeft, 9000);
    expect(s.due.map((d) => d.label), containsAll(['Vidange', 'Plaquettes']));
    expect(s.costPerKm(70000), closeTo(28500 / 11000, 1e-9));
  });

  test('memory media service: sha256 matches the file content', () async {
    final dir = await Directory.systemTemp.createTemp('mnt');
    final f = File('${dir.path}/a.jpg')..writeAsBytesSync([1, 2, 3, 4]);
    final svc = MemoryMediaService();
    final m = await svc.upload(
        PendingMedia(
            file: XFile(f.path),
            video: false,
            live: false,
            phase: MediaPhase.after,
            category: 'Documents',
            capturedAt: DateTime(2026)),
        vin: 'VF1BB05CF26012345',
        entryId: 'e1',
        mileage: 1000);
    expect(m.sha256, sha256Of([1, 2, 3, 4]));
    expect(m.sha256,
        '9f64a747e1b97f131fabb6b447296c9b6f0201e79fb3c5356e6c77e89b6a806a');
    expect(m.live, isFalse);
    expect(await svc.download(m.key), [1, 2, 3, 4]);
    await dir.delete(recursive: true);
  });

  test('chaque catégorie a son illustration et sa traduction', () {
    for (final t in MaintenanceType.values) {
      expect(
          File('assets/illustrations/cat_${t.code}.svg').existsSync(), isTrue,
          reason: t.code);
      expect(trIn(AppLang.ar, t.label), isNot(t.label), reason: t.label);
    }
    for (final k in ExpenseKind.values) {
      expect(
          File('assets/illustrations/exp_${k.name}.svg').existsSync(), isTrue);
    }
    final rules = File('firestore.rules').readAsStringSync();
    for (final t in MaintenanceType.values) {
      expect(rules, contains("'${t.code}'"), reason: 'règle ${t.code}');
    }
  });

  test('catalogue marques / modèles / moteurs', () {
    expect(catalogMakes(),
        containsAll(['Dacia', 'Renault', 'Peugeot', 'Hyundai']));
    expect(catalogModels('dacia'), contains('Logan'));
    final e = catalogEngines('Dacia', 'Logan');
    expect(e.map((x) => x.label), contains('1.5 dCi 90 ch'));
    final d = e.firstWhere((x) => x.label == '1.5 dCi 90 ch');
    expect((d.fuel, d.displacement, d.hp), ('Diesel', '1.5', 90));
    expect(catalogEngines('Inconnue', 'X'), isEmpty);
  });

  test(
      'échéances : rappels J-30, J-7, J-1, jour J à 9 h, dates futures seulement',
      () {
    final now = DateTime(2026, 12, 12, 10);
    final c = VehicleCard(
        vin: 'UU14SDAG454012345',
        createdAt: now,
        make: 'Dacia',
        model: 'Logan',
        ctExpiry: DateTime(2027, 1, 20),
        insuranceExpiry: DateTime(2026, 12, 15),
        vignetteExpiry: DateTime(2026, 12, 12));
    String tr(String fr, [Map<String, Object>? a]) => trIn(AppLang.fr, fr, a);
    final p = planReminders(c, tr: tr, now: now);
    // CT : 4 rappels ; assurance (dans 3 j) : J-1 et jour J ; vignette
    // aujourd'hui à 9 h déjà passé → aucun.
    expect(p.where((r) => r.id.contains('_ct_')).length, 4);
    expect(p.where((r) => r.id.contains('_insurance_')).map((r) => r.at),
        [DateTime(2026, 12, 14, 9), DateTime(2026, 12, 15, 9)]);
    expect(p.where((r) => r.id.contains('_vignette_')), isEmpty);
    expect(p.firstWhere((r) => r.id.endsWith('_insurance_0')).title,
        "Assurance expire aujourd'hui");
    expect(Deadline(DeadlineKind.ct, DateTime(2026, 12, 10)).daysLeft(now), -2);
    final back = VehicleCard.fromMap(c.toMap());
    expect(back.ctExpiry, c.ctExpiry);
    expect(deadlinesOf(back).first.kind, DeadlineKind.vignette);
  });

  test('plaque : 1re case de 3 à 6 chiffres', () {
    expect(DzPlateField.split('145556-115-25'), ['145556', '115', '25']);
    expect(DzPlateField.split('01250-115-25'), ['01250', '115', '25']);
    expect(DzPlateField.split('14555611525'), ['145556', '115', '25']);
    expect(DzPlateField.isComplete('145556-115-25'), isTrue);
    expect(DzPlateField.isComplete('1234567-115-25'), isFalse);
  });

  test('carnet : essai 2 véhicules, le 3e doit être payé, suppression libère',
      () async {
    final g = MemoryGarageRepository();
    VehicleCard car(String vin) =>
        VehicleCard(vin: vin, createdAt: DateTime(2026));
    await g.saveVehicle('u', car('VF1AAAAAAAA000001'));
    await g.saveVehicle('u', car('VF1AAAAAAAA000002'));
    // Re-enregistrer un véhicule existant ne consomme pas de place.
    await g.saveVehicle('u', car('VF1AAAAAAAA000002'));
    await expectLater(() => g.saveVehicle('u', car('VF1AAAAAAAA000003')),
        throwsA(isA<GarageLimitReached>()));
    // Payé (échéance serveur) → autorisé.
    g.memQuota = g.memQuota.copyWith(paidUntil: {
      'VF1AAAAAAAA000003': DateTime.now().add(const Duration(days: 365))
    });
    await g.saveVehicle('u', car('VF1AAAAAAAA000003'));
    expect((await g.vehicles('u')).length, 3);
    // Échéance passée → bloqué.
    g.memQuota = g.memQuota.copyWith(paidUntil: {
      'VF1AAAAAAAA000003': DateTime.now().subtract(const Duration(days: 1))
    });
    await expectLater(() => g.claimSlot('u', 'VF1AAAAAAAA000003'),
        throwsA(isA<GarageLimitReached>()));
    // Suppression d'un véhicule gratuit : la place se libère.
    await g.deleteVehicle('u', 'VF1AAAAAAAA000001');
    await g.claimSlot('u', 'VF1AAAAAAAA000003');
    expect(
        (await g.quota('u')).free, ['VF1AAAAAAAA000002', 'VF1AAAAAAAA000003']);
  });

  test('carnet : essai de 30 jours, puis lecture seule sans abonnement',
      () async {
    final g = MemoryGarageRepository();
    VehicleCard car(String vin) =>
        VehicleCard(vin: vin, createdAt: DateTime(2026));
    expect((await g.quota('u')).hasFreeSlot(), isTrue);
    await g.saveVehicle('u', car('VF1AAAAAAAA000001'));
    final q = await g.quota('u');
    expect(q.trialActive(), isTrue);
    expect(q.trialDaysLeft(), 30);
    // Essai fini : plus d'écriture, le véhicule reste dans le carnet.
    g.memQuota = q.copyWith(
        trialStart: DateTime.now().subtract(const Duration(days: 31)));
    await expectLater(() => g.claimSlot('u', 'VF1AAAAAAAA000001'),
        throwsA(isA<GarageLimitReached>()));
    await expectLater(() => g.saveVehicle('u', car('VF1AAAAAAAA000002')),
        throwsA(isA<GarageLimitReached>()));
    expect((await g.vehicles('u')).length, 1);
    expect((await g.quota('u')).hasFreeSlot(), isFalse);
    // Un abonnement (2 véhicules) rouvre le carnet.
    g.memQuota = g.memQuota.copyWith(paidUntil: {
      'VF1AAAAAAAA000001': DateTime.now().add(const Duration(days: 365)),
      'VF1AAAAAAAA000002': DateTime.now().add(const Duration(days: 365)),
    });
    await g.saveVehicle('u', car('VF1AAAAAAAA000002'));
    expect((await g.vehicles('u')).length, 2);
  });
}
