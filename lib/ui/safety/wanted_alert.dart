import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/models/vehicle_history.dart';
import 'package:caraudit/safety/safety_service.dart';
import 'package:caraudit/ui/safety/incident_screen.dart';
import 'package:flutter/material.dart';

List<String> stolenIn(StolenCheck s) => [
      for (final e in s.countries.entries)
        if (e.value) e.key
    ];

void openWantedReport(BuildContext context,
    {required String vin, String? vehicle, List<String> countries = const []}) {
  Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => IncidentScreen(
            initialType: IncidentType.wanted,
            vin: vin,
            vehicle: vehicle,
            stolenCountries: countries,
          )));
}

/// Fenêtre affichée dès qu'un VIN recherché ressort volé.
Future<void> showWantedDialog(BuildContext context,
    {required String vin, String? vehicle, List<String> countries = const []}) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: const Icon(Icons.local_police, color: CaTheme.ink, size: 40),
      title: Text(ctx.tr('Véhicule signalé volé')),
      content: Text(ctx.tr(
          "Ce véhicule figure dans une base de véhicules volés. Tu peux alerter la Police ou la Gendarmerie avec ta position actuelle.")),
      actions: [
        TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(ctx.tr('Plus tard'))),
        FilledButton(
          style: FilledButton.styleFrom(
              backgroundColor: CaTheme.yellow, foregroundColor: CaTheme.ink),
          onPressed: () {
            Navigator.of(ctx).pop();
            openWantedReport(context,
                vin: vin, vehicle: vehicle, countries: countries);
          },
          child: Text(ctx.tr('Alerter les autorités')),
        ),
      ],
    ),
  );
}

/// Bandeau rouge « véhicule recherché » avec le bouton d'alerte.
class WantedBanner extends StatelessWidget {
  final String vin;
  final String? vehicle;
  final List<String> countries;
  const WantedBanner(
      {super.key, required this.vin, this.vehicle, this.countries = const []});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: CaTheme.ink,
            border: Border.all(color: CaTheme.yellow, width: 1.5),
            borderRadius: BorderRadius.circular(14)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.local_police, color: CaTheme.yellow),
            const SizedBox(width: 10),
            Expanded(
              child: Text(context.tr('Véhicule signalé volé'),
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 16)),
            ),
          ]),
          if (countries.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(context.tr('Signalé dans : {c}', {'c': countries.join(', ')}),
                style: const TextStyle(color: Colors.white)),
          ],
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              key: const Key('wanted-alert'),
              style: OutlinedButton.styleFrom(
                  backgroundColor: CaTheme.yellow,
                  foregroundColor: CaTheme.ink,
                  side: const BorderSide(color: CaTheme.yellow)),
              icon: const Icon(Icons.campaign),
              label: Text(context.tr('Alerter la Police / Gendarmerie')),
              onPressed: () => openWantedReport(context,
                  vin: vin, vehicle: vehicle, countries: countries),
            ),
          ),
        ]),
      );
}
