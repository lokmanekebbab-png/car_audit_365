/// Erreur unique remontée par toute la couche réseau.
/// Les écrans n'ont à gérer que ce type, avec un message prêt à afficher.
class ApiException implements Exception {
  final ApiErrorType type;
  final String message;
  final int? statusCode;

  const ApiException(this.type, this.message, {this.statusCode});

  /// Message en français à afficher à l'utilisateur.
  String get userMessage {
    switch (type) {
      case ApiErrorType.noConnection:
        return 'Pas de connexion internet. Vérifiez votre réseau.';
      case ApiErrorType.timeout:
        return 'Le serveur met trop de temps à répondre. Réessayez.';
      case ApiErrorType.unauthorized:
        return 'Clé API invalide ou abonnement insuffisant.';
      case ApiErrorType.rateLimited:
        return 'Trop de requêtes. Patientez quelques instants.';
      case ApiErrorType.notFound:
        return 'Aucun véhicule trouvé.';
      case ApiErrorType.invalidInput:
        return message;
      case ApiErrorType.server:
      case ApiErrorType.parsing:
      case ApiErrorType.unknown:
        return 'Le service est momentanément indisponible.';
    }
  }

  @override
  String toString() => 'ApiException($type, $statusCode): $message';
}

enum ApiErrorType {
  noConnection,
  timeout,
  unauthorized,
  rateLimited,
  notFound,
  invalidInput,
  server,
  parsing,
  unknown,
}
