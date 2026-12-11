import '../../models/vehicle_catalog.dart';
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

  Uri _uri(String path) =>
      Uri.parse('${VehicleApiConfig.carApiDevBaseUrl}$path')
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
          records.add(MileageRecord(
              mileage: km.round(), date: date, source: 'carapi.dev'));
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

  /// GET /vin-decode/{vin} : fiche du véhicule, bien couverte pour l'Europe.
  /// → { "vin", "specifications": { make, model, fuel, transmission,
  ///     enginePower, enginePowerUnit, bodyStyle, drivetrain, color,
  ///     registrationDate }, "manufacturer": { name, region, country } }
  Future<VinDecodeResult> decodeVin(String vin) async {
    final json = await _get('/vin-decode/$vin');
    final map = json is Map ? json : const {};
    final spec =
        map['specifications'] is Map ? map['specifications'] as Map : const {};
    final maker =
        map['manufacturer'] is Map ? map['manufacturer'] as Map : const {};

    String? str(dynamic v) {
      final t = v?.toString().trim();
      return (t == null || t.isEmpty || t == 'null') ? null : t;
    }

    String? label(dynamic v) {
      final t = str(v);
      if (t == null) return null;
      final words = t.replaceAll('_', ' ').toLowerCase();
      return words[0].toUpperCase() + words.substring(1);
    }

    int? horsepower;
    final power = spec['enginePower'];
    if (power is num) {
      final unit = '${spec['enginePowerUnit'] ?? ''}'.toLowerCase();
      horsepower = unit == 'kw' ? (power * 1.35962).round() : power.round();
    }

    final registered = DateTime.tryParse('${spec['registrationDate'] ?? ''}');

    return VinDecodeResult(
      vin: vin,
      make: str(spec['make']),
      model: str(spec['model']),
      modelYear: registered?.year,
      manufacturer: str(maker['name']),
      bodyClass: label(spec['bodyStyle']),
      fuelType: label(spec['fuel']),
      horsepower: horsepower,
      transmission: label(spec['transmission']),
      driveType: label(spec['drivetrain']),
      plantCountry: str(maker['country']),
      sources: {DataSource.carApiDev},
    );
  }
}
