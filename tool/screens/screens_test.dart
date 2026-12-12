// Captures d'écran pour relecture (hors CI) :
//   flutter test tool/screens/screens_test.dart --update-goldens
import 'dart:io';

import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/auth/auth_service.dart';
import 'package:caraudit/models/vehicle_history.dart';
import 'package:caraudit/ui/login_screen.dart';
import 'package:caraudit/providers/vehicle_history_provider.dart';
import 'package:caraudit/report/account_store.dart';
import 'package:caraudit/safety/safety_service.dart';
import 'package:caraudit/ui/safety/fall_alert_screen.dart';
import 'package:caraudit/ui/safety/fall_watcher.dart';
import 'package:caraudit/ui/safety/incident_screen.dart';
import 'package:caraudit/report/report_providers.dart';
import 'package:caraudit/report/sample_report.dart';
import 'package:caraudit/ui/account/account_screen.dart';
import 'package:caraudit/ui/account/legal_screen.dart';
import 'package:caraudit/ui/account/legal_texts.dart';
import 'package:caraudit/ui/check/check_screen.dart';
import 'package:caraudit/ui/check/vehicle_preview_screen.dart';
import 'package:caraudit/ui/main/main_screen.dart';
import 'package:caraudit/ui/payment/offers_screen.dart';
import 'package:caraudit/ui/report/report_screen.dart';
import 'package:caraudit/ui/reports/reports_screen.dart';
import 'package:caraudit/ui/widgets/ca_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:caraudit/maintenance/maintenance_model.dart';
import 'package:caraudit/maintenance/maintenance_repository.dart';
import 'package:caraudit/ui/insurance/insurance_screen.dart';
import 'package:caraudit/ui/splash_screen.dart';
import 'package:caraudit/ui/maintenance/add_maintenance_screen.dart';
import 'package:caraudit/ui/maintenance/maintenance_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Acc extends AccountNotifier {
  _Acc(AccountState s) : super(autoLoad: false) {
    state = s;
  }
}

Future<void> _loadFonts() async {
  Future<void> fam(String name, List<String> files) async {
    final l = FontLoader(name);
    for (final f in files) {
      l.addFont(Future.value(ByteData.sublistView(File(f).readAsBytesSync())));
    }
    await l.load();
  }

  await fam('ReadexPro', [
    for (final w in ['Light', 'Regular', 'Medium', 'SemiBold', 'Bold'])
      'assets/fonts/ReadexPro-$w.ttf'
  ]);
  await fam('Roboto',
      ['assets/fonts/Roboto-Regular.ttf', 'assets/fonts/Roboto-Bold.ttf']);
  final mi = '${Platform.environment['FLUTTER_ROOT'] ?? '/opt/flutter'}'
      '/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf';
  await fam('MaterialIcons', [mi]);
  await fam('ArFallback', [
    '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
    '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
  ]);
  await fam('ZhFallback', ['/usr/share/fonts/truetype/wqy/wqy-zenhei.ttc']);
}

