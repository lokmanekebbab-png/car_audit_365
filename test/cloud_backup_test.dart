import 'package:caraudit/account/cloud_backup.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/models/vehicle_catalog.dart';
import 'package:caraudit/report/account_store.dart';
import 'package:caraudit/report/car_report.dart';
import 'package:caraudit/safety/sos.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Données fictives uniquement.
class MemoryBackupStore implements CloudBackupStore {
  CloudSettings? settings;
  final reports = <String, CarReport>{};
  final invoices = <String, Invoice>{};
  EmergencyContact? emergency;
  int writes = 0;

  @override
  Future<CloudSnapshot> load(String uid) async => CloudSnapshot(
        settings: settings,
        reports: reports.values.toList(),
        invoices: invoices.values.toList(),
        emergency: emergency,
      );
  @override
  Future<void> saveSettings(String uid, CloudSettings s) async {
    writes++;
    settings = s;
  }

  @override
  Future<void> saveReport(String uid, CarReport r) async {
    writes++;
    reports[r.vin] = r;
  }

  @override
  Future<void> saveInvoice(String uid, Invoice i) async {
    writes++;
    invoices[i.id] = i;
  }

  @override
  Future<void> saveEmergency(String uid, EmergencyContact? c) async {
    writes++;
    emergency = c;
  }
}

CarReport report(String vin) => CarReport(
    vin: vin,
    generatedAt: DateTime(2026, 1, 2),
    decode: VinDecodeResult(vin: vin, make: 'Renault', model: 'Symbol'));

Invoice invoice(String id) => Invoice(
    id: id,
    date: DateTime(2026, 1, 2),
    amount: 5000,
    reports: 1,
    method: 'edahabia');

final contact = EmergencyContact(
    name: 'Contact Test', phone: '+213555000000', consentAt: DateTime(2026));

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('nouveau téléphone : tout revient depuis le compte', () async {
    final cloud = MemoryBackupStore()
      ..settings = const CloudSettings(
          themeMode: ThemeMode.dark, lang: AppLang.ar, searchSound: false)
      ..reports['VF1EXEMPLE0000000'] = report('VF1EXEMPLE0000000')
      ..invoices['pay1'] = invoice('pay1')
      ..emergency = contact;
    final acc = AccountNotifier(autoLoad: false);
    await acc.load();
    final sos = EmergencyContactNotifier(autoLoad: false);
    final b = CloudBackup(cloud, acc, sos);
    await b.restore('u1', local: acc.state);

    expect(acc.state.themeMode, ThemeMode.dark);
    expect(acc.state.lang, AppLang.ar);
    expect(acc.state.searchSound, isFalse);
    expect(acc.state.reportFor('VF1EXEMPLE0000000'), isNotNull);
    expect(acc.state.invoices.single.id, 'pay1');
    expect(sos.state?.phone, '+213555000000');
    expect(cloud.writes, 0);

    // Gardé aussi sur le téléphone (relu après redémarrage).
    final again = AccountNotifier(autoLoad: false);
    await again.load();
    expect(again.state.reports, hasLength(1));
  });

  test('compte vide : les données du téléphone sont envoyées', () async {
    final acc = AccountNotifier(autoLoad: false);
    await acc.load();
    await acc.addPurchase(invoice('pay2'));
    await acc.unlockReport(report('WVWZZZEXEMPLE0001'));
    final sos = EmergencyContactNotifier(autoLoad: false);
    await sos.save(contact);
    final cloud = MemoryBackupStore();
    final b = CloudBackup(cloud, acc, sos);
    await b.restore('u1', local: acc.state, localContact: sos.state);

    expect(cloud.settings, isNotNull);
    expect(cloud.reports.keys, ['WVWZZZEXEMPLE0001']);
    expect(cloud.invoices.keys, ['pay2']);
    expect(cloud.emergency?.name, 'Contact Test');
  });

  test('chaque changement est sauvegardé ensuite', () async {
    final acc = AccountNotifier(autoLoad: false);
    await acc.load();
    final sos = EmergencyContactNotifier(autoLoad: false);
    final cloud = MemoryBackupStore();
    final b = CloudBackup(cloud, acc, sos);
    await b.restore('u1', local: acc.state);

    var prev = acc.state;
    await acc.setThemeMode(ThemeMode.light);
    await b.accountChanged(prev, acc.state);
    expect(cloud.settings?.themeMode, ThemeMode.light);

    prev = acc.state;
    await acc.addServerPurchase(invoice('pay3'), 3);
    await b.accountChanged(prev, acc.state);
    expect(cloud.invoices.keys, contains('pay3'));

    prev = acc.state;
    await acc.unlockReport(report('VF1EXEMPLE0000000'), serverCredits: 2);
    await b.accountChanged(prev, acc.state);
    expect(cloud.reports.keys, contains('VF1EXEMPLE0000000'));

    await b.contactChanged(contact);
    expect(cloud.emergency, isNotNull);
    await b.contactChanged(null);
    expect(cloud.emergency, isNull);

    b.signedOut();
    final w = cloud.writes;
    prev = acc.state;
    await acc.setThemeMode(ThemeMode.dark);
    await b.accountChanged(prev, acc.state);
    expect(cloud.writes, w, reason: 'déconnecté : rien n\'est envoyé');
  });
}
