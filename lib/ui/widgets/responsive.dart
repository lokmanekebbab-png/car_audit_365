import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// Adaptation à tous les téléphones (petits, grands, paysage, grande police).
///
/// La taille de police du téléphone est respectée mais bornée : au-delà de
/// 130 %, les écrans débordent et deviennent illisibles ; en dessous de 85 %,
/// les textes sont trop petits pour être lus.
const double kMinTextScale = .85;
const double kMaxTextScale = 1.3;

/// Largeur de contenu confortable : au-delà (tablette, paysage), le contenu
/// est centré au lieu de s'étirer d'un bord à l'autre.
const double kMaxContentWidth = 640;

/// Site web : au-delà de cette largeur, l'app passe en mise en page
/// ordinateur/tablette (menu latéral, connexion sur deux colonnes).
const double kWideBreakpoint = 900;

/// Site web : largeur des écrans ouverts par-dessus (rapport, formulaires…).
const double kWebPageWidth = 860;

/// Vrai sur le site web dans une fenêtre d'ordinateur ou de tablette.
bool isWideWeb(BuildContext context) =>
    kIsWeb && MediaQuery.sizeOf(context).width >= kWideBreakpoint;

/// Écran qui gère lui-même la largeur de la fenêtre sur le site web
/// (il n'est pas centré dans une colonne).
abstract interface class WebWideScreen {}

/// `MaterialApp.builder` : police bornée + contenu centré sur grand écran.
/// Sur le site web, l'app occupe toute la fenêtre : chaque écran choisit sa
/// largeur (voir [WidthFrame] et la transition des pages).
Widget responsiveAppBuilder(BuildContext context, Widget? child) {
  final content = child ?? const SizedBox.shrink();
  return MediaQuery.withClampedTextScaling(
    minScaleFactor: kMinTextScale,
    maxScaleFactor: kMaxTextScale,
    child: kIsWeb
        ? content
        : WidthFrame(
            maxWidth: kMaxContentWidth,
            background: Theme.of(context).colorScheme.surfaceContainerHighest,
            child: content),
  );
}

/// Centre [child] dans une colonne de [maxWidth] au plus. Les écrans enfants
/// voient la largeur de la colonne dans le `MediaQuery`.
class WidthFrame extends StatelessWidget {
  final double maxWidth;
  final Color? background;
  final Widget child;
  const WidthFrame(
      {super.key,
      required this.maxWidth,
      this.background,
      required this.child});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final mq = MediaQuery.of(context);
      final w = box.maxWidth.isFinite ? box.maxWidth : mq.size.width;
      final h = box.maxHeight.isFinite ? box.maxHeight : mq.size.height;
      if (w <= maxWidth + 40) {
        if ((w - mq.size.width).abs() < 1) return child;
        return MediaQuery(data: mq.copyWith(size: Size(w, h)), child: child);
      }
      final side = (w - maxWidth) / 2;
      // Les marges latérales sont retirées du MediaQuery : les écrans enfants
      // voient la largeur de la colonne.
      final framed = Padding(
        padding: EdgeInsets.symmetric(horizontal: side),
        child: MediaQuery(
          data: mq.copyWith(
            size: Size(maxWidth, h),
            padding: mq.padding.copyWith(
                left: math.max(0, mq.padding.left - side),
                right: math.max(0, mq.padding.right - side)),
            viewPadding: mq.viewPadding.copyWith(
                left: math.max(0, mq.viewPadding.left - side),
                right: math.max(0, mq.viewPadding.right - side)),
          ),
          child: ClipRect(child: child),
        ),
      );
      final bg = background;
      return bg == null ? framed : ColoredBox(color: bg, child: framed);
    });
  }
}

/// Colonne qui remplit l'écran (les `Spacer` gardent leur effet sur un grand
/// téléphone) mais défile quand l'écran est trop petit ou en paysage, au lieu
/// de déborder.
class ScrollFill extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  const ScrollFill(
      {super.key, required this.child, this.padding = EdgeInsets.zero});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final pad = padding.resolve(Directionality.of(context));
      return SingleChildScrollView(
        padding: pad,
        child: ConstrainedBox(
          constraints: BoxConstraints(
              minHeight: math.max(0, box.maxHeight - pad.vertical)),
          child: IntrinsicHeight(child: child),
        ),
      );
    });
  }
}

/// Texte sur une seule ligne, réduit juste ce qu'il faut s'il ne tient pas.
class FitLine extends StatelessWidget {
  final Widget child;
  final AlignmentGeometry alignment;
  const FitLine(this.child,
      {super.key, this.alignment = AlignmentDirectional.centerStart});

  @override
  Widget build(BuildContext context) =>
      FittedBox(fit: BoxFit.scaleDown, alignment: alignment, child: child);
}

/// Rapport largeur/hauteur d'une case de grille contenant du texte : plus la
/// police du téléphone est grande ou l'écran étroit, plus la case est haute.
double gridRatio(BuildContext context, double base) {
  final scale = MediaQuery.textScalerOf(context).scale(1);
  final narrow = MediaQuery.sizeOf(context).width < 360 ? .88 : 1.0;
  return base * narrow / math.max(1.0, scale);
}

/// Défilement sur le site web (PC) : barre de défilement verticale toujours
/// visible et déplaçable, et glisser à la souris en plus de la molette.
class WebScrollBehavior extends MaterialScrollBehavior {
  const WebScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => PointerDeviceKind.values.toSet();

  @override
  Widget buildScrollbar(
      BuildContext context, Widget child, ScrollableDetails details) {
    final vertical = details.direction == AxisDirection.down ||
        details.direction == AxisDirection.up;
    if (!vertical) return child;
    return Scrollbar(
      controller: details.controller,
      thumbVisibility: true,
      interactive: true,
      thickness: 8,
      radius: const Radius.circular(8),
      child: child,
    );
  }
}
