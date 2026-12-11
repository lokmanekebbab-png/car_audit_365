import 'package:flutter/material.dart';
import 'package:oktoast/oktoast.dart';

import '../constants/colors.dart';

class Toaster {
  static showErrorToast(String msg) {
    showToastWidget(
        Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Container(
              constraints: const BoxConstraints(maxWidth: 250),
              decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: kRedColor),
                  borderRadius: BorderRadius.circular(8)),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Text(
                        msg,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: kRedColor),
                      ),
                    ),
                    const SizedBox(width: 16),
                    const Icon(
                      Icons.remove_circle_outline,
                      color: kRedColor,
                    )
                  ],
                ),
              ),
            ),
            const SizedBox(height: 48),
          ],
        ),
        position: ToastPosition.bottom);
  }

  static showBasicToast(String msg,
      {Color? color, Color textColor = Colors.white}) {
    showToast(
      msg,
      position: ToastPosition.bottom,
      backgroundColor: color,
      textPadding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10),
      textStyle: TextStyle(color: textColor),
    );
  }

  static showSuccessToast(String msg) {
    showToastWidget(
        Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Container(
              constraints: const BoxConstraints(maxWidth: 250),
              decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: kGreenColor),
                  borderRadius: BorderRadius.circular(8)),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Text(
                        msg,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: kGreenColor),
                      ),
                    ),
                    const SizedBox(width: 16),
                    const Icon(
                      Icons.check_circle_outline,
                      color: kGreenColor,
                    )
                  ],
                ),
              ),
            ),
            const SizedBox(height: 48),
          ],
        ),
        position: ToastPosition.bottom);
  }

  static showComingSoon() => showBasicToast('Coming Soon!');
}
