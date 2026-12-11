import 'package:caraudit/constants/colors.dart';
import 'package:caraudit/constants/dimens.dart';
import 'package:caraudit/extentions/digits_spacing.dart';
import 'package:caraudit/ui/car/view_car_screen.dart';
import 'package:flutter/material.dart';

class MaintenanceCard extends StatelessWidget {
  final String date;
  final String location;
  final String mileage;
  final Map<String, bool> children;

  const MaintenanceCard({
    super.key,
    required this.date,
    required this.mileage,
    required this.children,
    required this.location,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      surfaceTintColor: kDetailedCardGrey,
      color: kDetailedCardGrey,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Periodic maintenance",
                      style: TextStyle(
                          color: Colors.black,
                          fontWeight: FontWeight.w600,
                          fontSize: 16),
                    ),
                    SPACE_TINY,
                    ConstrainedBox(
                      constraints: BoxConstraints(
                          maxWidth: MediaQuery.of(context).size.width * .55),
                      child: Container(
                        decoration: BoxDecoration(
                            color: kYellowColor,
                            borderRadius: BorderRadius.circular(90)),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8.0),
                          child: Text(
                            location,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w500),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      date,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Text(
                      "${mileage.formatDigits()} KM",
                      style: const TextStyle(color: kSecondaryGrey),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Container(
            decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(12),
                  bottomRight: Radius.circular(12),
                )),
            child: Column(
              children: [
                SPACE_SMALL,
                buildDetailsContainer(
                  darkBackground: true,
                  Map.fromEntries(
                    children.entries.map((entry) {
                      final key = entry.key;
                      final value = entry.value;

                      return MapEntry(
                        key,
                        value
                            ? const Row(
                                children: [
                                  Icon(
                                    Icons.check_circle_rounded,
                                    color: kGreenColor,
                                    size: 20,
                                  ),
                                  SPACE_SMALL,
                                  Text(
                                    "Replaced",
                                    style: TextStyle(color: kGreenColor),
                                  ),
                                ],
                              )
                            : null,
                      );
                    }),
                  ),
                ),
                SPACE_SMALL,
              ],
            ),
          ),
        ],
      ),
    );
  }
}
