import 'package:caraudit/constants/colors.dart';
import 'package:caraudit/constants/dimens.dart';
import 'package:dotted_line/dotted_line.dart';
import 'package:caraudit/components/history_async_view.dart';
import 'package:caraudit/models/car_model.dart';
import 'package:caraudit/models/vehicle_history.dart';
import 'package:caraudit/providers/vehicle_history_provider.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Historique kilométrique réel (relevés trouvés en ligne par VIN).
class DMileageScreen extends StatelessWidget {
  final Car car;

  const DMileageScreen({super.key, required this.car});

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('dd/MM/yyyy');
    return MediaQuery.removePadding(
      context: context,
      removeTop: true,
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          Card(
            surfaceTintColor: Colors.white,
            color: Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Historique du kilométrage",
                    style: TextStyle(
                        color: Colors.black, fontWeight: FontWeight.w700),
                  ),
                  SPACE_BIG,
                  HistoryAsyncView<List<MileageRecord>>(
                    vin: car.vinNumber,
                    provider: (vin) => mileageHistoryProvider(vin),
                    builder: (context, records) {
                      if (records.isEmpty) {
                        return const HistoryMessage(
                            'Aucun relevé kilométrique trouvé pour ce '
                            'numéro de châssis.');
                      }
                      // records : du plus récent au plus ancien.
                      final rows = <Widget>[];
                      for (var i = 0; i < records.length; i++) {
                        final r = records[i];
                        final older =
                            i + 1 < records.length ? records[i + 1] : null;
                        final diff =
                            older == null ? null : r.mileage - older.mileage;
                        rows.add(buildMileageRow(
                          name: "",
                          city: r.source ?? "",
                          date: fmt.format(r.date.toLocal()),
                          mileage: "${r.mileage}",
                          isFirst: older == null,
                          additionalMileage: diff,
                        ));
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ...rows,
                          SPACE_NORMAL,
                          SourceNote(records
                              .map((r) => r.source)
                              .whereType<String>()
                              .toSet()
                              .toList()),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          SPACE_GIANT,
        ],
      ),
    );
  }

  Row buildMileageRow({
    required String name,
    required String mileage,
    required String city,
    required String date,
    bool isFirst = false,
    int? additionalMileage,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Icon(
              isFirst ? Icons.square : Icons.circle,
              color: isFirst ? Colors.black : kYellowColor,
              size: 20,
            ),
            SPACE_TINY,
            if (!isFirst)
              const SizedBox(
                height: 40,
                child: DottedLine(
                  direction: Axis.vertical,
                ),
              )
          ],
        ),
        SPACE_NORMAL,
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    "$mileage km",
                    style: const TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.w600,
                        fontSize: 15),
                  ),
                  if (additionalMileage != null)
                    Text(
                      additionalMileage >= 0
                          ? " (+$additionalMileage km)"
                          : " ($additionalMileage km, baisse suspecte)",
                      style: TextStyle(
                          color:
                              additionalMileage >= 0 ? kGreenColor : kRedColor,
                          fontWeight: FontWeight.w800,
                          fontSize: 12),
                    ),
                  SPACE_TINY,
                  Text(
                    city,
                    style: const TextStyle(fontSize: 12, color: kSecondaryGrey),
                  ),
                ],
              ),
              SPACE_TINY,
              // Row(
              //   children: [
              //     const Text(
              //       "Mileage:",
              //       style: TextStyle(
              //           color: Colors.black,
              //           fontWeight: FontWeight.w600,
              //           fontSize: 12),
              //     ),
              //     SPACE_TINY,
              //     Text(
              //       "${mileage}km",
              //       style: const TextStyle(fontSize: 12, color: kSecondaryGrey),
              //     ),
              //   ],
              // ),
            ],
          ),
        ),
        Text(
          date,
          style: const TextStyle(fontSize: 12, color: kSecondaryGrey),
        ),
      ],
    );
  }
}
