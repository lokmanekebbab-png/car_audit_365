/// Configuration des sources de données véhicules.
///
/// La clé API Ninjas n'est JAMAIS écrite dans le code : elle est injectée
/// au build avec --dart-define, par exemple :
///
///   flutter run --dart-define=API_NINJAS_KEY=xxxxxxxx
///   flutter build apk --dart-define=API_NINJAS_KEY=xxxxxxxx
///
/// Sans clé, l'application fonctionne avec NHTSA vPIC uniquement.
class VehicleApiConfig {
  VehicleApiConfig._();

  // ---------------------------------------------------------------------------
  // NHTSA vPIC — gratuit, sans clé, sans inscription
  // https://vpic.nhtsa.dot.gov/api/
  // ---------------------------------------------------------------------------
  static const String vpicBaseUrl = 'https://vpic.nhtsa.dot.gov/api/vehicles';

  // ---------------------------------------------------------------------------
  // API Ninjas — https://api-ninjas.com/api/cars
  //  - /v2/carfacets  : offre gratuite
  //  - /v2/cars       : offre premium (fiche technique complète)
  //  - usage commercial : abonnement premium requis
  // ---------------------------------------------------------------------------
  static const String apiNinjasBaseUrl = 'https://api.api-ninjas.com';
  static const String apiNinjasKey =
      String.fromEnvironment('API_NINJAS_KEY', defaultValue: '');

  /// Mettre à true au build si la clé correspond à un abonnement premium :
  ///   --dart-define=API_NINJAS_PREMIUM=true
  static const bool apiNinjasPremium =
      bool.fromEnvironment('API_NINJAS_PREMIUM', defaultValue: false);

  static bool get hasApiNinjasKey => apiNinjasKey.isNotEmpty;

  // ---------------------------------------------------------------------------
  // Réseau et cache
  // ---------------------------------------------------------------------------
  static const Duration requestTimeout = Duration(seconds: 15);

  /// Durée de vie du cache des listes (marques, modèles) : elles changent peu.
  static const Duration catalogCacheTtl = Duration(days: 7);

  /// Durée de vie du cache d'un décodage VIN (le résultat ne change pas).
  static const Duration vinCacheTtl = Duration(days: 30);
}
