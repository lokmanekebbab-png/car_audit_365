import 'package:caraudit/helpers/hidden_vins.dart';
import 'package:caraudit/maintenance/maintenance_model.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:caraudit/maintenance/plate_index.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('empreinte : même plaque quel que soit le format, jamais en clair', () {
    final k = PlateIndex.key('01250-115-25');
    expect(k, PlateIndex.key('01250 115 25'));
    expect(k, isNot(contains('0125011525')));
    expect(k.length, 64);
  });

  test('ajout, recherche et retrait par le propriétaire seulement', () async {
    final idx = MemoryPlateIndex();
    await idx.publish('u1', '01250-115-25', 'VF1RFB00X12345678');
    expect(await idx.find('0125011525'), 'VF1RFB00X12345678');
    await idx.remove('u2', '01250-115-25');
    expect(await idx.find('01250-115-25'), isNotNull);
    await idx.remove('u1', '01250-115-25');
    expect(await idx.find('01250-115-25'), isNull);
  });

  test('choix « trouvable » gardé dans la fiche', () {
    final c = VehicleCard(
        vin: 'VF1RFB00X12345678',
        createdAt: DateTime(2026),
        plate: '01250-115-25',
        plateSearchable: true);
    expect(VehicleCard.fromMap(c.toMap()).plateSearchable, isTrue);
    expect(VehicleCard.fromMap({'vin': 'x'}).plateSearchable, isFalse);
  });

  test('VIN trouvé par la plaque : masqué partout', () async {
    SharedPreferences.setMockInitialValues({});
    const v = 'VF1RFB00X12345678';
    expect(HiddenVins.show(v), v);
    await HiddenVins.hide(v);
    expect(HiddenVins.show(v), 'VF1••••••••••••••');
    expect(HiddenVins.show(v), isNot(contains('12345678')));
  });
}
