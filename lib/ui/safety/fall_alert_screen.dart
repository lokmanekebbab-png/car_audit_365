import 'dart:async';

import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/safety/safety_service.dart';
import 'package:caraudit/ui/safety/incident_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// « Tout va bien ? » après une chute ou un choc. Sans réponse à la fin du
/// compte à rebours, l'écran de signalement s'ouvre avec les secours.
class FallAlertScreen extends StatefulWidget {
  final int seconds;
  const FallAlertScreen({super.key, this.seconds = 30});

  @override
  State<FallAlertScreen> createState() => _FallAlertScreenState();
}

class _FallAlertScreenState extends State<FallAlertScreen> {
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
    Navigator.of(context).pushReplacement(MaterialPageRoute(
        builder: (_) => const IncidentScreen(
            initialType: IncidentType.accident, afterFall: true)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CaTheme.danger,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(children: [
            const Spacer(),
            const Icon(Icons.warning_rounded, color: Colors.white, size: 72),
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
                  border: Border.all(color: Colors.white, width: 4)),
              child: Text('$_left',
                  key: const Key('fall-countdown'),
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 44,
                      fontWeight: FontWeight.w800)),
            ),
            const SizedBox(height: 12),
            Text(
                context
                    .tr("Sans réponse, l'écran d'appel des secours s'ouvrira."),
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70)),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: CaTheme.danger),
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
