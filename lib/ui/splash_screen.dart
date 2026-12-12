import 'dart:math' as math;

import 'package:caraudit/auth/auth_service.dart';
import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/helpers/navigator.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/report/account_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'login_screen.dart';
import 'main/main_screen.dart';

/// Écran de démarrage « Radar » : fond noir, grille de points en
/// perspective, une onde jaune part du logo à chaque note de piano
/// (0,10 / 0,40 / 0,70 / 0,95 s) et l'accord final (1,22 s) illumine le logo.
/// Touchez l'écran pour passer.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  static const total = Duration(milliseconds: 3000);

  /// Instants des notes du jingle (secondes) et de l'accord final.
  static const notes = [0.10, 0.40, 0.70, 0.95];
  static const chord = 1.22;

  /// Pour les captures : fige l'animation à cet instant (secondes).
  static double? debugFreezeAt;

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  static const _channel = MethodChannel('caraudit/safety');
  static const _bg = Color(0xFF0A0A0A);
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
    _playJingle();
    _c.forward().whenComplete(_leave);
  }

  double get _secs => SplashScreen.total.inMilliseconds / 1000;

  Future<void> _playJingle() async {
    try {
      final p = await SharedPreferences.getInstance();
      if (p.getBool(AccountNotifier.kStartupSoundPref) ?? true) {
        await _channel.invokeMethod('jingle');
      }
    } catch (_) {
      // Pas de son (tests, autre plateforme) : l'animation continue.
    }
  }

  /// Connecté avec Google ou « sans compte » → accueil ; sinon connexion.
  Future<void> _leave() async {
    if (_left || !mounted) return;
    _left = true;
    final signedIn = ref.read(authServiceProvider).currentUser != null;
    final guest = await GuestMode.get();
    if (!mounted) return;
    AppNavigator.fadeInPushReplacement(
        context, signedIn || guest ? const MainScreen() : const LoginScreen());
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  static double _seg(double t, double from, double to,
          [Curve curve = Curves.easeOut]) =>
      curve.transform(((t - from) / (to - from)).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    const word = 'CARAUDIT365';
    return Scaffold(
      backgroundColor: _bg,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _leave,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final t = _c.value * _secs;
            const chord = SplashScreen.chord;
            final draw = _seg(t, .10, 1.10, Curves.easeInOutCubic);
            final pop = t < chord
                ? 1.0
                : 1 +
                    .12 *
                        math.sin(math.pi *
                            _seg(t, chord, chord + .5, Curves.linear));
            return LayoutBuilder(builder: (context, box) {
              final center = Offset(box.maxWidth / 2, box.maxHeight * .40);
              return Stack(fit: StackFit.expand, children: [
                Opacity(
                  opacity: _seg(t, 0, .6),
                  child: CustomPaint(painter: _DotGridPainter(t, center)),
                ),
                CustomPaint(painter: _RadarPainter(t, center)),
                Positioned(
                  left: 0,
                  right: 0,
                  top: center.dy - 65,
                  child: Column(children: [
                    Transform.scale(
                      scale: pop,
                      child: ShaderMask(
                        blendMode: BlendMode.dstIn,
                        shaderCallback: (r) => SweepGradient(
                          transform: const GradientRotation(math.pi * 3 / 4),
                          colors: const [
                            Colors.white,
                            Colors.white,
                            Colors.transparent,
                            Colors.transparent
                          ],
                          stops: [0, draw, draw, 1],
                        ).createShader(r),
                        child: Image.asset('assets/images/logo_emblem.png',
                            width: 130),
                      ),
                    ),
                    const SizedBox(height: 36),
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        for (var i = 0; i < word.length; i++)
                          Builder(builder: (_) {
                            final a = _seg(t, 1.35 + i * .05, 1.75 + i * .05);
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
                                            : Colors.white,
                                        fontWeight: i < 3
                                            ? FontWeight.w700
                                            : FontWeight.w300)),
                              ),
                            );
                          }),
                      ]),
                    ),
                    const SizedBox(height: 12),
                    Opacity(
                      opacity: _seg(t, 2.0, 2.6),
                      child: Text(context.tr("Vérifie avant d'acheter"),
                          style: const TextStyle(
                              color: Color(0xFFBDBDBD),
                              fontSize: 14,
                              letterSpacing: 1)),
                    ),
                    const SizedBox(height: 70),
                    Transform.scale(
                      scaleX: _seg(t, 1.6, 2.5),
                      child: Container(
                        height: 1,
                        decoration: const BoxDecoration(
                            gradient: LinearGradient(colors: [
                          Color(0x00FFD21F),
                          CaTheme.yellow,
                          Color(0x00FFD21F)
                        ])),
                      ),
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

/// Ondes jaunes (une par note) + halo sur l'accord final.
class _RadarPainter extends CustomPainter {
  final double t;
  final Offset c;
  _RadarPainter(this.t, this.c);

  @override
  void paint(Canvas canvas, Size size) {
    const chord = SplashScreen.chord;
    if (t > chord) {
      final f = ((t - chord) / 1.4).clamp(0.0, 1.0);
      final o = f < .2 ? f / .2 : 1 - .65 * ((f - .2) / .8);
      canvas.drawCircle(
          c,
          size.width * .9,
          Paint()
            ..shader = RadialGradient(colors: [
              const Color(0xFFFFD21F).withOpacity(.33 * o),
              const Color(0x00FFD21F)
            ], stops: const [
              0,
              .6
            ]).createShader(
                Rect.fromCircle(center: c, radius: size.width * .9)));
    }
    void ring(double start, double dur, double width) {
      if (t < start) return;
      final p = ((t - start) / dur).clamp(0.0, 1.0);
      if (p >= 1) return;
      final r = 5 + 375 * Curves.easeOutCubic.transform(p);
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..color = const Color(0xFFFFD21F).withOpacity(.9 * (1 - p));
      canvas.drawCircle(
          c,
          r,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = width * 6
            ..color = const Color(0xFFFFD21F).withOpacity(.12 * (1 - p))
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));
      canvas.drawCircle(c, r, paint);
    }

    for (final n in SplashScreen.notes) {
      ring(n, 1.6, 1.5);
    }
    ring(chord, 1.8, 2.5);
  }

  @override
  bool shouldRepaint(_RadarPainter old) => old.t != t;
}

/// Grille de points en perspective qui avance doucement.
class _DotGridPainter extends CustomPainter {
  final double t;
  final Offset c;
  _DotGridPainter(this.t, this.c);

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
      dot.color = Colors.white.withOpacity(.20 * fade);
      final rad = .6 + 1.0 * (1 - depth);
      for (var x = c.dx % spacing; x < size.width; x += spacing) {
        canvas.drawCircle(Offset(x, y), rad, dot);
      }
    }
  }

  @override
  bool shouldRepaint(_DotGridPainter old) => old.t != t;
}
