import 'dart:typed_data';
import 'dart:convert';
// Captures d'écran pour relecture (hors CI) :
//   flutter test tool/screens/screens_test.dart --update-goldens
import 'dart:io';

import 'package:caraudit/account/cloud_backup.dart';
import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/auth/auth_service.dart';
import 'package:caraudit/models/vehicle_catalog.dart';
import 'package:caraudit/models/vehicle_history.dart';
import 'package:caraudit/ui/email_auth_screen.dart';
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
import 'package:caraudit/ui/marketplace/cars_screens.dart';
import 'package:caraudit/ui/marketplace/parts_screens.dart';
import 'package:caraudit/ui/marketplace/spaces_screens.dart';
import 'package:caraudit/marketplace/market_models.dart';
import 'package:caraudit/marketplace/market_cloud.dart';
import 'package:caraudit/marketplace/chat_crypto.dart';
import 'package:caraudit/marketplace/chat_service.dart';
import 'package:caraudit/ui/marketplace/chat_screens.dart';
import 'package:caraudit/ui/payment/offers_screen.dart';
import 'package:caraudit/ui/report/report_screen.dart';
import 'package:caraudit/ui/reports/reports_screen.dart';
import 'package:caraudit/ui/widgets/ca_widgets.dart';
import 'package:caraudit/ui/widgets/radar_scope.dart';
import 'package:caraudit/ui/widgets/responsive.dart';
import 'package:caraudit/safety/sos.dart';
import 'package:caraudit/ui/safety/emergency_contact_screen.dart';
import 'package:caraudit/report/local_vehicle_db.dart';
import 'package:caraudit/report/car_report.dart';
import 'package:caraudit/ui/guide/guide_content.dart';
import 'package:caraudit/ui/guide/guide_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:caraudit/maintenance/maintenance_model.dart';
import 'package:caraudit/maintenance/maintenance_repository.dart';
import 'package:caraudit/maintenance/media_service.dart';
import 'package:caraudit/maintenance/catalog.dart';
import 'package:caraudit/maintenance/vehicle_care.dart';
import 'package:caraudit/ui/maintenance/care_screens.dart';
import 'package:caraudit/ui/maintenance/vehicle_form_screen.dart';
import 'package:caraudit/ui/maintenance/garage_paywall.dart';
import 'package:caraudit/ui/maintenance/maintenance_widgets.dart';
import 'package:caraudit/ui/insurance/insurance_screen.dart';
import 'package:caraudit/ui/splash_screen.dart';
import 'package:caraudit/ui/maintenance/add_maintenance_screen.dart';
import 'package:caraudit/ui/maintenance/maintenance_screen.dart';
import 'package:caraudit/marketplace/pro_cloud.dart';
import 'package:caraudit/marketplace/pro_models.dart';
import 'package:caraudit/ui/marketplace/pro_screens.dart';
import 'package:caraudit/ui/marketplace/parts_market_screens.dart';
import 'package:caraudit/ui/marketplace/review_screens.dart';
import 'package:caraudit/ui/marketplace/media_editor.dart';
import 'package:caraudit/ui/marketplace/social_screens.dart';
import 'package:caraudit/marketplace/reels.dart';
import 'package:caraudit/marketplace/stories.dart';
import 'package:caraudit/ui/marketplace/stories_screens.dart';
import 'package:caraudit/ui/marketplace/reels_screens.dart';
import 'package:caraudit/marketplace/social.dart';
import 'package:caraudit/marketplace/calls.dart';
import 'package:caraudit/notifications/push_service.dart';
import 'package:caraudit/ui/marketplace/call_screens.dart';
import 'package:caraudit/diagnostic/diag_api.dart';
import 'package:caraudit/diagnostic/diag_models.dart';
import 'package:caraudit/ui/diagnostic/diagnostic_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Contact extends EmergencyContactNotifier {
  _Contact(EmergencyContact? c) : super(autoLoad: false) {
    state = c;
  }
}

/// Alerte simulée (pas de GPS, caméra ni SMS pendant les captures).
class _FakeSos extends SosService {
  final SosResult result;
  const _FakeSos(this.result);
  @override
  Future<SosResult> trigger(EmergencyContact c,
          {DateTime? now, bool test = false}) async =>
      result;
}

final _karim = EmergencyContact(
    name: 'Karim (frère)',
    phone: '+213661234567',
    consentAt: DateTime(2026, 12, 12));

class _Acc extends AccountNotifier {
  _Acc(AccountState s) : super(autoLoad: false) {
    state = s;
  }
}

/// Diagnostic IA simulé : d'abord des questions, puis le résultat.
class _FakeDiagApi extends DiagApi {
  _FakeDiagApi() : super(baseUrl: 'https://x', token: () async => 't');
  @override
  Future<DiagReply> ask({
    required String lang,
    required DiagCar car,
    String? session,
    List<String> history = const [],
    List<String> symptoms = const [],
    String text = '',
    List<DiagAnswer> answers = const [],
    List<List<int>> photos = const [],
    List<int>? audio,
    String audioNotes = '',
    int round = 0,
    bool finalAnswer = false,
  }) async {
    final ar = lang == 'ar';
    if (session == null) {
      return DiagReply(session: 'S' * 22, diagCredits: 2, questions: [
        DiagQuestion(
            ar ? 'هل ينطفئ المحرك عندما يكون ساخنًا؟' : 'Le moteur coupe-t-il plutôt à chaud ?',
            ar ? ['نعم', 'لا', 'لا أعرف'] : ['Oui, à chaud', 'Non, à froid', 'Les deux']),
        DiagQuestion(
            ar ? 'هل يشتغل مباشرة بعد ذلك؟' : 'Redémarre-t-il tout de suite après ?',
            ar ? ['نعم', 'بعد بضع دقائق', 'لا'] : ['Oui', 'Après quelques minutes', 'Non']),
        DiagQuestion(
            ar ? 'هل يظهر ضوء المحرك؟' : 'Le voyant moteur s’allume-t-il ?',
            ar ? ['نعم', 'لا'] : ['Oui', 'Non']),
      ]);
    }
    return DiagReply(
      session: session,
      result: ar
          ? const DiagResult(
              urgency: DiagUrgency.orange,
              urgencyText: 'يمكنك القيادة لمسافات قصيرة، لكن قد ينطفئ المحرك في أي لحظة: تجنب الطريق السريع.',
              summary: 'انطفاء المحرك عند ارتفاع الحرارة ثم اشتغاله بعد بضع دقائق يشير غالبًا إلى حساس PMH أو مضخة الوقود.',
              causes: [
                DiagCause('حساس PMH (موضع العمود المرفقي)', 'high',
                    'عطل شائع في Clio 4 بعد 100 000 كم: يتوقف الحساس عن العمل عندما يسخن.',
                    'قراءة رموز الأعطال (OBD) وفحص الحساس ساخنًا.'),
                DiagCause('مضخة الوقود', 'medium', 'ضعف الضغط عند السخونة.', 'قياس ضغط الوقود.'),
              ],
              selfChecks: ['تحقق من مؤشر الوقود.', 'لاحظ إن كان ضوء المحرك يشتغل.'],
              parts: [DiagPart('حساس PMH', 3500, 7000)],
              mechanicNotes: 'Calage à chaud, redémarrage après refroidissement. Pistes : capteur PMH, pompe à carburant. Lire les codes OBD.')
          : const DiagResult(
              urgency: DiagUrgency.orange,
              urgencyText: 'Tu peux rouler sur de courtes distances, mais le moteur peut couper à tout moment : évite l’autoroute.',
              summary: 'Un moteur qui coupe à chaud et redémarre après quelques minutes de refroidissement fait penser en priorité au capteur PMH ou à la pompe à carburant.',
              causes: [
                DiagCause('Capteur PMH (position vilebrequin)', 'high',
                    'Panne fréquente sur Clio 4 après 100 000 km : le capteur décroche quand il chauffe, puis refonctionne une fois refroidi.',
                    'Lecture des codes défaut (OBD), test du capteur à chaud.'),
                DiagCause('Pompe à carburant fatiguée', 'medium',
                    'Débit insuffisant à chaud ; souvent un bourdonnement plus faible au contact.',
                    'Mesure de la pression d’essence.'),
                DiagCause('Relais de pompe ou masse moteur', 'low',
                    'Mauvais contact qui s’aggrave avec la chaleur et les vibrations.',
                    'Contrôle du relais et des masses.'),
              ],
              selfChecks: [
                'Vérifie que la jauge n’est pas proche de la réserve.',
                'Note si le voyant moteur s’allume au moment de la coupure.',
                'Écoute au contact (sans démarrer) : la pompe doit bourdonner 2 secondes.',
              ],
              avoid: ['Ne roule pas sur autoroute ni en dépassement tant que la panne n’est pas réparée.'],
              parts: [
                DiagPart('Capteur PMH', 3500, 7000),
                DiagPart('Pompe à carburant', 12000, 25000),
              ],
              soundNotes: 'Ralenti globalement stable, pas de cliquetis net.',
              mechanicNotes:
                  'Calage moteur à chaud (après ~20 min), redémarrage après 5–10 min. Clio 4 1.5 dCi, 120 000 km. Pistes : capteur PMH, pompe BP, relais. Lire codes OBD, pression rampe, test capteur à chaud.'),
      audioNotes: ar ? '' : 'Ralenti stable, pas de raté audible. Léger sifflement possible de courroie (confiance faible).',
    );
  }
}

int _diagCredits = 3;
bool _diagWelcome = false;
GarageQuota? _diagQuota;

