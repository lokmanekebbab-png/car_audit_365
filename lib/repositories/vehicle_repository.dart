import 'dart:developer';

import '../api/vehicle/api_exception.dart';
import '../api/vehicle/api_ninjas_service.dart';
import '../api/vehicle/auto_dev_service.dart';
import '../api/vehicle/carapi_dev_service.dart';
import '../api/vehicle/cardog_service.dart';
import '../api/vehicle/carsxe_service.dart';
import '../api/vehicle/sinoauto_service.dart';
import '../api/vehicle/nhtsa_vpic_service.dart';
import '../api/vehicle/vehicle_api_client.dart';
import '../api/vehicle/vehicle_api_config.dart';
import '../helpers/vin_utils.dart';
import '../models/vehicle_catalog.dart';
import '../report/local_vehicle_db.dart';
import 'local_vehicle_catalog.dart';
import 'vehicle_cache.dart';

/// Point d'entrée unique des données véhicules pour l'application.
///
/// Il combine trois sources, de la plus fiable pour l'Algérie à la plus large :
///  1. le catalogue local (hors ligne, marques courantes en Algérie) ;
///  2. API Ninjas (si une clé est fournie) : marché mondial ;
///  3. NHTSA vPIC (gratuit) : décodage VIN et catalogue nord-américain.
///
/// Une source en panne n'empêche jamais les autres de répondre.
class VehicleRepository {
  final NhtsaVpicService _vpic;
  final ApiNinjasService _ninjas;
  final CarApiDevService? _carApi;
  final CarsXeService? _carsXe;
  final AutoDevService? _autoDev;
  final SinoAutoService? _sino;
  final CardogService? _cardog;
  final VehicleCache _cache;

  VehicleRepository({
    required NhtsaVpicService vpic,
    required ApiNinjasService ninjas,
    CarApiDevService? carApi,
    CarsXeService? carsXe,
    AutoDevService? autoDev,
    SinoAutoService? sino,
    CardogService? cardog,
    VehicleCache? cache,
  })  : _vpic = vpic,
        _ninjas = ninjas,
        _carApi = carApi,
        _carsXe = carsXe,
        _autoDev = autoDev,
        _sino = sino,
        _cardog = cardog,
        _cache = cache ?? VehicleCache();

  factory VehicleRepository.create() {
    final client = VehicleApiClient();
    return VehicleRepository(
      vpic: NhtsaVpicService(client),
      ninjas: ApiNinjasService(client),
      carApi: CarApiDevService(client),
      carsXe: CarsXeService(client),
      autoDev: AutoDevService(client),
      sino: SinoAutoService(client),
      cardog: CardogService(client),
    );
  }

  bool get hasDetailedSpecs => _ninjas.isPremium;

  // ---------------------------------------------------------------------------
  // Marques
  // ---------------------------------------------------------------------------

  /// Marques : les courantes en Algérie d'abord, puis toutes les autres
  /// par ordre alphabétique.
  Future<List<VehicleMake>> getMakes({bool forceRefresh = false}) async {
    const key = 'makes';
    if (!forceRefresh) {
      final cached = await _cache.read(
          key, VehicleApiConfig.catalogCacheTtl, _decodeMakes);
      if (cached != null) return cached;
    }

    final remote = <VehicleMake>[];
    var remoteOk = false;
    if (_ninjas.isConfigured) {
      try {
        remote.addAll(await _ninjas.getMakes());
        remoteOk = true;
      } on ApiException catch (e) {
        log('API Ninjas makes: $e', name: 'VehicleRepository');
      }
    }
    if (!remoteOk) {
      try {
        remote.addAll(await _vpic.getCarMakes());
        remoteOk = true;
      } on ApiException catch (e) {
        log('vPIC makes: $e', name: 'VehicleRepository');
      }
    }

    if (!remoteOk) {
      // Hors ligne : ancien cache s'il existe, sinon catalogue local.
      final stale = await _cache.read(
          key, VehicleApiConfig.catalogCacheTtl, _decodeMakes,
          allowExpired: true);
      return stale ?? _localMakes();
    }

    final merged = _mergeNames<VehicleMake>(
      _localMakes(),
      remote..sort((a, b) => a.name.compareTo(b.name)),
      (m) => m.name,
    );
    await _cache.write(key, merged.map((m) => m.toJson()).toList());
    return merged;
  }

