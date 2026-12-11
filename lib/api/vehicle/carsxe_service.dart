import '../../models/vehicle_catalog.dart';
import 'api_exception.dart';
import 'vehicle_api_client.dart';
import 'vehicle_api_config.dart';

/// CarsXE : décodage VIN international et photos du modèle.
/// Documentation : https://docs.carsxe.com (clé en paramètre « key »).
class CarsXeService {
  final VehicleApiClient _client;
  final String _key;

  CarsXeService(this._client, {String? apiKey})
      : _key = apiKey ?? VehicleApiConfig.carsXeKey;

  bool get isConfigured => _key.isNotEmpty;

  Future<Map> _get(String path, Map<String, String> params) async {
    if (!isConfigured) {
      throw const ApiException(ApiErrorType.unauthorized, 'Clé CarsXE absente');
    }
    final uri = Uri.parse('${VehicleApiConfig.carsXeBaseUrl}$path')
        .replace(queryParameters: {'key': _key, ...params});
    final json =
        await _client.getJson(uri, timeout: const Duration(seconds: 30));
    if (json is! Map) {
      throw const ApiException(ApiErrorType.parsing, 'Réponse CarsXE invalide');
    }
    if (json['success'] == false) {
      throw ApiException(ApiErrorType.notFound, '${json['error'] ?? ''}');
    }
    return json;
  }

  /// GET /v1/international-vin-decoder?vin=… → { attributes: { make, model,
  /// year, body, fuel_type, gears, plant_country, … } }
  Future<VinDecodeResult> decodeVin(String vin) async {
    final json = await _get('/v1/international-vin-decoder', {'vin': vin});
    final a = json['attributes'] is Map ? json['attributes'] as Map : const {};
    String? str(dynamic x) {
      final t = x?.toString().trim();
      return (t == null || t.isEmpty || t == 'null') ? null : t;
    }

    final gears = int.tryParse('${a['gears'] ?? ''}');
    return VinDecodeResult(
      vin: vin,
      make: str(a['make']),
      model: str(a['model']),
      modelYear: int.tryParse('${a['year'] ?? ''}'),
      bodyClass: str(a['body']),
      fuelType: str(a['fuel_type']),
      transmission: gears != null ? '$gears rapports' : null,
      plantCountry: str(a['plant_country']),
      sources: {DataSource.carsXe},
    );
  }

  /// GET /images?make=…&model=…&year=… → { images: [{ link, … }] }
  /// Photos du MODÈLE, pas du véhicule précis.
  Future<List<String>> modelImages(String make, String model,
      {int? year}) async {
    final json = await _get('/images', {
      'make': make,
      'model': model,
      if (year != null) 'year': '$year',
      'transparent': 'false',
    });
    final images = json['images'];
    return (images is List ? images : const [])
        .whereType<Map>()
        .map((i) => i['link'])
        .whereType<String>()
        .where((u) => u.startsWith('https://'))
        .toList();
  }
}
