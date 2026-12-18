import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:async';
import 'package:caraudit/helpers/crash_guard.dart';
import 'dart:math' as math;

import 'package:caraudit/auth/auth_service.dart';
import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/helpers/navigator.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/ui/widgets/responsive.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'guide/guide_screen.dart';
import 'login_screen.dart';
import 'main/main_screen.dart';

/// Écran de démarrage « Radar » : un faisceau balaie l'écran radar autour
/// du logo, chaque écho détecté (VIN, kilométrage, accidents, vol…)
/// s'allume avec un bip, une onde part à chaque ping sonar (0,10 et 1,50 s)
/// et le verrouillage « cible acquise » (1,55 s) illumine le logo.
/// Touchez l'écran pour passer.
class SplashScreen extends ConsumerStatefulWidget implements WebWideScreen {
  const SplashScreen({super.key});

  static const total = Duration(milliseconds: 3000);

  /// Instants des pings sonar (secondes) et du verrouillage final.
  static const notes = [0.10, 1.50];
  static const chord = 1.55;

  /// Début et durée d'un tour du faisceau radar (sens horaire, depuis midi).
  static const sweepStart = 0.10;
  static const sweepTurn = 1.4;

  /// Angle du faisceau (radians, 0 = midi) à l'instant [t].
  static double beamAngle(double t) =>
      2 * math.pi * ((t - sweepStart) / sweepTurn);

  /// Échos détectés : (libellé, angle depuis midi, distance 0..1).
  static const blips = [
    ('VIN', .55, .62),
    ('Kilométrage', 1.35, .86),
    ('Accidents', 2.2, .70),
    ('Vol', 2.85, .90),
    ('Entretien', 3.7, .66),
    ('Rappels', 4.5, .88),
    ('Photos', 5.4, .72),
  ];

  /// Pour les captures : fige l'animation à cet instant (secondes).
  static double? debugFreezeAt;

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  static const _bg = Color(0xFF0A0A0A);
  static const _bgLight = Color(0xFFF4F3EE);
  late final AnimationController _c =
      AnimationController(vsync: this, duration: SplashScreen.total);
  bool _left = false;

  @override
  void initState() {
    super.initState();
    final freeze = SplashScreen.debugFreezeAt;
    if (freeze != null) {
      _c.value = freeze / _secs;
      return;
    }
    _c.forward().whenComplete(_leave);
    // Filet de sécurité : si l'animation est suspendue (appli mise en
    // arrière-plan, animations désactivées…), on quitte quand même l'écran.
    _failsafe = Timer(SplashScreen.total + const Duration(seconds: 2), _leave);
  }

  Timer? _failsafe;

  double get _secs => SplashScreen.total.inMilliseconds / 1000;

  /// Connecté avec Google ou « sans compte » → accueil ; sinon connexion.
  Future<void> _leave() async {
    if (_left || !mounted) return;
    _left = true;
    _failsafe?.cancel();
    var signedIn = false;
    try {
      signedIn = ref.read(authServiceProvider).currentUser != null;
    } catch (e, s) {
      CrashGuard.record(e, s);
    }
    final guest = await CrashGuard.safe(GuestMode.get, false,
        max: const Duration(seconds: 3));
    final seen = await CrashGuard.safe(GuideSeen.get, true,
        max: const Duration(seconds: 3));
    if (!mounted) return;
    // Site web : pas de page de connexion ni de guide à l'arrivée (on peut
    // se connecter ensuite depuis Profil).
    // Bouton « Se connecter » du site : /app/?login=1.
    final webLogin = kIsWeb && Uri.base.queryParameters['login'] == '1';
    final webScan = kIsWeb &&
        (Uri.base.queryParameters.containsKey('vin') ||
            Uri.base.queryParameters.containsKey('plate'));
    final Widget next = signedIn || (!webLogin && (guest || kIsWeb))
        ? MainScreen(initialTab: webScan ? MainTab.verify : MainTab.home)
        : const LoginScreen();
    // Premier lancement : guide d'utilisation (avec « Passer »).
    AppNavigator.fadeInPushReplacement(context,
        seen || kIsWeb ? next : GuideScreen(firstRun: true, next: next));
  }

  @override
  void dispose() {
    _failsafe?.cancel();
    _c.dispose();
    super.dispose();
  }

  /// Secondes écoulées depuis le premier passage du faisceau sur [ang]
  /// (négatif s'il n'est pas encore passé).
  static double _seen(double t, double ang) =>
      t -
      (SplashScreen.sweepStart + SplashScreen.sweepTurn * ang / (2 * math.pi));

