import 'package:caraudit/components/history_async_view.dart';
import 'package:caraudit/constants/colors.dart';
import 'package:caraudit/constants/dimens.dart';
import 'package:caraudit/models/car_model.dart';
import 'package:caraudit/models/vehicle_history.dart';
import 'package:caraudit/providers/vehicle_history_provider.dart';
import 'package:caraudit/api/vehicle/api_exception.dart';
import 'package:caraudit/helpers/vin_utils.dart';
import 'package:caraudit/providers/vehicle_catalog_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

/// Accidents et signalements réels.
///
/// carapi.dev ne fournit pas d'historique d'accidents : l'écran l'indique
/// clairement au lieu d'afficher des données d'exemple, et montre le
/// contrôle de vol réel (registres de police européens).
class _Recalls extends ConsumerWidget {
  final String vin;
  const _Recalls({required this.vin});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const grey = TextStyle(fontSize: 13, color: kSecondaryGrey);
    if (!VinUtils.isValid(vin)) {
      return const Text('Numéro de châssis invalide.', style: grey);
    }
    final decoded = ref.watch(vinDecodeProvider(VinUtils.normalize(vin)));
    final r = decoded.valueOrNull;
    if (decoded.isLoading) {
      return const Center(child: CircularProgressIndicator(strokeWidth: 2));
    }
    if (r == null || r.make == null || r.model == null || r.modelYear == null) {
      return const Text(
          'Modèle ou année inconnus : recherche des rappels impossible.',
          style: grey);
    }
    final q = ModelQuery(r.make!, r.model!, year: r.modelYear);
    return ref.watch(recallsProvider(q)).when(
          loading: () =>
              const Center(child: CircularProgressIndicator(strokeWidth: 2)),
          error: (e, _) => Text(
              e is ApiException
                  ? e.userMessage
                  : 'Le service est momentanément indisponible.',
              style: const TextStyle(fontSize: 13, color: kRedColor)),
          data: (list) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (list.isEmpty)
                Text('Aucun rappel publié pour $q.', style: grey)
              else
                for (final rc in list) ...[
                  Text(rc.component,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  SPACE_TINY,
                  Text(rc.summary, style: const TextStyle(fontSize: 12)),
                  Text('${rc.campaign} · ${rc.date}',
                      style:
                          const TextStyle(fontSize: 11, color: kSecondaryGrey)),
                  SPACE_NORMAL,
                ],
              SPACE_SMALL,
              const SourceNote(['NHTSA (rappels publiés pour le marché US)']),
            ],
          ),
        );
  }
}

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
            title: 'Rappels constructeur',
            child: _Recalls(vin: car.vinNumber),
          ),
          _card(
            title: 'Historique d\'accidents',
            child: HistoryAsyncView<AccidentsResult>(
              vin: car.vinNumber,
              requiresCarApiKey: false,
              provider: (vin) => accidentsProvider(vin),
              builder: (context, res) {
                const grey = TextStyle(fontSize: 13, color: kSecondaryGrey);
                if (res.checked.isEmpty) {
                  return const Text(
                    'Aucune base d\'accidents disponible pour ce véhicule. '
                    'Les sources branchées publient les accidents seulement '
                    'pour les véhicules chinois (SinoAuto360). Aucun accident '
                    'n\'est inventé.',
                    style: grey,
                  );
                }
                final fmt = DateFormat('dd/MM/yyyy');
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (res.records.isEmpty)
                      const Text('Aucun accident déclaré.',
                          style: TextStyle(fontWeight: FontWeight.w600))
                    else
                      for (final a in res.records) ...[
                        Row(
                          children: [
                            const Icon(Icons.car_crash_outlined,
                                color: kRedColor, size: 20),
                            SPACE_SMALL,
                            Expanded(
                              child: Text(a.description,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600)),
                            ),
                          ],
                        ),
                        SPACE_TINY,
                        Text(
                          [
                            if (a.date != null) fmt.format(a.date!),
                            if (a.severity != null) a.severity!,
                            if (a.location != null) a.location!,
                          ].join(' · '),
                          style: grey,
                        ),
                        SPACE_NORMAL,
                      ],
                    SPACE_SMALL,
                    SourceNote(res.checked),
                  ],
                );
              },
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
