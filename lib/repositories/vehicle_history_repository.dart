import 'dart:developer';

import '../api/vehicle/api_exception.dart';
import '../api/vehicle/auto_dev_service.dart';
import '../api/vehicle/carapi_dev_service.dart';
import '../api/vehicle/carsxe_service.dart';
import '../api/vehicle/model_photos_service.dart';
import '../api/vehicle/nhtsa_recalls_service.dart';
import '../api/vehicle/sinoauto_service.dart';
import '../api/vehicle/vehicleapi_dev_service.dart';
import '../api/vehicle/vehicle_api_client.dart';
import '../api/vehicle/vehicle_api_config.dart';
import '../helpers/vin_utils.dart';
import '../models/vehicle_history.dart';
import 'vehicle_cache.dart';

/// Historique réel d'un véhicule, à partir de plusieurs bases en ligne :
///  - photos du véhicule : carapi.dev + auto.dev + vehicleapi.dev ;
///  - photos du modèle (secours) : CarsXE, puis Wikimedia Commons ;
///  - kilométrage : carapi.dev + vehicleapi.dev + SinoAuto360 (VIN chinois) ;
///  - accidents : SinoAuto360 (VIN chinois) ;
///  - contrôle de vol : carapi.dev ;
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
  final SinoAutoService? _sino;
  final VehicleApiDevService? _vehicleApi;
  final VehicleCache _cache;

  // Un même rapport sert à plusieurs écrans : un seul appel par VIN.
  final Map<String, Future<ListingReport>> _listings = {};
  final Map<String, Future<VehicleHistoryReport>> _sinoReports = {};

  VehicleHistoryRepository({
    required CarApiDevService api,
    AutoDevService? autoDev,
    CarsXeService? carsXe,
    ModelPhotosService? wikimedia,
    NhtsaRecallsService? recalls,
    SinoAutoService? sino,
    VehicleApiDevService? vehicleApi,
    VehicleCache? cache,
  })  : _carApi = api,
        _autoDev = autoDev,
        _carsXe = carsXe,
        _wikimedia = wikimedia,
        _recalls = recalls,
        _sino = sino,
        _vehicleApi = vehicleApi,
        _cache = cache ?? VehicleCache();

  factory VehicleHistoryRepository.create() {
    final client = VehicleApiClient();
    return VehicleHistoryRepository(
      api: CarApiDevService(client),
      autoDev: AutoDevService(client),
      carsXe: CarsXeService(client),
      wikimedia: ModelPhotosService(client),
      recalls: NhtsaRecallsService(client),
      sino: SinoAutoService(client),
      vehicleApi: VehicleApiDevService(client),
    );
  }

  bool get _hasVehicleApi => _vehicleApi?.isConfigured ?? false;
  bool get _hasSino => _sino?.isConfigured ?? false;

  /// true si au moins une source de kilométrage est configurée.
  bool get isConfigured => _carApi.isConfigured || _hasVehicleApi || _hasSino;

  Future<ListingReport> _listing(String vin) =>
      _listings[vin] ??= _vehicleApi!.searchVin(vin).catchError((Object e) {
        _listings.remove(vin);
        throw e;
      });

  Future<VehicleHistoryReport> _sinoReport(String vin) =>
      _sinoReports[vin] ??= _sino!.history(vin).catchError((Object e) {
        _sinoReports.remove(vin);
        throw e;
      });

  /// Interroge plusieurs sources en parallèle. Une source en panne est
  /// ignorée ; si toutes échouent, la dernière erreur est remontée.
  static Future<Map<String, T>> _gather<T>(
      Map<String, Future<T> Function()> sources, String what) async {
    final out = <String, T>{};
    ApiException? lastError;
    await Future.wait(sources.entries.map((e) async {
      try {
        out[e.key] = await e.value();
      } on ApiException catch (err) {
        log('${e.key} $what: $err', name: 'VehicleHistory');
        lastError = err;
      }
    }));
    if (out.isEmpty && lastError != null) throw lastError!;
    return out;
  }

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
      final results = await _gather<List<String>>({
        if (_carApi.isConfigured) 'carapi.dev': () => _carApi.getPhotos(vin),
        if (_autoDev?.isConfigured ?? false)
          'auto.dev': () => _autoDev!.getPhotos(vin),
        if (_hasVehicleApi)
          'vehicleapi.dev': () async => (await _listing(vin)).photos,
      }, 'photos');
      final urls = <String>[];
      final used = <String>[];
      for (final name in ['carapi.dev', 'auto.dev', 'vehicleapi.dev']) {
        final fresh = (results[name] ?? const [])
            .where((u) => !urls.contains(u))
            .toList();
        if (fresh.isNotEmpty) {
          urls.addAll(fresh);
          used.add(name);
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

  /// Relevés de toutes les sources, du plus récent au plus ancien.
  Future<List<MileageRecord>> getMileageHistory(String input) {
    final vin = _vin(input);
    return _cached<List<MileageRecord>>(
      'mileage2::$vin',
      (j) => (j as List)
          .map((e) => MileageRecord.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      (v) => v.map((r) => r.toJson()).toList(),
      (v) => v.isEmpty,
      () async {
        if (!isConfigured) {
          throw const ApiException(
              ApiErrorType.unauthorized, 'Aucune source de kilométrage');
        }
        final results = await _gather<List<MileageRecord>>({
          if (_carApi.isConfigured)
            'carapi.dev': () => _carApi.getMileageHistory(vin),
          if (_hasVehicleApi)
            'vehicleapi.dev': () async => (await _listing(vin)).mileage,
          if (_hasSino && SinoAutoService.isChinese(vin))
            'SinoAuto360': () async => (await _sinoReport(vin)).mileage,
        }, 'kilométrage');
        final all = <MileageRecord>[];
        final seen = <String>{};
        for (final r in results.values.expand((l) => l)) {
          final day = r.date.toIso8601String().substring(0, 10);
          if (seen.add('${r.mileage}::$day')) all.add(r);
        }
        all.sort((a, b) => b.date.compareTo(a.date));
        return all;
      },
    );
  }

  /// Accidents déclarés. Seule SinoAuto360 (VIN chinois) en publie parmi
  /// les sources branchées. [AccidentsResult.checked] liste les bases
  /// réellement consultées.
  Future<AccidentsResult> getAccidents(String input) async {
    final vin = _vin(input);
    if (!(_hasSino && SinoAutoService.isChinese(vin))) {
      return const AccidentsResult();
    }
    final report = await _sinoReport(vin);
    return AccidentsResult(
        records: report.accidents, checked: const ['SinoAuto360']);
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
