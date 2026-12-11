import 'package:caraudit/constants/colors.dart';
import 'package:caraudit/helpers/vin_utils.dart';
import 'package:caraudit/providers/vehicle_history_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Kilométrage réel : dernier relevé trouvé en ligne pour le VIN.
/// Sans relevé, affiche le kilométrage déclaré, marqué comme tel.
class LatestMileageText extends ConsumerWidget {
  final String vin;
  final String declared;

  const LatestMileageText(
      {super.key, required this.vin, required this.declared});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Widget text(String s, {Color color = Colors.black}) => Expanded(
          child: Text(s,
              textAlign: TextAlign.end,
              style: TextStyle(color: color, fontWeight: FontWeight.w500)),
        );
    final fallback = declared.isEmpty ? '—' : '$declared (déclaré)';
    if (!VinUtils.isValid(vin) ||
        !ref.watch(vehicleHistoryRepositoryProvider).isConfigured) {
      return text(fallback, color: kSecondaryGrey);
    }
    return ref.watch(mileageHistoryProvider(VinUtils.normalize(vin))).when(
          loading: () => text('…', color: kSecondaryGrey),
          error: (_, __) => text(fallback, color: kSecondaryGrey),
          data: (records) => records.isEmpty
              ? text(fallback, color: kSecondaryGrey)
              : text('${records.first.mileage} km (relevé réel)'),
        );
  }
}
