import 'package:caraudit/constants/colors.dart';
import 'package:caraudit/constants/dimens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class CarAddedSucceedWidget extends StatelessWidget {
  const CarAddedSucceedWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          decoration: BoxDecoration(
              color: kDetailedCardGrey,
              borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                const Padding(
                  padding: EdgeInsets.all(8.0),
                  child: Text(
                    "Your car is added",
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Colors.black,
                        fontSize: 20),
                  ),
                ),
                const Text(
                  "Your car has been added to our system. We will contact you as soon as you car is confirmed",
                  style: TextStyle(color: kSecondaryGrey),
                  textAlign: TextAlign.center,
                ),
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: SvgPicture.asset(
                    'assets/icons/ic_success.svg',
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.all(8.0),
                  child: Text(
                    "Car added",
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Colors.black,
                        fontSize: 16),
                  ),
                ),
                const Text(
                  "Date : 2025-09-12 11:52:17",
                  style: TextStyle(color: kSecondaryGrey),
                  textAlign: TextAlign.center,
                ),
                SPACE_HUGE,
              ],
            ),
          ),
        ),
      ],
    );
  }
}