  static double _seg(double t, double from, double to,
          [Curve curve = Curves.easeOut]) =>
      curve.transform(((t - from) / (to - from)).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    const word = 'CARAUDIT365';
    // Site web en thème clair : radar sur fond blanc cassé.
    final light = kIsWeb && Theme.of(context).brightness == Brightness.light;
    return Scaffold(
      backgroundColor: light ? _bgLight : _bg,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _leave,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final t = _c.value * _secs;
            const chord = SplashScreen.chord;
            final draw =
                ((t - SplashScreen.sweepStart) / SplashScreen.sweepTurn)
                    .clamp(0.0, 1.0);
            final pop = t < chord
                ? 1.0
                : 1 +
                    .12 *
                        math.sin(math.pi *
                            _seg(t, chord, chord + .5, Curves.linear));
            return LayoutBuilder(builder: (context, box) {
              final center = Offset(box.maxWidth / 2, box.maxHeight * .38);
              final radius = math.min(
                  box.maxWidth * .37, math.max(160.0, box.maxHeight * .24));
              return Stack(fit: StackFit.expand, children: [
                Opacity(
                  opacity: _seg(t, 0, .6),
                  child:
                      CustomPaint(painter: _DotGridPainter(t, center, light)),
                ),
                CustomPaint(painter: _RadarPainter(t, center, radius, light)),
                for (final (label, ang, dist) in SplashScreen.blips)
                  Builder(builder: (_) {
                    final seen = _seen(t, ang);
                    if (seen < 0) return const SizedBox.shrink();
                    final a = _seg(seen, 0, .25);
                    final pos = center +
                        Offset(math.sin(ang), -math.cos(ang)) * (radius * dist);
                    return Positioned(
                      left: pos.dx - 60,
                      width: 120,
                      top: pos.dy + 8,
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: Opacity(
                          opacity: a,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 3),
                            decoration: BoxDecoration(
                              color: light
                                  ? const Color(0xF2FFFFFF)
                                  : const Color(0xCC111111),
                              borderRadius: BorderRadius.circular(6),
                              border:
                                  Border.all(color: const Color(0x99FFD21F)),
                            ),
                            child:
                                Row(mainAxisSize: MainAxisSize.min, children: [
                              Text(context.tr(label),
                                  style: TextStyle(
                                      color: light ? CaTheme.ink : Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600)),
                              const SizedBox(width: 4),
                              const Icon(Icons.check,
                                  size: 11, color: CaTheme.yellow),
                            ]),
                          ),
                        ),
                      ),
                    );
                  }),
                Positioned(
                  left: center.dx - 50,
                  top: center.dy - 50,
                  child: Transform.scale(
                    scale: pop,
                    child: ShaderMask(
                      blendMode: BlendMode.dstIn,
                      shaderCallback: (r) => SweepGradient(
                        transform: const GradientRotation(-math.pi / 2),
                        colors: const [
                          Colors.white,
                          Colors.white,
                          Colors.transparent,
                          Colors.transparent
                        ],
                        stops: [0, draw, draw, 1],
                      ).createShader(r),
                      child: Image.asset('assets/images/logo_emblem.png',
                          width: 100),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  top: center.dy + radius + 34,
                  child: Column(children: [
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        for (var i = 0; i < word.length; i++)
                          Builder(builder: (_) {
                            final a = _seg(t, 1.65 + i * .05, 2.05 + i * .05);
                            return Opacity(
                              opacity: a,
                              child: Transform.translate(
                                offset: Offset(0, 14 * (1 - a)),
                                child: Text(word[i],
                                    style: TextStyle(
                                        fontSize: 31,
                                        letterSpacing: 5,
                                        color: i < 3
                                            ? CaTheme.yellow
                                            : light
                                                ? CaTheme.ink
                                                : Colors.white,
                                        fontWeight: i < 3
                                            ? FontWeight.w700
                                            : FontWeight.w300)),
                              ),
                            );
                          }),
                      ]),
                    ),
                    const SizedBox(height: 10),
                    Opacity(
                      opacity: _seg(t, 2.25, 2.75),
                      child: Text(context.tr("Vérifie avant d'acheter"),
                          style: TextStyle(
                              color: light
                                  ? const Color(0xFF6B6B6B)
                                  : const Color(0xFFBDBDBD),
                              fontSize: 14,
                              letterSpacing: 1)),
                    ),
                  ]),
                ),
              ]);
            });
          },
        ),
      ),
    );
  }
}

/// Écran radar : cercles de portée, réticule, faisceau tournant avec
/// traînée, échos qui s'allument au passage, ondes sur chaque note et halo
/// sur l'accord final.
class _RadarPainter extends CustomPainter {
  final double t;
  final Offset c;
  final double radius;
  final bool light;
  _RadarPainter(this.t, this.c, this.radius, this.light);

  // Jaune un peu plus soutenu sur fond clair pour rester lisible.
  Color get _y => light ? const Color(0xFFE9B800) : const Color(0xFFFFD21F);