Future<void> _loadFonts() async {
  Future<void> fam(String name, List<String> files) async {
    final l = FontLoader(name);
    for (final f in files) {
      l.addFont(Future.value(ByteData.sublistView(File(f).readAsBytesSync())));
    }
    await l.load();
  }

  await fam('Roboto',
      ['assets/fonts/Roboto-Regular.ttf', 'assets/fonts/Roboto-Bold.ttf']);
  await fam('SpaceGrotesk', [
    'assets/fonts/SpaceGrotesk-Regular.ttf',
    'assets/fonts/SpaceGrotesk-Medium.ttf',
    'assets/fonts/SpaceGrotesk-Bold.ttf'
  ]);
  await fam('JetBrainsMono', [
    'assets/fonts/JetBrainsMono-Regular.ttf',
    'assets/fonts/JetBrainsMono-Medium.ttf',
    'assets/fonts/JetBrainsMono-Bold.ttf'
  ]);
  await fam('NotoNaskhArabic', [
    'assets/fonts/NotoNaskhArabic-Regular.ttf',
    'assets/fonts/NotoNaskhArabic-Bold.ttf'
  ]);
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
    EmergencyContact? sosContact,
    String? tap,
    Future<void> Function(WidgetTester)? before}) async {
  // Profil d'écran (audit « tous les téléphones ») : CA_SCREEN=largeurxhauteur
  // en points logiques, CA_SCALE=taille de police du téléphone.
  final env = Platform.environment;
  final screen = env['CA_SCREEN']?.split('x').map(double.parse).toList();
  tester.view.devicePixelRatio = 2.75;
  tester.view.physicalSize = screen == null
      ? const Size(1080, 2280)
      : Size(screen[0] * 2.75, screen[1] * 2.75);
  final scale = double.tryParse(env['CA_SCALE'] ?? '');
  if (scale != null) {
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }
  final acc = (account ?? const AccountState(loaded: true))
      .copyWith(themeMode: mode, lang: lang);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      accountProvider.overrideWith((ref) => _Acc(acc)),
      emergencyContactProvider.overrideWith((ref) => _Contact(sosContact)),
      authServiceProvider.overrideWithValue(_StaticAuth(user)),
      cloudBackupStoreProvider.overrideWithValue(null),
      authUserProvider.overrideWith((ref) => Stream.value(user)),
      diagApiProvider.overrideWithValue(_FakeDiagApi()),
      diagStatusProvider.overrideWith((ref) async =>
          (credits: _diagCredits, welcome: _diagWelcome, free: false)),
      if (_diagQuota != null)
        garageQuotaProvider.overrideWith((ref) async => _diagQuota!),
      maintenanceRepositoryProvider.overrideWithValue(_sampleCarnet()),
      garageRepositoryProvider.overrideWithValue(_sampleGarage()),
      mediaServiceProvider.overrideWithValue(_media),
      vinPreviewProvider.overrideWith((ref, vin) async => vin == _va
          ? _clioDecode
          : vin == 'KNMC4C2HM8P680495'
              ? LocalVehicleDb.parse(
                      File('assets/vehicle_db/index.json').readAsStringSync())
                  .single
                  .decode
              : sampleReport().decode),
      catalogRepositoryProvider.overrideWithValue(_sampleCatalog()),
      marketCloudProvider.overrideWithValue(_market),
      keyVaultProvider.overrideWithValue(_vault),
      proCloudProvider.overrideWithValue(_pro),
      socialCloudProvider.overrideWithValue(_social),
      reelsCloudProvider.overrideWithValue(_reels),
      storiesCloudProvider.overrideWithValue(_stories),
      callSignalingProvider.overrideWithValue(MemoryCallSignaling()),
      pushServiceProvider.overrideWithValue(NoopPushService()),
      stolenCheckProvider.overrideWith((ref, vin) async => StolenCheck(
          stolen: stolen,
          countries: stolen
              ? const {'FR': true, 'ES': false, 'IT': false}
              : const {})),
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
      builder: responsiveAppBuilder,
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
    await tester.runAsync(() async {
      for (final e in find.byType(Image).evaluate()) {
        await precacheImage((e.widget as Image).image, e);
      }
    });
    await tester.pump(const Duration(milliseconds: 100));
  }
  if (before != null) await before(tester);
  if (tap != null) {
    final byKey = find.byKey(Key(tap));
    await tester
        .tap(byKey.evaluate().isNotEmpty ? byKey.first : find.text(tap).first);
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
      await tester.drag(
          rs.evaluate().isEmpty ? find.byType(Scrollable).first : rs,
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
  if (Platform.environment['CA_A11Y'] != null) {
    // Zones tactiles d'au moins 48 dp : signalées sans faire échouer.
    final r = await androidTapTargetGuideline.evaluate(tester);
    if (!r.passed) debugPrint('CIBLE-TACTILE $name\n${r.reason}');
  }
  await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(
          'out/${Platform.environment['CA_OUT'] ?? ''}$name.png'));
  if (!settle) {
    await tester.pumpWidget(const SizedBox());
  }
}

const _fallback = ['ArFallback', 'ZhFallback'];

ButtonStyle? _fbButton(ButtonStyle? s) {
  final ts = s?.textStyle?.resolve({});
  if (s == null || ts == null) return s;
  return s.copyWith(
      textStyle:
          WidgetStatePropertyAll(ts.copyWith(fontFamilyFallback: _fallback)));
}

const _va = 'VF15R0J0H62012345', _vb = 'WVWZZZCDZMW012345';

// Marketplace : annonce en ligne + conversation chiffrée de démonstration.
final _market = MemoryMarketCloud();
final _vault = MemoryKeyVault();
late ChatThread _thread;

Future<void> _seedMarket() async {
  final now = DateTime.now();
  _market.listings.add(CarListing.fromMap('cloud1', {
    'space': 'used',
    'make': 'Hyundai',
    'model': 'Accent',
    'version': 'GLS 1.6',
    'maskedVin': 'KMH••••••••••2345',
    'year': 2019,
    'mileage': 76000,
    'fuel': 'petrol',
    'displacement': '1.6',
    'gearbox': 'automatic',
    'body': 'sedan',
    'powerHp': 123,
    'price': 2900000,
    'wilaya': 'Constantine',
    'commune': 'El Khroub',
    'sellerType': 'individual',
    'sellerName': 'Samir',
    'ownerUid': 'u2',
    'status': 'published',
    'documentsChecked': true,
    'sellerVerified': true,
    'condition': 'Bon état général',
    'photoCount': 22,
    'videoCount': 2,
    'createdAt': now.millisecondsSinceEpoch,
    'inspection': {
      'date': now.subtract(const Duration(days: 5)).millisecondsSinceEpoch,
      'mileage': 76000,
      'center': 'Centre partenaire Constantine',
    },
  }));
  final seller = ChatService(_market, ChatCrypto(_vault));
  final buyer = ChatService(_market, ChatCrypto(_vault));
  await seller.ensureKey('u2');
  _thread = await buyer.open(
      listing: _market.listings.first, me: 'u1', myName: 'Luka');
  await buyer.sendText(_thread, 'u1',
      'Bonjour Samir, l\'Accent est toujours disponible ? Le rapport CarAudit365 est très clair.');
  await seller.sendText(_thread, 'u2',
      'Bonjour, oui elle est disponible. Je vous envoie une photo du compteur.');
  await seller.sendMedia(_thread, 'u2', MsgType.photo,
      File('tool/screens/samples/clio3.jpg').readAsBytesSync(),
      ext: 'jpg');
  await buyer.sendMedia(
      _thread, 'u1', MsgType.voice, Uint8List.fromList(List.filled(2000, 7)),
      ext: 'm4a', durationMs: 14000);
  await seller.sendLocation(_thread, 'u2', lat: 36.26389, lng: 6.69389);
  await seller.sendText(_thread, 'u2',
      'Je suis à El Khroub, on peut se voir samedi devant le centre de contrôle.');
}

final _media = MemoryMediaService();

// Communauté : profils, parrainages, discussion directe.
final _social = MemorySocialCloud();
final _reels = MemoryReelsCloud();
final _stories = MemoryStoriesCloud();

void _seedStories() {
  final now = DateTime.now();
  _pro.files['mp/u1/st1.jpg'] =
      File('tool/screens/samples/clio3.jpg').readAsBytesSync();
  _pro.files['mp/u4/st2.jpg'] =
      File('assets/nissan_samples/1.jpeg').readAsBytesSync();
  _pro.files['mp/u3/st4.jpg'] =
      File('assets/clio_samples/4.jpeg').readAsBytesSync();
  Story st(String id, String uid, String name, String type,
          {String media = '',
          String text = '',
          int bg = 0,
          int hours = 1,
          bool friends = false}) =>
      Story(
          id: id,
          ownerUid: uid,
          ownerName: name,
          type: type,
          media: media,
          text: text,
          bg: bg,
          friendsOnly: friends,
          createdAt: now.subtract(Duration(hours: hours)),
          expiresAt: now.add(Duration(hours: 24 - hours)));
  _stories.stories.addAll([
    st('st1', 'u1', 'Luka', 'photo',
        media: 'mp/u1/st1.jpg', text: 'Prête pour la vente !', bg: 1, hours: 2),
    st('st2', 'u4', 'Karim', 'photo',
        media: 'mp/u4/st2.jpg',
        text: 'Arrivage de plaquettes Bosch ce matin',
        bg: 0,
        hours: 3),
    st('st3', 'u4', 'Karim', 'text',
        text: 'Garage ouvert ce samedi de 8 h à 14 h', bg: 2, hours: 1),
    st('st5', 'u5', 'Yasmine', 'text',
        text: 'Qui connaît un bon carrossier à Oran ?',
        bg: 5,
        hours: 5,
        friends: true),
    st('st4', 'u3', 'Amine', 'photo', media: 'mp/u3/st4.jpg', hours: 9),
  ]);
  _stories.seenBy['st1'] = [
    StoryView('u4', 'Karim', now.subtract(const Duration(minutes: 20))),
    StoryView('u5', 'Yasmine', now.subtract(const Duration(minutes: 50))),
    StoryView('u9', 'Walid', now.subtract(const Duration(hours: 1))),
  ];
}

void _seedAvatars() {
  Uint8List crop(String f, bool cover) =>
      cropProfilePhoto((File(f).readAsBytesSync(), cover))!;
  _pro.files['mp/u1/avatar.jpg'] = crop('assets/clio_samples/2.jpeg', false);
  _pro.files['mp/u1/cover.jpg'] = crop('tool/screens/samples/clio1.jpg', true);
  _pro.files['mp/u4/avatar.jpg'] = crop('assets/partner_samples/2.jpeg', false);
}

void _seedReels() {
  final now = DateTime.now();
  final imgs = [
    'tool/screens/samples/clio2.jpg',
    'assets/nissan_samples/2.jpeg',
    'assets/partner_samples/1.jpeg',
    'tool/screens/samples/clio4.jpg',
    'assets/nissan_samples/4.jpeg',
    'assets/clio_samples/3.jpeg',
  ];
  for (var i = 0; i < imgs.length; i++) {
    _pro.files['mp/r$i/thumb.jpg'] = File(imgs[i]).readAsBytesSync();
  }
  Reel reel(int i, String uid, String name, String caption, String topic,
          {String brand = '',
          String wilaya = '',
          int likes = 0,
          int comments = 0,
          int hours = 1,
          int duration = 32,
          bool boost = false}) =>
      Reel(
          id: 'reel$i',
          ownerUid: uid,
          ownerName: name,
          caption: caption,
          video: 'mp/$uid/v$i.mp4',
          thumb: 'mp/r$i/thumb.jpg',
          duration: duration,
          topic: topic,
          brand: brand,
          wilaya: wilaya,
          likes: likes,
          comments: comments,
          createdAt: now.subtract(Duration(hours: hours)),
          boostUntil: boost ? now.add(const Duration(days: 6)) : null);
  _reels.reels.addAll([
    reel(
        0,
        'u1',
        'Luka',
        'Clio 4 Limited 2018 : tour complet avant la vente. Carnet à jour, vérifiée CarAudit365.',
        'car',
        brand: 'Renault',
        wilaya: '25 Constantine',
        likes: 1240,
        comments: 86,
        hours: 20,
        boost: true),
    reel(
        1,
        'u4',
        'Karim',
        'Vidange + filtres sur Nissan Sunny en 12 minutes. Les bonnes références à demander.',
        'repair',
        brand: 'Nissan',
        wilaya: '16 Alger',
        likes: 3800,
        comments: 214,
        hours: 30,
        duration: 58),
    reel(2, 'u5', 'Yasmine', 'Nouveaux arrivages chez notre partenaire !',
        'part',
        wilaya: '31 Oran', likes: 640, comments: 22, hours: 5),
    reel(3, 'u3', 'Amine', 'Road trip Constantine → Djanet avec ma Clio.',
        'trip',
        brand: 'Renault', likes: 9100, comments: 530, hours: 48, duration: 75),
    reel(4, 'u9', 'Walid', '3 conseils avant d\'acheter une occasion.', 'tips',
        likes: 410, comments: 37, hours: 3, duration: 41),
    reel(5, 'u6', 'Nadia', 'Avant / après polissage des optiques.', 'repair',
        likes: 220, comments: 9, hours: 2, duration: 24),
  ]);
  _reels.likes['reel1'] = {'u1'};
  _reels.notes['reel0'] = [
    ReelComment(
        id: 'k1',
        uid: 'u4',
        name: 'Karim',
        text: 'Très propre ! Elle a combien de km ?',
        at: now.subtract(const Duration(hours: 2))),
    ReelComment(
        id: 'k2',
        uid: 'u5',
        name: 'Yasmine',
        text: 'Le rapport CarAudit365 rassure, bonne vente !',
        at: now.subtract(const Duration(hours: 5))),
    ReelComment(
        id: 'k3',
        uid: 'u9',
        name: 'Walid',
        text: 'Je t\'envoie un message.',
        at: now.subtract(const Duration(hours: 8))),
  ];
}

