import 'package:caraudit/components/custom_button.dart';
import 'package:caraudit/components/text_field.dart';
import 'package:caraudit/constants/colors.dart';
import 'package:caraudit/constants/dimens.dart';
import 'package:caraudit/constants/formatters.dart';
import 'package:caraudit/providers/verify_car_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class VerifyCarForm extends ConsumerStatefulWidget {
  final Function() onNext;

  const VerifyCarForm({
    super.key,
    required this.onNext,
  });

  @override
  ConsumerState<VerifyCarForm> createState() => _VerifyCarFormState();
}

class _VerifyCarFormState extends ConsumerState<VerifyCarForm> {
  final _formKey = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(bottom: 8, left: 4, right: 4),
              child: Text(
                'Enter your car plate number',
                style: TextStyle(
                    fontSize: 14,
                    color: Colors.black,
                    fontWeight: FontWeight.w500),
              ),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 6,
                  child: CustomTextField(
                    keyboardType: TextInputType.number,
                    hideLabel: true,
                    hint: '145556',
                    formatters: [Formatters.digitsOnly],
                    controller: ref
                        .watch(verifyCarProvider.notifier)
                        .plateIdentifierCtr,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Field cannot be empty';
                      }
                      return null;
                    },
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
                        ref.watch(verifyCarProvider.notifier).plateYearCtr,
                    formatters: [Formatters.digitsOnly],
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Field cannot be empty';
                      }
                      return null;
                    },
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
                    controller:
                        ref.watch(verifyCarProvider.notifier).plateDistrictCtr,
                    formatters: [Formatters.digitsOnly],
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Field cannot be empty';
                      }
                      return null;
                    },
                    trailing: const InfoButton(),
                  ),
                ),
              ],
            ),
            SPACE_NORMAL,
            CustomTextField(
              label: "Enter your VIN number",
              hint: 'WA552663AW55',
              controller: ref.watch(verifyCarProvider.notifier).vinNumberCtr,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Field cannot be empty';
                }
                return null;
              },
              trailing: const InfoButton(),
            ),
            SPACE_BIG,
            CustomButton.filled(
              onPressed: () {
                if (_formKey.currentState!.validate()) {
                  widget.onNext();
                }
              },
              text: "Next step",
            ),
            SPACE_HUGE,
          ],
        ),
      ),
    );
  }
}

class InfoButton extends StatelessWidget {
  const InfoButton({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 8.0),
      child: Icon(
        Icons.info_outline,
        size: 16,
        color: kSecondaryGrey,
      ),
    );
  }
}