Future<void> shot(WidgetTester tester, String name, Widget home,
    {ThemeMode mode = ThemeMode.light,
    AppLang lang = AppLang.fr,
    AccountState? account,
    double scroll = 0,
    bool stolen = false,
    bool settle = true,
    AppUser? user,
    String? tap}) async {
  tester.view.physicalSize = const Size(1080, 2280);
  tester.view.devicePixelRatio = 2.75;
  final acc = (account ?? const AccountState(loaded: true))
      .copyWith(themeMode: mode, lang: lang);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      accountProvider.overrideWith((ref) => _Acc(acc)),
      authServiceProvider.overrideWithValue(_StaticAuth(user)),
      authUserProvider.overrideWith((ref) => Stream.value(user)),
      maintenanceRepositoryProvider.overrideWithValue(_sampleCarnet()),
      vinPreviewProvider.overrideWith(
          (ref, vin) async => sampleReport().decode),
      stolenCheckProvider.overrideWith((ref, vin) async => StolenCheck(
          stolen: stolen,
          countries: stolen ? const {'FR': true, 'ES': false, 'IT': false} : const {})),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: _fb(CaTheme.light()),
      darkTheme: _fb(CaTheme.dark()),
      themeMode: mode,
      locale: lang.locale,
      supportedLocales: kSupportedLocales,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: home,
    ),
  ));
  await tester.runAsync(() async {
    for (final e in find.byType(Image).evaluate()) {
      final w = e.widget as Image;
      await precacheImage(w.image, e);
    }
  });
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump(const Duration(seconds: 3));
  }
  if (tap != null) {
    await tester.tap(find.text(tap).first);
    await tester.pumpAndSettle();
  }
  await tester.runAsync(() async {
    for (final e in find.byType(Image).evaluate()) {
      await precacheImage((e.widget as Image).image, e);
    }
  });
  if (settle) await tester.pumpAndSettle();
  if (scroll != 0) {
    final rs = find.byKey(const Key('report-scroll'));
    for (var left = scroll; left > 0; left -= 600) {
      await tester.drag(rs.evaluate().isEmpty ? find.byType(Scrollable).first : rs,
          Offset(0, -(left > 600 ? 600.0 : left)));
      await tester.pump();
    }
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      for (final e in find.byType(Image).evaluate()) {
        await precacheImage((e.widget as Image).image, e);
      }
    });
    await tester.pumpAndSettle();
  }
  await expectLater(
      find.byType(MaterialApp), matchesGoldenFile('out/$name.png'));
  if (!settle) {
    await tester.pumpWidget(const SizedBox());
  }
}

const _fallback = ['ArFallback', 'ZhFallback'];

ButtonStyle? _fbButton(ButtonStyle? s) {
  final ts = s?.textStyle?.resolve({});
  if (s == null || ts == null) return s;
  return s.copyWith(
      textStyle: WidgetStatePropertyAll(
          ts.copyWith(fontFamilyFallback: _fallback)));
}

MaintenanceRepository _sampleCarnet() {
  MaintenanceEntry m(String id, String vin, MaintenanceType t, DateTime d, int km,
          {String? garage, int? cost, String? notes, bool inv = false,
          ModerationStatus s = ModerationStatus.approved}) =>
      MaintenanceEntry(id: id, vin: vin, uid: 'u1', type: t, date: d, mileage: km,
          garage: garage, cost: cost, notes: notes, hasInvoice: inv, status: s);
  const a = 'JN1BAAB10Z0012345', b = 'VF1BB05CF26012345';
  return MemoryMaintenanceRepository([
    m('1', a, MaintenanceType.oil, DateTime(2024, 2, 10), 81200,
        garage: 'Garage El Khroub', cost: 9500, notes: 'Huile 5W30 + filtre', inv: true),
    m('2', a, MaintenanceType.brakes, DateTime(2024, 9, 3), 88900,
        garage: 'Auto Service Constantine', cost: 14000),
    m('3', a, MaintenanceType.inspection, DateTime(2025, 4, 22), 95400),
    m('4', a, MaintenanceType.accident, DateTime(2025, 7, 5), 98100,
        cost: 45000, notes: 'Pare-choc avant, constat amiable', inv: true),
    m('5', a, MaintenanceType.service, DateTime(2026, 11, 2), 112300,
        garage: 'Garage El Khroub', cost: 18000, s: ModerationStatus.pending),
    m('6', b, MaintenanceType.timing, DateTime(2026, 6, 14), 140000,
        garage: 'Garage Sidi Mabrouk', cost: 32000, inv: true),
  ]);
}

class _StaticAuth implements AuthService {
  _StaticAuth(this.currentUser);
  @override
  final AppUser? currentUser;
  @override
  bool get available => true;
  @override
  Stream<AppUser?> userChanges() => Stream.value(currentUser);
  @override
  Future<AppUser> signInWithGoogle() async => currentUser!;
  @override
  Future<String?> idToken() async => currentUser == null ? null : 'tok';

  @override
  Future<void> signOut() async {}
}

