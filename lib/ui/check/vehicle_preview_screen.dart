import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/models/vehicle_catalog.dart';
import 'package:caraudit/report/account_store.dart';
import 'package:caraudit/report/car_report.dart';
import 'package:caraudit/report/report_providers.dart';
import 'package:caraudit/ui/payment/offers_screen.dart';
import 'package:caraudit/ui/report/report_screen.dart';
import 'package:caraudit/ui/widgets/ca_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Aperçu gratuit d'un VIN, puis déblocage du rapport complet.
class VehiclePreviewScreen extends ConsumerStatefulWidget {
  final String vin;
  const VehiclePreviewScreen({super.key, required this.vin});

  @override
  ConsumerState<VehiclePreviewScreen> createState() =>
      _VehiclePreviewScreenState();
}

class _VehiclePreviewScreenState extends ConsumerState<VehiclePreviewScreen> {
  bool _building = false;

  Future<void> _getReport(VinDecodeResult decoded) async {
    final account = ref.read(accountProvider);
    final existing = account.reportFor(decoded.vin);
    if (existing != null) {
      _open(existing.vin);
      return;
    }
    if (account.credits <= 0) {
      final bought = await Navigator.of(context).push<bool>(
          MaterialPageRoute(builder: (_) => const OffersScreen()));
      if (bought != true || !mounted) return;
    }
    setState(() => _building = true);
    try {
      final report =
          await ref.read(reportBuilderProvider).build(decoded.vin, decoded: decoded);
      final ok = await ref.read(accountProvider.notifier).unlockReport(report);
      if (ok && mounted) _open(report.vin);
    } finally {
      if (mounted) setState(() => _building = false);
    }
  }

  void _open(String vin) {
    final report = ref.read(accountProvider).reportFor(vin);
    if (report == null) return;
    Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => ReportScreen(report: report)));
  }

  @override
  Widget build(BuildContext context) {
    final preview = ref.watch(vinPreviewProvider(widget.vin));
    final account = ref.watch(accountProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Aperçu du véhicule'))),
      body: preview.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Padding(
          padding: const EdgeInsets.all(24),
          child: Callout(
              level: ReportLevel.warning,
              title: context.tr('Impossible de décoder ce VIN'),
              body: '$e'),
        ),
        data: (d) => Stack(children: [
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              CaCard(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                              color: CaTheme.yellow.withOpacity(.25),
                              borderRadius: BorderRadius.circular(12)),
                          child: const Icon(Icons.directions_car, size: 30),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                    [d.make, d.model, d.modelYear?.toString()]
                                            .whereType<String>()
                                            .join(' ')
                                            .isEmpty
                                        ? context.tr('Véhicule')
                                        : [d.make, d.model, d.modelYear?.toString()]
                                            .whereType<String>()
                                            .join(' '),
                                    style: const TextStyle(
                                        fontSize: 19,
                                        fontWeight: FontWeight.w700)),
                                const SizedBox(height: 4),
                                Text('VIN : ${d.vin}',
                                    style: TextStyle(
                                        color: context.muted,
                                        letterSpacing: .5)),
                              ]),
                        ),
                      ]),
                      const SizedBox(height: 12),
                      Wrap(spacing: 8, runSpacing: 8, children: [
                        for (final v in [
                          d.fuelType,
                          d.transmission,
                          d.bodyClass,
                          d.engineLabel
                        ])
                          if (v != null && v.isNotEmpty) _Chip(v),
                      ]),
                    ]),
              ),
              const SizedBox(height: 20),
              Text(context.tr('Ce que contient le rapport complet'),
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              CaCard(
                padding: EdgeInsets.zero,
                child: Column(children: [
                  for (final (IconData i, String t) in [
                    (Icons.photo_library_outlined, 'Photos'),
                    (Icons.speed, 'Historique du kilométrage'),
                    (Icons.car_crash_outlined, 'Dommages et sinistres'),
                    (Icons.local_police_outlined, 'Vérification de vol'),
                    (Icons.campaign_outlined, 'Rappels constructeur'),
                    (Icons.timeline, 'Chronologie'),
                    (Icons.tune, 'Spécifications complètes'),
                    (Icons.picture_as_pdf_outlined, 'Rapport PDF téléchargeable'),
                  ])
                    ListTile(
                      leading: Icon(i),
                      title: Text(context.tr(t)),
                      trailing: Icon(
                          account.reportFor(d.vin) != null
                              ? Icons.lock_open
                              : Icons.lock_outline,
                          size: 20,
                          color: context.muted),
                    ),
                ]),
              ),
              const SizedBox(height: 100),
            ],
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: SafeArea(
              child: ElevatedButton(
                onPressed: _building ? null : () => _getReport(d),
                child: Text(account.reportFor(d.vin) != null
                    ? context.tr('Ouvrir le rapport')
                    : account.credits > 0
                        ? context.tr('Obtenir le rapport (1 crédit)')
                        : context.tr('Acheter le rapport complet')),
              ),
            ),
          ),
          if (_building)
            Container(
              color: Colors.black45,
              alignment: Alignment.center,
              child: CaCard(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 14),
                  Text(context.tr('Recherche dans les bases de données…')),
                ]),
              ),
            ),
        ]),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String text;
  const _Chip(this.text);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
            border: Border.all(color: context.cs.outline),
            borderRadius: BorderRadius.circular(8)),
        child: Text(text, style: const TextStyle(fontSize: 13)),
      );
}
