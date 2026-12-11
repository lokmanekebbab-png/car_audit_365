import 'package:caraudit/components/custom_button.dart';
import 'package:caraudit/components/menu_selector.dart';
import 'package:caraudit/constants/colors.dart';
import 'package:caraudit/helpers/sheeter.dart';
import 'package:flutter/material.dart';

class CustomDropDown extends StatelessWidget {
  final String label;
  final dynamic initialValue;
  final List<dynamic> options;
  final Function(dynamic) onSelected;
  final bool transparentBg;

  const CustomDropDown(
      {super.key,
      required this.initialValue,
      required this.options,
      required this.onSelected,
      required this.label,
      this.transparentBg = false});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8, left: 4, right: 4),
          child: Text(
            label,
            style: const TextStyle(
                fontSize: 14, color: Colors.black, fontWeight: FontWeight.w500),
          ),
        ),
        CustomButton.filled(
          height: 48,
          onPressed: () async => await Sheeter.showSheet(
            context,
            MenuSelector(
                options: options,
                isMultiSelect: false,
                initialValues: [initialValue],
                title: label),
            dismissible: false,
          ).then((chosen) {
            onSelected(chosen);
            return null;
          }),
          fillColor: transparentBg ? Colors.transparent : Colors.white,
          borderThickness: 1,
          borderColor: kBorderColor,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(initialValue),
                const Icon(Icons.arrow_drop_down_rounded)
              ],
            ),
          ),
        ),
      ],
    );
  }
}
