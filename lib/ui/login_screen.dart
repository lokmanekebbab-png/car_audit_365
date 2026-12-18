import 'package:caraudit/auth/auth_service.dart';
import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/ui/account/legal_screen.dart';
import 'package:caraudit/ui/account/legal_texts.dart';
import 'package:caraudit/ui/email_auth_screen.dart';
import 'package:caraudit/ui/main/main_screen.dart';
import 'package:flutter/gestures.dart';
import 'package:caraudit/ui/widgets/ca_widgets.dart';
import 'package:caraudit/ui/widgets/responsive.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Connexion : compte Google, e-mail (Firebase) ou sans compte.
class LoginScreen extends ConsumerStatefulWidget implements WebWideScreen {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  bool _busy = false;

  void _goHome() => Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const MainScreen()), (_) => false);

  Future<void> _google() async {
    setState(() => _busy = true);
    try {
      await ref.read(authServiceProvider).signInWithGoogle();
      await GuestMode.set(false);
      if (mounted) _goHome();
    } on AuthException catch (e) {
      if (!mounted || e.reason == AuthFailure.cancelled) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(context.tr(switch (e.reason) {
        AuthFailure.network => 'Pas de connexion Internet. Réessaie.',
        AuthFailure.notConfigured =>
          'La connexion Google n\'est pas encore activée sur cette version.',
        _ => 'Connexion Google impossible. Réessaie plus tard.',
      }))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _apple() async {
    setState(() => _busy = true);
    try {
      await ref.read(authServiceProvider).signInWithApple();
      await GuestMode.set(false);
      if (mounted) _goHome();
    } on AuthException catch (e) {
      if (!mounted || e.reason == AuthFailure.cancelled) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(context.tr(switch (e.reason) {
        AuthFailure.network => 'Pas de connexion Internet. Réessaie.',
        AuthFailure.notConfigured =>
          'La connexion Apple n\'est pas encore activée sur cette version.',
        _ => 'Connexion Apple impossible. Réessaie plus tard.',
      }))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _guest() async {
    await GuestMode.set(true);
    if (mounted) _goHome();
  }

  @override
  Widget build(BuildContext context) {
    void legal(LegalDocKind k) => Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => LegalScreen(kind: k)));
    final link = TextStyle(
        color: context.cs.onSurface,
        fontWeight: FontWeight.w600,
        decoration: TextDecoration.underline);
    final form = SafeArea(
      child: ScrollFill(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Spacer(flex: 2),
            Center(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24)),
                child: Image.asset('assets/images/logo_caraudit365.png',
                    height: MediaQuery.sizeOf(context).height < 640 ? 80 : 120),
              ),
            ),
            const SizedBox(height: 28),
            Text(context.tr('Bienvenue sur CarAudit365'),
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text(
                context.tr(
                    "Vérifie l'historique d'une voiture avant de l'acheter : kilométrage, dommages, vol et plus."),
                textAlign: TextAlign.center,
                style: TextStyle(color: context.muted, height: 1.4)),
            const Spacer(flex: 3),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 54),
              child: OutlinedButton(
                key: const Key('google-sign-in'),
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF1F1F1F),
                  side: const BorderSide(color: Color(0xFFDADCE0)),
                ),
                onPressed: _busy ? null : _google,
                child: _busy
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5))
                    : Row(mainAxisSize: MainAxisSize.min, children: [
                        const _GoogleG(size: 22),
                        const SizedBox(width: 12),
                        Flexible(
                          child: Text(context.tr('Continuer avec Google'),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF1F1F1F))),
                        ),
                      ]),
              ),
            ),
            const SizedBox(height: 10),
            // Bouton Apple selon les règles d'Apple : noir, logo blanc.
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 54),
              child: FilledButton.icon(
                key: const Key('apple-sign-in'),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.black,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: _busy ? null : _apple,
                icon: const Icon(Icons.apple, size: 26),
                label: Text(context.tr('Continuer avec Apple'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
              ),
            ),
            const SizedBox(height: 10),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 54),
              child: OutlinedButton.icon(
                key: const Key('email-sign-in'),
                onPressed: _busy
                    ? null
                    : () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => const EmailAuthScreen())),
                icon: const Icon(Icons.mail_outline),
                label: Text(context.tr('Continuer avec un e-mail'),
                    style: const TextStyle(fontWeight: FontWeight.w600)),
              ),
            ),
            const SizedBox(height: 6),
            TextButton(
              key: const Key('guest'),
              onPressed: _busy ? null : _guest,
              child: Text(context.tr('Continuer sans compte')),
            ),
            const SizedBox(height: 12),
            Text.rich(
              TextSpan(
                  style: TextStyle(color: context.muted, fontSize: 12.5),
                  children: [
                    TextSpan(
                        text: context.tr('En continuant, tu acceptes les ')),
                    TextSpan(
                        text: context.tr("Conditions générales d'utilisation"),
                        style: link,
                        recognizer: TapGestureRecognizer()
                          ..onTap = () => legal(LegalDocKind.terms)),
                    TextSpan(text: context.tr(' et la ')),
                    TextSpan(
                        text: context.tr('Politique de confidentialité'),
                        style: link,
                        recognizer: TapGestureRecognizer()
                          ..onTap = () => legal(LegalDocKind.privacy)),
                    const TextSpan(text: '.'),
                  ]),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
    if (!isWideWeb(context)) return Scaffold(body: form);
    // Site web sur ordinateur ou tablette : présentation à gauche,
    // connexion à droite.
    return Scaffold(
      body: Row(children: [
        const Expanded(child: _WideIntro()),
        SizedBox(
          width: MediaQuery.sizeOf(context).width >= 1200 ? 520 : 440,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 820),
              child: form,
            ),
          ),
        ),
      ]),
    );
  }
}

