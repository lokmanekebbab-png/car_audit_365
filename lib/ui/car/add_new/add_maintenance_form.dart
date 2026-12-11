import 'package:caraudit/components/custom_button.dart';
import 'package:caraudit/components/custom_drop_down.dart';
import 'package:caraudit/components/text_field.dart';
import 'package:caraudit/constants/colors.dart';
import 'package:caraudit/constants/dimens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AddMaintenanceForm extends ConsumerStatefulWidget {
  final Function() onNext;

  const AddMaintenanceForm({
    super.key,
    required this.onNext,
  });

  @override
  ConsumerState<AddMaintenanceForm> createState() => _VerifyCarFormState();
}

class _VerifyCarFormState extends ConsumerState<AddMaintenanceForm> {
  DateTime _selectedDate = DateTime.now();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SPACE_NORMAL,
          CustomDropDown(
            label: "Maintenance type",
            initialValue: maintenanceTypes.first,
            options: maintenanceTypes,
            transparentBg: true,
            onSelected: (chosen) {},
          ),
          SPACE_NORMAL,
          CustomDropDown(
            label: "Select parts",
            initialValue: carParts.first,
            options: carParts,
            transparentBg: true,
            onSelected: (chosen) {},
          ),
          SPACE_NORMAL,
          CustomTextField(
            label: "Garage name",
            hint: 'Enter the garage name',
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Field cannot be empty';
              }
              return null;
            },
          ),
          SPACE_NORMAL,
          const Padding(
            padding: EdgeInsets.only(bottom: 8, left: 4, right: 4),
            child: Text(
              'Date',
              style: TextStyle(
                  fontSize: 14,
                  color: Colors.black,
                  fontWeight: FontWeight.w500),
            ),
          ),
          CustomButton.border(
            height: 48,
            borderColor: kBorderColor,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(_selectedDate.toString().split(" ").first),
                  const Icon(
                    Icons.calendar_month_rounded,
                    color: Colors.black45,
                  )
                ],
              ),
            ),
            onPressed: () async {
              _selectedDate = await showDatePicker(
                    context: context,
                    initialDate: _selectedDate,
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 6 * 30)),
                  ) ??
                  _selectedDate;
            },
          ),
          SPACE_BIG,
          CustomButton.filled(
            onPressed: () {
              widget.onNext();
            },
            text: "Add",
          ),
          SPACE_HUGE,
        ],
      ),
    );
  }
}

List<String> maintenanceTypes = [
  'Oil change',
  'Tire rotation',
  'Brake pad replacement',
  'Brake fluid flush',
  'Coolant flush',
  'Transmission fluid change',
  'Spark plug replacement',
  'Air filter replacement',
  'Fuel filter replacement',
  'Battery replacement',
  'Timing belt replacement',
  'Wheel alignment',
  'Wheel balancing',
  'Engine tune-up',
  'Suspension inspection',
  'Exhaust system inspection',
  'Radiator flush',
  'AC system recharge',
  'Headlight bulb replacement',
  'Wiper blade replacement',
  'Cabin air filter replacement',
  'Ignition system inspection'
];

List<String> carParts = [
  'Engine',
  'Transmission',
  'Brakes',
  'Suspension',
  'Exhaust system',
  'Radiator',
  'Battery',
  'Starter',
  'Alternator',
  'Fuel pump',
  'Ignition system',
  'Steering wheel',
  'Tires',
  'Wheels',
  'Axles',
  'Drive shaft',
  'Differential',
  'Fuel tank',
  'Catalytic converter',
  'Oxygen sensor',
  'Air conditioning system',
  'Heating system',
  'Cooling system',
  'Dashboard',
  'Instrument panel',
  'Seats',
  'Seat belts',
  'Airbags',
  'Lights',
  'Wipers',
  'Mirrors',
  'Door handles',
  'Locks',
  'Windows',
  'Sunroof',
  'Horn',
  'Radio',
  'Speakers',
  'GPS/navigation system',
  'Cruise control',
  'Central locking system',
  'Remote keyless entry',
  'Alarm system'
];
