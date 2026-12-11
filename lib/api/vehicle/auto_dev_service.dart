import '../../models/vehicle_catalog.dart';
import 'api_exception.dart';
import 'vehicle_api_client.dart';
import 'vehicle_api_config.dart';

/// auto.dev : photos d'annonces réelles du véhicule et décodage VIN.
/// Documentation : https://docs.auto.dev
class AutoDevService {
  final VehicleApiClient _client;
  final String _key;

  AutoDevService(this._client, {String? apiKey})
      : _key = apiKey ?? VehicleApiConfig.autoDevKey;

  bool get isConfigured => _key.isNotEmpty;

  Future<dynamic> _get(String path) {
    if (!isConfigured) {
      throw const ApiException(
          ApiErrorType.unauthorized, 'Clé auto.dev absente');
    }
    return _client.getJson(
      Uri.parse('${VehicleApiConfig.autoDevBaseUrl}$path'),
      headers: {'Authorization': 'Bearer $_key'},
      timeout: const Duration(seconds: 30),
    );
  }

  /// GET /photos/{vin} → { "data": { "retail": ["https://...", ...] } }
  Future<List<String>> getPhotos(String vin) async {
    try {
      final json = await _get('/photos/$vin');
      final data = json is Map ? json['data'] : null;
      final retail = data is Map ? data['retail'] : null;
      return (retail is List ? retail : const [])
          .whereType<String>()
          .where((u) => u.startsWith('https://'))
          .toList();
    } on ApiException catch (e) {
      if (e.type == ApiErrorType.notFound) return const [];
      rethrow;
    }
  }

  /// GET /vin/{vin} → { make, model, trim, body, engine, transmission,
  /// drive, origin, vehicle: { make, model, year } }.
  /// Hors Amérique du Nord, la réponse est souvent partielle.
  Future<VinDecodeResult> decodeVin(String vin) async {
    final json = await _get('/vin/$vin');
    final m = json is Map ? json : const {};
    final v = m['vehicle'] is Map ? m['vehicle'] as Map : const {};
    String? str(dynamic x) {
      final t = x?.toString().trim();
      return (t == null || t.isEmpty || t == 'null') ? null : t;
    }

    return VinDecodeResult(
      vin: vin,
      make: str(m['make']) ?? str(v['make']),
      model: str(m['model']) ?? str(v['model']),
      modelYear: int.tryParse('${v['year'] ?? m['year'] ?? ''}'),
      manufacturer: str(v['manufacturer']),
      trim: str(m['trim']),
      bodyClass: str(m['body']),
      engineModel: str(m['engine']),
      transmission: str(m['transmission']),
      driveType: str(m['drive']),
      plantCountry: str(m['origin']),
      sources: {DataSource.autoDev},
    );
  }
}
