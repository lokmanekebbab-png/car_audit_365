import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/vehicle/api_exception.dart';
import '../api/vehicle/model_photos_service.dart';
import '../api/vehicle/vehicle_api_client.dart';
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

final modelPhotosServiceProvider = Provider<ModelPhotosService>(
  (ref) => ModelPhotosService(VehicleApiClient()),
);

/// Photos du modèle (« Peugeot 308 ») sur Wikimedia Commons : plan B
/// quand le véhicule précis n'a pas de photo. Liste vide en cas d'erreur.
final modelPhotosProvider =
    FutureProvider.autoDispose.family<List<String>, String>((ref, query) async {
  try {
    return await ref.watch(modelPhotosServiceProvider).search(query);
  } on ApiException {
    return const [];
  }
});
