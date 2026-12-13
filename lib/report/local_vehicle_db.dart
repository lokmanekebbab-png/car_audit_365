import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../maintenance/plate_index.dart';
import '../models/vehicle_catalog.dart';
import '../models/vehicle_history.dart';
import 'car_report.dart';

/// Dossier vérifié d'un véhicule de la base CarAudit365 intégrée à l'appli.
class LocalVehicle {
  final String vin;

  /// Empreintes des plaques (voir [PlateIndex.key]) : jamais en clair.
  final List<String> plateKeys;
  final VinDecodeResult decode;
  final List<String> photos;
  final List<MileageRecord> mileage;
  final List<AccidentRecord> accidents;
  final List<ServiceRecord> services;
  final List<InspectionRecord> inspections;
  final List<ReportFact> facts;

  const LocalVehicle({
    required this.vin,
    required this.plateKeys,
    required this.decode,
    this.photos = const [],
    this.mileage = const [],
    this.accidents = const [],
    this.services = const [],
    this.inspections = const [],
    this.facts = const [],
  });

  factory LocalVehicle.fromJson(Map<String, dynamic> j) {
    final vin = (j['vin'] as String).toUpperCase();
    List<Map<String, dynamic>> list(String k) => ((j[k] as List?) ?? const [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    return LocalVehicle(
      vin: vin,
      plateKeys: List<String>.from(j['plates'] as List? ?? const []),
      decode: VinDecodeResult.fromJson({
        ...Map<String, dynamic>.from(j['decode'] as Map? ?? const {}),
        'vin': vin,
        'sources': [DataSource.caraudit365.name],
      }),
      photos: List<String>.from(j['photos'] as List? ?? const []),
      mileage: list('mileage').map(MileageRecord.fromJson).toList(),
      accidents: list('accidents').map(AccidentRecord.fromJson).toList(),
      services: list('services').map(ServiceRecord.fromJson).toList(),
      inspections: list('inspections').map(InspectionRecord.fromJson).toList(),
      facts: list('facts').map(ReportFact.fromJson).toList(),
    );
  }

  /// Rapport complet tiré du dossier (les rappels viennent des sources en
  /// ligne et sont ajoutés par [ReportBuilder]).
  CarReport toReport(
          {List<ReportRecall> recalls = const [], StolenCheck? stolen}) =>
      CarReport(
        vin: vin,
        generatedAt: DateTime.now(),
        decode: decode,
        photos: photos,
        photosExact: true,
        photoSources: const [kLocalDbSource],
        mileage: mileage,
        accidents: accidents,
        accidentSourcesChecked: const [kLocalDbSource],
        stolen: stolen,
        recalls: recalls,
        services: services,
        inspections: inspections,
        facts: facts,
      );
}

const kLocalDbSource = 'Base CarAudit365';

/// Base de véhicules CarAudit365 livrée avec l'appli
/// (assets/vehicle_db/index.json). Recherche par VIN ou par plaque
/// algérienne (empreinte SHA-256, comme dz_plates).
class LocalVehicleDb {
  LocalVehicleDb._();
  static final instance = LocalVehicleDb._();

  static const assetPath = 'assets/vehicle_db/index.json';

  Future<List<LocalVehicle>>? _loading;

  /// Pour les tests : remplace le contenu de la base.
  void debugSet(List<LocalVehicle>? vehicles) =>
      _loading = vehicles == null ? null : Future.value(vehicles);

  Future<List<LocalVehicle>> _all() => _loading ??= _load();

  Future<List<LocalVehicle>> _load() async {
    try {
      final raw = await rootBundle.loadString(assetPath);
      return parse(raw);
    } catch (_) {
      return const [];
    }
  }

  static List<LocalVehicle> parse(String raw) {
    final j = jsonDecode(raw) as Map<String, dynamic>;
    return ((j['vehicles'] as List?) ?? const [])
        .map((e) => LocalVehicle.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<LocalVehicle?> byVin(String vin) async {
    final v = vin.trim().toUpperCase();
    for (final car in await _all()) {
      if (car.vin == v) return car;
    }
    return null;
  }

  /// VIN du véhicule portant cette plaque algérienne, s'il est dans la base.
  Future<String?> vinForPlate(String plate) async {
    final key = PlateIndex.key(plate);
    for (final car in await _all()) {
      if (car.plateKeys.contains(key)) return car.vin;
    }
    return null;
  }
}