late ChatThread _dm;

Future<void> _seedSocial() async {
  _social.profiles['u1'] = UserProfile(
      uid: 'u1',
      name: 'Luka',
      code: 'K7Q2MX',
      wilaya: '25 Constantine',
      bio:
          'Passionné d\'automobile. Je vends des pièces Volkswagen d\'origine.',
      since: DateTime(2026, 12, 11),
      city: 'El Khroub',
      job: 'Gérant de magasin',
      role: 'both',
      seller: 'pro',
      activity: 'Pièces détachées',
      langs: ['ar', 'dz', 'fr'],
      brands: ['Volkswagen', 'Seat', 'Skoda', 'Audi'],
      proVerified: true,
      avatar: 'mp/u1/avatar.jpg',
      cover: 'mp/u1/cover.jpg');
  _social.profiles['u3'] =
      const UserProfile(uid: 'u3', name: 'Amine', code: 'R4D8TZ');
  _social.profiles['u4'] = UserProfile(
      uid: 'u4',
      name: 'Karim',
      code: 'B9W3NP',
      wilaya: '16 Alger',
      bio: 'Diagnostic et entretien toutes marques.',
      since: DateTime(2026, 12, 12),
      city: 'Bab Ezzouar',
      job: 'Mécanicien',
      role: 'seller',
      seller: 'pro',
      activity: 'Garage / mécanique',
      langs: ['ar', 'dz', 'tz', 'fr'],
      brands: ['Renault', 'Dacia', 'Peugeot'],
      avatar: 'mp/u4/avatar.jpg');
  _social.profiles['u9'] = UserProfile(
      uid: 'u9',
      name: 'Walid',
      code: 'T5M8QA',
      wilaya: '31 Oran',
      bio: 'Je cherche une Golf 7 TDI en bon état.',
      since: DateTime(2026, 12, 13),
      city: 'Bir El Djir',
      job: 'Enseignant',
      role: 'buyer',
      langs: ['ar', 'fr', 'en'],
      brands: ['Volkswagen'],
      msgFrom: 'friends');
  _social.profiles['u5'] =
      const UserProfile(uid: 'u5', name: 'Yasmine', code: 'H2C6VL');
  _social.invitedBy['u1'] = 'u4';
  _social.invitedBy['u3'] = 'u1';
  _social.invitedBy['u5'] = 'u1';
  final now = DateTime.now();
  _social.links['u6_u1'] = FriendLink(
      id: 'u6_u1',
      from: 'u6',
      to: 'u1',
      fromName: 'Nadia',
      toName: 'Luka',
      status: FriendStatus.accepted,
      at: now);
  _social.links['u7_u1'] = FriendLink(
      id: 'u7_u1',
      from: 'u7',
      to: 'u1',
      fromName: 'Sofiane',
      toName: 'Luka',
      at: now);
  _social.links['u1_u8'] = FriendLink(
      id: 'u1_u8',
      from: 'u1',
      to: 'u8',
      fromName: 'Luka',
      toName: 'Yacine',
      at: now);
  final a = ChatService(_market, ChatCrypto(_vault));
  final b = ChatService(_market, ChatCrypto(_vault));
  await b.ensureKey('u3');
  _dm = await a.openDirect(
      me: 'u1', myName: 'Luka', other: 'u3', otherName: 'Amine');
  await b.sendText(_dm, 'u3',
      'Salut Luka ! Je viens d\'installer CarAudit365 avec ton code.');
  await a.sendText(_dm, 'u1',
      'Top ! Vérifie la Golf avant de l\'acheter, le rapport montre le kilométrage réel.');
  await b.sendText(_dm, 'u3', 'Merci, je regarde ça ce soir.');
  await b.sendMedia(_dm, 'u3', MsgType.file,
      Uint8List.fromList(('%PDF-1.4 facture' * 9000).codeUnits),
      ext: 'pdf', fileName: 'Facture_vidange_Golf7.pdf');
}

// Compte pro, pièces, commandes, avis.
final _pro = MemoryProCloud();
ProAccount _proAccount(ProStatus st, {DateTime? until}) =>
    ProAccount.fromMap('u1', {
      'businessName': 'Auto Pièces El Khroub',
      'activity': 'parts',
      'rc': '25B0081234-00/25',
      'nif': '002525008123456',
      'nis': '002525010081234',
      'wilaya': 'Constantine',
      'address': 'Cité 1000 logements, El Khroub',
      'phone': '0555 12 34 56',
      'docs': {
        'rc': 'pro/u1/rc.jpg',
        'nif': 'pro/u1/nif.jpg',
        'nis': 'pro/u1/nis.jpg'
      },
      'status': st.name,
      'submittedAt': DateTime.now().subtract(const Duration(days: 1)),
      'paidUntil': until,
      'displayName': 'Luka',
    });

void _seedPro() {
  final now = DateTime.now();
  final jpg = File('tool/screens/samples/clio3.jpg').readAsBytesSync();
  _pro.files['mp/u2/a.jpg'] = jpg;
  _pro.files['mp/u2/b.jpg'] = jpg;
  _pro.files['mp/u2/c.mp4'] = Uint8List(10);
  _pro.files['pro/u1/rc.jpg'] = jpg;
  _pro.files['pro/u1/nif.jpg'] = jpg;
  _pro.files['pro/u1/nis.jpg'] = jpg;
  _pro.parts.addAll([
    PartAd(
        id: 'p1',
        ownerUid: 'u2',
        sellerType: SellerType.individual,
        title: 'Rétroviseur gauche électrique Clio 3',
        category: PartCategory.spareParts,
        condition: ItemCondition.used,
        price: 8000,
        wilaya: 'Constantine',
        compatibility: 'Renault Clio 3 2005-2012',
        description:
            'Rétroviseur complet avec moteur et clignotant, aucun choc.',
        photos: const ['mp/u2/a.jpg', 'mp/u2/b.jpg'],
        videos: const ['mp/u2/c.mp4'],
        homeFee: 700,
        stopDeskFee: 400,
        createdAt: now.subtract(const Duration(hours: 3))),
    PartAd(
        id: 'p2',
        ownerUid: 'u3',
        sellerType: SellerType.pro,
        title: '4 pneus Michelin Primacy 4 205/55 R16',
        category: PartCategory.tyres,
        condition: ItemCondition.newItem,
        price: 64000,
        wilaya: 'Alger',
        homeFee: 1200,
        createdAt: now.subtract(const Duration(days: 1)),
        boostUntil: now.add(const Duration(days: 5))),
  ]);
  _pro.orders.add(PartOrder(
      id: 'o1',
      partId: 'p9',
      partTitle: 'Filtre à huile Bosch Golf 7',
      category: PartCategory.consumables,
      price: 1500,
      delivery: DeliveryMode.stopdesk,
      deliveryFee: 400,
      amount: 1900,
      commissionRate: 3,
      commission: 45,
      sellerNet: 1855,
      buyerUid: 'u1',
      sellerUid: 'u2',
      shipping: const Shipping(
          name: 'Luka B',
          phone: '0555123456',
          wilaya: 'Constantine',
          stopdesk: 'Yalidine El Khroub'),
      status: OrderStatus.received,
      sellerName: 'Samir',
      sellerPhone: '0661 00 00 00',
      tracking: 'YAL-48213',
      createdAt: now.subtract(const Duration(days: 4))));
  _pro.orders.add(PartOrder(
      id: 'o2',
      partId: 'p8',
      partTitle: 'Plaquettes de frein avant Clio 4',
      category: PartCategory.spareParts,
      price: 6000,
      delivery: DeliveryMode.home,
      deliveryFee: 700,
      amount: 6700,
      commissionRate: 5,
      commission: 300,
      sellerNet: 6400,
      buyerUid: 'u5',
      sellerUid: 'u1',
      shipping: const Shipping(
          name: 'Amine K',
          phone: '0770112233',
          wilaya: 'Oran',
          commune: 'Bir El Djir',
          address: 'Cité USTO, bâtiment 12'),
      status: OrderStatus.paid,
      createdAt: now.subtract(const Duration(hours: 5))));
  for (final (i, r, c) in [
    (1, 5, 'Pièce conforme, bien emballée, envoyée le jour même.'),
    (2, 4, 'Bon vendeur, livraison un peu lente.'),
    (3, 5, ''),
  ]) {
    _pro.reviews.add(SellerReview(
        id: 'r$i',
        kind: 'order',
        sellerUid: 'u2',
        buyerUid: 'b$i',
        buyerName: ['Karim', 'Nadia', 'Yacine'][i - 1],
        rating: r,
        comment: c,
        subjectTitle: 'Pièce Clio 3',
        createdAt: now.subtract(Duration(days: i * 6))));
  }
  _pro.quotas['u1'] = SellerQuota(
      lastCarAt: now.subtract(const Duration(days: 20)),
      partsPeriod: SellerQuota.periodOf(now),
      partsCount: 7);
  _pro.admins.add('u1');
}

MediaItem _mi(String key, String file, MediaPhase ph, String cat, DateTime at,
    {bool video = false,
    bool live = true,
    double? lat,
    double? lng,
    int km = 71400,
    String? note}) {
  final bytes = File(file).readAsBytesSync();
  _media.files[key] = bytes;
  return MediaItem(
      key: key,
      video: video,
      phase: ph,
      category: cat,
      capturedAt: at,
      mileage: km,
      live: live,
      sha256: sha256Of(bytes),
      size: bytes.length,
      lat: lat,
      lng: lng,
      note: note);
}