  @override
  void paint(Canvas canvas, Size size) {
    const chord = SplashScreen.chord;
    final appear = ((t - 0.0) / .5).clamp(0.0, 1.0);
    // Halo de l'accord final.
    if (t > chord) {
      final f = ((t - chord) / 1.4).clamp(0.0, 1.0);
      final o = f < .2 ? f / .2 : 1 - .6 * ((f - .2) / .8);
      canvas.drawCircle(
          c,
          radius * 1.4,
          Paint()
            ..shader = RadialGradient(colors: [
              _y.withOpacity(.28 * o),
              _y.withOpacity(0)
            ], stops: const [
              0,
              .7
            ]).createShader(Rect.fromCircle(center: c, radius: radius * 1.4)));
    }
    // Fond de l'écran radar.
    canvas.drawCircle(
        c,
        radius,
        Paint()
          ..shader = RadialGradient(colors: [
            (light ? const Color(0xFFFFF6D0) : const Color(0xFF16140A))
                .withOpacity(appear),
            (light ? const Color(0xFFF4F3EE) : const Color(0xFF0A0A0A))
                .withOpacity(appear)
          ]).createShader(Rect.fromCircle(center: c, radius: radius)));
    // Cercles de portée + réticule + graduations.
    final grid = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = _y.withOpacity(.22 * appear);
    for (final f in [.25, .5, .75, 1.0]) {
      canvas.drawCircle(c, radius * f, grid);
    }
    canvas.drawCircle(
        c,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = _y.withOpacity(.55 * appear));
    canvas.drawLine(c - Offset(radius, 0), c + Offset(radius, 0), grid);
    canvas.drawLine(c - Offset(0, radius), c + Offset(0, radius), grid);
    for (var i = 0; i < 72; i++) {
      final a = i * math.pi / 36;
      final d = Offset(math.sin(a), -math.cos(a));
      final len = i % 6 == 0 ? 9.0 : 4.0;
      canvas.drawLine(c + d * radius, c + d * (radius - len), grid);
    }
    // Faisceau tournant avec traînée.
    if (t >= SplashScreen.sweepStart) {
      final beam = SplashScreen.beamAngle(t);
      const trail = 1.3; // radians de traînée
      canvas.save();
      canvas.clipPath(
          Path()..addOval(Rect.fromCircle(center: c, radius: radius)));
      final rect = Rect.fromCircle(center: c, radius: radius);
      canvas.drawCircle(
          c,
          radius,
          Paint()
            ..shader = SweepGradient(
              colors: [
                _y.withOpacity(0),
                _y.withOpacity(0),
                _y.withOpacity(.45)
              ],
              stops: [0, 1 - trail / (2 * math.pi), 1],
              transform: GradientRotation(beam - math.pi / 2),
            ).createShader(rect)
            ..blendMode = BlendMode.plus);
      canvas.restore();
      final tip = c + Offset(math.sin(beam), -math.cos(beam)) * radius;
      canvas.drawLine(
          c,
          tip,
          Paint()
            ..strokeWidth = 2
            ..color = _y
            ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 3));
    }
    // Échos.
    for (final (_, ang, dist) in SplashScreen.blips) {
      final since = _SplashScreenState._seen(t, ang);
      if (since < 0) continue;
      final p = c + Offset(math.sin(ang), -math.cos(ang)) * (radius * dist);
      final flash = math.max(0.0, 1 - since / .5);
      final pulse = .75 + .25 * math.sin((since) * 8);
      canvas.drawCircle(
          p,
          10 + 14 * flash,
          Paint()
            ..color = _y.withOpacity(.25 * flash + .08)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
      canvas.drawCircle(p, 4.2, Paint()..color = _y.withOpacity(pulse));
    }
    // Onde à chaque ping sonar.
    void ring(double start, double dur, double width) {
      if (t < start) return;
      final q = ((t - start) / dur).clamp(0.0, 1.0);
      if (q >= 1) return;
      final r = radius * .3 + size.width * Curves.easeOutCubic.transform(q);
      canvas.drawCircle(
          c,
          r,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = width
            ..color = _y.withOpacity(.55 * (1 - q)));
    }

    for (final n in SplashScreen.notes) {
      ring(n, 1.5, 1.2);
    }
    ring(chord, 1.7, 2.2);
  }

  @override
  bool shouldRepaint(_RadarPainter old) => old.t != t || old.light != light;
}

/// Grille de points en perspective qui avance doucement.
class _DotGridPainter extends CustomPainter {
  final double t;
  final Offset c;
  final bool light;
  _DotGridPainter(this.t, this.c, this.light);

  @override
  void paint(Canvas canvas, Size size) {
    const step = 26.0;
    final horizon = c.dy - 40;
    final shift = (t * 26) % step;
    final dot = Paint();
    for (var row = 0; row < 40; row++) {
      final z = row * step + shift; // distance dans le plan
      final depth = 1 / (1 + z / 220);
      final y = horizon + (size.height - horizon) * (1 - depth) + 30;
      if (y > size.height) continue;
      final spacing = step * (2.4 - 1.8 * depth);
      final fade = math.max(0.0, 1 - ((y - c.dy).abs() / (size.height * .55)));
      dot.color = (light ? Colors.black : Colors.white).withOpacity(.20 * fade);
      final rad = .6 + 1.0 * (1 - depth);
      for (var x = c.dx % spacing; x < size.width; x += spacing) {
        canvas.drawCircle(Offset(x, y), rad, dot);
      }
    }
  }

  @override
  bool shouldRepaint(_DotGridPainter old) => old.t != t;
}
