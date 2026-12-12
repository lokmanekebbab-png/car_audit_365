import 'package:caraudit/api/vehicle/api_exception.dart';
import 'package:caraudit/components/custom_button.dart';
import 'package:caraudit/components/sheet_header_widget.dart';
import 'package:caraudit/components/text_field.dart';
import 'package:caraudit/constants/colors.dart';
import 'package:caraudit/constants/dimens.dart';
import 'package:caraudit/constants/formatters.dart';
import 'package:caraudit/helpers/dz_plate.dart';
import 'package:caraudit/helpers/navigator.dart';
import 'package:caraudit/helpers/sheeter.dart';
import 'package:caraudit/models/car_model.dart';
import 'package:caraudit/helpers/vin_utils.dart';
import 'package:caraudit/providers/search_car_provider.dart';
import 'package:caraudit/providers/vehicle_catalog_provider.dart';
import 'package:caraudit/ui/car/view_car_screen.dart';
import 'package:caraudit/ui/verify_car/verify_car_form.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

class SearchSheet extends ConsumerStatefulWidget {
  const SearchSheet({super.key});

  @override
  ConsumerState<SearchSheet> createState() => _SearchSheetState();
}

class _SearchSheetState extends ConsumerState<SearchSheet> {
  final _formKey = GlobalKey<FormState>();
  bool _searching = false;

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SheetHeaderWidget(
              title: "Search for a car",
              onActionClicked: () {
                ref.read(searchCarProvider.notifier).resetFormControllers();
              }),
          const Padding(
            padding: EdgeInsets.only(bottom: 8, left: 4, right: 4),
            child: Text(
              'Enter search type',
              style: TextStyle(
                  fontSize: 14,
                  color: Colors.black,
                  fontWeight: FontWeight.w500),
            ),
          ),
          SPACE_SMALL,
          ChipSelector(
            initialIndex: ref.read(searchCarProvider).usePlate ? 0 : 1,
            onSelected: (index) =>
                ref.read(searchCarProvider.notifier).setUsePlate(index == 0),
          ),
          SPACE_HUGE,
          Padding(
            padding: const EdgeInsets.only(bottom: 8, left: 4, right: 4),
            child: Text(
              'Enter your car ${ref.watch(searchCarProvider).usePlate ? "plate" : "vin"} number',
              style: const TextStyle(
                  fontSize: 14,
                  color: Colors.black,
                  fontWeight: FontWeight.w500),
            ),
          ),
          ref.watch(searchCarProvider).usePlate
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 6,
                      child: CustomTextField(
                        keyboardType: TextInputType.number,
                        hideLabel: true,
                        hint: '145556',
                        formatters: [
                          Formatters.digitsOnly,
                          LengthLimitingTextInputFormatter(6),
                        ],
                        controller: ref
                            .read(searchCarProvider.notifier)
                            .plateIdentifierCtr,
                        validator: DzPlate.validateSerial,
                        trailing: const InfoButton(),
                      ),
                    ),
                    SPACE_NORMAL,
                    Expanded(
                      flex: 5,
                      child: CustomTextField(
                        keyboardType: TextInputType.number,
                        hideLabel: true,
                        hint: '123',
                        controller:
                            ref.read(searchCarProvider.notifier).plateYearCtr,
                        formatters: [Formatters.digitsOnly],
                        validator: DzPlate.validateCategoryYear,
                        trailing: const InfoButton(),
                      ),
                    ),
                    SPACE_NORMAL,
                    Expanded(
                      flex: 4,
                      child: CustomTextField(
                        keyboardType: TextInputType.number,
                        hideLabel: true,
                        hint: '16',
                        controller: ref
                            .read(searchCarProvider.notifier)
                            .plateDistrictCtr,
                        formatters: [Formatters.digitsOnly],
                        validator: DzPlate.validateWilaya,
                        trailing: const InfoButton(),
                      ),
                    ),
                  ],
                )
              : CustomTextField(
                  hideLabel: true,
                  hint: 'VF15R440AJD183459',
                  controller:
                      ref.watch(searchCarProvider.notifier).vinNumberCtr,
                  validator: VinUtils.validate,
                  formatters: [VinInputFormatter()],
                  trailing: const InfoButton(),
                ),
          SPACE_HUGE,
          CustomButton.filled(
            text: _searching ? "" : "Search",
            enabled: !_searching,
            onPressed: _onSearch,
            child: _searching
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white),
                  )
                : null,
          ),
          SPACE_NORMAL,
        ],
      ),
    );
  }

  Future<void> _onSearch() async {
    if (!_formKey.currentState!.validate()) return;
    final notifier = ref.read(searchCarProvider.notifier);
    final usePlate = ref.read(searchCarProvider).usePlate;
    notifier.setPlateNumber();
    notifier.setVinNumber();

    // 1. Véhicules déjà connus de CarAudit365 (historique complet).
    final known = _findKnownCar(usePlate);
    if (known != null) {
      notifier.resetFormControllers();
      AppNavigator.fadeInPushReplacement(context, ViewCarScreen(car: known));
      return;
    }

    // 2. Plaque inconnue : aucune base publique des immatriculations
    //    algériennes n'existe, la recherche s'arrête ici.
    if (usePlate) {
      _showNotFound(
          "We didn't find any car matching the plate number that you entered");
      return;
    }

    // 3. VIN inconnu : identification du véhicule via les API.
    setState(() => _searching = true);
    try {
      final vin = VinUtils.normalize(notifier.vinNumberCtr.text);
      final result = await ref.read(vehicleRepositoryProvider).decodeVin(vin);
      if (!mounted) return;
      if (!result.isIdentified) {
        _showNotFound("Ce VIN n'est reconnu par aucune base constructeur.");
        return;
      }
      notifier.resetFormControllers();
      AppNavigator.fadeInPushReplacement(
          context, ViewCarScreen(car: Car.fromVinDecode(result)));
    } on ApiException catch (e) {
      if (mounted) _showNotFound(e.userMessage);
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  Car? _findKnownCar(bool usePlate) {
    final notifier = ref.read(searchCarProvider.notifier);
    if (usePlate) {
      final plate = DzPlate.fromParts(
        serial: notifier.plateIdentifierCtr.text,
        categoryAndYear: notifier.plateYearCtr.text,
        wilaya: notifier.plateDistrictCtr.text,
      );
      if (plate == null) return null;
      return getMyCars()
          .where((c) => c.plateNumber == plate.formatted)
          .firstOrNull;
    }
    final vin = VinUtils.normalize(notifier.vinNumberCtr.text);
    return getMyCars()
        .where((c) => c.vinNumber.isNotEmpty && c.vinNumber == vin)
        .firstOrNull;
  }

  void _showNotFound(String message) {
    Sheeter.showCupertinoSheet(context, _buildNotFound(message));
  }

  Widget _buildNotFound(String message) {
    return Builder(builder: (sheetContext) {
      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: SvgPicture.asset(
              'assets/icons/ic_not_found.svg',
            ),
          ),
          const Text(
            "CAR NOT FOUND",
            style: TextStyle(
                color: Colors.black, fontSize: 16, fontWeight: FontWeight.w700),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: kSecondaryGrey),
            ),
          ),
          CustomButton.filled(
            text: "Search again",
            onPressed: () => AppNavigator.pop(sheetContext),
          ),
        ],
      );
    });
  }
}

