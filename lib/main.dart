import 'package:caraudit/constants/styles.dart';
import 'package:caraudit/helpers/navigator.dart';
import 'package:caraudit/ui/splash_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oktoast/oktoast.dart';
import 'package:riverpod_context/riverpod_context.dart';

void main() {
  runApp(
    const ProviderScope(
      child: InheritedConsumer(
        child: OKToast(
          child: MyApp(),
        ),
      ),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);

    return MaterialApp(
      title: 'CarAudit365',
      navigatorKey: AppNavigator.navigatorKey,
      theme: AppTheme().lightPoppinsTheme,
      home: const SplashScreen(),
    );
  }
}