ThemeData _fb(ThemeData t) => t.copyWith(
    textTheme: t.textTheme.apply(fontFamilyFallback: _fallback),
    appBarTheme: t.appBarTheme.copyWith(
        titleTextStyle: t.appBarTheme.titleTextStyle
            ?.copyWith(fontFamilyFallback: _fallback)),
    elevatedButtonTheme: ElevatedButtonThemeData(
        style: _fbButton(t.elevatedButtonTheme.style)),
    outlinedButtonTheme: OutlinedButtonThemeData(
        style: _fbButton(t.outlinedButtonTheme.style)),
    textButtonTheme:
        TextButtonThemeData(style: _fbButton(t.textButtonTheme.style)));

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await _loadFonts();
    FallWatcher.debugDisabled = true;
    BrandLogo.debugProvider = (slug) =>
        MemoryImage(File('tool/screens/logos/$slug.png').readAsBytesSync());
  });

  final withReports = AccountState(
      loaded: true, credits: 1, reports: [sampleReport()]);

  testWidgets('01 verifie', (t) => shot(t, '01_verifie_une_auto', const MainScreen()));
  testWidgets('02 offres', (t) => shot(t, '02_offres', const OffersScreen()));
  testWidgets('03 apercu',
      (t) => shot(t, '03_apercu_vin', const VehiclePreviewScreen(vin: 'JN1BAAB10Z0012345')));
  testWidgets('04 rapport', (t) => shot(t, '04_rapport_haut', ReportScreen(report: sampleReport())));
  testWidgets('05 rapport resume',
      (t) => shot(t, '05_rapport_resume', ReportScreen(report: sampleReport()), scroll: 1500));
  testWidgets('06 rapport km',
      (t) => shot(t, '06_rapport_kilometrage', ReportScreen(report: sampleReport()), scroll: 3500));
  testWidgets('07 rapport dommage',
      (t) => shot(t, '07_rapport_dommage', ReportScreen(report: sampleReport()), scroll: 5200));
  testWidgets('08 rapport chrono',
      (t) => shot(t, '08_rapport_chronologie', ReportScreen(report: sampleReport()), scroll: 7200));
  testWidgets('09 rapports', (t) => shot(t, '09_rapports', const ReportsScreen(), account: withReports));
  testWidgets('10 compte', (t) => shot(t, '10_compte', const AccountScreen(), account: withReports));
  testWidgets('11 sombre', (t) => shot(t, '11_sombre_verifie', const CheckScreen(), mode: ThemeMode.dark));
  testWidgets('13 arabe', (t) => shot(t, '13_arabe_verifie', const MainScreen(), lang: AppLang.ar));
  testWidgets('14 arabe offres', (t) => shot(t, '14_arabe_offres', const OffersScreen(), lang: AppLang.ar));
  testWidgets('15 chinois', (t) => shot(t, '15_chinois_rapport', ReportScreen(report: sampleReport()), lang: AppLang.zh, scroll: 1500));
  testWidgets('16 anglais', (t) => shot(t, '16_anglais_compte', const AccountScreen(), lang: AppLang.en, account: withReports));
  testWidgets('17 plaque', (t) => shot(t, '17_plaque_algerie', const CheckScreen(), tap: 'IMM', scroll: 250));
  testWidgets('18 vin scan', (t) => shot(t, '18_vin_scanner', const CheckScreen(), scroll: 250));
  final fix = GeoResult.ok(GeoFix(36.75383, 3.05882, 9, DateTime(2026, 12, 12, 11, 42)));
  testWidgets('19 vole apercu', (t) => shot(t, '19_vehicule_vole_alerte',
      const VehiclePreviewScreen(vin: 'VF1BB05CF26012345'), stolen: true));
  testWidgets('20 signalement vole', (t) => shot(t, '20_signalement_vehicule_vole',
      IncidentScreen(initialType: IncidentType.wanted, vin: 'VF1BB05CF26012345',
          vehicle: 'Renault Clio 2007', stolenCountries: const ['FR'], debugLocation: fix)));
  testWidgets('21 signaler incident', (t) => shot(t, '21_signaler_incident',
      IncidentScreen(debugLocation: fix)));
  testWidgets('22 chute', (t) => shot(t, '22_chute_tout_va_bien', const FallAlertScreen(), settle: false));
  testWidgets('23 compte securite', (t) => shot(t, '23_compte_securite', const AccountScreen(), account: withReports, scroll: 200));
  testWidgets('24 arabe signalement', (t) => shot(t, '24_arabe_signalement',
      IncidentScreen(initialType: IncidentType.accident, debugLocation: fix), lang: AppLang.ar));
  testWidgets('25 confidentialite', (t) => shot(t, '25_politique_confidentialite', const LegalScreen(kind: LegalDocKind.privacy)));
  testWidgets('26 cgu', (t) => shot(t, '26_conditions_utilisation', const LegalScreen(kind: LegalDocKind.terms)));
  testWidgets('27 cookies', (t) => shot(t, '27_cookies', const LegalScreen(kind: LegalDocKind.cookies)));
  testWidgets('28 compte juridique', (t) => shot(t, '28_compte_juridique', const AccountScreen(), account: withReports, scroll: 900));
  const luka = AppUser(uid: 'u1', name: 'Luka', email: 'luka@caraudit365.com');
  testWidgets('29 connexion', (t) => shot(t, '29_connexion_google', const LoginScreen()));
  testWidgets('30 connexion sombre', (t) => shot(t, '30_connexion_sombre', const LoginScreen(), mode: ThemeMode.dark));
  testWidgets('31 compte connecte', (t) => shot(t, '31_compte_connecte', const AccountScreen(), account: withReports, user: luka));
  testWidgets('32 compte invite', (t) => shot(t, '32_compte_sans_compte', const AccountScreen(), account: withReports));
  testWidgets('33 connexion arabe', (t) => shot(t, '33_connexion_arabe', const LoginScreen(), lang: AppLang.ar));
  testWidgets('34 signalement bas', (t) => shot(t, '34_signalement_whatsapp_photos',
      IncidentScreen(debugLocation: fix), scroll: 900));
  testWidgets('35 carnet', (t) => shot(t, '35_carnet_entretien', const MaintenanceScreen(), user: luka));
  testWidgets('36 carnet ajout', (t) => shot(t, '36_carnet_ajout', const AddMaintenanceScreen(vin: 'JN1BAAB10Z0012345'), user: luka));
  testWidgets('37 carnet ajout bas', (t) => shot(t, '37_carnet_ajout_justificatif', const AddMaintenanceScreen(vin: 'JN1BAAB10Z0012345'), user: luka, scroll: 700));
  testWidgets('38 rapport entretien', (t) => shot(t, '38_rapport_entretien', ReportScreen(report: sampleReport()), scroll: 3400));
  testWidgets('39 assurance', (t) => shot(t, '39_assurance_auto', const InsuranceScreen()));
  testWidgets('40 assurance bas', (t) => shot(t, '40_assurance_auto_suite', const InsuranceScreen(), scroll: 900));
  testWidgets('41 carnet arabe', (t) => shot(t, '41_carnet_arabe', const MaintenanceScreen(), user: luka, lang: AppLang.ar));
  testWidgets('42 carnet invite', (t) => shot(t, '42_carnet_sans_compte', const MaintenanceScreen()));
  Future<void> splash(WidgetTester t, String name, double at) async {
    SplashScreen.debugFreezeAt = at;
    await shot(t, name, const SplashScreen(), mode: ThemeMode.dark);
    SplashScreen.debugFreezeAt = null;
  }
  testWidgets('43 demarrage a', (t) => splash(t, '43_demarrage_0s3', .3));
  testWidgets('44 demarrage b', (t) => splash(t, '44_demarrage_1s4', 1.4));
  testWidgets('45 demarrage c', (t) => splash(t, '45_demarrage_fin', 2.9));
  testWidgets('46 accueil sombre', (t) => shot(t, '46_accueil_sombre', const MainScreen(), mode: ThemeMode.dark, user: luka, account: withReports));
  testWidgets('47 rapport sombre', (t) => shot(t, '47_rapport_sombre', ReportScreen(report: sampleReport()), mode: ThemeMode.dark));
  testWidgets('48 connexion nuit', (t) => shot(t, '48_connexion_nuit', const LoginScreen(), mode: ThemeMode.dark));
  testWidgets('49 accueil arabe sombre', (t) => shot(t, '49_accueil_arabe_sombre', const MainScreen(), mode: ThemeMode.dark, lang: AppLang.ar, user: luka));
  testWidgets('12 sombre rapport',
      (t) => shot(t, '12_sombre_rapport', ReportScreen(report: sampleReport()), mode: ThemeMode.dark, scroll: 1500));
}
