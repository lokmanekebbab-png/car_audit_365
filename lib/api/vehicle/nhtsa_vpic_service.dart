import '../../models/vehicle_catalog.dart';
import 'api_exception.dart';
import 'vehicle_api_client.dart';
import 'vehicle_api_config.dart';

/// Accès à l'API NHTSA vPIC (gratuite, sans clé).
/// Documentation : https://vpic.nhtsa.dot.gov/api/
///
/// Limite : vPIC couvre surtout les véhicules du marché nord-américain.
/// Pour les modèles européens (Dacia, Peugeot…), la marque est souvent
/// reconnue mais le modèle peut manquer ; le repository complète alors
/// avec les autres sources.
class NhtsaVpicService {
  final VehicleApiClient _client;

  NhtsaVpicService(this._client);

  Uri _uri(String path, [Map<String, String> query = const {}]) =>
      Uri.parse('${VehicleApiConfig.vpicBaseUrl}/$path')
          .replace(queryParameters: {'format': 'json', ...query});

  /// Décode un VIN complet (17 caractères) ou partiel (`*` pour l'inconnu).
  /// GET /DecodeVinValues/{vin}?format=json[&modelyear=YYYY]
  Future<VinDecodeResult> decodeVin(String vin, {int? modelYear}) async {
    final json = await _client.getJson(_uri(
      'DecodeVinValues/${Uri.encodeComponent(vin)}',
      {if (modelYear != null) 'modelyear': '$modelYear'},
    ));
    final results = _results(json);
    if (results.isEmpty) {
      throw const ApiException(ApiErrorType.notFound, 'VIN non décodé');
    }
    return VinDecodeResult.fromVpic(results.first);
  }

  /// Marques de voitures particulières.
  /// GET /GetMakesForVehicleType/car?format=json
  Future<List<VehicleMake>> getCarMakes() async {
    final json = await _client.getJson(_uri('GetMakesForVehicleType/car'));
    return _results(json)
        .map(VehicleMake.fromVpic)
        .where((m) => m.name.isNotEmpty)
        .toSet()
        .toList()
      ..sort((a, b) => a.name.compareTo(b.name));
  }

  /// Modèles d'une marque, éventuellement filtrés par année (> 1995).
  /// GET /GetModelsForMake/{make}?format=json
  /// GET /GetModelsForMakeYear/make/{make}/modelyear/{year}?format=json
  Future<List<VehicleModelName>> getModels(String make, {int? year}) async {
    final m = Uri.encodeComponent(make.trim());
    final path = (year != null && year > 1995)
        ? 'GetModelsForMakeYear/make/$m/modelyear/$year'
        : 'GetModelsForMake/$m';
    final json = await _client.getJson(_uri(path));
    return _results(json)
        .map(VehicleModelName.fromVpic)
        .where((m) => m.name.isNotEmpty)
        .toSet()
        .toList()
      ..sort((a, b) => a.name.compareTo(b.name));
  }

  /// Enveloppe vPIC : { Count, Message, SearchCriteria, Results: [...] }.
  List<Map<String, dynamic>> _results(dynamic json) {
    if (json is! Map || json['Results'] is! List) {
      throw const ApiException(ApiErrorType.parsing, 'Réponse vPIC inattendue');
    }
    return (json['Results'] as List)
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }
}
