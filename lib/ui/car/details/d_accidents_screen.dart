import 'package:caraudit/components/accident_card.dart';
import 'package:caraudit/constants/dimens.dart';
import 'package:caraudit/models/car_model.dart';
import 'package:flutter/material.dart';

class DAccidentsScreen extends StatelessWidget {
  final Car car;

  const DAccidentsScreen({super.key, required this.car});

  @override
  Widget build(BuildContext context) {
    return MediaQuery.removePadding(
      context: context,
      removeTop: true,
      child: car.name.toLowerCase().contains("sunny")
          ? ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: const [
                AccidentCard(),
                SPACE_GIANT,
              ],
            )
          : const Center(child: Text("No accidents")),
    );
  }
}
