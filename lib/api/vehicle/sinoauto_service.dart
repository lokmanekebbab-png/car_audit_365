import '../../models/vehicle_catalog.dart';
import '../../models/vehicle_history.dart';
import 'api_exception.dart';
import 'vehicle_api_client.dart';
import 'vehicle_api_config.dart';

/// SinoAuto360 : véhicules chinois (BYD, Chery, Geely, MG, Haval…).
/// Documentation : https://www.sinoauto360.com/databases
/// Authentification : Authorization: Bearer <clé>.
class SinoAutoService {
  final VehicleApiClient _client;
  final String _key;

  SinoAutoService(this._client, {String? apiKey})
      : _key = apiKey ?? VehicleApiConfig.sinoAutoKey;

  bool get isConfigured => _key.isNotEmpty;

  /// Les VIN de véhicules fabriqués en Chine commencent par « L ».
  static bool isChinese(String vin) => vin.toUpperCase().startsWith('L');

  Future<Map> _get(String path) async {
    if (!isConfigured) {
      throw const ApiException(
          ApiErrorType.unauthorized, 'Clé SinoAuto360 absente');
    }
    final json = await _client.getJson(
      Uri.parse('${VehicleApiConfig.sinoAutoBaseUrl}$path'),
      headers: {'Authorization': 'Bearer $_key'},
      timeout: const Duration(seconds: 30),
    );
    if (json is! Map) {
      throw const ApiException(ApiErrorType.parsing, 'Réponse invalide');
    }
    if (json['success'] == false) {
      throw ApiException(ApiErrorType.notFound, '${json['error'] ?? ''}');
    }
    return json['data'] is Map ? json['data'] as Map : json;
  }

  static String? _str(dynamic x) {
    final t = x?.toString().trim();
    return (t == null || t.isEmpty || t == 'null') ? null : t;
  }

  /// GET /v1/vin/decode/{vin} → { success, data: { manufacturer, model,
  /// year, body_style, fuel_type, engine, drive_type, country } }
  Future<VinDecodeResult> decodeVin(String vin) async {
    final d = await _get('/v1/vin/decode/$vin');
    return VinDecodeResult(
      vin: vin,
      make: _str(d['manufacturer']) ?? _str(d['make']) ?? _str(d['brand']),
      model: _str(d['model']),
      modelYear: int.tryParse('${d['year'] ?? ''}'),
      bodyClass: _str(d['body_style']),
      fuelType: _str(d['fuel_type']),
      engineModel: _str(d['engine']),
      driveType: _str(d['drive_type']),
      transmission: _str(d['transmission']),
      plantCity: _str(d['assembly_plant']),
      plantCountry: _str(d['country']),
      sources: {DataSource.sinoAuto},
    );
  }

  /// GET /v1/vehicle/history/{vin} : accidents et relevés kilométriques.
  /// Le format exact n'est pas publié : les listes sont lues sous leurs
  /// noms usuels, et ce qui est inconnu est ignoré (jamais inventé).
  Future<VehicleHistoryReport> history(String vin) async {
    final d = await _get('/v1/vehicle/history/$vin');

    List<Map> listOf(List<String> keys) {
      for (final k in keys) {
        final v = d[k];
        if (v is List) return v.whereType<Map>().toList();
      }
      return const [];
    }

    DateTime? dateOf(Map m) => DateTime.tryParse(
        '${m['date'] ?? m['created_at'] ?? m['recorded_at'] ?? m['time'] ?? ''}');

    final accidents = <AccidentRecord>[];
    for (final a
        in listOf(['accidents', 'accident_records', 'accident_history'])) {
      accidents.add(AccidentRecord(
        date: dateOf(a),
        description: _str(a['description']) ??
            _str(a['type']) ??
            _str(a['damage']) ??
            'Accident déclaré',
        severity: _str(a['severity']),
        location: _str(a['location']) ?? _str(a['region']),
        source: 'SinoAuto360',
      ));
    }

    final mileage = <MileageRecord>[];
    for (final m in listOf(
        ['mileage', 'mileage_records', 'odometer', 'odometer_records'])) {
      final km = m['mileage'] ?? m['value'] ?? m['odometer'] ?? m['km'];
      final date = dateOf(m);
      final n = km is num ? km : num.tryParse('$km');
      if (n != null && date != null) {
        mileage.add(MileageRecord(
            mileage: n.round(), date: date, source: 'SinoAuto360'));
      }
    }
    mileage.sort((a, b) => b.date.compareTo(a.date));
    return VehicleHistoryReport(accidents: accidents, mileage: mileage);
  }
}
