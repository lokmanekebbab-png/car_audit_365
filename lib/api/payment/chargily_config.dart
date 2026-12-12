/// Configuration de Chargily Pay V2 (paiement CIB / Edahabia).
///
/// La clé secrète n'est JAMAIS écrite dans le code : elle est injectée au
/// build avec --dart-define, par exemple :
///
///   flutter build apk --dart-define=CHARGILY_SECRET_KEY=test_sk_xxxxxxxx
///
/// Le mode (test ou live) est déduit du préfixe de la clé : test_sk_… utilise
/// l'environnement de test https://pay.chargily.net/test/api/v2, live_sk_…
/// l'environnement réel https://pay.chargily.net/api/v2.
///
/// Documentation : https://dev.chargily.com/pay-v2/introduction
class ChargilyConfig {
  ChargilyConfig._();

  static const String secretKey =
      String.fromEnvironment('CHARGILY_SECRET_KEY', defaultValue: '');

  static bool get hasKey => secretKey.isNotEmpty;

  static bool get isLive => secretKey.startsWith('live_');

  static String get baseUrl => isLive
      ? 'https://pay.chargily.net/api/v2'
      : 'https://pay.chargily.net/test/api/v2';

  /// Adresses de retour après paiement. Elles ne sont jamais réellement
  /// chargées : l'écran de paiement intercepte la redirection et ferme la
  /// page. On peut les remplacer au build si besoin :
  ///   --dart-define=CHARGILY_SUCCESS_URL=https://mon-site.dz/merci
  static const String successUrl = String.fromEnvironment(
      'CHARGILY_SUCCESS_URL',
      defaultValue: 'https://caraudit365.app/paiement/succes');
  static const String failureUrl = String.fromEnvironment(
      'CHARGILY_FAILURE_URL',
      defaultValue: 'https://caraudit365.app/paiement/echec');

  /// Facultatif : URL du serveur qui reçoit les webhooks Chargily
  /// (paiement confirmé côté serveur). Vide = pas de webhook.
  static const String webhookUrl =
      String.fromEnvironment('CHARGILY_WEBHOOK_URL', defaultValue: '');
}
