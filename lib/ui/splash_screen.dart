import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/components/custom_button.dart';
import 'package:caraudit/constants/colors.dart';
import 'package:caraudit/constants/dimens.dart';
import 'package:caraudit/helpers/navigator.dart';
import 'package:flutter/material.dart';

import 'package:caraudit/auth/auth_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'login_screen.dart';
import 'main/main_screen.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  /// Connecté avec Google ou « sans compte » → accueil ; sinon connexion.
  void handleRedirect() async {
    final signedIn = ref.read(authServiceProvider).currentUser != null;
    final guest = await GuestMode.get();
    if (!mounted) return;
    AppNavigator.fadeInPushReplacement(context,
        signedIn || guest ? const MainScreen() : const LoginScreen());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      body: Stack(
        children: [
          Positioned.fill(
              child: Image.asset("assets/images/im_splash_bg.png",
                  fit: BoxFit.cover)),
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset(
                  "assets/icons/app_icon.png",
                  width: 80,
                ),
                SPACE_BIG,
                const Text(
                  "CarAudit365",
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 24),
                ),
                const Text(
                  "Votre partenaire de confiance pour la vérification automobile en Algérie",
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          Positioned(
            bottom: 24,
            right: 24,
            left: 24,
            child: SafeArea(
              child: CustomButton.filled(
                text: context.tr('Commencer'),
                fillColor: Colors.black,
                textColor: Colors.white,
                onPressed: () {
                  handleRedirect();
                },
              ),
            ),
          )
        ],
      ),
    );
  }
}
