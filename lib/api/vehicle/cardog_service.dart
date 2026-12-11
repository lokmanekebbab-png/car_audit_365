import '../../models/vehicle_catalog.dart';
import 'api_exception.dart';
import 'vehicle_api_client.dart';
import 'vehicle_api_config.dart';

/// Cardog : décodage VIN, très bon sur les marques chinoises.
/// Documentation : https://cardog.app/docs/chinese-vins
/// Authentification : en-tête x-api-key.
class CardogService {
  final VehicleApiClient _client;
  final String _key;

  CardogService(this._client, {String? apiKey})
      : _key = apiKey ?? VehicleApiConfig.cardogKey;

  bool get isConfigured => _key.isNotEmpty;

  /// GET /v2/vin/{vin} → { vin, valid, year, make, model,
  /// specHighlights: { driveType, primaryFuelType, … } }
  Future<VinDecodeResult> decodeVin(String vin) async {
    if (!isConfigured) {
      throw const ApiException(ApiErrorType.unauthorized, 'Clé Cardog absente');
    }
    final json = await _client.getJson(
      Uri.parse('${VehicleApiConfig.cardogBaseUrl}/v2/vin/$vin'),
      headers: {'x-api-key': _key, 'Cardog-Version': '2026-10-26'},
      timeout: const Duration(seconds: 30),
    );
    final m = json is Map ? json : const {};
    if (m['valid'] == false) {
      throw const ApiException(ApiErrorType.notFound, 'VIN inconnu');
    }
    String? str(dynamic x) {
      final t = x?.toString().trim();
      return (t == null || t.isEmpty || t == 'null') ? null : t;
    }

    final spec =
        m['specHighlights'] is Map ? m['specHighlights'] as Map : const {};
    return VinDecodeResult(
      vin: vin,
      make: str(m['make']),
      model: str(m['model']),
      modelYear: int.tryParse('${m['year'] ?? ''}'),
      driveType: str(spec['driveType']),
      fuelType: str(spec['primaryFuelType']),
      sources: {DataSource.cardog},
    );
  }
}
