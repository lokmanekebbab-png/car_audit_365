import 'package:caraudit/maintenance/maintenance_model.dart';
import 'package:caraudit/maintenance/maintenance_repository.dart';
import 'package:flutter_test/flutter_test.dart';

MaintenanceEntry e(String id, DateTime d, int km,
        {String uid = 'u1',
        ModerationStatus s = ModerationStatus.approved,
        MaintenanceType t = MaintenanceType.oil}) =>
    MaintenanceEntry(
        id: id, vin: 'VF1BB05CF26012345', uid: uid, type: t, date: d, mileage: km, status: s);

void main() {
  test('validate rejects bad mileage, future date and long text', () {
    final now = DateTime.now();
    expect(MaintenanceEntry.validate(mileage: null, date: now), isNotNull);
    expect(MaintenanceEntry.validate(mileage: -1, date: now), isNotNull);
    expect(MaintenanceEntry.validate(mileage: 3000000, date: now), isNotNull);
    expect(MaintenanceEntry.validate(mileage: 1000, date: now.add(const Duration(days: 5))),
        isNotNull);
    expect(MaintenanceEntry.validate(mileage: 1000, date: now, notes: 'x' * 501), isNotNull);
    expect(MaintenanceEntry.validate(mileage: 1000, date: now, garage: 'g' * 81), isNotNull);
    expect(MaintenanceEntry.validate(mileage: 120000, date: now, notes: 'ok'), isNull);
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
      'vin', 'uid', 'type', 'date', 'mileage', 'garage', 'cost', 'notes', 'hasInvoice', 'status'
    });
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
    expect((await repo.forVin('VF1BB05CF26012345', uid: 'u1')).map((x) => x.id), ['b', 'a']);
    final added = await repo.add(e('', DateTime(2025), 3000, uid: 'u2'));
    expect(added.status, ModerationStatus.pending);
    expect((await repo.mine('u2')).length, 2);
    await repo.delete(added);
    expect((await repo.mine('u2')).length, 1);
  });
}
