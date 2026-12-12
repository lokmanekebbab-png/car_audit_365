import 'package:caraudit/ui/widgets/carousel_transition.dart';
import 'package:flutter/material.dart';

class AppNavigator {
  static GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
  static void fadeInPushReplacement(BuildContext context, Widget screen) {
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (c, a1, a2) => screen,
        transitionsBuilder: carouselTransition,
        transitionDuration: kCarouselDuration,
      ),
    );
  }

  static Future<dynamic> fadeInPush(
    BuildContext context,
    Widget screen,
  ) async => await Navigator.push(
    context,
    PageRouteBuilder(
      pageBuilder: (c, a1, a2) => screen,
      transitionsBuilder: carouselTransition,
      transitionDuration: kCarouselDuration,
      reverseTransitionDuration: kCarouselDuration,
    ),
  );

  static void pop(BuildContext context, [dynamic result]) {
    Navigator.pop(context, result);
  }

  static void fadeInPopPrevScreens(BuildContext context, Widget screen) {
    Navigator.pushAndRemoveUntil(
      context,
      PageRouteBuilder(
        pageBuilder: (c, a1, a2) => screen,
        transitionsBuilder: carouselTransition,
        transitionDuration: kCarouselDuration,
      ),
      (route) => false,
    );
  }
}
