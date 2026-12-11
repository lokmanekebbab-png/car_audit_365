import 'dart:developer';

import 'package:caraudit/components/custom_drop_down.dart';
import 'package:caraudit/components/menu_selector.dart';
import 'package:caraudit/constants/colors.dart';
import 'package:caraudit/constants/dimens.dart';
import 'package:flutter/material.dart';

class CarBasicsFragment extends StatefulWidget {
  const CarBasicsFragment({super.key});

  @override
  State<CarBasicsFragment> createState() => _CarBasicsFragmentState();
}

class _CarBasicsFragmentState extends State<CarBasicsFragment>
    with AutomaticKeepAliveClientMixin {
  late String selectedManufacturer;

  late String selectedModel;

  late String selectedEngine;

  late String selectedYear;

  @override
  void initState() {
    selectedManufacturer = carModels.keys.first;
    selectedModel = carModels[selectedManufacturer]!.keys.first;
    selectedEngine = carModels[selectedManufacturer]![selectedModel]!.first;
    selectedYear = "2000";
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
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
                  CustomDropDown(
                    label: "Your car manufacturer",
                    initialValue: selectedManufacturer,
                    options: carModels.keys.map((e) => Option(e, e)).toList(),
                    onSelected: (chosen) {
                      if (chosen != null) {
                        setState(() {
                          log(chosen.toString(), name: "manufacturer");
                          selectedManufacturer = chosen;
                          selectedModel =
                              carModels[selectedManufacturer]!.keys.first;
                          selectedEngine =
                              carModels[selectedManufacturer]![selectedModel]!
                                  .first;
                        });
                      }
                    },
                  ),
                  SPACE_SMALL,
                  CustomDropDown(
                    label: "Your car model",
                    initialValue: selectedModel,
                    options: carModels[selectedManufacturer]!
                        .keys
                        .map((e) => Option(e, e))
                        .toList(),
                    onSelected: (chosen) {
                      if (chosen != null) {
                        setState(() {
                          log(chosen.toString(), name: "model");
                          selectedModel = chosen;
                          selectedEngine =
                              carModels[selectedManufacturer]![selectedModel]!
                                  .first;
                        });
                      }
                    },
                  ),
                  SPACE_SMALL,
                  CustomDropDown(
                    label: "Your car engine",
                    initialValue: selectedEngine,
                    options: carModels[selectedManufacturer]![selectedModel]!
                        .map((e) => Option(e, e))
                        .toList(),
                    onSelected: (chosen) {
                      if (chosen != null) {
                        setState(() {
                          log(chosen.toString(), name: "engine");
                          selectedEngine = chosen;
                        });
                      }
                    },
                  ),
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

  @override
  bool get wantKeepAlive => true;
}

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
