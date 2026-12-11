import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Cache persistant simple (shared_preferences) avec date d'expiration.
///
/// Les listes de marques et de modèles changent rarement : les garder en
/// cache évite des appels réseau et permet un usage hors ligne.
class VehicleCache {
  static const String _prefix = 'vehicle_cache::';

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  Future<T?> read<T>(
    String key,
    Duration ttl,
    T Function(dynamic json) decode, {
    bool allowExpired = false,
  }) async {
    try {
      final raw = (await _prefs).getString('$_prefix$key');
      if (raw == null) return null;
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final savedAt = DateTime.fromMillisecondsSinceEpoch(map['t'] as int);
      final expired = DateTime.now().difference(savedAt) > ttl;
      if (expired && !allowExpired) return null;
      return decode(map['v']);
    } catch (_) {
      return null; // cache illisible : on l'ignore
    }
  }

  Future<void> write(String key, Object? value) async {
    try {
      await (await _prefs).setString(
        '$_prefix$key',
        jsonEncode({'t': DateTime.now().millisecondsSinceEpoch, 'v': value}),
      );
    } catch (_) {
      // Un échec d'écriture du cache ne doit jamais bloquer l'utilisateur.
    }
  }

  Future<void> clear() async {
    final prefs = await _prefs;
    for (final k in prefs.getKeys().where((k) => k.startsWith(_prefix))) {
      await prefs.remove(k);
    }
  }
}
