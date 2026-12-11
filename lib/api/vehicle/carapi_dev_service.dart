import '../../models/vehicle_history.dart';
import 'api_exception.dart';
import 'vehicle_api_client.dart';
import 'vehicle_api_config.dart';

/// Accès à carapi.dev : photos réelles, relevés kilométriques et contrôle
/// de vol, à partir du VIN.
///
/// Documentation : https://docs.carapi.dev
/// Chaque requête réussie consomme un crédit du compte.
class CarApiDevService {
  final VehicleApiClient _client;
  final String _key;

  CarApiDevService(this._client, {String? apiKey})
      : _key = apiKey ?? VehicleApiConfig.carApiDevKey;

  bool get isConfigured => _key.isNotEmpty;

  Uri _uri(String path) => Uri.parse('${VehicleApiConfig.carApiDevBaseUrl}$path')
      .replace(queryParameters: {'token': _key});

  Future<dynamic> _get(String path) {
    if (!isConfigured) {
      throw const ApiException(
          ApiErrorType.unauthorized, 'Clé carapi.dev absente');
    }
    return _client.getJson(_uri(path),
        timeout: VehicleApiConfig.carApiDevTimeout);
  }

  /// GET /photos/{vin} → { "vin": "...", "photos": ["https://...", ...] }
  Future<List<String>> getPhotos(String vin) async {
    try {
      final json = await _get('/photos/$vin');
      final list = (json is Map ? json['photos'] : null) as List? ?? const [];
      return list
          .whereType<String>()
          .where((u) => u.startsWith('http'))
          .toList();
    } on ApiException catch (e) {
      if (e.type == ApiErrorType.notFound) return const [];
      rethrow;
    }
  }

  /// GET /mileage-history/{vin}
  /// → { "vin", "totalRecords", "mileageHistory": [{ "mileage", "createdAt" }] }
  Future<List<MileageRecord>> getMileageHistory(String vin) async {
    try {
      final json = await _get('/mileage-history/$vin');
      final list =
          (json is Map ? json['mileageHistory'] : null) as List? ?? const [];
      final records = <MileageRecord>[];
      for (final e in list.whereType<Map>()) {
        final km = e['mileage'];
        final date = DateTime.tryParse('${e['createdAt']}');
        if (km is num && date != null) {
          records.add(MileageRecord(mileage: km.round(), date: date));
        }
      }
      records.sort((a, b) => b.date.compareTo(a.date));
      return records;
    } on ApiException catch (e) {
      if (e.type == ApiErrorType.notFound) return const [];
      rethrow;
    }
  }

  /// GET /stolen-check/{vin}
  /// → { "vin", "stolen": bool, "countries": { "SK": bool, ... } }
  Future<StolenCheck> getStolenCheck(String vin) async {
    final json = await _get('/stolen-check/$vin');
    final map = json is Map ? json : const {};
    final countries = <String, bool>{};
    final raw = map['countries'];
    if (raw is Map) {
      raw.forEach((k, v) {
        if (v is bool) countries['$k'] = v;
      });
    }
    return StolenCheck(stolen: map['stolen'] == true, countries: countries);
  }
}