MaintenanceRepository _sampleCarnet() {
  MaintenanceEntry m(
          String id, String vin, MaintenanceType t, DateTime d, int km,
          {String? garage,
          int? cost,
          String? notes,
          bool inv = false,
          ModerationStatus s = ModerationStatus.approved,
          List<Part> parts = const [],
          int? labour,
          int? nextKm,
          DateTime? nextDate,
          List<MediaItem> media = const [],
          Verification v = Verification.owner}) =>
      MaintenanceEntry(
          id: id,
          vin: vin,
          uid: 'u1',
          type: t,
          date: d,
          mileage: km,
          garage: garage,
          cost: cost,
          notes: notes,
          hasInvoice: inv,
          status: s,
          parts: parts,
          labourCost: labour,
          nextDueKm: nextKm,
          nextDueDate: nextDate,
          media: media,
          verification: v);
  // Photos de démonstration : plaques floutées (loi 18-07).
  const c = 'tool/screens/samples';
  return MemoryMaintenanceRepository([
    m('1', _va, MaintenanceType.oil, DateTime(2023, 5, 14), 31500,
        garage: 'Speedy Auto Bir Mourad Raïs',
        cost: 8200,
        notes: 'Huile 5W40 Elf + filtre à huile',
        inv: true),
    m('2', _va, MaintenanceType.tires, DateTime(2024, 3, 2), 42800,
        garage: 'Pneus Service Kouba',
        v: Verification.pro,
        labour: 2000,
        parts: const [
          Part(
              name: 'Pneus 195/55 R16',
              brand: 'Michelin',
              ref: 'Primacy 4',
              qty: 4,
              unitPrice: 14500,
              warrantyMonths: 24,
              nextDueKm: 82800),
          Part(name: 'Équilibrage + valves', qty: 4, unitPrice: 500),
        ]),
    m('3', _va, MaintenanceType.battery, DateTime(2024, 12, 18), 51200,
        garage: 'Électricité Auto Hussein Dey',
        cost: 16500,
        parts: const [
          Part(
              name: 'Batterie 12V 60Ah',
              brand: 'Varta',
              ref: 'E44',
              unitPrice: 15000,
              warrantyMonths: 24)
        ]),
    m('4', _va, MaintenanceType.body, DateTime(2025, 6, 9), 58700,
        garage: 'Tôlerie Peinture Chéraga',
        cost: 38000,
        notes: 'Rayure portière droite, débosselage et peinture',
        inv: true,
        media: [
          _mi('k/b1', '$c/clio2.jpg', MediaPhase.before, 'Carrosserie',
              DateTime(2025, 6, 9, 17, 40),
              lat: 36.7525, lng: 3.04197, km: 58700),
          _mi('k/b2', '$c/clio4.jpg', MediaPhase.after, 'Carrosserie',
              DateTime(2025, 6, 16, 12, 5),
              km: 58720),
        ]),
    m('5', _va, MaintenanceType.aircon, DateTime(2025, 7, 1), 60100,
        garage: 'Clim Auto Bab Ezzouar',
        cost: 7000,
        notes: 'Recharge gaz R134a + filtre habitacle'),
    m('6', _va, MaintenanceType.service, DateTime(2026, 10, 20), 71400,
        garage: 'Renault Service Alger',
        s: ModerationStatus.pending,
        labour: 7500,
        notes:
            'Révision 75 000 km : vidange, filtres, bougies, contrôle freins et courroie.',
        nextKm: 86400,
        nextDate: DateTime(2027, 10, 20),
        parts: const [
          Part(
              name: 'Huile moteur 5W40',
              brand: 'Elf',
              ref: 'Evolution 900',
              qty: 5,
              unitPrice: 1400,
              nextDueKm: 86400),
          Part(
              name: 'Filtre à huile',
              brand: 'Renault',
              ref: '8200768913',
              unitPrice: 1300,
              nextDueKm: 86400),
          Part(
              name: 'Bougies',
              brand: 'NGK',
              ref: 'PLZKAR6A',
              qty: 3,
              unitPrice: 1600,
              nextDueKm: 101400),
        ],
        media: [
          _mi('k/s1', '$c/clio3.jpg', MediaPhase.before, 'Extérieur',
              DateTime(2026, 10, 20, 8, 55)),
          _mi('k/s2', '$c/clio1.jpg', MediaPhase.before, 'Extérieur',
              DateTime(2026, 10, 20, 8, 56)),
          _mi('k/s3', '$c/clio2.jpg', MediaPhase.after, 'Extérieur',
              DateTime(2026, 10, 20, 11, 10),
              live: false),
          _mi('k/s4', '$c/clio3.jpg', MediaPhase.control, 'Démarrage à froid',
              DateTime(2026, 10, 20, 11, 20),
              video: true),
        ]),
    m('7', _vb, MaintenanceType.timing, DateTime(2026, 6, 14), 98000,
        garage: 'VW Service Oran', cost: 54000, inv: true, nextKm: 218000),
  ]);
}

const _clioDecode = VinDecodeResult(
  vin: _va,
  make: 'Renault',
  model: 'Clio 4',
  modelYear: 2019,
  trim: 'Limited',
  manufacturer: 'Renault SAS',
  bodyClass: 'Berline compacte 5 portes',
  fuelType: 'Essence',
  displacementL: 0.9,
  cylinders: 3,
  horsepower: 90,
  engineModel: 'TCe 90 (H4B)',
  transmission: 'Manuelle 5 rapports',
  driveType: 'Traction',
  doors: 5,
  plantCity: 'Bursa',
  plantCountry: 'Turquie',
  sources: {DataSource.localWmi},
);

MemoryCatalogRepository _sampleCatalog() {
  CatalogPhoto c(String id, String file, String view) {
    final bytes = File(file).readAsBytesSync();
    final key =
        'c/renault/clio/${sha256Of(bytes).substring(0, 16)}-00000$id.jpg';
    _media.files[key] = bytes;
    return CatalogPhoto(
        id: id,
        make: 'renault',
        model: 'clio',
        makeLabel: 'Renault',
        modelLabel: 'Clio 4',
        view: view,
        key: key,
        uid: 'u9',
        platesBlurred: 1,
        status: CatalogStatus.approved,
        createdAt: DateTime(2026, 12, 1));
  }

  return MemoryCatalogRepository([
    c('1', 'tool/screens/samples/clio3.jpg', 'Face avant'),
    c('2', 'tool/screens/samples/clio1.jpg', 'Arrière'),
    c('3', 'tool/screens/samples/clio2.jpg', 'Profil'),
  ]);
}

bool _paywallShown = false;

VehicleCard _clioCard() => VehicleCard(
        vin: _va,
        createdAt: DateTime(2023, 1, 1),
        make: 'Renault',
        model: 'Clio 4',
        version: 'Limited',
        year: 2019,
        plate: '00000-119-16',
        fuel: 'Essence',
        displacement: '0.9 TCe',
        powerHp: 90,
        gearbox: 'Manuelle',
        color: 'Gris titanium',
        currentKm: 72100,
        owners: 1,
        ctExpiry: DateTime.now().add(const Duration(days: 5)),
        insuranceExpiry: DateTime.now().add(const Duration(days: 24)),
        vignetteExpiry: DateTime.now().add(const Duration(days: 110)),
        photos: [
          _mi('k/v1', 'tool/screens/samples/clio3.jpg', MediaPhase.after,
              'Extérieur', DateTime(2026, 9, 1),
              km: 70000, note: 'Face avant'),
        ]);

/// Pleins d'exemple de la Clio (essence, ~6,3 L/100, dernier plein en hausse).
List<Expense> _sampleFills() {
  final rows = [
    // date, km, litres, plein complet
    (DateTime(2026, 7, 2), 66850, 38.0, true),
    (DateTime(2026, 7, 21), 67420, 36.1, true),
    (DateTime(2026, 8, 9), 68010, 37.4, true),
    (DateTime(2026, 8, 30), 68560, 20.0, false),
    (DateTime(2026, 9, 6), 68930, 34.9, true),
    (DateTime(2026, 9, 28), 69490, 35.2, true),
    (DateTime(2026, 10, 19), 70070, 36.5, true),
    (DateTime(2026, 11, 8), 70640, 36.0, true),
    (DateTime(2026, 11, 29), 71230, 37.2, true),
    (DateTime(2026, 12, 12), 71760, 39.3, true),
  ];
  return [
    for (final r in rows)
      Expense(
          id: 'f${r.$2}',
          vin: _va,
          kind: ExpenseKind.fuel,
          date: r.$1,
          amount: (r.$3 * 47).round(),
          liters: r.$3,
          mileage: r.$2,
          fullTank: r.$4,
          energy: FuelEnergy.essence),
  ];
}

