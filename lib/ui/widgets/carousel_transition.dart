import 'package:caraudit/ui/widgets/responsive.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Durée commune de l'effet carrousel (onglets et écrans).
const kCarouselDuration = Duration(milliseconds: 380);
const kCarouselCurve = Curves.easeOutCubic;

/// Effet carrousel : le nouvel écran arrive par le côté pendant que
/// l'ancien sort entièrement de l'autre côté (sens inversé en arabe).
Widget carouselTransition(
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondaryAnimation,
  Widget child,
) {
  final rtl = Directionality.of(context) == TextDirection.rtl;
  final dir = rtl ? -1.0 : 1.0;
  final inCurve = CurvedAnimation(
    parent: animation,
    curve: kCarouselCurve,
    reverseCurve: kCarouselCurve.flipped,
  );
  final outCurve = CurvedAnimation(
    parent: secondaryAnimation,
    curve: kCarouselCurve,
    reverseCurve: kCarouselCurve.flipped,
  );
  return SlideTransition(
    position: Tween(begin: Offset(dir, 0), end: Offset.zero).animate(inCurve),
    child: SlideTransition(
      position: Tween(
        begin: Offset.zero,
        end: Offset(-dir, 0),
      ).animate(outCurve),
      child: child,
    ),
  );
}

/// À mettre dans `ThemeData.pageTransitionsTheme` : toutes les
/// `MaterialPageRoute` de l'app glissent en carrousel.
class CarouselPageTransitionsBuilder extends PageTransitionsBuilder {
  const CarouselPageTransitionsBuilder();

  @override
  Duration get transitionDuration => kCarouselDuration;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) =>
      carouselTransition(context, animation, secondaryAnimation,
          kIsWeb ? webPageFrame(context, child, route: route) : child);
}

/// Site web : un écran ouvert par-dessus est centré dans une colonne
/// confortable, sauf s'il gère lui-même la largeur ([WebWideScreen]).
Widget webPageFrame(BuildContext context, Widget child, {PageRoute? route}) {
  var inner = child;
  if (inner is Semantics && inner.child != null) inner = inner.child!;
  if (inner is WebWideScreen) return child;
  if (route is MaterialPageRoute && route.builder(context) is WebWideScreen) {
    return child;
  }
  return WidthFrame(
      maxWidth: kWebPageWidth,
      background: Theme.of(context).scaffoldBackgroundColor,
      child: child);
}

const carouselPageTransitionsTheme = PageTransitionsTheme(
  builders: {
    TargetPlatform.android: CarouselPageTransitionsBuilder(),
    TargetPlatform.iOS: CarouselPageTransitionsBuilder(),
    TargetPlatform.fuchsia: CarouselPageTransitionsBuilder(),
    TargetPlatform.linux: CarouselPageTransitionsBuilder(),
    TargetPlatform.macOS: CarouselPageTransitionsBuilder(),
    TargetPlatform.windows: CarouselPageTransitionsBuilder(),
  },
);

/// Garde l'état d'un onglet quand il sort de l'écran du carrousel.
class KeepAlivePage extends StatefulWidget {
  final Widget child;
  const KeepAlivePage({super.key, required this.child});

  @override
  State<KeepAlivePage> createState() => _KeepAlivePageState();
}

class _KeepAlivePageState extends State<KeepAlivePage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}
