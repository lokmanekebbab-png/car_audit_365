import '../../models/vehicle_history.dart';
import 'api_exception.dart';
import 'vehicle_api_client.dart';
import 'vehicle_api_config.dart';

/// vehicleapi.dev : annonces et enchères réelles (Corée : Encar ; Chine :
/// Che168, Dongchedi, Guazi…) retrouvées par VIN, avec photos et
/// kilométrage. Documentation : https://vehicleapi.dev/docs
/// Authentification : en-tête x-api-key.
class VehicleApiDevService {
  final VehicleApiClient _client;
  final String _key;

  VehicleApiDevService(this._client, {String? apiKey})
      : _key = apiKey ?? VehicleApiConfig.vehicleApiKey;

  bool get isConfigured => _key.isNotEmpty;

  /// GET /api/search-vin/{vin} → { data: { year, manufacturer: { name },
  /// model: { name }, lots: [{ odometer: { km }, images: { normal: [] },
  /// location: { city: { name } }, domain: { name } }] } }
  Future<ListingReport> searchVin(String vin) async {
    if (!isConfigured) {
      throw const ApiException(
          ApiErrorType.unauthorized, 'Clé vehicleapi.dev absente');
    }
    final dynamic json;
    try {
      json = await _client.getJson(
        Uri.parse('${VehicleApiConfig.vehicleApiBaseUrl}/search-vin/$vin'),
        headers: {'x-api-key': _key},
        timeout: const Duration(seconds: 30),
      );
    } on ApiException catch (e) {
      if (e.type == ApiErrorType.notFound) return const ListingReport();
      rethrow;
    }
    final data =
        json is Map && json['data'] is Map ? json['data'] as Map : null;
    if (data == null) return const ListingReport();

    final photos = <String>[];
    final mileage = <MileageRecord>[];
    final places = <String>[];
    for (final lot in (data['lots'] is List ? data['lots'] as List : const [])
        .whereType<Map>()) {
      final images = lot['images'];
      final normal = images is Map ? images['normal'] : null;
      if (normal is List) {
        photos.addAll(normal
            .whereType<String>()
            .where((u) => u.startsWith('https://') && !photos.contains(u)));
      }
      final odo = lot['odometer'];
      final km = odo is Map ? odo['km'] : null;
      if (km is num && km > 0) {
        // Date de l'annonce si fournie, sinon date de consultation.
        final date = DateTime.tryParse(
                '${lot['updated_at'] ?? lot['created_at'] ?? lot['sale_date'] ?? ''}') ??
            DateTime.now();
        mileage.add(MileageRecord(
            mileage: km.round(), date: date, source: 'vehicleapi.dev'));
      }
      final loc = lot['location'];
      final city = loc is Map && loc['city'] is Map
          ? (loc['city'] as Map)['name']
          : null;
      final domain =
          lot['domain'] is Map ? (lot['domain'] as Map)['name'] : null;
      final place = [domain, city].whereType<String>().join(' · ');
      if (place.isNotEmpty) places.add(place);
    }
    return ListingReport(photos: photos, mileage: mileage, places: places);
  }
}
