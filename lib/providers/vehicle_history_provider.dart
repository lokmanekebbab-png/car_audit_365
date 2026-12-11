import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/vehicle/api_exception.dart';
import '../models/vehicle_history.dart';
import '../repositories/vehicle_history_repository.dart';

final vehicleHistoryRepositoryProvider = Provider<VehicleHistoryRepository>(
  (ref) => VehicleHistoryRepository.create(),
);

/// Photos réelles du véhicule (toutes sources), par VIN.
final vehiclePhotosProvider =
    FutureProvider.autoDispose.family<PhotoSet, String>(
  (ref, vin) => ref.watch(vehicleHistoryRepositoryProvider).getPhotos(vin),
);

/// Identifie un modèle : « Peugeot 308 2019 ».
class ModelQuery {
  final String make;
  final String model;
  final int? year;
  const ModelQuery(this.make, this.model, {this.year});

  @override
  bool operator ==(Object other) =>
      other is ModelQuery &&
      other.make == make &&
      other.model == model &&
      other.year == year;
  @override
  int get hashCode => Object.hash(make, model, year);

  @override
  String toString() =>
      [make, model, year?.toString()].whereType<String>().join(' ');
}

/// Photos du modèle (plan B quand le véhicule précis n'a pas de photo).
/// Vide en cas d'erreur.
final modelPhotosProvider =
    FutureProvider.autoDispose.family<PhotoSet, ModelQuery>((ref, q) async {
  try {
    return await ref
        .watch(vehicleHistoryRepositoryProvider)
        .getModelPhotos(q.make, q.model, year: q.year);
  } on ApiException {
    return const PhotoSet(exactVehicle: false);
  }
});

/// Relevés kilométriques réels, du plus récent au plus ancien.
final mileageHistoryProvider =
    FutureProvider.autoDispose.family<List<MileageRecord>, String>(
  (ref, vin) =>
      ref.watch(vehicleHistoryRepositoryProvider).getMileageHistory(vin),
);

/// Contrôle de vol dans les registres européens.
final stolenCheckProvider =
    FutureProvider.autoDispose.family<StolenCheck, String>(
  (ref, vin) => ref.watch(vehicleHistoryRepositoryProvider).getStolenCheck(vin),
);

/// Rappels constructeur NHTSA pour un modèle et une année.
final recallsProvider =
    FutureProvider.autoDispose.family<List<RecallRecord>, ModelQuery>(
  (ref, q) => ref
      .watch(vehicleHistoryRepositoryProvider)
      .getRecalls(q.make, q.model, q.year ?? 0),
);

/// Accidents déclarés (SinoAuto360 pour les VIN chinois).
final accidentsProvider =
    FutureProvider.autoDispose.family<AccidentsResult, String>(
  (ref, vin) => ref.watch(vehicleHistoryRepositoryProvider).getAccidents(vin),
);
