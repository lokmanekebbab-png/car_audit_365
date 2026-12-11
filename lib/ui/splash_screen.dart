import 'package:caraudit/components/custom_button.dart';
import 'package:caraudit/constants/colors.dart';
import 'package:caraudit/constants/dimens.dart';
import 'package:caraudit/helpers/navigator.dart';
import 'package:flutter/material.dart';
import 'package:riverpod_context/riverpod_context.dart';

import '../providers/auth_provider.dart';
import 'login_screen.dart';
import 'main/main_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  void handleRedirect() async {
    if (await context
        .read(authProvider.notifier)
        .loadTokenFromSecureStorage()) {
      if (!mounted) return;
      AppNavigator.fadeInPushReplacement(context, const MainScreen());
    } else {
      if (!mounted) return;
      AppNavigator.fadeInPushReplacement(context, const LoginScreen());
    }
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
                text: "Login",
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