class ChipSelector extends StatefulWidget {
  final Function(int) onSelected;
  final int initialIndex;

  const ChipSelector(
      {super.key, required this.onSelected, this.initialIndex = 0});

  @override
  State createState() => _ChipSelectorState();
}

class _ChipSelectorState extends State<ChipSelector> {
  int selectedChipIndex = 0;

  List<String> chipLabels = ['With Plate number', 'With Vin number'];
  List<String> chipIcons = ["ic_plate", "ic_vin"];

  @override
  void initState() {
    selectedChipIndex = widget.initialIndex;
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List<Widget>.generate(chipLabels.length, (int index) {
        return Expanded(
          child: GestureDetector(
            onTap: () {
              setState(() {
                selectedChipIndex = index;
              });

              widget.onSelected(selectedChipIndex);
            },
            child: Padding(
              padding: const EdgeInsets.all(4.0),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
                decoration: BoxDecoration(
                  color: selectedChipIndex == index
                      ? AppColors.primary
                      : Colors.transparent,
                  border: selectedChipIndex != index
                      ? Border.all(color: kBorderColor)
                      : null,
                  borderRadius: BorderRadius.circular(8.0),
                ),
                child: Stack(
                  children: [
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SvgPicture.asset(
                          'assets/icons/${chipIcons[index]}.svg',
                          colorFilter: ColorFilter.mode(
                              selectedChipIndex == index
                                  ? Colors.white
                                  : kSecondaryGrey,
                              BlendMode.srcIn),
                        ),
                        SPACE_NORMAL,
                        Text(
                          chipLabels[index],
                          style: TextStyle(
                              color: selectedChipIndex == index
                                  ? Colors.white
                                  : kSecondaryGrey),
                        ),
                      ],
                    ),
                    const Positioned(
                        right: 0,
                        top: 0,
                        child: Icon(
                          Icons.check_circle_rounded,
                          color: Colors.white,
                          size: 16,
                        ))
                  ],
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}
