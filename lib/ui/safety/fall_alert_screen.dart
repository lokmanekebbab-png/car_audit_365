import 'dart:async';

import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/safety/safety_service.dart';
import 'package:caraudit/safety/sos.dart';
import 'package:caraudit/ui/safety/incident_screen.dart';
import 'package:caraudit/ui/widgets/responsive.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// « Tout va bien ? » après une chute ou un choc. Sans réponse à la fin du
/// compte à rebours, l'écran de signalement s'ouvre avec les secours et,
/// si un contact d'urgence est enregistré, l'alerte SMS lui est envoyée.
class FallAlertScreen extends ConsumerStatefulWidget {
  final int seconds;

  /// Simulation (bouton « Tester l'alerte ») : SMS marqué TEST.
  final bool test;
  const FallAlertScreen({super.key, this.seconds = 30, this.test = false});

  @override
  ConsumerState<FallAlertScreen> createState() => _FallAlertScreenState();
}

class _FallAlertScreenState extends ConsumerState<FallAlertScreen> {
  late int _left = widget.seconds;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    HapticFeedback.heavyImpact();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (_left <= 1) {
        t.cancel();
        _needHelp();
        return;
      }
      setState(() => _left--);
      HapticFeedback.vibrate();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _needHelp() {
    _timer?.cancel();
    SystemSound.play(SystemSoundType.alert);
    final contact = ref.read(emergencyContactProvider);
    final sos = ref.read(sosServiceProvider);
    Navigator.of(context).pushReplacement(MaterialPageRoute(
        builder: (_) => IncidentScreen(
            initialType: IncidentType.accident,
            afterFall: true,
            sosContact: contact,
            sosService: sos,
            sosTest: widget.test)));
  }

  @override
  Widget build(BuildContext context) {
    final contact = ref.watch(emergencyContactProvider);
    return Scaffold(
      backgroundColor: CaTheme.ink,
      body: SafeArea(
        child: ScrollFill(
          padding: const EdgeInsets.all(24),
          child: Column(children: [
            if (widget.test)
              Container(
                key: const Key('fall-test'),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(20)),
                child: Text(context.tr('SIMULATION'),
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w800)),
              ),
            const Spacer(),
            const Icon(Icons.warning_rounded, color: CaTheme.yellow, size: 72),
            const SizedBox(height: 16),
            Text(context.tr('Tout va bien ?'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            Text(
                context.tr(
                    'Ton téléphone a détecté une chute ou un choc violent.'),
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 16)),
            const SizedBox(height: 28),
            Container(
              width: 120,
              height: 120,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: CaTheme.yellow, width: 4),
                  boxShadow: [
                    BoxShadow(
                        color: CaTheme.yellow.withValues(alpha: .35),
                        blurRadius: 30)
                  ]),
              child: Text('$_left',
                  key: const Key('fall-countdown'),
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 44,
                      fontWeight: FontWeight.w800)),
            ),
            const SizedBox(height: 12),
            Text(
                contact == null
                    ? context.tr(
                        "Sans réponse, l'écran d'appel des secours s'ouvrira.")
                    : context.tr(
                        contact.photos
                            ? 'Sans réponse, {name} recevra un SMS avec ta position et les photos des caméras avant et arrière.'
                            : 'Sans réponse, {name} recevra un SMS avec ta position.',
                        {'name': contact.name}),
                key: const Key('fall-hint'),
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70)),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                    backgroundColor: CaTheme.yellow,
                    foregroundColor: CaTheme.ink),
                onPressed: _needHelp,
                child: Text(context.tr("J'ai besoin d'aide")),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white, width: 2)),
                onPressed: () => Navigator.of(context).pop(),
                child: Text(context.tr('Je vais bien')),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
