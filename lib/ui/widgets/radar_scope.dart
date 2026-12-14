import 'dart:math' as math;

import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/ui/widgets/ca_widgets.dart';
import 'package:flutter/material.dart';

/// Effet sonore radar joué quand l'utilisateur lance une recherche.
/// Supprimé le 2026-12-13 : la recherche est silencieuse.
class SearchSound {
  SearchSound._();

  /// Désactivé dans les tests (captures d'écran).
  static bool enabled = true;

  /// Son supprimé à la demande de Luka (2026-12-13) : ne joue plus rien.
  static Future<void> play() async {}
}

/// Cadran radar : cercles, croix, faisceau et échos, logo au centre.
/// [sweep] = angle du faisceau en tours (0..1).
class RadarScope extends StatelessWidget {
  final double size;
  final double sweep;
  final bool showLogo;
  const RadarScope(
      {super.key, this.size = 210, this.sweep = .9, this.showLogo = true});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: Stack(alignment: Alignment.center, children: [
          CustomPaint(
              size: Size.square(size),
              painter: _ScopePainter(sweep, context.isDark)),
          if (showLogo)
            Image.asset('assets/images/logo_emblem.png', width: size * .21),
        ]),
      );
}

class _ScopePainter extends CustomPainter {
  final double sweep;
  final bool dark;
  _ScopePainter(this.sweep, this.dark);

  static const _blips = [
    (.13, .78, CaTheme.yellow),
    (.42, .55, CaTheme.success),
    (.63, .80, CaTheme.yellow),
    (.86, .45, CaTheme.yellow),
  ];

  @override
  void paint(Canvas canvas, Size s) {
    final c = s.center(Offset.zero);
    final r = s.width / 2;
    const y = CaTheme.yellow;
    canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(colors: [
            y.withOpacity(dark ? .16 : .22),
            y.withOpacity(0),
          ]).createShader(Rect.fromCircle(center: c, radius: r)));
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color =
          (dark ? y : const Color(0xFF8A6D00)).withOpacity(dark ? .35 : .45);
    for (final f in [.97, .68, .39]) {
      canvas.drawCircle(c, r * f, ring);
    }
    canvas.drawLine(Offset(c.dx - r, c.dy), Offset(c.dx + r, c.dy), ring);
    canvas.drawLine(Offset(c.dx, c.dy - r), Offset(c.dx, c.dy + r), ring);

    // Faisceau : secteur dégradé qui se termine sur l'angle [sweep].
    final end = sweep * 2 * math.pi - math.pi / 2;
    const span = math.pi / 2.6;
    final rect = Rect.fromCircle(center: c, radius: r * .97);
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(end - span);
    canvas.translate(-c.dx, -c.dy);
    canvas.drawArc(
        rect,
        0,
        span,
        true,
        Paint()
          ..shader = SweepGradient(
            center: Alignment.center,
            startAngle: 0,
            endAngle: span,
            colors: [y.withOpacity(0), y.withOpacity(dark ? .5 : .9)],
          ).createShader(rect));
    canvas.restore();
    canvas.drawLine(
        c,
        c + Offset(math.cos(end), math.sin(end)) * r * .97,
        Paint()
          ..color = dark ? y : const Color(0xFFE0A800)
          ..strokeWidth = 1.8);

    // Échos : visibles après le passage du faisceau, puis s'estompent.
    for (final (a, d, col) in _blips) {
      final since = (sweep - a) % 1.0;
      final alpha = (1 - since * 1.4).clamp(.25, 1.0);
      final ang = a * 2 * math.pi - math.pi / 2;
      final p = c + Offset(math.cos(ang), math.sin(ang)) * r * d;
      canvas.drawCircle(
          p,
          7,
          Paint()
            ..color = col.withOpacity(.35 * alpha)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
      canvas.drawCircle(p, 3.6, Paint()..color = col.withOpacity(alpha));
    }
  }

  @override
  bool shouldRepaint(_ScopePainter old) =>
      old.sweep != sweep || old.dark != dark;
}

/// Écran de recherche : le radar tourne, les bases interrogées défilent
/// et le son radar est joué une fois au début.
class RadarScanView extends StatefulWidget {
  final String? vin;
  final String? title;

  /// Fige l'animation (captures d'écran).
  static double? debugFreezeAt;

  const RadarScanView({super.key, this.vin, this.title});

  @override
  State<RadarScanView> createState() => _RadarScanViewState();
}

class _RadarScanViewState extends State<RadarScanView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 2));

  static const _steps = [
    'Décodage du VIN',
    'Bases internationales',
    'Contrôle de vol',
    'Kilométrage et rappels',
  ];

  @override
  void initState() {
    super.initState();
    final f = RadarScanView.debugFreezeAt;
    if (f != null) {
      _c.value = f % 1;
    } else {
      SearchSound.play();
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RadarBackdrop(
        child: Center(
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              final turns = (RadarScanView.debugFreezeAt ?? 0) +
                  (_c.lastElapsedDuration?.inMilliseconds ?? 0) / 2000;
              final step = turns.floor().clamp(0, _steps.length - 1);
              // Petit écran ou paysage : radar réduit, et la liste défile.
              final h = MediaQuery.sizeOf(context).height;
              return SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    RadarScope(
                        size: (h * .32).clamp(120.0, 230.0), sweep: _c.value),
                    const SizedBox(height: 26),
                    RadarLabel(context.tr('Scan en cours'),
                        color: context.isDark ? CaTheme.yellow : CaTheme.ink),
                    const SizedBox(height: 8),
                    Text(widget.title ?? context.tr('Recherche du véhicule'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontSize: 22, fontWeight: FontWeight.w700)),
                    if (widget.vin != null) ...[
                      const SizedBox(height: 6),
                      Text(widget.vin!,
                          style: CaTheme.mono(
                              size: 14,
                              letterSpacing: 2,
                              color: context.muted)),
                    ],
                    const SizedBox(height: 22),
                    for (var i = 0; i < _steps.length; i++)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: SizedBox(
                          width: 250,
                          child: Row(children: [
                            GlowDot(
                                i < step
                                    ? CaTheme.success
                                    : i == step
                                        ? CaTheme.yellow
                                        : context.cs.outline,
                                size: 7),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(context.tr(_steps[i]),
                                  style: CaTheme.mono(
                                      size: 12.5,
                                      color: i <= step
                                          ? context.cs.onSurface
                                          : context.muted)),
                            ),
                            Text(
                                i < step
                                    ? 'OK'
                                    : i == step
                                        ? '…'
                                        : '',
                                style: CaTheme.mono(
                                    size: 12,
                                    weight: FontWeight.w700,
                                    color: i < step
                                        ? CaTheme.success
                                        : context.muted)),
                          ]),
                        ),
                      ),
                  ]));
            },
          ),
        ),
      );
}
