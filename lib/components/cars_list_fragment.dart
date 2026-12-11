import 'package:caraudit/components/car_tile.dart';
import 'package:caraudit/constants/colors.dart';
import 'package:caraudit/constants/dimens.dart';
import 'package:flutter/material.dart';

import '../models/car_model.dart';

class CarsListFragment extends StatelessWidget {
  final String title;
  final List<Car> cars;
  final bool actionable;

  const CarsListFragment({
    super.key,
    required this.title,
    required this.cars,
    required this.actionable,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: kWhiteSectionColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SPACE_BIG,
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          ListView(
            physics: const NeverScrollableScrollPhysics(),
            shrinkWrap: true,
            children: cars.map((e) => CarTile(car: e)).toList(),
          )
        ],
      ),
    );
  }
}
