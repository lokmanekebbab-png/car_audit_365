import '../api/vehicle/api_exception.dart';
import '../api/vehicle/carapi_dev_service.dart';
import '../api/vehicle/vehicle_api_client.dart';
import '../api/vehicle/vehicle_api_config.dart';
import '../helpers/vin_utils.dart';
import '../models/vehicle_history.dart';
import 'vehicle_cache.dart';

/// Historique réel d'un véhicule (photos, kilométrage, vol) via carapi.dev.
///
/// Les résultats sont mis en cache 7 jours pour économiser les crédits.
/// Aucune donnée n'est inventée : sans résultat, les listes sont vides.
class VehicleHistoryRepository {
  final CarApiDevService _api;
  final VehicleCache _cache;

  VehicleHistoryRepository({required CarApiDevService api, VehicleCache? cache})
      : _api = api,
        _cache = cache ?? VehicleCache();

  factory VehicleHistoryRepository.create() =>
      VehicleHistoryRepository(api: CarApiDevService(VehicleApiClient()));

  bool get isConfigured => _api.isConfigured;

  String _vin(String input) {
    final error = VinUtils.validate(input);
    if (error != null) throw ApiException(ApiErrorType.invalidInput, error);
    return VinUtils.normalize(input);
  }

  Future<T> _cached<T>(
    String key,
    T Function(dynamic json) decode,
    Object? Function(T value) encode,
    Future<T> Function() fetch,
  ) async {
    final hit =
        await _cache.read(key, VehicleApiConfig.historyCacheTtl, decode);
    if (hit != null) return hit;
    final value = await fetch();
    // Un résultat vide n'est pas gardé : la base peut s'enrichir, et la
    // prochaine ouverture refera la recherche.
    final empty = value is List && value.isEmpty;
    if (!empty) await _cache.write(key, encode(value));
    return value;
  }

  Future<List<String>> getPhotos(String input) {
    final vin = _vin(input);
    return _cached<List<String>>(
      'photos::$vin',
      (j) => List<String>.from(j as List),
      (v) => v,
      () => _api.getPhotos(vin),
    );
  }

  /// Relevés du plus récent au plus ancien.
  Future<List<MileageRecord>> getMileageHistory(String input) {
    final vin = _vin(input);
    return _cached<List<MileageRecord>>(
      'mileage::$vin',
      (j) => (j as List)
          .map((e) => MileageRecord.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      (v) => v.map((r) => r.toJson()).toList(),
      () => _api.getMileageHistory(vin),
    );
  }

  Future<StolenCheck> getStolenCheck(String input) {
    final vin = _vin(input);
    return _cached<StolenCheck>(
      'stolen::$vin',
      (j) => StolenCheck.fromJson(Map<String, dynamic>.from(j as Map)),
      (v) => v.toJson(),
      () => _api.getStolenCheck(vin),
    );
  }
}
