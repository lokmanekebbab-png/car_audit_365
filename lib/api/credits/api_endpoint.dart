import 'dart:convert';

import 'package:http/http.dart' as http;


/// Adresses possibles du serveur CarAudit365 (Cloudflare Worker), dans
/// l'ordre de préférence. On peut les changer au build :
///   --dart-define=CARAUDIT_API_URL=https://…
///   --dart-define=CARAUDIT_API_URL_FALLBACK=https://…   (secours)
///
/// L'adresse *.workers.dev est partagée par beaucoup de sites : certains
/// opérateurs la bloquent. Une adresse de secours sur un nom de domaine à
/// nous (route Cloudflare vers le même Worker) évite ce blocage.
class ApiEndpoint {
  static const primary = String.fromEnvironment('CARAUDIT_API_URL',
      defaultValue: 'https://caraudit365-api.lokmanekebbab.workers.dev');
  static const fallback =
      String.fromEnvironment('CARAUDIT_API_URL_FALLBACK', defaultValue: '');

  static List<String> get candidates => [
        for (final u in [primary, fallback])
          if (u.isNotEmpty) u,
      ];

  static String _current = primary;

  /// Adresse utilisée par toute l'application.
  static String get current => _current;

  /// Choisit, avant le lancement de l'interface, la première adresse qui
  /// répond. Ne fait rien s'il n'y a pas d'adresse de secours.
  static Future<void> pick(
      {Duration timeout = const Duration(seconds: 4)}) async {
    final list = candidates;
    if (list.length < 2) return;
    for (final u in list) {
      if (await isAlive(u, timeout: timeout)) {
        _current = u;
        return;
      }
    }
  }

  /// true si le serveur CarAudit365 répond à cette adresse.
  static Future<bool> isAlive(String base,
      {Duration timeout = const Duration(seconds: 4)}) async {
    try {
      final r = await http.get(Uri.parse('$base/')).timeout(timeout);
      if (r.statusCode != 200) return false;
      final j = jsonDecode(r.body);
      return j is Map && j['service'] == 'caraudit365';
    } catch (_) {
      return false;
    }
  }
}
