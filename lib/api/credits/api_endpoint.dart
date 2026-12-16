import 'dart:convert';

import 'package:http/http.dart' as http;


/// Adresses possibles du serveur CarAudit365 (Cloudflare Worker), dans
/// l'ordre de préférence. On peut les changer au build :
///   --dart-define=CARAUDIT_API_URL=https://…
///   --dart-define=CARAUDIT_API_URL_FALLBACK=https://…   (secours)
///
/// L'adresse *.workers.dev est bloquée par certains opérateurs mobiles
/// algériens (connexion coupée en 4G, vu le 2026-12-16). Le même Worker est
/// donc servi sur notre domaine (domaine personnalisé Cloudflare
/// api.caraudit365.com), essayé en premier ; workers.dev reste en secours.
class ApiEndpoint {
  static const primary = String.fromEnvironment('CARAUDIT_API_URL',
      defaultValue: 'https://api.caraudit365.com');
  static const fallback = String.fromEnvironment('CARAUDIT_API_URL_FALLBACK',
      defaultValue: 'https://caraudit365-api.lokmanekebbab.workers.dev');

  static List<String> get candidates => [
        for (final u in {primary, fallback})
          if (u.isNotEmpty) u,
      ];

  static String _current = fallback.isNotEmpty ? fallback : primary;

  /// Adresse utilisée par toute l'application.
  static String get current => _current;

  /// Choisit, avant le lancement de l'interface, la première adresse (dans
  /// l'ordre de préférence) qui répond. Les adresses sont testées en même
  /// temps pour ne pas rallonger le démarrage. Si aucune ne répond, on garde
  /// l'adresse workers.dev (connue pour marcher en Wi-Fi).
  static Future<void> pick(
      {Duration timeout = const Duration(seconds: 4),
      Future<bool> Function(String base)? probe}) async {
    final list = candidates;
    if (list.length < 2) {
      if (list.isNotEmpty) _current = list.first;
      return;
    }
    final test = probe ?? (u) => isAlive(u, timeout: timeout);
    final alive = await Future.wait(list.map(test));
    for (final (i, ok) in alive.indexed) {
      if (ok) {
        _current = list[i];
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
