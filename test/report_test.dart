import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/report/account_store.dart';
import 'package:caraudit/report/car_report.dart';
import 'package:caraudit/report/offers.dart';
import 'package:caraudit/report/report_pdf.dart';
import 'package:caraudit/report/sample_report.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('recul du compteur détecté', () {
    final r = sampleReport();
    expect(r.mileageRollbacks.length, 1);
    expect(r.mileageLevel, ReportLevel.warning);
    expect(r.damageLevel, ReportLevel.warning);
    expect(r.theftLevel, ReportLevel.ok);
  });

  test('rapport : aller-retour JSON', () {
    final r = sampleReport();
    final back = CarReport.fromJson(r.toJson());
    expect(back.vin, r.vin);
    expect(back.mileage.length, r.mileage.length);
    expect(back.accidents.length, r.accidents.length);
    expect(back.stolen?.countries.length, 7);
    expect(back.decode.make, 'Renault');
  });

  test('offres de Luka', () {
    expect(kReportOffers.map((o) => (o.reports, o.totalPrice)).toList(),
        [(1, 5000), (2, 9000), (5, 22000)]);
    expect(formatDa(22000), contains('22 000'));
  });

  test('crédits : achat puis déblocage, sans double comptage', () async {
    SharedPreferences.setMockInitialValues({});
    final acc = AccountNotifier(autoLoad: false);
    final inv = Invoice(
        id: 'chk_1', date: DateTime(2026), amount: 9000, reports: 2, method: 'cib');
    await acc.addPurchase(inv);
    await acc.addPurchase(inv);
    expect(acc.state.credits, 2);
    expect(await acc.unlockReport(sampleReport()), isTrue);
    expect(acc.state.credits, 1);
    // Rouvrir le même VIN ne consomme pas de crédit.
    expect(await acc.unlockReport(sampleReport()), isTrue);
    expect(acc.state.credits, 1);
    final reloaded = AccountNotifier(autoLoad: false);
    await reloaded.load();
    expect(reloaded.state.credits, 1);
    expect(reloaded.state.reports.single.vin, sampleReport().vin);
  });

  test('sans crédit : rapport refusé', () async {
    SharedPreferences.setMockInitialValues({});
    final acc = AccountNotifier(autoLoad: false);
    expect(await acc.unlockReport(sampleReport()), isFalse);
  });

  test('traductions', () {
    expect(trIn(AppLang.en, 'Vérifie une auto'), 'Check a car');
    expect(trIn(AppLang.ar, 'Rapports'), 'التقارير');
    expect(trIn(AppLang.zh, 'Vérifier {n} voitures', {'n': 5}), '查询5辆车');
    expect(trIn(AppLang.fr, 'Dommage #{n}', {'n': 2}), 'Dommage #2');
  });

  test('PDF du rapport généré', () async {
    final bytes = await ReportPdf.build(sampleReport());
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    expect(bytes.length, greaterThan(10000));
  });
}