GarageRepository _sampleGarage() => MemoryGarageRepository(vehicles: [
      _clioCard(),
      VehicleCard(
          vin: _vb,
          createdAt: DateTime(2024, 1, 1),
          make: 'Volkswagen',
          model: 'Golf 8',
          version: 'R-Line',
          year: 2021,
          fuel: 'Diesel',
          displacement: '2.0 TDI',
          powerHp: 150,
          gearbox: 'DSG',
          color: 'Blanc pur',
          currentKm: 99000,
          owners: 1),
    ], expenses: [
      ..._sampleFills(),
      Expense(
          id: 'x2',
          vin: _va,
          kind: ExpenseKind.insurance,
          date: DateTime(2026, 1, 10),
          amount: 24500),
      Expense(
          id: 'x3',
          vin: _va,
          kind: ExpenseKind.washing,
          date: DateTime(2026, 11, 20),
          amount: 800),
      Expense(
          id: 'x4',
          vin: _va,
          kind: ExpenseKind.tax,
          date: DateTime(2026, 3, 30),
          amount: 3000),
    ])
      ..care[_va] = [
        CareCheck(
            date: DateTime.now().subtract(const Duration(days: 6)),
            km: 71900,
            items: {
              for (final i in kCheckItems) i.code: CheckState.ok,
              'tyre_pressure': CheckState.watch,
              'wipers': CheckState.watch,
              'dents': CheckState.watch,
            },
            pressures: const [2.0, 2.2, 2.0, 2.0],
            recFront: 2.3,
            recRear: 2.1,
            batteryVolts: 12.5),
      ];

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
  Future<AppUser> signInWithApple() async => currentUser!;
  @override
  Future<AppUser> signInWithEmail(String email, String password) async =>
      throw const AuthException(AuthFailure.wrongPassword);
  @override
  Future<AppUser> registerWithEmail(
          String name, String email, String password) async =>
      throw const AuthException(AuthFailure.emailInUse);
  @override
  Future<void> sendPasswordReset(String email) async {}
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
    elevatedButtonTheme:
        ElevatedButtonThemeData(style: _fbButton(t.elevatedButtonTheme.style)),
    outlinedButtonTheme:
        OutlinedButtonThemeData(style: _fbButton(t.outlinedButtonTheme.style)),
    textButtonTheme:
        TextButtonThemeData(style: _fbButton(t.textButtonTheme.style)));

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await _loadFonts();
    await _seedMarket();
    _seedPro();
    await _seedSocial();
    _seedReels();
    _seedAvatars();
    _seedStories();
    FallWatcher.debugDisabled = true;
    VehiclePreviewScreen.minScan = Duration.zero;
    SearchSound.enabled = false;
    BrandLogo.debugProvider = (slug) {
      final f = File('tool/screens/logos/$slug.png');
      // Logo absent du jeu de données : image transparente.
      return MemoryImage(f.existsSync()
          ? f.readAsBytesSync()
          : base64Decode(
              'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII='));
    };
  });

  final withReports =
      AccountState(loaded: true, credits: 1, reports: [sampleReport()]);

  testWidgets(
      '01 verifie',
      (t) => shot(t, '01_verifie_une_auto',
          const MainScreen(initialTab: MainTab.verify)));
  testWidgets('02 offres', (t) => shot(t, '02_offres', const OffersScreen()));
  testWidgets(
      '03 apercu',
      (t) => shot(t, '03_apercu_vin',
          const VehiclePreviewScreen(vin: 'JN1BAAB10Z0012345')));
  testWidgets('04 rapport',
      (t) => shot(t, '04_rapport_haut', ReportScreen(report: sampleReport())));
  testWidgets(
      '05 rapport resume',
      (t) => shot(t, '05_rapport_resume', ReportScreen(report: sampleReport()),
          scroll: 1500));
  testWidgets(
      '06 rapport km',
      (t) => shot(
          t, '06_rapport_kilometrage', ReportScreen(report: sampleReport()),
          scroll: 3500));
  testWidgets(
      '07 rapport dommage',
      (t) => shot(t, '07_rapport_dommage', ReportScreen(report: sampleReport()),
          scroll: 5200));
  testWidgets(
      '08 rapport chrono',
      (t) => shot(
          t, '08_rapport_chronologie', ReportScreen(report: sampleReport()),
          scroll: 7200));
  testWidgets(
      '09 rapports',
      (t) =>
          shot(t, '09_rapports', const ReportsScreen(), account: withReports));
  testWidgets('10 compte',
      (t) => shot(t, '10_compte', const AccountScreen(), account: withReports));
  testWidgets(
      '11 sombre',
      (t) => shot(t, '11_sombre_verifie', const CheckScreen(),
          mode: ThemeMode.dark));
  testWidgets(
      '13 arabe',
      (t) => shot(
          t, '13_arabe_verifie', const MainScreen(initialTab: MainTab.verify),
          lang: AppLang.ar));
  testWidgets(
      '14 arabe offres',
      (t) =>
          shot(t, '14_arabe_offres', const OffersScreen(), lang: AppLang.ar));
  testWidgets(
      '15 chinois',
      (t) => shot(t, '15_chinois_rapport', ReportScreen(report: sampleReport()),
          lang: AppLang.zh, scroll: 1500));
  testWidgets(
      '16 anglais',
      (t) => shot(t, '16_anglais_compte', const AccountScreen(),
          lang: AppLang.en, account: withReports));
  testWidgets(
      '17 plaque',
      (t) => shot(t, '17_plaque_algerie', const CheckScreen(),
          tap: 'IMM', scroll: 250));
  testWidgets('18 vin scan',
      (t) => shot(t, '18_vin_scanner', const CheckScreen(), scroll: 250));
  final fix = GeoResult.ok(
      GeoFix(36.75383, 3.05882, 9, DateTime(2026, 12, 12, 11, 42)));
  testWidgets(
      '19 vole apercu',
      (t) => shot(t, '19_vehicule_vole_alerte',
          const VehiclePreviewScreen(vin: 'VF1BB05CF26012345'),
          stolen: true));
  testWidgets(
      '20 signalement vole',
      (t) => shot(
          t,
          '20_signalement_vehicule_vole',
          IncidentScreen(
              initialType: IncidentType.wanted,
              vin: 'VF1BB05CF26012345',
              vehicle: 'Renault Clio 2007',
              stolenCountries: const ['FR'],
              debugLocation: fix)));
  testWidgets(
      '21 signaler incident',
      (t) =>
          shot(t, '21_signaler_incident', IncidentScreen(debugLocation: fix)));
  testWidgets(
      '22 chute',
      (t) => shot(t, '22_chute_tout_va_bien', const FallAlertScreen(),
          settle: false));
  testWidgets(
      '23 compte securite',
      (t) => shot(t, '23_compte_securite', const AccountScreen(),
          account: withReports, scroll: 200));
  testWidgets(
      '24 arabe signalement',
      (t) => shot(
          t,
          '24_arabe_signalement',
          IncidentScreen(
              initialType: IncidentType.accident, debugLocation: fix),
          lang: AppLang.ar));
  testWidgets(
      '25 confidentialite',
      (t) => shot(t, '25_politique_confidentialite',
          const LegalScreen(kind: LegalDocKind.privacy)));
  testWidgets(
      '26 cgu',
      (t) => shot(t, '26_conditions_utilisation',
          const LegalScreen(kind: LegalDocKind.terms)));
  testWidgets(
      '27 cookies',
      (t) =>
          shot(t, '27_cookies', const LegalScreen(kind: LegalDocKind.cookies)));
  testWidgets(
      '28 compte juridique',
      (t) => shot(t, '28_compte_juridique', const AccountScreen(),
          account: withReports, scroll: 900));
  const luka = AppUser(uid: 'u1', name: 'Luka', email: 'luka@caraudit365.com');
  testWidgets('29 connexion',
      (t) => shot(t, '29_connexion_google', const LoginScreen()));
  testWidgets(
      '30 connexion sombre',
      (t) => shot(t, '30_connexion_sombre', const LoginScreen(),
          mode: ThemeMode.dark));
  testWidgets(
      '31 compte connecte',
      (t) => shot(t, '31_compte_connecte', const AccountScreen(),
          account: withReports, user: luka));
  testWidgets(
      '32 compte invite',
      (t) => shot(t, '32_compte_sans_compte', const AccountScreen(),
          account: withReports));
  testWidgets(
      '33 connexion arabe',
      (t) =>
          shot(t, '33_connexion_arabe', const LoginScreen(), lang: AppLang.ar));
  testWidgets('80 email connexion',
      (t) => shot(t, '80_email_connexion', const EmailAuthScreen()));
  testWidgets(
      '81 email creation',
      (t) =>
          shot(t, '81_email_creation', const EmailAuthScreen(register: true)));
  testWidgets(
      '34 signalement bas',
      (t) => shot(t, '34_signalement_whatsapp_photos',
          IncidentScreen(debugLocation: fix),
          scroll: 900));
  testWidgets(
      '35 carnet',
      (t) => shot(t, '35_carnet_entretien', const MaintenanceScreen(),
          user: luka));
  testWidgets(
      '36 carnet ajout',
      (t) => shot(t, '36_carnet_ajout', const AddMaintenanceScreen(vin: _va),
          user: luka));
  testWidgets(
      '37 carnet ajout bas',
      (t) => shot(t, '37_carnet_ajout_justificatif',
          const AddMaintenanceScreen(vin: _va),
          user: luka, scroll: 700));
  testWidgets(
      '38 rapport entretien',
      (t) => shot(
          t, '38_rapport_entretien', ReportScreen(report: sampleReport()),
          scroll: 3400));
  CarReport nissan() => LocalVehicleDb.parse(
          File('assets/vehicle_db/index.json').readAsStringSync())
      .single
      .toReport();
  for (final (n, sc) in [
    (1, 0.0),
    (2, 1700.0),
    (3, 3400.0),
    (4, 5200.0),
    (5, 7000.0),
    (6, 8800.0)
  ]) {
    testWidgets(
        'nissan $n',
        (t) =>
            shot(t, 'nissan_$n', ReportScreen(report: nissan()), scroll: sc));
  }
  testWidgets(
      'nissan apercu',
      (t) => shot(t, 'nissan_0_apercu',
          const VehiclePreviewScreen(vin: 'KNMC4C2HM8P680495'),
          scroll: 0));
  testWidgets(
      'nissan apercu bas',
      (t) => shot(t, 'nissan_0_apercu_sinistres',
          const VehiclePreviewScreen(vin: 'KNMC4C2HM8P680495'),
          scroll: 450));
  testWidgets('39 assurance',
      (t) => shot(t, '39_assurance_auto', const InsuranceScreen()));
  testWidgets(
      '40 assurance bas',
      (t) => shot(t, '40_assurance_auto_suite', const InsuranceScreen(),
          scroll: 900));
  testWidgets(
      '41 carnet arabe',
      (t) => shot(t, '41_carnet_arabe', const MaintenanceScreen(),
          user: luka, lang: AppLang.ar));
  testWidgets('42 carnet invite',
      (t) => shot(t, '42_carnet_sans_compte', const MaintenanceScreen()));
  Future<void> splash(WidgetTester t, String name, double at) async {
    SplashScreen.debugFreezeAt = at;
    await shot(t, name, const SplashScreen(), mode: ThemeMode.dark);
    SplashScreen.debugFreezeAt = null;
  }

  testWidgets('43 demarrage a', (t) => splash(t, '43_demarrage_radar_0s6', .6));
  testWidgets(
      '44 demarrage b', (t) => splash(t, '44_demarrage_radar_1s2', 1.2));
  testWidgets(
      '45 demarrage c', (t) => splash(t, '45_demarrage_radar_fin', 2.9));
  if (Platform.environment['SPLASH_VIDEO'] == '1') {
    for (var f = 0; f < 90; f++) {
      testWidgets('video $f',
          (t) => splash(t, 'video/f${f.toString().padLeft(3, '0')}', f / 30));
    }
  }
  testWidgets(
      '50 carnet tableau',
      (t) => shot(
          t, '50_carnet_tableau_de_bord', const VehicleCarnetScreen(vin: _va),
          user: luka));
  testWidgets(
      '51 carnet chrono',
      (t) => shot(
          t, '51_carnet_chronologie', const VehicleCarnetScreen(vin: _va),
          user: luka, tap: 'Chronologie'));
  testWidgets(
      '52 carnet pieces',
      (t) => shot(t, '52_carnet_pieces', const VehicleCarnetScreen(vin: _va),
          user: luka, tap: 'Pièces'));
  testWidgets(
      '53 carnet depenses',
      (t) => shot(t, '53_carnet_depenses', const VehicleCarnetScreen(vin: _va),
          user: luka, tap: 'Dépenses'));
  testWidgets('54 fiche intervention', (t) async {
    final e = (await _sampleCarnet().mine('u1')).firstWhere((e) => e.id == '6');
    await shot(t, '54_carnet_intervention_detail', EntryDetailScreen(e: e),
        user: luka);
  });
  testWidgets('55 fiche intervention bas', (t) async {
    final e = (await _sampleCarnet().mine('u1')).firstWhere((e) => e.id == '6');
    await shot(t, '55_carnet_photos_avant_apres', EntryDetailScreen(e: e),
        user: luka, scroll: 700);
  });
  testWidgets('56 media', (t) async {
    final e = (await _sampleCarnet().mine('u1')).firstWhere((e) => e.id == '4');
    await shot(t, '56_carnet_photo_preuve', MediaViewerScreen(m: e.media.first),
        user: luka);
  });
  testWidgets(
      '57 fiche vehicule',
      (t) => shot(t, '57_fiche_vehicule', const VehicleFormScreen(vin: _va),
          user: luka));
  testWidgets(
      '57b plaque trouvable',
      (t) => shot(
          t, '57b_fiche_plaque_trouvable', const VehicleFormScreen(vin: _va),
          user: luka, scroll: 480, tap: 'veh-plate-search'));
  testWidgets(
      '58 ajout pieces',
      (t) => shot(t, '58_carnet_ajout_pieces_photos',
          const AddMaintenanceScreen(vin: _va),
          user: luka, scroll: 1100));
  Future<void> tab(WidgetTester t, String key, [double down = 0]) async {
    await t.tap(find.byKey(Key(key)));
    await t.pumpAndSettle();
    for (var left = down; left > 0; left -= 600) {
      await t.drag(find.byType(ListView).hitTestable().first,
          Offset(0, -(left > 600 ? 600.0 : left)));
      await t.pump();
    }
    await t.pumpAndSettle();
  }

  testWidgets(
      '140 sante',
      (t) => shot(t, '140_carnet_sante', const VehicleCarnetScreen(vin: _va),
          user: luka, before: (t) => tab(t, 'tab-health')));
  testWidgets(
      '141 sante conseils',
      (t) => shot(
          t, '141_carnet_sante_conseils', const VehicleCarnetScreen(vin: _va),
          user: luka, before: (t) => tab(t, 'tab-health', 900)));
  testWidgets(
      '142 sante fiches',
      (t) => shot(
          t, '142_carnet_fiches_pratiques', const VehicleCarnetScreen(vin: _va),
          user: luka, before: (t) => tab(t, 'tab-health', 1900)));
  testWidgets(
      '143 fiche pratique',
      (t) => shot(
          t,
          '143_fiche_pratique_batterie',
          CareGuideScreen(
              guide: kCareGuides.firstWhere((g) => g.code == 'battery')),
          user: luka));
  testWidgets(
      '144 controle du mois',
      (t) => shot(t, '144_controle_du_mois',
          const CareCheckScreen(vin: _va, card: null, km: 71900),
          user: luka));
  testWidgets(
      '145 controle pneus',
      (t) => shot(t, '145_controle_pneus_batterie',
          const CareCheckScreen(vin: _va, card: null, km: 71900),
          user: luka, scroll: 1500));
  testWidgets(
      '146 consommation',
      (t) => shot(
          t, '146_carnet_consommation', const VehicleCarnetScreen(vin: _va),
          user: luka, before: (t) => tab(t, 'tab-fuel')));
  testWidgets(
      '147 consommation bas',
      (t) => shot(t, '147_carnet_consommation_evolution',
          const VehicleCarnetScreen(vin: _va),
          user: luka, before: (t) => tab(t, 'tab-fuel', 700)));
  testWidgets(
      '148 nouveau plein',
      (t) => shot(t, '148_nouveau_plein', const VehicleCarnetScreen(vin: _va),
              user: luka, before: (t) async {
            await tab(t, 'tab-fuel');
            await t.tap(find.byKey(const Key('fuel-add')));
            await t.pumpAndSettle();
            await t.enterText(find.byKey(const Key('fuel-amount')), '1800');
            await t.enterText(find.byKey(const Key('fuel-km')), '72350');
            await t.pumpAndSettle();
          }));
  testWidgets(
      '149 sante arabe',
      (t) => shot(
          t, '149_carnet_sante_arabe', const VehicleCarnetScreen(vin: _va),
          user: luka, lang: AppLang.ar, before: (t) => tab(t, 'tab-health')));
  testWidgets('151 essai termine', (t) async {
    await shot(t, '151_essai_termine_abonnement', const MaintenanceScreen(),
        user: luka, before: (t) async {
      final c = t.element(find.byType(MaintenanceScreen));
      final ref = ProviderScope.containerOf(c);
      final g = ref.read(garageRepositoryProvider) as MemoryGarageRepository;
      g.memQuota = (await g.quota('u1')).copyWith(
          trialStart: DateTime.now().subtract(const Duration(days: 31)));
      ref.invalidate(garageQuotaProvider);
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('garage-status-pay')).first);
      await t.pumpAndSettle();
    });
  });
  testWidgets(
      '150 consommation anglais',
      (t) => shot(t, '150_carnet_consommation_anglais',
          const VehicleCarnetScreen(vin: _va),
          user: luka, lang: AppLang.en, before: (t) => tab(t, 'tab-fuel')));
  testWidgets(
      '59 carnet arabe',
      (t) => shot(
          t, '59_carnet_tableau_arabe', const VehicleCarnetScreen(vin: _va),
          user: luka, lang: AppLang.ar));
  testWidgets(
      '60 cgu arabe',
      (t) => shot(
          t, '60_cgu_arabe', const LegalScreen(kind: LegalDocKind.terms),
          lang: AppLang.ar));
  testWidgets(
      '61 confidentialite anglais',
      (t) => shot(t, '61_confidentialite_anglais',
          const LegalScreen(kind: LegalDocKind.privacy),
          lang: AppLang.en));
  testWidgets(
      '62 cookies chinois',
      (t) => shot(t, '62_cookies_chinois',
          const LegalScreen(kind: LegalDocKind.cookies),
          lang: AppLang.zh));
  testWidgets(
      '63 apercu gratuit',
      (t) => shot(
          t, '63_apercu_vin_gratuit', const VehiclePreviewScreen(vin: _va)));
  testWidgets(
      '64 apercu gratuit bas',
      (t) => shot(t, '64_apercu_vin_photos_verrouillees',
          const VehiclePreviewScreen(vin: _va),
          scroll: 650));
  testWidgets(
      '65 fiche partage',
      (t) => shot(t, '65_fiche_vehicule_photo_partage',
          VehicleFormScreen(vin: _va, initial: _clioCard()),
          user: luka, scroll: 900));
  VehicleCard logan() => VehicleCard(
      vin: 'UU14SDAG454012345',
      createdAt: DateTime(2026),
      make: 'Dacia',
      model: 'Logan',
      year: 2015,
      plate: '01250-115-25');
  testWidgets(
      '66 liste marques',
      (t) => shot(t, '66_liste_marques', const VehicleFormScreen(),
          user: luka, tap: 'Marque'));
  testWidgets(
      '67 liste modeles',
      (t) => shot(
          t, '67_liste_modeles_dacia', VehicleFormScreen(initial: logan()),
          user: luka, tap: 'Modèle'));
  testWidgets(
      '68 liste moteurs',
      (t) => shot(
          t, '68_liste_moteurs_logan', VehicleFormScreen(initial: logan()),
          user: luka, tap: 'Moteur'));
  testWidgets(
      '70 echeances fiche',
      (t) => shot(
          t, '70_echeances_fiche', VehicleFormScreen(initial: _clioCard()),
          user: luka, scroll: 1150));
  testWidgets(
      '71 carnet complet',
      (t) =>
          shot(t, '71_carnet_complet_paiement', Consumer(builder: (c, ref, _) {
            if (!_paywallShown) {
              _paywallShown = true;
              WidgetsBinding.instance.addPostFrameCallback(
                  (_) => askGarageUpgrade(c, ref, 'VF1RFB00X56789012'));
            }
            return const Scaffold();
          }), user: luka));
  testWidgets(
      '72 supprimer vehicule',
      (t) => shot(
          t, '72_supprimer_vehicule', VehicleFormScreen(initial: _clioCard()),
          user: luka, scroll: 2600));
  testWidgets(
      '69 plaque 3 cases',
      (t) => shot(t, '69_plaque_3_cases', VehicleFormScreen(initial: logan()),
          user: luka, scroll: 420));

  testWidgets(
      '12 sombre rapport',
      (t) => shot(t, '12_sombre_rapport', ReportScreen(report: sampleReport()),
          mode: ThemeMode.dark, scroll: 1500));

  // ---- Design Radar : clair + sombre
  for (final (m, tag) in [
    (ThemeMode.light, 'clair'),
    (ThemeMode.dark, 'sombre')
  ]) {
    testWidgets(
        'radar accueil $tag',
        (t) => shot(t, 'radar_${tag}_1_accueil',
            const MainScreen(initialTab: MainTab.verify),
            mode: m, account: withReports));
    testWidgets(
        'radar rapport $tag',
        (t) => shot(
            t, 'radar_${tag}_2_rapport', ReportScreen(report: sampleReport()),
            mode: m, scroll: 640));
    testWidgets(
        'radar carnet $tag',
        (t) => shot(
            t, 'radar_${tag}_3_carnet', const VehicleCarnetScreen(vin: _va),
            mode: m, user: luka));
    testWidgets(
        'radar compte $tag',
        (t) => shot(t, 'radar_${tag}_4_compte', const AccountScreen(),
            mode: m, account: withReports, user: luka));
    testWidgets('radar recherche $tag', (t) async {
      RadarScanView.debugFreezeAt = 1.35;
      await shot(
          t,
          'radar_${tag}_5_recherche',
          const Scaffold(
              body: SafeArea(child: RadarScanView(vin: 'VF15R0J0H62012345'))),
          mode: m);
      RadarScanView.debugFreezeAt = null;
    });
  }

  // Contact d'urgence (alerte après un choc)
  final sosFix = GeoFix(36.36500, 6.61470, 12, DateTime(2026, 12, 12, 15, 42));
  testWidgets(
      '71 contact urgence',
      (t) => shot(t, '71_contact_urgence', const EmergencyContactScreen(),
          sosContact: _karim));
  testWidgets(
      '72 chute contact',
      (t) => shot(t, '72_chute_avec_contact', const FallAlertScreen(),
          sosContact: _karim, settle: false));
  testWidgets(
      '73 alerte envoyee',
      (t) => shot(
          t,
          '73_alerte_envoyee',
          IncidentScreen(
              initialType: IncidentType.accident,
              afterFall: true,
              debugLocation: GeoResult.ok(sosFix),
              sosContact: _karim,
              sosService: _FakeSos(SosResult(SosDelivery.sent,
                  fix: sosFix,
                  photos: 2,
                  upload: const SosUpload('x', 'https://x/s/x'))))));
  testWidgets(
      '74 compte contact',
      (t) => shot(t, '74_compte_contact_urgence', const AccountScreen(),
          account: withReports, sosContact: _karim, scroll: 200));
  testWidgets(
      '75 arabe alerte',
      (t) => shot(
          t,
          '75_arabe_alerte_envoyee',
          IncidentScreen(
              initialType: IncidentType.accident,
              afterFall: true,
              debugLocation: GeoResult.ok(sosFix),
              sosContact: _karim,
              sosService: _FakeSos(SosResult(SosDelivery.sent,
                  fix: sosFix,
                  photos: 2,
                  upload: const SosUpload('x', 'https://x/s/x')))),
          lang: AppLang.ar));
  testWidgets(
      '77 tester alerte',
      (t) => shot(t, '77_tester_alerte', const EmergencyContactScreen(),
          sosContact: _karim, scroll: 900));
  testWidgets(
      '78 simulation',
      (t) => shot(t, '78_simulation_chute',
          const FallAlertScreen(seconds: 10, test: true),
          sosContact: _karim, settle: false));

  // ---- Marketplace automobile
  testWidgets(
      'market 80 accueil',
      (t) => shot(t, '80_marketplace_accueil',
          const MainScreen(initialTab: MainTab.market),
          account: withReports));
  testWidgets(
      'market 81 accueil suite',
      (t) => shot(t, '81_marketplace_accueil_suite',
          const MainScreen(initialTab: MainTab.market),
          account: withReports, scroll: 700));
  testWidgets('market 82 pieces',
      (t) => shot(t, '82_pieces_accueil', const PartsHomeScreen(), user: luka));
  testWidgets(
      'market 83 pieces vehicule',
      (t) => shot(
          t,
          '83_pieces_compatibles_clio',
          const PartsListScreen(
              title: 'Renault Clio 4',
              initial: PartFilter(
                  vehicleMake: 'Renault',
                  vehicleModel: 'Clio 4',
                  vehicleYear: 2016))));
  testWidgets(
      'market 84 pieces filtres',
      (t) => shot(t, '84_pieces_filtres', const PartsListScreen(),
          tap: 'parts-filters'));
  testWidgets('market 85 vente auto',
      (t) => shot(t, '85_vente_automobile', const CarsHomeScreen()));
  testWidgets(
      'market 86 moins de 3 ans',
      (t) => shot(t, '86_vente_moins_3_ans',
          const CarsHomeScreen(initialSpace: CarSpace.recent)));
  testWidgets(
      'market 87 moteur recherche',
      (t) => shot(t, '87_moteur_recherche', const CarsHomeScreen(),
          tap: 'cars-filters'));
  testWidgets('market 88 fiche annonce',
      (t) => shot(t, '88_fiche_annonce', const ListingDetailScreen(id: 'l3')));
  testWidgets(
      'market 89 fiche inspection',
      (t) => shot(
          t, '89_fiche_annonce_inspection', const ListingDetailScreen(id: 'l3'),
          scroll: 1250));
  testWidgets(
      'market 90 showroom',
      (t) => shot(t, '90_showroom_auto_prestige',
          const ShowroomScreen(id: 'sr-prestige')));
  testWidgets(
      'market 91 showroom suite',
      (t) => shot(
          t, '91_showroom_vehicules', const ShowroomScreen(id: 'sr-prestige'),
          scroll: 650));
  testWidgets(
      'market 92 verification',
      (t) =>
          shot(t, '92_centre_verification', const VerificationCenterScreen()));
  testWidgets(
      'market 93 verification badges',
      (t) => shot(t, '93_badges_verification', const VerificationCenterScreen(),
          scroll: 1100));
  testWidgets('market 94 depot',
      (t) => shot(t, '94_depot_annonce', const SellFlowScreen()));
  testWidgets(
      'market 95 espace pro',
      (t) => shot(t, '95_espace_professionnel', const ProSpaceScreen(),
          scroll: 300));
  testWidgets(
      'market 96 arabe',
      (t) => shot(t, '96_marketplace_arabe',
          const MainScreen(initialTab: MainTab.market),
          account: withReports, lang: AppLang.ar));
  testWidgets(
      'market 97 sombre',
      (t) => shot(t, '97_vente_auto_sombre', const CarsHomeScreen(),
          mode: ThemeMode.dark));
  testWidgets(
      'market 98 chinois',
      (t) => shot(
          t, '98_fiche_annonce_chinois', const ListingDetailScreen(id: 'l1'),
          lang: AppLang.zh));
  testWidgets(
      'market 99 anglais',
      (t) => shot(t, '99_pieces_anglais', const PartsHomeScreen(),
          lang: AppLang.en));

  // ---- Messagerie chiffrée
  testWidgets('market 100 messages',
      (t) => shot(t, '100_mes_messages', const ThreadsScreen(), user: luka));
  testWidgets(
      'market 101 conversation',
      (t) => shot(t, '101_conversation_chiffree', ChatScreen(thread: _thread),
          user: luka));
  testWidgets(
      'market 102 code securite',
      (t) => shot(t, '102_code_securite', ChatScreen(thread: _thread),
          user: luka, tap: 'chat-safety'));
  testWidgets(
      'market 103 joindre',
      (t) => shot(
          t, '103_joindre_photo_video_position', ChatScreen(thread: _thread),
          user: luka, tap: 'chat-attach'));
  testWidgets(
      'market 104 fiche message',
      (t) => shot(t, '104_fiche_annonce_message',
          const ListingDetailScreen(id: 'cloud1'),
          user: luka));
  testWidgets(
      'market 105 arabe',
      (t) => shot(t, '105_conversation_arabe', ChatScreen(thread: _thread),
          user: luka, lang: AppLang.ar));

  // ---- Compte professionnel, pièces, avis
  void setPro(ProAccount? p) {
    if (p == null) {
      _pro.pros.remove('u1');
    } else {
      _pro.pros['u1'] = p;
    }
  }

  testWidgets('market 106 pro aucun', (t) async {
    setPro(null);
    await shot(t, '106_espace_pro_creer', const ProSpaceScreen(), user: luka);
  });
  testWidgets('market 107 demande pro', (t) async {
    setPro(null);
    await shot(t, '107_demande_compte_pro', const ProApplyScreen(),
        user: luka, scroll: 900);
  });
  testWidgets('market 108 pro verification', (t) async {
    setPro(_proAccount(ProStatus.pending));
    await shot(t, '108_pro_en_verification', const ProSpaceScreen(),
        user: luka);
  });
  testWidgets('market 109 pro a payer', (t) async {
    setPro(_proAccount(ProStatus.approved));
    await shot(t, '109_pro_valide_abonnement', const ProSpaceScreen(),
        user: luka);
  });
  testWidgets('market 110 pro actif', (t) async {
    setPro(_proAccount(ProStatus.approved,
        until: DateTime.now().add(const Duration(days: 24))));
    await shot(t, '110_pro_actif_commissions', const ProSpaceScreen(),
        user: luka, scroll: 700);
  });
  testWidgets('market 111 vendre piece', (t) async {
    setPro(null);
    await shot(t, '111_vendre_piece_particulier', const SellPartScreen(),
        user: luka, scroll: 1500);
  });
  testWidgets('market 112 fiche piece', (t) async {
    await shot(
        t, '112_fiche_piece_achat_protege', PartAdScreen(ad: _pro.parts.first),
        user: luka, scroll: 300);
  });
  testWidgets('market 113 achat livraison', (t) async {
    await shot(t, '113_achat_livraison', BuyPartScreen(ad: _pro.parts.first),
        user: luka, scroll: 500);
  });
  testWidgets(
      'market 114 commande recue',
      (t) => shot(t, '114_commande_recue_noter',
          const OrderScreen(orderId: 'o1', sales: false),
          user: luka));
  testWidgets(
      'market 115 noter',
      (t) => shot(t, '115_noter_vendeur',
          const OrderScreen(orderId: 'o1', sales: false),
          user: luka, tap: 'order-rate'));
  testWidgets(
      'market 116 avis',
      (t) => shot(
          t, '116_avis_vendeur', const SellerReviewsScreen(sellerUid: 'u2'),
          user: luka));
  testWidgets(
      'market 117 signaler',
      (t) => shot(t, '117_signaler_vendeur',
          const OrderScreen(orderId: 'o1', sales: false),
          user: luka, tap: 'Signaler un problème avec le vendeur'));
  testWidgets(
      'market 118 medias',
      (t) => shot(
          t,
          '118_gerer_photos_videos',
          EditMediaScreen(
              title: 'Rétroviseur gauche électrique Clio 3',
              photos: const ['mp/u2/a.jpg', 'mp/u2/b.jpg'],
              videos: const ['mp/u2/c.mp4'],
              maxPhotos: 6,
              maxVideos: 3,
              save: (p, v) async {}),
          user: luka));
  testWidgets('market 119 limite voiture', (t) async {
    setPro(null);
    await shot(t, '119_limite_voiture_particulier', const SellFlowScreen(),
        user: luka);
  });
  testWidgets(
      'market 120 vente a expedier',
      (t) => shot(t, '120_vente_a_expedier',
          const OrderScreen(orderId: 'o2', sales: true),
          user: luka));
  testWidgets('market 121 admin pro', (t) async {
    setPro(_proAccount(ProStatus.pending));
    await shot(t, '121_admin_validation_pro',
        AdminProDetail(pro: _proAccount(ProStatus.pending)),
        user: luka, scroll: 800);
  });
  testWidgets(
      'market 122 arabe piece',
      (t) => shot(
          t, '122_fiche_piece_arabe', PartAdScreen(ad: _pro.parts.first),
          user: luka, lang: AppLang.ar));
  testWidgets('market 124 mon espace pro', (t) async {
    setPro(_proAccount(ProStatus.pending));
    await shot(t, '124_mon_espace_pro_en_verification', const MySpaceScreen(),
        user: luka, scroll: 400);
  });
  testWidgets(
      'market 123 pieces accueil',
      (t) => shot(t, '123_pieces_annonces', const PartsHomeScreen(),
          user: luka, scroll: 1100));
  testWidgets('market 125 type de compte', (t) async {
    await shot(
        t, '125_choix_type_compte', const Scaffold(body: AccountTypeChooser()),
        user: luka);
  });
  testWidgets('market 126 inviter',
      (t) => shot(t, '126_inviter_des_amis', const InviteScreen(), user: luka));
  testWidgets(
      'market 127 nouvelle discussion',
      (t) => shot(t, '127_nouvelle_discussion', const NewChatScreen(),
          user: luka));
  testWidgets(
      'market 128 discussion directe',
      (t) => shot(t, '128_discussion_directe', ChatScreen(thread: _dm),
          user: luka));
  testWidgets('market 129 messages',
      (t) => shot(t, '129_mes_messages', const ThreadsScreen(), user: luka));
  testWidgets(
      'market 130 compte communaute',
      (t) => shot(t, '130_compte_communaute', const AccountScreen(),
          user: luka, scroll: 250));
  testWidgets(
      'market 131 inviter arabe',
      (t) => shot(t, '131_inviter_arabe', const InviteScreen(),
          user: luka, lang: AppLang.ar));
  testWidgets(
      'market 132 appel entrant',
      (t) => shot(
          t,
          '132_appel_entrant',
          CallScreen(
              controller: DemoCallController(CallPhase.incoming, video: true)),
          user: luka,
          settle: false));
  testWidgets(
      'market 133 appel sortant',
      (t) => shot(t, '133_appel_sortant',
          CallScreen(controller: DemoCallController(CallPhase.outgoing)),
          user: luka, settle: false));
  testWidgets(
      'market 134 appel en cours',
      (t) => shot(t, '134_appel_en_cours',
          CallScreen(controller: DemoCallController(CallPhase.connected)),
          user: luka, settle: false));
  testWidgets(
      'market 135 appel video arabe',
      (t) => shot(
          t,
          '135_appel_video_arabe',
          CallScreen(
              controller: DemoCallController(CallPhase.connected, video: true)),
          user: luka,
          lang: AppLang.ar,
          settle: false));
  testWidgets(
      'market 136 joindre groupe pdf',
      (t) => shot(t, '136_joindre_photos_videos_pdf', ChatScreen(thread: _dm),
          user: luka, tap: 'chat-attach'));
  testWidgets(
      'market 137 profil public inconnu',
      (t) => shot(t, '137_profil_public_inconnu',
          PublicProfileScreen(profile: _social.profiles['u9']!),
          user: luka));
  testWidgets(
      'market 138 profil public ami',
      (t) => shot(
          t,
          '138_profil_public_ami',
          const PublicProfileScreen(
              profile: UserProfile(uid: 'u6', name: 'Nadia', code: 'N3F7KD')),
          user: luka));
  testWidgets(
      'market 139 mon profil public',
      (t) => shot(t, '139_mon_profil_public',
          PublicProfileScreen(profile: _social.profiles['u1']!),
          user: luka));
  testWidgets(
      'market 140 modifier profil',
      (t) => shot(t, '140_modifier_profil',
          EditPublicProfileScreen(profile: _social.profiles['u1']!),
          user: luka));
  testWidgets(
      'market 141 profil arabe',
      (t) => shot(t, '141_profil_public_arabe',
          PublicProfileScreen(profile: _social.profiles['u9']!),
          user: luka, lang: AppLang.ar));
  testWidgets(
      'market 142 profil pro en verification',
      (t) => shot(t, '142_profil_pro_garage',
          PublicProfileScreen(profile: _social.profiles['u4']!),
          user: luka));
  testWidgets(
      'market 143 reels fil',
      (t) => shot(t, '143_reels_fil', const ReelsFeedScreen(),
          user: luka, settle: false));
  testWidgets(
      'market 144 reels accueil',
      (t) => shot(t, '144_marketplace_reels',
          const MainScreen(initialTab: MainTab.market),
          user: luka));
  testWidgets(
      'market 145 reels commentaires',
      (t) => shot(t, '145_reels_commentaires', const ReelsFeedScreen(),
          user: luka, tap: 'reel-comments', settle: false));
  testWidgets('market 146 mes reels',
      (t) => shot(t, '146_mes_reels', const MyReelsScreen(), user: luka));
  testWidgets(
      'market 147 boost',
      (t) => shot(t, '147_booster', const MyReelsScreen(),
          user: luka, tap: 'boost-reel0'));
  testWidgets(
      'market 148 nouveau reel',
      (t) => shot(
          t,
          '148_nouveau_reel',
          ReelComposerScreen(
              path: '',
              demoDuration: const Duration(seconds: 42),
              demoThumb:
                  File('tool/screens/samples/clio3.jpg').readAsBytesSync()),
          user: luka));
  testWidgets(
      'market 149 reels arabe',
      (t) => shot(t, '149_reels_arabe', const ReelsFeedScreen(),
          user: luka, lang: AppLang.ar, settle: false));
  testWidgets(
      'market 150 pieces sponsorisees',
      (t) => shot(t, '150_pieces_sponsorisees', const PartsHomeScreen(),
          user: luka));
  testWidgets(
      'market 151 changer photo',
      (t) => shot(t, '151_changer_photo',
          PublicProfileScreen(profile: _social.profiles['u1']!),
          user: luka, tap: 'profile-avatar'));
  StoryGroup grp(String uid) => StoryGroup(
      uid,
      _stories.stories.firstWhere((x) => x.ownerUid == uid).ownerName,
      _stories.stories.where((x) => x.ownerUid == uid).toList());
  testWidgets(
      'market 152 story photo',
      (t) => shot(t, '152_story_photo',
          StoryViewerScreen(groups: [grp('u4')], autoplay: false),
          user: luka, settle: false));
  testWidgets(
      'market 153 story texte',
      (t) => shot(t, '153_story_texte',
          StoryViewerScreen(groups: [grp('u5')], autoplay: false),
          user: luka, settle: false));
  testWidgets(
      'market 154 ma story vues',
      (t) => shot(t, '154_ma_story_vues',
          StoryViewerScreen(groups: [grp('u1')], autoplay: false),
          user: luka, settle: false, tap: 'story-views'));
  testWidgets(
      'market 155 nouvelle story texte',
      (t) => shot(t, '155_nouvelle_story_texte',
          const StoryComposerScreen(type: 'text'),
          user: luka));
  testWidgets(
      'market 156 nouvelle story photo',
      (t) => shot(
          t,
          '156_nouvelle_story_photo',
          StoryComposerScreen(
              type: 'photo',
              photo: File('assets/clio_samples/1.jpeg').readAsBytesSync()),
          user: luka));
  testWidgets(
      'market 157 story arabe',
      (t) => shot(t, '157_story_arabe',
          StoryViewerScreen(groups: [grp('u4')], autoplay: false),
          user: luka, lang: AppLang.ar, settle: false));
  Future<void> plate(
      WidgetTester t, String name, String code, Map<int, String> boxes,
      {AppLang lang = AppLang.fr}) {
    return shot(t, name, CheckScreen(plateCountry: code),
        scroll: 250, lang: lang, before: (t) async {
      for (final e in boxes.entries) {
        await t.enterText(find.byKey(Key('fplate-${e.key}')), e.value);
      }
      await t.pump();
    });
  }

  testWidgets(
      'plaque 00 Algerie',
      (t) => shot(t, 'plaque_00_algerie', const CheckScreen(),
          tap: 'IMM', scroll: 250, before: (t) async {}));
  testWidgets('plaque 01 France',
      (t) => plate(t, 'plaque_01_france', 'FR', {0: 'HG', 1: '647', 2: 'QY'}));
  testWidgets(
      'plaque 02 Royaume-Uni',
      (t) => plate(
          t, 'plaque_02_royaume_uni', 'GB', {0: 'HN', 1: '16', 2: 'OPY'}));
  testWidgets(
      'plaque 03 Allemagne',
      (t) =>
          plate(t, 'plaque_03_allemagne', 'DE', {0: 'B', 1: 'AB', 2: '1234'}));
  testWidgets('plaque 04 Etats-Unis',
      (t) => plate(t, 'plaque_04_usa', 'US', {0: 'JXV7422'}));
  testWidgets(
      'plaque 05 Inde',
      (t) => plate(
          t, 'plaque_05_inde', 'IN', {0: 'WB', 1: '24', 2: 'AE', 3: '4770'}));
  testWidgets(
      'plaque 06 Tunisie arabe',
      (t) => plate(t, 'plaque_06_tunisie_arabe', 'TN', {0: '818', 2: '223'},
          lang: AppLang.ar));
  // Grande police du téléphone (comme chez Luka) : rien ne doit se couper.
  testWidgets('grande police 1 amis', (t) async {
    t.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await shot(t, 'grande_police_1_amis', const InviteScreen(), user: luka);
  });
  testWidgets('grande police 2 compte', (t) async {
    t.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await shot(t, 'grande_police_2_compte', const AccountScreen(),
        user: luka, scroll: 900);
  });
  // Guide d'utilisation (premier lancement + parties).
  testWidgets('guide 1 accueil',
      (t) => shot(t, 'guide_1_accueil', const GuideScreen(firstRun: true)));
  testWidgets(
      'guide 2 bas',
      (t) => shot(t, 'guide_2_bas', const GuideScreen(firstRun: true),
          scroll: 900));
  testWidgets(
      'guide 3 rapport',
      (t) => shot(t, 'guide_3_rapport',
          GuideTopicScreen(topic: kGuideTopics[2], initialStep: 3)));
  testWidgets(
      'guide 4 marketplace sombre',
      (t) => shot(t, 'guide_4_vendre', GuideTopicScreen(topic: kGuideTopics[4]),
          mode: ThemeMode.dark));
  testWidgets(
      'guide 5 arabe',
      (t) => shot(t, 'guide_5_arabe', const GuideScreen(firstRun: true),
          lang: AppLang.ar));
  testWidgets(
      'guide 6 anglais etape',
      (t) => shot(t, 'guide_6_anglais',
          GuideTopicScreen(topic: kGuideTopics[0], initialStep: 1),
          lang: AppLang.en));
  testWidgets('guide 7 compte', (t) async {
    await shot(t, 'guide_7_compte', const AccountScreen(),
        user: luka, scroll: 1300);
  });

  // Navigation façon réseau social (5 onglets).
  for (final (tag, mode) in [
    ('clair', ThemeMode.light),
    ('sombre', ThemeMode.dark)
  ]) {
    for (final (i, name) in [
      (MainTab.home, '1_accueil'),
      (MainTab.explore, '2_explorer'),
      (MainTab.verify, '3_verifier'),
      (MainTab.market, '4_marketplace'),
      (MainTab.profile, '5_profil'),
    ]) {
      testWidgets(
          'nav $tag $name',
          (t) => shot(t, 'nav_${tag}_$name', MainScreen(initialTab: i),
              user: luka, mode: mode, settle: false));
    }
    testWidgets(
        'nav $tag 3_verifier_rapports',
        (t) => shot(t, 'nav_${tag}_3b_verifier_rapports',
            const MainScreen(initialTab: MainTab.verify),
            user: luka, mode: mode, scroll: 900, settle: false));
    testWidgets(
        'nav $tag 6_menu',
        (t) => shot(t, 'nav_${tag}_6_menu', const AccountScreen(),
            user: luka, mode: mode));
  }
  testWidgets(
      'nav arabe accueil',
      (t) => shot(
          t, 'nav_arabe_1_accueil', const MainScreen(initialTab: MainTab.home),
          user: luka, lang: AppLang.ar, settle: false));
  testWidgets(
      'nav explorer pieces',
      (t) => shot(t, 'nav_clair_2b_explorer_pieces',
          const MainScreen(initialTab: MainTab.explore),
          user: luka, tap: 'explore-parts', settle: false));

  // ------------------------------------------------- diagnostic IA
  group('diagnostic IA', () {
    const lukaD = AppUser(uid: 'u1', name: 'Luka', email: 'luka@caraudit365.com');
    final paid = GarageQuota(free: const [], paidUntil: {_va: DateTime(2027, 12, 1)});
    Future<void> fill(WidgetTester t) async {
      await t.scrollUntilVisible(find.byKey(const Key('diag-text')), 300,
          scrollable: find.byType(Scrollable).first);
      await t.pumpAndSettle();
      await t.tap(find.text('Le moteur coupe').first);
      await t.enterText(find.byKey(const Key('diag-text')),
          'Le moteur coupe d’un coup après 20 minutes de route quand il fait chaud, puis redémarre après 10 minutes.');
      await t.pumpAndSettle();
    }

    Future<void> toQuestions(WidgetTester t) async {
      await fill(t);
      await t.scrollUntilVisible(find.byKey(const Key('diag-start')), 400, scrollable: find.byType(Scrollable).first);
      await t.tap(find.byKey(const Key('diag-start')));
      await t.pumpAndSettle();
    }

    Future<void> toResult(WidgetTester t) async {
      await toQuestions(t);
      final chips = find.byType(ChoiceChip);
      await t.tap(chips.at(0));
      await t.tap(chips.at(4));
      await t.pumpAndSettle();
      await t.scrollUntilVisible(find.byKey(const Key('diag-continue')), 400, scrollable: find.byType(Scrollable).first);
      await t.tap(find.byKey(const Key('diag-continue')));
      await t.pumpAndSettle();
    }

    setUp(() {
      _diagQuota = paid;
      _diagCredits = 3;
      _diagWelcome = false;
    });
    tearDown(() => _diagQuota = null);

    testWidgets('140 diag formulaire',
        (t) => shot(t, '140_diag_formulaire', DiagnosticScreen(vin: _va), user: lukaD, before: fill));
    testWidgets('141 diag formulaire bas',
        (t) => shot(t, '141_diag_formulaire_bas', DiagnosticScreen(vin: _va),
            user: lukaD, before: fill, scroll: 900));
    testWidgets('142 diag questions',
        (t) => shot(t, '142_diag_questions', DiagnosticScreen(vin: _va), user: lukaD, before: toQuestions));
    testWidgets('143 diag resultat',
        (t) => shot(t, '143_diag_resultat', DiagnosticScreen(vin: _va), user: lukaD, before: toResult));
    testWidgets('144 diag resultat suite',
        (t) => shot(t, '144_diag_resultat_suite', DiagnosticScreen(vin: _va),
            user: lukaD, before: toResult, scroll: 1100));
    testWidgets('145 diag resultat fin',
        (t) => shot(t, '145_diag_resultat_fin', DiagnosticScreen(vin: _va),
            user: lukaD, before: toResult, scroll: 2400));
    testWidgets('146 diag carnet non paye', (t) {
      _diagQuota = GarageQuota(free: const [_va]);
      return shot(t, '146_diag_carnet_non_paye', DiagnosticScreen(vin: _va), user: lukaD);
    });
    testWidgets('147 diag achat credits',
        (t) => shot(t, '147_diag_achat_credits', DiagnosticScreen(vin: _va), user: lukaD, tap: 'diag-buy'));
    testWidgets('148 diag arabe resultat',
        (t) => shot(t, '148_diag_arabe_resultat', DiagnosticScreen(vin: _va),
            user: lukaD, lang: AppLang.ar, before: (t) async {
          await t.scrollUntilVisible(find.byType(FilterChip).first, 300,
              scrollable: find.byType(Scrollable).first);
          await t.tap(find.byType(FilterChip).first);
          await t.pumpAndSettle();
          await t.scrollUntilVisible(find.byKey(const Key('diag-start')), 400, scrollable: find.byType(Scrollable).first);
          await t.tap(find.byKey(const Key('diag-start')));
          await t.pumpAndSettle();
          await t.scrollUntilVisible(find.byKey(const Key('diag-continue')), 400, scrollable: find.byType(Scrollable).first);
          await t.tap(find.byKey(const Key('diag-continue')));
          await t.pumpAndSettle();
        }));
    testWidgets('150 diag offert sans vehicule', (t) {
      _diagWelcome = true;
      return shot(t, '150_diag_offert_sans_vehicule', const DiagnosticScreen(vin: ''),
          user: lukaD, before: fill);
    });
    testWidgets('151 diag resultat ajouter au carnet', (t) {
      _diagWelcome = true;
      return shot(t, '151_diag_ajouter_au_carnet', const DiagnosticScreen(vin: ''),
          user: lukaD, before: toResult, scroll: 2600);
    });
    testWidgets('149 diag sombre resultat',
        (t) => shot(t, '149_diag_sombre_resultat', DiagnosticScreen(vin: _va),
            user: lukaD, mode: ThemeMode.dark, before: toResult));
  });
}