/// Panneau de gauche de la connexion sur grand écran (charte Radar).
class _WideIntro extends StatelessWidget {
  const _WideIntro();

  @override
  Widget build(BuildContext context) {
    Widget point(IconData icon, String text) => Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: Row(children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                  color: CaTheme.yellow.withValues(alpha: .14),
                  borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: CaTheme.yellow, size: 22),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(context.tr(text),
                  style: const TextStyle(
                      color: Colors.white, fontSize: 16.5, height: 1.35)),
            ),
          ]),
        );
    return ColoredBox(
      color: const Color(0xFF0B0B0B),
      child: Theme(
        data: CaTheme.dark(),
        child: RadarBackdrop(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(56),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CaLogoTitle(height: 38),
                      const SizedBox(height: 40),
                      Text(
                          context.tr(
                              "Vérifie l'historique d'une voiture avant de l'acheter."),
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 40,
                              height: 1.12,
                              fontWeight: FontWeight.w800)),
                      const SizedBox(height: 36),
                      point(Icons.speed,
                          'Kilométrage, accidents, vol et rappels en un rapport.'),
                      point(Icons.build_outlined,
                          "Carnet d'entretien et diagnostic de panne par IA."),
                      point(Icons.storefront_outlined,
                          'Marketplace de voitures et de pièces vérifiées.'),
                    ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// « G » de Google aux quatre couleurs.
class _GoogleG extends StatelessWidget {
  final double size;
  const _GoogleG({required this.size});

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _GPainter());
}

class _GPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width * .2;
    final r = Rect.fromLTWH(w / 2, w / 2, s.width - w, s.height - w);
    Paint p(int c) => Paint()
      ..color = Color(c)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w;
    const deg = 3.1415926535 / 180;
    canvas.drawArc(r, -40 * deg, -100 * deg, false, p(0xFFEA4335)); // rouge
    canvas.drawArc(r, -140 * deg, -90 * deg, false, p(0xFFFBBC05)); // jaune
    canvas.drawArc(r, 130 * deg, -85 * deg, false, p(0xFF34A853)); // vert
    canvas.drawArc(r, 45 * deg, -45 * deg, false, p(0xFF4285F4)); // bleu
    canvas.drawLine(
        Offset(s.width / 2, s.height / 2),
        Offset(s.width - w / 2, s.height / 2),
        p(0xFF4285F4)..strokeCap = StrokeCap.butt);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
