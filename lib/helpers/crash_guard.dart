import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Empêche une erreur imprévue de fermer l'application ou de laisser un
/// écran noir / gris : l'erreur est journalisée et l'écran concerné affiche
/// un message lisible au lieu d'un bloc vide.
class CrashGuard {
  CrashGuard._();

  /// Dernières erreurs (mémoire) : utile pour un futur écran « Signaler un
  /// problème ».
  static final List<String> recent = [];

  static void record(Object error, StackTrace? stack) {
    final line = '${DateTime.now().toIso8601String()} $error';
    recent.add(line);
    if (recent.length > 20) recent.removeAt(0);
    debugPrint('CarAudit365 erreur : $error\n$stack');
  }

  static void install() {
    FlutterError.onError = (details) {
      if (kDebugMode) FlutterError.presentError(details);
      record(details.exception, details.stack);
    };
    // Erreurs asynchrones non attrapées (réseau, plugins…) : l'application
    // continue au lieu de s'arrêter.
    PlatformDispatcher.instance.onError = (error, stack) {
      record(error, stack);
      return true;
    };
    if (!kDebugMode) ErrorWidget.builder = (_) => const _ErrorPanel();
  }

  /// Attend [future] au plus [max] ; en cas d'échec ou de délai, [fallback].
  static Future<T> safe<T>(Future<T> Function() run, T fallback,
      {Duration max = const Duration(seconds: 8)}) async {
    try {
      return await run().timeout(max);
    } catch (e, s) {
      record(e, s);
      return fallback;
    }
  }
}

/// Remplace le bloc gris de Flutter en production. N'utilise ni thème ni
/// MediaQuery : il peut s'afficher n'importe où dans l'arbre.
class _ErrorPanel extends StatelessWidget {
  const _ErrorPanel();

  @override
  Widget build(BuildContext context) => const Directionality(
        textDirection: TextDirection.ltr,
        child: ColoredBox(
          color: Color(0x00000000),
          child: Center(
            child: Padding(
              padding: EdgeInsets.all(12),
              child: Text(
                'Affichage indisponible. Reviens en arrière puis réessaie.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF9E9E9E), fontSize: 13),
              ),
            ),
          ),
        ),
      );
}
