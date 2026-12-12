import '../../models/vehicle_catalog.dart';
import 'api_exception.dart';
import 'vehicle_api_client.dart';
import 'vehicle_api_config.dart';

/// Accès à API Ninjas « Cars » (400+ constructeurs, marché mondial).
/// Documentation : https://api-ninjas.com/api/cars
///
/// - /v2/carfacets : offre GRATUITE → listes de marques et de modèles
/// - /v2/cars      : offre PREMIUM  → fiches techniques complètes
///
/// Clé à fournir au build : --dart-define=API_NINJAS_KEY=...
/// Usage commercial : abonnement premium obligatoire (conditions API Ninjas).
class ApiNinjasService {
  final VehicleApiClient _client;

  ApiNinjasService(this._client);

  bool get isConfigured => VehicleApiConfig.hasApiNinjasKey;
  bool get isPremium => isConfigured && VehicleApiConfig.apiNinjasPremium;

  Map<String, String> get _headers =>
      {'X-Api-Key': VehicleApiConfig.apiNinjasKey};

  Uri _uri(String path, Map<String, String> query) =>
      Uri.parse('${VehicleApiConfig.apiNinjasBaseUrl}$path')
          .replace(queryParameters: query);

  void _requireKey() {
    if (!isConfigured) {
      throw const ApiException(
          ApiErrorType.unauthorized, 'Clé API Ninjas absente');
    }
  }

  /// Valeurs distinctes d'un ou plusieurs champs (gratuit).
  /// GET /v2/carfacets?facets=make,model&make=renault
  /// Réponse : { "make": [ {"value": "Renault", "count": 812}, ... ], ... }
  Future<Map<String, List<FacetValue>>> getFacets(
    List<String> facets, {
    String? make,
    String? model,
    int? year,
  }) async {
    _requireKey();
    final json = await _client.getJson(
      _uri('/v2/carfacets', {
        'facets': facets.join(','),
        if (make != null) 'make': make,
        if (model != null) 'model': model,
        if (year != null) 'year': '$year',
      }),
      headers: _headers,
    );
    if (json is! Map) {
      throw const ApiException(
          ApiErrorType.parsing, 'Réponse carfacets inattendue');
    }
    final out = <String, List<FacetValue>>{};
    for (final f in facets) {
      final list = json[f];
      out[f] = list is List
          ? list
              .whereType<Map>()
              .map((e) => FacetValue.fromJson(Map<String, dynamic>.from(e)))
              .where((v) => v.value.isNotEmpty)
              .toList()
          : const [];
    }
    return out;
  }

  /// Marques, triées par nombre de véhicules (gratuit).
  Future<List<VehicleMake>> getMakes() async {
    final facets = await getFacets(['make']);
    return facets['make']!.map((f) => VehicleMake(name: f.value)).toList();
  }

  /// Modèles d'une marque (gratuit).
  Future<List<VehicleModelName>> getModels(String make, {int? year}) async {
    final facets = await getFacets(['model'], make: make, year: year);
    return facets['model']!
        .map((f) => VehicleModelName(make: make, name: f.value))
        .toList();
  }

  /// Fiches techniques complètes (PREMIUM).
  /// GET /v2/cars?make=renault&model=clio&year=2018&limit=50
  Future<List<CarSpecification>> searchCars({
    required String make,
    String? model,
    int? year,
    String? fuel,
    int limit = 50,
  }) async {
    _requireKey();
    if (!isPremium) {
      throw const ApiException(ApiErrorType.unauthorized,
          'Les fiches techniques nécessitent un abonnement API Ninjas premium');
    }
    final json = await _client.getJson(
      _uri('/v2/cars', {
        'make': make,
        if (model != null) 'model': model,
        if (year != null) 'year': '$year',
        if (fuel != null) 'fuel': fuel,
        'limit': '${limit.clamp(1, 100)}',
      }),
      headers: _headers,
    );
    if (json is! List) {
      throw const ApiException(ApiErrorType.parsing, 'Réponse cars inattendue');
    }
    return json
        .whereType<Map>()
        .map(
            (e) => CarSpecification.fromApiNinjas(Map<String, dynamic>.from(e)))
        .toList();
  }
}
