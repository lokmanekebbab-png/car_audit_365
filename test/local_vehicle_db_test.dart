import 'dart:io';

import 'package:caraudit/report/car_report.dart';
import 'package:caraudit/report/local_vehicle_db.dart';
import 'package:caraudit/report/account_store.dart';
import 'package:caraudit/models/vehicle_catalog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final cars = LocalVehicleDb.parse(
      File('assets/vehicle_db/index.json').readAsStringSync());

  test('la Nissan Sunny est dans la base, trouvable par VIN et par plaque',
      () async {
    LocalVehicleDb.instance.debugSet(cars);
    final car = await LocalVehicleDb.instance.byVin('knmc4c2hm8p680495');
    expect(car, isNotNull);
    expect(car!.decode.make, 'Nissan');
    expect(car.decode.engineModel, 'QG16DE');
    expect(await LocalVehicleDb.instance.vinForPlate('01750-108-25'),
        'KNMC4C2HM8P680495');
    expect(await LocalVehicleDb.instance.vinForPlate('01750-108-26'), isNull);
    LocalVehicleDb.instance.debugSet(null);
  });

  test('dossier complet, photos présentes, plaque jamais en clair', () {
    final car = cars.single;
    final raw = File('assets/vehicle_db/index.json').readAsStringSync();
    expect(raw.contains('01750'), isFalse);
    expect(raw.contains('0770'), isFalse);
    final r = car.toReport();
    expect(r.accidents.length, 6);
    expect(r.accidents.where((a) => a.photos.isNotEmpty).length, 2);
    expect(r.services.length, greaterThan(15));
    expect(r.mileageRollbacks, isEmpty);
    for (final p in [...r.photos, ...r.accidents.expand((a) => a.photos)]) {
      expect(File(p).existsSync(), isTrue, reason: p);
    }
    final back = CarReport.fromJson(r.toJson());
    expect(back.accidents[4].photos, r.accidents[4].photos);
    expect(back.services.length, r.services.length);
    expect(back.inspections.single.result, 'Favorable');
  });

  test('un ancien rapport acheté est remplacé par le dossier de la base',
      () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    LocalVehicleDb.instance.debugSet(cars);
    final old = CarReport(
      vin: 'KNMC4C2HM8P680495',
      generatedAt: DateTime(2026, 12, 13),
      decode: const VinDecodeResult(vin: 'KNMC4C2HM8P680495'),
      photos: const ['https://upload.wikimedia.org/n16.jpg'],
      photosExact: false,
    );
    final n = AccountNotifier(autoLoad: false);
    await n.unlockReport(old, serverCredits: 0);
    final fresh = await n.withLatestBaseData(old);
    expect(fresh.accidents.length, 6);
    expect(fresh.photos.every((p) => p.startsWith('assets/vehicle_db/')),
        isTrue);
    expect(n.state.reportFor(old.vin)!.accidents.length, 6);
    LocalVehicleDb.instance.debugSet(null);
  });
}
