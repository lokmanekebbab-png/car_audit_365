import 'package:caraudit/components/history_async_view.dart';
import 'package:caraudit/constants/colors.dart';
import 'package:caraudit/constants/dimens.dart';
import 'package:caraudit/models/car_model.dart';
import 'package:caraudit/models/vehicle_history.dart';
import 'package:caraudit/providers/vehicle_history_provider.dart';
import 'package:flutter/material.dart';

/// Accidents et signalements réels.
///
/// carapi.dev ne fournit pas d'historique d'accidents : l'écran l'indique
/// clairement au lieu d'afficher des données d'exemple, et montre le
/// contrôle de vol réel (registres de police européens).
class DAccidentsScreen extends StatelessWidget {
  final Car car;

  const DAccidentsScreen({super.key, required this.car});

  @override
  Widget build(BuildContext context) {
    return MediaQuery.removePadding(
      context: context,
      removeTop: true,
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          _card(
            title: 'Contrôle de vol',
            child: HistoryAsyncView<StolenCheck>(
              vin: car.vinNumber,
              provider: (vin) => stolenCheckProvider(vin),
              builder: (context, check) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        check.stolen
                            ? Icons.warning_amber_rounded
                            : Icons.verified_outlined,
                        color: check.stolen ? kRedColor : kGreenColor,
                      ),
                      SPACE_SMALL,
                      Expanded(
                        child: Text(
                          check.stolen
                              ? 'Véhicule signalé volé'
                              : 'Aucun signalement de vol',
                          style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: check.stolen ? kRedColor : Colors.black),
                        ),
                      ),
                    ],
                  ),
                  if (check.countries.isNotEmpty) ...[
                    SPACE_SMALL,
                    Text(
                      'Registres consultés : ${check.countries.keys.join(', ')}',
                      style:
                          const TextStyle(fontSize: 12, color: kSecondaryGrey),
                    ),
                  ],
                  SPACE_SMALL,
                  kHistorySourceNote,
                ],
              ),
            ),
          ),
          _card(
            title: 'Historique d\'accidents',
            child: const Text(
              'Aucune donnée d\'accident disponible : la base en ligne '
              'utilisée (carapi.dev) ne publie pas les sinistres. '
              'Aucun accident n\'est affiché tant qu\'une source fiable '
              'n\'est pas branchée.',
              style: TextStyle(fontSize: 13, color: kSecondaryGrey),
            ),
          ),
          SPACE_GIANT,
        ],
      ),
    );
  }

  Widget _card({required String title, required Widget child}) => Card(
        surfaceTintColor: Colors.white,
        color: Colors.white,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: const TextStyle(
                      color: Colors.black, fontWeight: FontWeight.w700)),
              SPACE_NORMAL,
              child,
            ],
          ),
        ),
      );
}
