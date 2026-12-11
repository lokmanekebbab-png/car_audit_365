import 'dart:developer';

import 'package:caraudit/components/custom_drop_down.dart';
import 'package:caraudit/components/menu_selector.dart';
import 'package:caraudit/constants/colors.dart';
import 'package:caraudit/constants/dimens.dart';
import 'package:caraudit/models/vehicle_catalog.dart';
import 'package:caraudit/providers/vehicle_catalog_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Étape 1 de l'ajout d'une voiture : marque, modèle, moteur, année.
///
/// Marques et modèles viennent du catalogue véhicules (catalogue local
/// + API Ninjas + NHTSA vPIC, voir VehicleRepository). Les moteurs viennent
/// des fiches API Ninjas premium si disponibles, sinon de [carModels].
class CarBasicsFragment extends ConsumerStatefulWidget {
  const CarBasicsFragment({super.key});

  @override
  ConsumerState<CarBasicsFragment> createState() => _CarBasicsFragmentState();
}

class _CarBasicsFragmentState extends ConsumerState<CarBasicsFragment>
    with AutomaticKeepAliveClientMixin {
  static const String _unknownEngine = 'Non précisé';

  String? selectedManufacturer;
  String? selectedModel;
  String selectedEngine = _unknownEngine;
  String selectedYear = DateTime.now().year.toString();

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final makesAsync = ref.watch(vehicleMakesProvider);

    return SingleChildScrollView(
      child: Column(
        children: [
          Container(
            decoration: BoxDecoration(
                color: kDetailedCardGrey,
                borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(bottom: 8, left: 4, right: 4),
                    child: Text(
                      "Add Your Basic Car Information",
                      style: TextStyle(
                          fontSize: 14,
                          color: Colors.black,
                          fontWeight: FontWeight.w600),
                    ),
                  ),
                  SPACE_BIG,
                  makesAsync.when(
                    loading: () =>
                        const _LoadingField(label: "Your car manufacturer"),
                    error: (e, _) => _ErrorField(
                      label: "Your car manufacturer",
                      onRetry: () => ref.invalidate(vehicleMakesProvider),
                    ),
                    data: (makes) => _buildMakeDropDown(makes),
                  ),
                  SPACE_SMALL,
                  if (selectedManufacturer != null) _buildModelSection(),
                  SPACE_SMALL,
                  CustomDropDown(
                    label: "Your car year",
                    initialValue: selectedYear,
                    options: List.generate(
                            80, (index) => DateTime.now().year - index)
                        .map((e) => Option(e, e.toString()))
                        .toList(),
                    onSelected: (chosen) {
                      if (chosen != null) {
                        setState(() {
                          log(chosen.toString(), name: "year");
                          selectedYear = chosen;
                        });
                      }
                    },
                  ),
                  SPACE_SMALL,
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMakeDropDown(List<VehicleMake> makes) {
    if (makes.isEmpty) {
      return _ErrorField(
        label: "Your car manufacturer",
        onRetry: () => ref.invalidate(vehicleMakesProvider),
      );
    }
    final current = selectedManufacturer ?? makes.first.name;
    if (selectedManufacturer == null) {
      // Première construction : on retient la marque affichée par défaut.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && selectedManufacturer == null) {
          setState(() => selectedManufacturer = current);
        }
      });
    }
    return CustomDropDown(
      label: "Your car manufacturer",
      initialValue: current,
      options: makes.map((m) => Option(m.name, m.name)).toList(),
      onSelected: (chosen) {
        if (chosen != null && chosen != selectedManufacturer) {
          setState(() {
            log(chosen.toString(), name: "manufacturer");
            selectedManufacturer = chosen;
            selectedModel = null;
            selectedEngine = _unknownEngine;
          });
        }
      },
    );
  }

  Widget _buildModelSection() {
    final make = selectedManufacturer!;
    final modelsAsync = ref.watch(vehicleModelsProvider(ModelsQuery(make)));

    return modelsAsync.when(
      loading: () => const _LoadingField(label: "Your car model"),
      error: (e, _) => _ErrorField(
        label: "Your car model",
        onRetry: () => ref.invalidate(vehicleModelsProvider(ModelsQuery(make))),
      ),
      data: (models) {
        final names = models.map((m) => m.name).toList();
        if (names.isEmpty) names.add('Autre');
        final model =
            (selectedModel != null && names.contains(selectedModel))
                ? selectedModel!
                : names.first;
        return Column(
          children: [
            CustomDropDown(
              label: "Your car model",
              initialValue: model,
              options: names.map((n) => Option(n, n)).toList(),
              onSelected: (chosen) {
                if (chosen != null) {
                  setState(() {
                    log(chosen.toString(), name: "model");
                    selectedModel = chosen;
                    selectedEngine = _unknownEngine;
                  });
                }
              },
            ),
            SPACE_SMALL,
            _buildEngineDropDown(make, model),
          ],
        );
      },
    );
  }

  Widget _buildEngineDropDown(String make, String model) {
    final specsAsync = ref.watch(carSpecificationsProvider(SpecsQuery(make,
        model: model, year: int.tryParse(selectedYear))));
    final fromApi = specsAsync.valueOrNull
            ?.map((s) => s.engine ?? s.name)
            .whereType<String>()
            .toSet()
            .toList() ??
        const <String>[];
    final fromLocal = carModels[make]?[model] ?? const <String>[];
    final engines = <String>{...fromApi, ...fromLocal, _unknownEngine}.toList();
    final engine =
        engines.contains(selectedEngine) ? selectedEngine : engines.first;

    return CustomDropDown(
      label: "Your car engine",
      initialValue: engine,
      options: engines.map((e) => Option(e, e)).toList(),
      onSelected: (chosen) {
        if (chosen != null) {
          setState(() {
            log(chosen.toString(), name: "engine");
            selectedEngine = chosen;
          });
        }
      },
    );
  }

  @override
  bool get wantKeepAlive => true;
}

class _LoadingField extends StatelessWidget {
  final String label;
  const _LoadingField({required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8, left: 4, right: 4),
          child: Text(label,
              style: const TextStyle(
                  fontSize: 14,
                  color: Colors.black,
                  fontWeight: FontWeight.w500)),
        ),
        Container(
          height: 48,
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: kBorderColor),
            borderRadius: BorderRadius.circular(12),
          ),
          alignment: Alignment.center,
          child: const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      ],
    );
  }
}

