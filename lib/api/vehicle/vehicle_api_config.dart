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
  // carapi.dev — historique réel par VIN (photos, kilométrage, vol)
  // https://docs.carapi.dev
  //  - offre gratuite : 100 requêtes / mois, puis 29 €/mois pour 5 000
  //  - la clé est injectée au build : --dart-define=CARAPI_DEV_KEY=xxxxxxxx
  //  - aucune donnée d'accident n'est fournie par cette API
  // ---------------------------------------------------------------------------
  static const String carApiDevBaseUrl = 'https://api.carapi.dev/v1';
  static const String carApiDevKey =
      String.fromEnvironment('CARAPI_DEV_KEY', defaultValue: '');

  static bool get hasCarApiDevKey => carApiDevKey.isNotEmpty;

  /// La première recherche d'un VIN peut prendre jusqu'à une minute chez
  /// carapi.dev (la documentation conseille 90 s).
  static const Duration carApiDevTimeout = Duration(seconds: 90);

  /// Historique conservé 7 jours : chaque appel consomme un crédit.
  static const Duration historyCacheTtl = Duration(days: 7);

  // ---------------------------------------------------------------------------
  // auto.dev — photos d'annonces et décodage VIN (surtout Amérique du Nord)
  // https://docs.auto.dev — gratuit : 1 000 appels / mois
  //   --dart-define=AUTO_DEV_KEY=xxxxxxxx
  // ---------------------------------------------------------------------------
  static const String autoDevBaseUrl = 'https://api.auto.dev';
  static const String autoDevKey =
      String.fromEnvironment('AUTO_DEV_KEY', defaultValue: '');

  // ---------------------------------------------------------------------------
  // CarsXE — décodage VIN international et photos du modèle
  // https://docs.carsxe.com — Sandbox gratuit : 100 crédits
  // (décodage : 5 crédits, images : 2 crédits)
  //   --dart-define=CARSXE_KEY=xxxxxxxx
  // ---------------------------------------------------------------------------
  static const String carsXeBaseUrl = 'https://api.carsxe.com';
  static const String carsXeKey =
      String.fromEnvironment('CARSXE_KEY', defaultValue: '');

  // ---------------------------------------------------------------------------
  // SinoAuto360 — véhicules chinois : décodage VIN, accidents, kilométrage
  // https://www.sinoauto360.com/databases
  //   --dart-define=SINOAUTO_KEY=xxxxxxxx
  // ---------------------------------------------------------------------------
  static const String sinoAutoBaseUrl = 'https://api.sinoauto360.com';
  static const String sinoAutoKey =
      String.fromEnvironment('SINOAUTO_KEY', defaultValue: '');

  // ---------------------------------------------------------------------------
  // vehicleapi.dev — annonces réelles Corée (Encar) et Chine, par VIN
  // https://vehicleapi.dev/docs
  //   --dart-define=VEHICLEAPI_KEY=xxxxxxxx
  // ---------------------------------------------------------------------------
  static const String vehicleApiBaseUrl = 'https://vehicleapi.dev/api';
  static const String vehicleApiKey =
      String.fromEnvironment('VEHICLEAPI_KEY', defaultValue: '');

  // ---------------------------------------------------------------------------
  // Cardog — décodage VIN, notamment marques chinoises
  // https://cardog.app/docs  —  --dart-define=CARDOG_KEY=xxxxxxxx
  // ---------------------------------------------------------------------------
  static const String cardogBaseUrl = 'https://api.cardog.app';
  static const String cardogKey =
      String.fromEnvironment('CARDOG_KEY', defaultValue: '');

  // ---------------------------------------------------------------------------
  // NHTSA Recalls — rappels constructeur (marché US), gratuit, sans clé
  // ---------------------------------------------------------------------------
  static const String nhtsaRecallsUrl =
      'https://api.nhtsa.gov/recalls/recallsByVehicle';

  // ---------------------------------------------------------------------------
  // Réseau et cache
  // ---------------------------------------------------------------------------
  static const Duration requestTimeout = Duration(seconds: 15);

  /// Durée de vie du cache des listes (marques, modèles) : elles changent peu.
  static const Duration catalogCacheTtl = Duration(days: 7);

  /// Durée de vie du cache d'un décodage VIN (le résultat ne change pas).
  static const Duration vinCacheTtl = Duration(days: 30);
}
