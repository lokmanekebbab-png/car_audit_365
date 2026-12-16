import 'package:caraudit/helpers/hidden_vins.dart';
import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/report/account_store.dart';
import 'package:caraudit/report/car_report.dart';
import 'package:caraudit/report/sample_report.dart';
import 'package:caraudit/ui/main/main_screen.dart';
import 'package:caraudit/ui/payment/offers_screen.dart';
import 'package:caraudit/ui/report/report_screen.dart';
import 'package:caraudit/ui/widgets/ca_widgets.dart';
import 'package:caraudit/ui/widgets/responsive.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Onglet « Rapports » : rapports achetés + rapport d'exemple.
class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  bool _hideBanner = false;

  @override
  Widget build(BuildContext context) {
    final account = ref.watch(accountProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Rapports'))),
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          Container(
            color: context.cs.surface,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Row(children: [
              CreditsChip(credits: account.credits),
              const SizedBox(width: 8),
              Expanded(
                child: FitLine(
                  alignment: AlignmentDirectional.centerEnd,
                  PillButton(
                    label: context.tr('Acheter des rapports'),
                    onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                            builder: (_) => const OffersScreen())),
                  ),
                ),
              ),
            ]),
          ),
          if (account.credits == 0 && !_hideBanner)
            Container(
              color: CaTheme.yellow.withOpacity(context.isDark ? .15 : .25),
              padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
              child: Row(children: [
                const Icon(Icons.warning_amber_rounded, color: CaTheme.warning),
                const SizedBox(width: 10),
                Expanded(
                    child: Text(context.tr(
                        "Tu n'as plus de rapports. Recharge ton compte en choisissant une de nos offres."))),
                IconButton(
                    onPressed: () => setState(() => _hideBanner = true),
                    icon: const Icon(Icons.close)),
              ]),
            ),
          const Padding(
            padding: EdgeInsets.all(16),
            child: MyReportsSection(),
          ),
        ],
      ),
    );
  }
}

/// Liste « Mes rapports » + rapport d'exemple (aussi sous la recherche de
/// l'onglet Vérifier).
class MyReportsSection extends ConsumerWidget {
  /// Dans l'onglet Vérifier : pas de bouton « Obtenir le rapport ».
  final bool embedded;
  final String title;
  const MyReportsSection(
      {super.key, this.embedded = false, this.title = 'Rapports générés'});

  static Future<void> _open(
      BuildContext context, WidgetRef ref, CarReport r) async {
    final report =
        await ref.read(accountProvider.notifier).withLatestBaseData(r);
    if (!context.mounted) return;
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => ReportScreen(report: report)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(accountProvider);
    final sample = sampleReport();
    return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(context.tr(title),
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 12),
                  if (account.reports.isEmpty)
                    CaCard(
                      padding: const EdgeInsets.all(20),
                      child: Column(children: [
                        Icon(Icons.find_in_page_outlined,
                            size: 64, color: CaTheme.yellow.withOpacity(.9)),
                        const SizedBox(height: 12),
                        Text(context.tr("Vous n'avez pas encore de rapports"),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                fontSize: 17, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 8),
                        Text(
                            context.tr(
                                'Commencez par obtenir votre premier rapport de véhicule : il apparaîtra ici une fois prêt.'),
                            textAlign: TextAlign.center,
                            style: TextStyle(color: context.muted)),
                        const SizedBox(height: 16),
                        if (!embedded) ElevatedButton(
                          onPressed: () => context
                              .findAncestorStateOfType<MainScreenState>()
                              ?.goTo(MainTab.verify),
                          child: Text(context.tr('Obtenir le rapport')),
                        ),
                      ]),
                    )
                  else
                    for (final r in account.reports) ...[
                      CaCard(
                        onTap: () => _open(context, ref, r),
                        child: Row(children: [
                          BrandLogo(r.decode.make, size: 54),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(r.title,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700)),
                                  const SizedBox(height: 2),
                                  Text(HiddenVins.show(r.vin),
                                      style: TextStyle(
                                          color: context.muted,
                                          fontSize: 12.5)),
                                  Text(formatDate(r.generatedAt),
                                      style: TextStyle(
                                          color: context.muted,
                                          fontSize: 12.5)),
                                ]),
                          ),
                          const Icon(Icons.chevron_right),
                        ]),
                      ),
                      const SizedBox(height: 10),
                    ],
                  const SizedBox(height: 20),
                  Text(context.tr('Échantillon de rapport'),
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 12),
                  CaCard(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            BrandLogo(sample.decode.make, size: 40),
                            const SizedBox(width: 12),
                            Text(sample.title,
                                style: const TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.w700)),
                          ]),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            color: context.surfaceAlt,
                            child: Text('VIN : ${sample.maskedVin}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600)),
                          ),
                          const SizedBox(height: 14),
                          OutlinedButton(
                            onPressed: () => _open(context, ref, sample),
                            child: Text(context.tr('Voir un rapport type')),
                          ),
                        ]),
                  ),
                ]);
  }
}
