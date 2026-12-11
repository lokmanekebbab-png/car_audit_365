import 'package:caraudit/components/text_field.dart';
import 'package:caraudit/constants/colors.dart';
import 'package:caraudit/constants/dimens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_context/riverpod_context.dart';

import '../api/rest_states.dart';
import '../components/custom_button.dart';
import '../helpers/navigator.dart';
import '../helpers/toaster.dart';
import '../providers/auth_provider.dart';
import 'main/main_screen.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _MicrosoftLoginScreenState();
}

class _MicrosoftLoginScreenState extends ConsumerState<LoginScreen> {
  bool _obscurePsw = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Welcome Back',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
            ),
            const Text(
              'Sign in to your account',
              style: TextStyle(color: kSecondaryGrey),
            ),
            SPACE_BIG,
            SPACE_BIG,
            const CustomTextField(
              hint: "Enter your email or Phone",
              label: "Email or phone",
            ),
            SPACE_NORMAL,
            SPACE_NORMAL,
            CustomTextField(
              obscureText: _obscurePsw,
              hint: "Password",
              label: "Enter your password",
              trailing: InkWell(
                onTap: () {
                  setState(() {
                    _obscurePsw = !_obscurePsw;
                  });
                },
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Icon(
                    _obscurePsw
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    size: 20,
                    color: kSecondaryGrey,
                  ),
                ),
              ),
            ),
            SPACE_NORMAL,
            const Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  "Forgot Password?",
                  style: TextStyle(
                      color: AppColors.primary, fontWeight: FontWeight.w700),
                )
              ],
            ),
            SPACE_GIANT,
            SPACE_GIANT,
            Container(
              decoration: BoxDecoration(boxShadow: [
                BoxShadow(
                    color: AppColors.primary.withOpacity(0.5),
                    spreadRadius: 1,
                    blurRadius: 12,
                    offset: const Offset(0, 7))
              ]),
              child: CustomButton.filled(
                onPressed:
                    ref.watch(authProvider).postLoginState is SendingRequest
                        ? null
                        : () async {
                            //todo : remove when logic is added
                            AppNavigator.fadeInPushReplacement(
                                context, const MainScreen());
                            return;

                            context.read(authProvider.notifier).login(
                                onFailed: (err) {
                              Toaster.showErrorToast(err);
                            }, onSuccess: () {
                              AppNavigator.fadeInPushReplacement(
                                  context, const MainScreen());
                            });
                          },
                child: ref.watch(authProvider).postLoginState is SendingRequest
                    ? const CircularProgressIndicator()
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            "Sign In",
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