  List<VehicleMake> _localMakes() =>
      localVehicleCatalog.keys.map((n) => VehicleMake(name: n)).toList();

  static List<VehicleMake> _decodeMakes(dynamic json) => (json as List)
      .map((e) => VehicleMake.fromJson(Map<String, dynamic>.from(e as Map)))
      .toList();

  // ---------------------------------------------------------------------------
  // Modèles
  // ---------------------------------------------------------------------------

  Future<List<VehicleModelName>> getModels(
    String make, {
    int? year,
    bool forceRefresh = false,
  }) async {
    final key = 'models::${_key(make)}::${year ?? 'all'}';
    if (!forceRefresh) {
      final cached = await _cache.read(
          key, VehicleApiConfig.catalogCacheTtl, _decodeModels);
      if (cached != null) return cached;
    }

    final local = _localModels(make);
    final remote = <VehicleModelName>[];
    var remoteOk = false;

    if (_ninjas.isConfigured) {
      try {
        remote.addAll(await _ninjas.getModels(make, year: year));
        remoteOk = true;
      } on ApiException catch (e) {
        log('API Ninjas models: $e', name: 'VehicleRepository');
      }
    }
    // vPIC est interrogé même après API Ninjas : il complète certains modèles.
    try {
      remote.addAll(await _vpic.getModels(make, year: year));
      remoteOk = true;
    } on ApiException catch (e) {
      log('vPIC models: $e', name: 'VehicleRepository');
    }

    if (!remoteOk) {
      final stale = await _cache.read(
          key, VehicleApiConfig.catalogCacheTtl, _decodeModels,
          allowExpired: true);
      return stale ?? local;
    }

    final merged = _mergeNames<VehicleModelName>(
      local,
      remote..sort((a, b) => a.name.compareTo(b.name)),
      (m) => m.name,
    );
    await _cache.write(key, merged.map((m) => m.toJson()).toList());
    return merged;
  }

  List<VehicleModelName> _localModels(String make) {
    final entry = localVehicleCatalog.entries
        .where((e) => _key(e.key) == _key(make))
        .firstOrNull;
    return (entry?.value ?? const <String>[])
        .map((n) => VehicleModelName(make: entry!.key, name: n))
        .toList();
  }

  static List<VehicleModelName> _decodeModels(dynamic json) => (json as List)
      .map(
          (e) => VehicleModelName.fromJson(Map<String, dynamic>.from(e as Map)))
      .toList();

  // ---------------------------------------------------------------------------
  // Décodage VIN
  // ---------------------------------------------------------------------------

