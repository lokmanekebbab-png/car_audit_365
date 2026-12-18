import 'package:caraudit/api/credits/api_endpoint.dart';
import 'package:caraudit/helpers/crash_guard.dart';
import 'package:caraudit/helpers/hidden_vins.dart';
import 'package:caraudit/auth/auth_service.dart';
import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/report/account_store.dart';
import 'package:caraudit/helpers/navigator.dart';
import 'package:caraudit/ui/splash_screen.dart';
import 'package:caraudit/ui/widgets/responsive.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oktoast/oktoast.dart';
import 'package:riverpod_context/riverpod_context.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  CrashGuard.install();
  // Jamais d'écran noir au démarrage : si Firebase ou les préférences ne
  // répondent pas, l'application démarre quand même (sans compte).
  final firebase = await CrashGuard.safe(initFirebase, false);
  await CrashGuard.safe(HiddenVins.load, null, max: const Duration(seconds: 3));
  // Adresse du serveur : notre domaine, sinon workers.dev (bloqué par
  // certains opérateurs en 4G).
  await CrashGuard.safe(ApiEndpoint.pick, null,
      max: const Duration(seconds: 5));
  runApp(
    ProviderScope(
      overrides: [
        authServiceProvider.overrideWithValue(FirebaseAuthService(firebase)),
      ],
      child: const InheritedConsumer(
        child: OKToast(
          child: MyApp(),
        ),
      ),
    ),
  );
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(accountProvider);

    return MaterialApp(
      title: 'CarAudit365',
      debugShowCheckedModeBanner: false,
      scrollBehavior: kIsWeb ? const WebScrollBehavior() : null,
      navigatorKey: AppNavigator.navigatorKey,
      theme: CaTheme.light(),
      darkTheme: CaTheme.dark(),
      // Site web : clair par défaut (le sombre reste au choix dans Profil).
      themeMode: kIsWeb && account.themeMode == ThemeMode.system
          ? ThemeMode.light
          : account.themeMode,
      locale: account.lang?.locale,
      supportedLocales: kSupportedLocales,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      // Langue du téléphone si elle est prise en charge, sinon français.
      localeResolutionCallback: (device, supported) => supported.firstWhere(
          (l) => l.languageCode == device?.languageCode,
          orElse: () => const Locale('fr')),
      builder: responsiveAppBuilder,
      home: const SplashScreen(),
    );
  }
}
