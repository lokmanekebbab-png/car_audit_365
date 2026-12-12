import 'package:caraudit/components/assurance_card.dart';
import 'package:caraudit/models/assurance_model.dart';
import 'package:caraudit/models/car_model.dart';
import 'package:flutter/material.dart';

class DAssuranceScreen extends StatelessWidget {
  final Car car;

  const DAssuranceScreen({super.key, required this.car});

  @override
  Widget build(BuildContext context) {
    return MediaQuery.removePadding(
      context: context,
      removeTop: true,
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          AssuranceCard(
            assurances: [
              PaperModel(
                  name: "Assurance",
                  registeredDate: DateTime(2023, 11, 9),
                  renewDate: DateTime(2024, 11, 8),
                  type: "",
                  passedString: "Active"),
              PaperModel(
                name: "Technical inspection",
                registeredDate: DateTime(2023, 4, 23),
                renewDate: DateTime(2024, 4, 23),
                type: "",
              ),
              PaperModel(
                  name: "Vignette",
                  registeredDate: DateTime(2023, 3, 1),
                  renewDate: DateTime(2024, 3, 1),
                  type: "Liability Insurance",
                  passedString: "Active"),
            ],
          )
        ],
      ),
    );
  }
}