  /// Décode un VIN : analyse locale + NHTSA vPIC, résultats fusionnés.
  /// Sans réseau, renvoie l'analyse locale (constructeur d'après le WMI).
  Future<VinDecodeResult> decodeVin(String input) async {
    final error = VinUtils.validate(input);
    if (error != null) {
      throw ApiException(ApiErrorType.invalidInput, error);
    }
    final vin = VinUtils.normalize(input);
    // Base CarAudit365 intégrée : dossier vérifié, prioritaire.
    final local = await LocalVehicleDb.instance.byVin(vin);
    if (local != null) return local.decode;
    final key = 'vin3::$vin'; // v2 : années européennes corrigées

    final cached =
        await _cache.read(key, VehicleApiConfig.vinCacheTtl, _decodeVinJson);
    if (cached != null) return cached;

    final offline = VinUtils.decodeOffline(vin);
    final northAmerican = VinUtils.isNorthAmerican(vin);

    // Sources à clé, en cascade : la suivante n'est interrogée que si le
    // modèle ou l'année manquent encore (économie de crédits).
    //  0. SinoAuto360 : véhicules chinois ;
    //  1. carapi.dev : très bon sur les véhicules européens ;
    //  2. CarsXE : décodeur international ;
    //  3. auto.dev : surtout Amérique du Nord.
    VinDecodeResult? carApi;
    final cascade = <String, Future<VinDecodeResult> Function()?>{
      // VIN chinois (commençant par L) : SinoAuto360 en premier.
      'SinoAuto360':
          ((_sino?.isConfigured ?? false) && SinoAutoService.isChinese(vin))
              ? () => _sino!.decodeVin(vin)
              : null,
      'Cardog':
          ((_cardog?.isConfigured ?? false) && SinoAutoService.isChinese(vin))
              ? () => _cardog!.decodeVin(vin)
              : null,
      'carapi.dev': (_carApi?.isConfigured ?? false)
          ? () => _carApi!.decodeVin(vin)
          : null,
      'CarsXE': (_carsXe?.isConfigured ?? false)
          ? () => _carsXe!.decodeVin(vin)
          : null,
      'auto.dev': (_autoDev?.isConfigured ?? false)
          ? () => _autoDev!.decodeVin(vin)
          : null,
    };
    for (final entry in cascade.entries) {
      final fetch = entry.value;
      if (fetch == null) continue;
      if (carApi != null && carApi.model != null && carApi.modelYear != null) {
        break;
      }
      try {
        final r = await fetch();
        carApi = carApi == null ? r : carApi.mergeWith(r);
      } on ApiException catch (e) {
        log('${entry.key} decode: $e', name: 'VehicleRepository');
      }
    }

    VinDecodeResult? vpic;
    ApiException? vpicError;
    try {
      vpic = await _vpic.decodeVin(vin);
      // Hors Amérique du Nord, l'année de vPIC peut tomber sur le mauvais
      // cycle de 30 ans (ex. 1989 au lieu de 2019) et ses messages
      // d'erreur ne concernent que les normes américaines.
      if (!northAmerican) vpic = vpic.withoutYearAndWarning();
    } on ApiException catch (e) {
      log('vPIC decode: $e', name: 'VehicleRepository');
      vpicError = e;
    }

    if (carApi == null && vpic == null) {
      final e = vpicError!;
      if (offline.isIdentified &&
          (e.type == ApiErrorType.noConnection ||
              e.type == ApiErrorType.timeout ||
              e.type == ApiErrorType.server)) {
        return VinDecodeResult(
          vin: offline.vin,
          make: offline.make,
          modelYear: offline.modelYear,
          plantCountry: offline.plantCountry,
          warning: 'Analyse hors ligne : seul le constructeur est identifié',
          sources: offline.sources,
        );
      }
      throw e;
    }

    var merged = carApi ?? vpic!;
    if (carApi != null && vpic != null) merged = carApi.mergeWith(vpic);
    merged = merged.mergeWith(offline);

    // Dernier recours pour l'année : 10e caractère, cycle le plus récent.
    if (merged.modelYear == null) {
      final estimate = VinUtils.probableModelYear(vin);
      if (estimate != null) {
        merged = VinDecodeResult(
          vin: vin,
          modelYear: estimate,
          warning: northAmerican
              ? null
              : 'Année estimée d\'après le numéro de châssis (à confirmer)',
        ).mergeWith(merged);
      }
    }

    if (merged.isIdentified) {
      await _cache.write(key, merged.toJson());
    }
    return merged;
  }

  static VinDecodeResult _decodeVinJson(dynamic json) =>
      VinDecodeResult.fromJson(Map<String, dynamic>.from(json as Map));

  // ---------------------------------------------------------------------------
  // Fiches techniques (API Ninjas premium)
  // ---------------------------------------------------------------------------

  /// Versions détaillées d'un modèle. Liste vide sans abonnement premium.
  Future<List<CarSpecification>> getSpecifications({
    required String make,
    String? model,
    int? year,
  }) async {
    if (!_ninjas.isPremium) return const [];
    return _ninjas.searchCars(make: make, model: model, year: year);
  }

  Future<void> clearCache() => _cache.clear();

  // ---------------------------------------------------------------------------
  // Fusion sans doublons (insensible à la casse et aux accents)
  // ---------------------------------------------------------------------------
  static List<T> _mergeNames<T>(
      List<T> first, List<T> second, String Function(T) nameOf) {
    final seen = <String>{};
    final out = <T>[];
    for (final item in [...first, ...second]) {
      if (seen.add(_key(nameOf(item)))) out.add(item);
    }
    return out;
  }

  static String _key(String s) {
    const from = 'àâäáãéèêëíìîïóòôöõúùûüçñšž';
    const to = 'aaaaaeeeeiiiiooooouuuucnsz';
    final lower = s.toLowerCase().trim();
    final b = StringBuffer();
    for (final ch in lower.split('')) {
      final i = from.indexOf(ch);
      b.write(i >= 0 ? to[i] : ch);
    }
    return b.toString().replaceAll(RegExp(r'[\s\-_]+'), ' ');
  }
}
