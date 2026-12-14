import 'dart:math' as math;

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

/// `MaterialApp.builder` : police bornée + contenu centré sur grand écran.
Widget responsiveAppBuilder(BuildContext context, Widget? child) {
  final content = child ?? const SizedBox.shrink();
  return MediaQuery.withClampedTextScaling(
    minScaleFactor: kMinTextScale,
    maxScaleFactor: kMaxTextScale,
    child: _CenteredOnWide(child: content),
  );
}

class _CenteredOnWide extends StatelessWidget {
  final Widget child;
  const _CenteredOnWide({required this.child});

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final w = mq.size.width;
    if (w <= kMaxContentWidth + 40) return child;
    final side = (w - kMaxContentWidth) / 2;
    // Les marges latérales sont retirées du MediaQuery : les écrans enfants
    // voient une largeur de téléphone.
    return ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: side),
        child: MediaQuery(
          data: mq.copyWith(
            size: Size(kMaxContentWidth, mq.size.height),
            padding: mq.padding.copyWith(
                left: math.max(0, mq.padding.left - side),
                right: math.max(0, mq.padding.right - side)),
            viewPadding: mq.viewPadding.copyWith(
                left: math.max(0, mq.viewPadding.left - side),
                right: math.max(0, mq.viewPadding.right - side)),
          ),
          child: ClipRect(child: child),
        ),
      ),
    );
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
