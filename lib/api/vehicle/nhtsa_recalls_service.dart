import '../../models/vehicle_history.dart';
import 'api_exception.dart';
import 'vehicle_api_client.dart';
import 'vehicle_api_config.dart';

/// Rappels constructeur publiés par la NHTSA (marché américain).
/// Gratuit, sans clé : https://api.nhtsa.gov/recalls/recallsByVehicle
class NhtsaRecallsService {
  final VehicleApiClient _client;

  NhtsaRecallsService(this._client);

  Future<List<RecallRecord>> recalls(
      String make, String model, int year) async {
    final uri = Uri.parse(VehicleApiConfig.nhtsaRecallsUrl).replace(
        queryParameters: {'make': make, 'model': model, 'modelYear': '$year'});
    try {
      final json = await _client.getJson(uri);
      final list = json is Map ? json['results'] : null;
      return (list is List ? list : const [])
          .whereType<Map>()
          .map((r) => RecallRecord(
                campaign: '${r['NHTSACampaignNumber'] ?? ''}',
                component: '${r['Component'] ?? ''}',
                summary: '${r['Summary'] ?? ''}',
                date: '${r['ReportReceivedDate'] ?? ''}',
              ))
          .toList();
    } on ApiException catch (e) {
      // La NHTSA répond 400 quand le modèle n'existe pas sur le marché US.
      if (e.type == ApiErrorType.notFound ||
          e.type == ApiErrorType.invalidInput) {
        return const [];
      }
      rethrow;
    }
  }
}
