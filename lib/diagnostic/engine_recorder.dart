import 'dart:convert';

import 'package:caraudit/helpers/web/web_bridge.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';

/// Enregistre le son du moteur (WAV 16 kHz mono, natif Android) pour le
/// diagnostic IA.
class EngineRecorder {
  const EngineRecorder();
  static const _ch = MethodChannel('caraudit/safety');

  /// false si le micro est refusé ou indisponible.
  Future<bool> start({int maxSeconds = 30}) async {
    if (kIsWeb) return WebBridge.recStart(maxSeconds);
    try {
      return await _ch.invokeMethod<bool>(
              'engineRecStart', {'maxSeconds': maxSeconds}) ??
          false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  /// Chemin du fichier WAV et durée, ou null (annulé, trop court).
  Future<({String path, int ms})?> stop({bool cancel = false}) async {
    if (kIsWeb) {
      // Site web : le WAV reste en mémoire (adresse « data: »).
      final r = await WebBridge.recStop(cancel);
      if (r == null) return null;
      return (path: 'data:audio/wav;base64,${base64Encode(r.wav)}', ms: r.ms);
    }
    try {
      final m = await _ch.invokeMapMethod<String, dynamic>(
          'engineRecStop', {'cancel': cancel});
      if (m == null || m['path'] == null) return null;
      return (path: '${m['path']}', ms: (m['ms'] as num?)?.toInt() ?? 0);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  /// Niveau sonore 0..1 et état (l'enregistrement s'arrête seul à la durée max).
  Future<({double level, bool running})> level() async {
    if (kIsWeb) return WebBridge.recLevel();
    try {
      final m = await _ch.invokeMapMethod<String, dynamic>('engineRecLevel');
      return (
        level: (m?['level'] as num?)?.toDouble() ?? 0,
        running: m?['running'] == true
      );
    } on MissingPluginException {
      return (level: 0.0, running: false);
    } on PlatformException {
      return (level: 0.0, running: false);
    }
  }
}
