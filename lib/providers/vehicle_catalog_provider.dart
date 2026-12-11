import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/vehicle_catalog.dart';
import '../repositories/vehicle_repository.dart';

/// Repository partagé par toute l'application.
/// Remplaçable dans les tests : ProviderScope(overrides: [...]).
final vehicleRepositoryProvider = Provider<VehicleRepository>(
  (ref) => VehicleRepository.create(),
);

/// Liste des marques (mise en cache 7 jours).
final vehicleMakesProvider = FutureProvider<List<VehicleMake>>(
  (ref) => ref.watch(vehicleRepositoryProvider).getMakes(),
);

/// Paramètres de la liste des modèles.
class ModelsQuery {
  final String make;
  final int? year;
  const ModelsQuery(this.make, {this.year});

  @override
  bool operator ==(Object other) =>
      other is ModelsQuery && other.make == make && other.year == year;
  @override
  int get hashCode => Object.hash(make, year);
}

/// Modèles d'une marque, éventuellement pour une année donnée.
final vehicleModelsProvider =
    FutureProvider.family<List<VehicleModelName>, ModelsQuery>(
  (ref, q) =>
      ref.watch(vehicleRepositoryProvider).getModels(q.make, year: q.year),
);

/// Décodage d'un VIN. autoDispose : libéré quand l'écran se ferme.
final vinDecodeProvider =
    FutureProvider.autoDispose.family<VinDecodeResult, String>(
  (ref, vin) => ref.watch(vehicleRepositoryProvider).decodeVin(vin),
);

/// Paramètres de recherche des fiches techniques.
class SpecsQuery {
  final String make;
  final String? model;
  final int? year;
  const SpecsQuery(this.make, {this.model, this.year});

  @override
  bool operator ==(Object other) =>
      other is SpecsQuery &&
      other.make == make &&
      other.model == model &&
      other.year == year;
  @override
  int get hashCode => Object.hash(make, model, year);
}

/// Fiches techniques détaillées (API Ninjas premium ; vide sinon).
final carSpecificationsProvider =
    FutureProvider.autoDispose.family<List<CarSpecification>, SpecsQuery>(
  (ref, q) => ref
      .watch(vehicleRepositoryProvider)
      .getSpecifications(make: q.make, model: q.model, year: q.year),
);
