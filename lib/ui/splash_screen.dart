import 'dart:async';
import 'dart:math' as math;

import 'package:caraudit/auth/auth_service.dart';
import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/helpers/navigator.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/report/account_store.dart';
import 'package:caraudit/ui/widgets/ca_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'login_screen.dart';
import 'main/main_screen.dart';

/// Écran de démarrage animé « Nuit du Sahara » :
/// la loupe du logo se dessine (0–0,6 s), le logo s'illumine (1,22 s, sur
/// la résolution du jingle), puis le nom et la devise apparaissent.
/// Touchez l'écran pour passer.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  /// Durée totale avant la redirection automatique.
  static const total = Duration(milliseconds: 3000);

  /// Pour les captures : fige l'animation à cet instant (secondes).
  static double? debugFreezeAt;

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  static const _channel = MethodChannel('caraudit/safety');
  late final AnimationController _c =
      AnimationController(vsync: this, duration: SplashScreen.total);
  bool _left = false;

  @override
  void initState() {
    super.initState();
    final freeze = SplashScreen.debugFreezeAt;
    if (freeze != null) {
      _c.value = freeze / (SplashScreen.total.inMilliseconds / 1000);
      return;
    }
    _playJingle();
    _c.forward().whenComplete(_leave);
  }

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

  /// Progression 0..1 d'une étape [from, to] en secondes.
  double _seg(double t, double from, double to, [Curve curve = Curves.easeOut]) =>
      curve.transform(((t - from) / (to - from)).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    return Scaffold(
      backgroundColor: CaTheme.night,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _leave,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final t = _c.value * SplashScreen.total.inMilliseconds / 1000;
            final draw = _seg(t, 0, .6, Curves.easeInOutCubic);
            final pop = t < 1.22
                ? 1.0
                : 1 + .14 * math.sin(math.pi * _seg(t, 1.22, 1.72, Curves.linear));
            final glow = t < 1.22 ? 0.0 : (1 - _seg(t, 1.5, 2.6) * .6) * _seg(t, 1.22, 1.45);
            final pattern = _seg(t, 0, 2.8);
            const word = 'CARAUDIT365';
            return Stack(fit: StackFit.expand, children: [
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                      center: Alignment(0, -.2),
                      radius: .9,
                      colors: [Color(0xFF243257), CaTheme.night]),
                ),
              ),
              Opacity(
                opacity: pattern,
                child: Transform.scale(
                    scale: 1.15 - .15 * pattern,
                    child: const KhatamPattern(opacity: .13)),
              ),
              Align(
                alignment: const Alignment(0, -.18),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  SizedBox(
                    width: 220,
                    height: 220,
                    child: Stack(alignment: Alignment.center, children: [
                      Opacity(
                        opacity: glow.clamp(0.0, 1.0),
                        child: Transform.scale(
                          scale: .6 + .5 * _seg(t, 1.22, 2.4),
                          child: const DecoratedBox(
                            decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                    colors: [Color(0x88FFD21F), Color(0x00FFD21F)])),
                            child: SizedBox.expand(),
                          ),
                        ),
                      ),
                      Transform.scale(
                        scale: pop,
                        child: ShaderMask(
                          blendMode: BlendMode.dstIn,
                          shaderCallback: (r) => SweepGradient(
                            transform: const GradientRotation(math.pi * 3 / 4),
                            colors: const [Colors.white, Colors.white, Colors.transparent, Colors.transparent],
                            stops: [0, draw, draw, 1],
                          ).createShader(r),
                          child: Image.asset('assets/images/logo_emblem.png', width: 132),
                        ),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 6),
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      for (var i = 0; i < word.length; i++)
                        Builder(builder: (_) {
                          final a = _seg(t, 1.3 + i * .045, 1.65 + i * .045);
                          return Opacity(
                            opacity: a,
                            child: Transform.translate(
                              offset: Offset(0, 14 * (1 - a)),
                              child: Text(word[i],
                                  style: TextStyle(
                                      fontFamily: 'ReadexPro',
                                      fontSize: 33,
                                      letterSpacing: 4,
                                      color: i < 3 ? CaTheme.yellow : CaTheme.sand,
                                      fontWeight: i < 3 ? FontWeight.w700 : FontWeight.w300)),
                            ),
                          );
                        }),
                    ]),
                  ),
                  const SizedBox(height: 12),
                  _Fade(
                    v: _seg(t, 1.9, 2.4),
                    child: const Text('تحقّق قبل ما تشري',
                        textDirection: TextDirection.rtl,
                        style: TextStyle(
                            fontFamily: 'ReadexPro', fontSize: 21, color: CaTheme.sand)),
                  ),
                  const SizedBox(height: 4),
                  if (lang != 'ar')
                    _Fade(
                      v: _seg(t, 2.1, 2.6),
                      child: Text(context.tr("Vérifie avant d'acheter"),
                          style: const TextStyle(
                              fontFamily: 'ReadexPro', fontSize: 14, color: Color(0xFF9AA3B8))),
                    ),
                ]),
              ),
            ]);
          },
        ),
      ),
    );
  }
}

class _Fade extends StatelessWidget {
  final double v;
  final Widget child;
  const _Fade({required this.v, required this.child});

  @override
  Widget build(BuildContext context) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, 12 * (1 - v)), child: child),
      );
}
