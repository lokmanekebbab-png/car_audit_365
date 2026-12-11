import 'dart:developer';

import '../api/vehicle/api_exception.dart';
import '../api/vehicle/auto_dev_service.dart';
import '../api/vehicle/carapi_dev_service.dart';
import '../api/vehicle/carsxe_service.dart';
import '../api/vehicle/model_photos_service.dart';
import '../api/vehicle/nhtsa_recalls_service.dart';
import '../api/vehicle/vehicle_api_client.dart';
import '../api/vehicle/vehicle_api_config.dart';
import '../helpers/vin_utils.dart';
import '../models/vehicle_history.dart';
import 'vehicle_cache.dart';

/// Historique réel d'un véhicule, à partir de plusieurs bases en ligne :
///  - photos du véhicule : carapi.dev + auto.dev ;
///  - photos du modèle (secours) : CarsXE, puis Wikimedia Commons ;
///  - kilométrage et contrôle de vol : carapi.dev ;
///  - rappels constructeur : NHTSA.
///
/// Une source sans clé est ignorée ; une source en panne n'empêche pas les
/// autres de répondre. Les résultats non vides sont gardés 7 jours pour
/// économiser les crédits. Aucune donnée n'est inventée.
class VehicleHistoryRepository {
  final CarApiDevService _carApi;
  final AutoDevService? _autoDev;
  final CarsXeService? _carsXe;
  final ModelPhotosService? _wikimedia;
  final NhtsaRecallsService? _recalls;
  final VehicleCache _cache;

  VehicleHistoryRepository({
    required CarApiDevService api,
    AutoDevService? autoDev,
    CarsXeService? carsXe,
    ModelPhotosService? wikimedia,
    NhtsaRecallsService? recalls,
    VehicleCache? cache,
  })  : _carApi = api,
        _autoDev = autoDev,
        _carsXe = carsXe,
        _wikimedia = wikimedia,
        _recalls = recalls,
        _cache = cache ?? VehicleCache();

  factory VehicleHistoryRepository.create() {
    final client = VehicleApiClient();
    return VehicleHistoryRepository(
      api: CarApiDevService(client),
      autoDev: AutoDevService(client),
      carsXe: CarsXeService(client),
      wikimedia: ModelPhotosService(client),
      recalls: NhtsaRecallsService(client),
    );
  }

  /// true si la source du kilométrage et du contrôle de vol est configurée.
  bool get isConfigured => _carApi.isConfigured;

  String _vin(String input) {
    final error = VinUtils.validate(input);
    if (error != null) throw ApiException(ApiErrorType.invalidInput, error);
    return VinUtils.normalize(input);
  }

  Future<T> _cached<T>(
    String key,
    T Function(dynamic json) decode,
    Object? Function(T value) encode,
    bool Function(T value) isEmpty,
    Future<T> Function() fetch,
  ) async {
    final hit =
        await _cache.read(key, VehicleApiConfig.historyCacheTtl, decode);
    if (hit != null) return hit;
    final value = await fetch();
    // Un résultat vide n'est pas gardé : les bases s'enrichissent, et la
    // prochaine ouverture refera la recherche.
    if (!isEmpty(value)) await _cache.write(key, encode(value));
    return value;
  }

  static PhotoSet _decodePhotos(dynamic j) {
    final m = Map<String, dynamic>.from(j as Map);
    return PhotoSet(
      urls: List<String>.from(m['urls'] as List),
      sources: List<String>.from(m['sources'] as List),
      exactVehicle: m['exact'] != false,
    );
  }

  static Map<String, dynamic> _encodePhotos(PhotoSet p) =>
      {'urls': p.urls, 'sources': p.sources, 'exact': p.exactVehicle};

  /// Photos du véhicule précis, toutes sources réunies, sans doublon.
  Future<PhotoSet> getPhotos(String input) {
    final vin = _vin(input);
    return _cached<PhotoSet>(
        'photos2::$vin', _decodePhotos, _encodePhotos, (p) => p.isEmpty,
        () async {
      final sources = <String, Future<List<String>> Function()>{
        if (_carApi.isConfigured) 'carapi.dev': () => _carApi.getPhotos(vin),
        if (_autoDev?.isConfigured ?? false)
          'auto.dev': () => _autoDev!.getPhotos(vin),
      };
      if (sources.isEmpty) return const PhotoSet();

      final urls = <String>[];
      final used = <String>[];
      ApiException? lastError;
      var failures = 0;
      final results = await Future.wait(sources.entries.map((e) async {
        try {
          return MapEntry(e.key, await e.value());
        } on ApiException catch (err) {
          log('${e.key} photos: $err', name: 'VehicleHistory');
          lastError = err;
          failures++;
          return MapEntry(e.key, const <String>[]);
        }
      }));
      if (failures == sources.length) throw lastError!;
      for (final r in results) {
        final fresh = r.value.where((u) => !urls.contains(u)).toList();
        if (fresh.isNotEmpty) {
          urls.addAll(fresh);
          used.add(r.key);
        }
      }
      return PhotoSet(urls: urls, sources: used);
    });
  }

  /// Photos du MODÈLE (indicatives) : CarsXE si configuré, sinon ou à
  /// défaut Wikimedia Commons (gratuit).
  Future<PhotoSet> getModelPhotos(String make, String model, {int? year}) {
    final key = 'modelphotos::${make.toLowerCase()}::'
        '${model.toLowerCase()}::${year ?? ''}';
    return _cached<PhotoSet>(
        key, _decodePhotos, _encodePhotos, (p) => p.isEmpty, () async {
      final carsXe = _carsXe;
      if (carsXe != null && carsXe.isConfigured) {
        try {
          final urls = await carsXe.modelImages(make, model, year: year);
          if (urls.isNotEmpty) {
            return PhotoSet(
                urls: urls, sources: const ['CarsXE'], exactVehicle: false);
          }
        } on ApiException catch (e) {
          log('CarsXE images: $e', name: 'VehicleHistory');
        }
      }
      final wiki = _wikimedia;
      if (wiki != null) {
        try {
          final urls = await wiki.search('$make $model');
          return PhotoSet(
              urls: urls,
              sources: const ['Wikimedia Commons'],
              exactVehicle: false);
        } on ApiException catch (e) {
          log('Wikimedia: $e', name: 'VehicleHistory');
        }
      }
      return const PhotoSet(exactVehicle: false);
    });
  }

  /// Relevés du plus récent au plus ancien (carapi.dev).
  Future<List<MileageRecord>> getMileageHistory(String input) {
    final vin = _vin(input);
    return _cached<List<MileageRecord>>(
      'mileage::$vin',
      (j) => (j as List)
          .map((e) => MileageRecord.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      (v) => v.map((r) => r.toJson()).toList(),
      (v) => v.isEmpty,
      () => _carApi.getMileageHistory(vin),
    );
  }

  Future<StolenCheck> getStolenCheck(String input) {
    final vin = _vin(input);
    return _cached<StolenCheck>(
      'stolen::$vin',
      (j) => StolenCheck.fromJson(Map<String, dynamic>.from(j as Map)),
      (v) => v.toJson(),
      (_) => false,
      () => _carApi.getStolenCheck(vin),
    );
  }

  /// Rappels constructeur NHTSA (marché US). Vide si inconnu.
  Future<List<RecallRecord>> getRecalls(String make, String model, int year) {
    final r = _recalls;
    if (r == null) return Future.value(const []);
    return r.recalls(make, model, year);
  }
}