class _ErrorField extends StatelessWidget {
  final String label;
  final VoidCallback onRetry;
  const _ErrorField({required this.label, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8, left: 4, right: 4),
          child: Text(label,
              style: const TextStyle(
                  fontSize: 14,
                  color: Colors.black,
                  fontWeight: FontWeight.w500)),
        ),
        Row(
          children: [
            const Expanded(
              child: Text('Liste indisponible.',
                  style: TextStyle(color: kRedColor)),
            ),
            TextButton(onPressed: onRetry, child: const Text('Réessayer')),
          ],
        ),
      ],
    );
  }
}

/// Motorisations connues, utilisées pour proposer des moteurs quand l'API
/// ne fournit pas de fiche technique (API Ninjas premium non configurée).
Map<String, Map<String, List<String>>> carModels = {
  'Toyota': {
    'Camry': ['2.5L Inline-4', '3.5L V6'],
    'Corolla': ['1.8L Inline-4'],
    'Rav4': ['2.5L Inline-4', '2.5L Inline-4 Hybrid'],
    'Highlander': ['3.5L V6', '2.5L Inline-4 Hybrid'],
    'Prius': ['1.8L Inline-4 Hybrid'],
  },
  'Ford': {
    'F-150': ['3.3L V6', '2.7L V6', '3.5L V6', '5.0L V8', '3.5L V6 Hybrid'],
    'Escape': ['1.5L Inline-3', '2.0L Inline-4', '2.5L Inline-4 Hybrid'],
    'Focus': ['2.0L Inline-4'],
    'Mustang': ['2.3L Inline-4', '5.0L V8'],
    'Explorer': ['2.3L Inline-4', '3.0L V6'],
  },
  'Chevrolet': {
    'Silverado': ['4.3L V6', '2.7L Inline-4', '5.3L V8', '6.2L V8'],
    'Equinox': ['1.5L Inline-4', '2.0L Inline-4'],
    'Malibu': ['1.5L Inline-4', '2.0L Inline-4'],
    'Tahoe': ['5.3L V8', '6.2L V8'],
    'Camaro': ['2.0L Inline-4', '3.6L V6', '6.2L V8'],
  },
  'Honda': {
    'Accord': ['1.5L Inline-4', '2.0L Inline-4'],
    'Civic': ['2.0L Inline-4', '1.5L Inline-4 Turbo', 'Type R'],
    'CR-V': ['1.5L Inline-4 Turbo'],
    'Pilot': ['3.5L V6'],
    'Odyssey': ['3.5L V6'],
  },
  'Volkswagen': {
    'Jetta': ['1.4L Inline-4', 'GLI'],
    'Passat': ['2.0L Inline-4'],
    'Tiguan': ['2.0L Inline-4'],
    'Atlas': ['2.0L Inline-4', 'V6'],
    'Golf': ['1.4L Inline-4', 'GTI', 'Golf R'],
  },
  'BMW': {
    '3 Series': ['2.0L Inline-4', '3.0L Inline-6'],
    '5 Series': ['2.0L Inline-4', '3.0L Inline-6', '4.4L V8'],
    'X3': ['2.0L Inline-4', '3.0L Inline-6'],
    'X5': ['3.0L Inline-6', '4.4L V8', '3.0L Inline-6 Hybrid'],
    '7 Series': ['3.0L Inline-6', '4.4L V8', '6.6L V12'],
  },
  'Mercedes-Benz': {
    'C-Class': ['2.0L Inline-4', '3.0L Inline-6', '4.0L V8'],
    'E-Class': ['2.0L Inline-4', '3.0L Inline-6', '4.0L V8'],
    'GLE': ['2.0L Inline-4', '3.0L Inline-6', '4.0L V8'],
    'GLC': ['2.0L Inline-4', '3.0L Inline-6'],
    'S-Class': ['3.0L Inline-6', '4.0L V8', '6.0L V12'],
  },
  'Nissan': {
    'Altima': ['2.5L Inline-4', '2.0L VC-Turbo'],
    'Maxima': ['3.5L V6'],
    'Rogue': ['2.5L Inline-4'],
    'Pathfinder': ['3.5L V6'],
    'Titan': ['5.6L V8'],
  },
  'Audi': {
    'A4': ['2.0L Inline-4', '3.0L V6'],
    'Q5': ['2.0L Inline-4', '3.0L V6'],
    'A6': ['2.0L Inline-4', '3.0L V6'],
    'Q7': ['2.0L Inline-4', '3.0L V6'],
    'Q3': ['2.0L Inline-4'],
  },
  'Hyundai': {
    'Elantra': ['2.0L Inline-4', '1.6L Inline-4 Turbo'],
    'Sonata': ['2.5L Inline-4', '1.6L Inline-4 Turbo'],
    'Tucson': ['2.5L Inline-4'],
    'Santa Fe': ['2.5L Inline-4', '2.5L Inline-4 Turbo'],
    'Kona': ['2.0L Inline-4', '1.6L Inline-4 Turbo'],
  },
  'Tesla': {
    'Model S': ['Long Range', 'Plaid'],
    'Model 3': ['Standard Range Plus', 'Long Range', 'Performance'],
    'Model X': ['Long Range', 'Plaid'],
    'Model Y': ['Standard Range Plus', 'Long Range', 'Performance'],
  },
  'Subaru': {
    'Outback': ['2.5L Flat-4', '2.4L Flat-4 Turbo'],
    'Forester': ['2.5L Flat-4'],
    'Impreza': ['2.0L Flat-4'],
    'Legacy': ['2.5L Flat-4', '2.4L Flat-4 Turbo'],
    'Crosstrek': ['2.0L Flat-4'],
  },
  'Mazda': {
    'Mazda3': ['2.0L Inline-4', '2.5L Inline-4'],
    'Mazda6': ['2.5L Inline-4'],
    'CX-5': ['2.5L Inline-4'],
    'CX-9': ['2.5L Inline-4 Turbo'],
    'MX-5': ['2.0L Inline-4'],
  },
  'Kia': {
    'Optima': ['2.5L Inline-4', '1.6L Inline-4 Turbo'],
    'Sorento': ['2.5L Inline-4', '2.5L Inline-4 Turbo', '3.5L V6'],
    'Sportage': ['2.4L Inline-4', '2.5L Inline-4 Turbo'],
    'Telluride': ['3.8L V6'],
    'Soul': ['2.0L Inline-4'],
  },
  'Fiat': {
    '500': ['1.4L Inline-4'],
    '124 Spider': ['1.4L Inline-4 Turbo'],
    '500X': ['1.3L Inline-4 Turbo'],
    '500L': ['1.4L Inline-4 Turbo'],
    '500e': ['Electric Motor'],
  },
};
