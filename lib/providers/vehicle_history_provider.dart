import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/vehicle_history.dart';
import '../repositories/vehicle_history_repository.dart';

final vehicleHistoryRepositoryProvider = Provider<VehicleHistoryRepository>(
  (ref) => VehicleHistoryRepository.create(),
);

/// Photos réelles du véhicule (URL), par VIN.
final vehiclePhotosProvider =
    FutureProvider.autoDispose.family<List<String>, String>(
  (ref, vin) => ref.watch(vehicleHistoryRepositoryProvider).getPhotos(vin),
);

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
