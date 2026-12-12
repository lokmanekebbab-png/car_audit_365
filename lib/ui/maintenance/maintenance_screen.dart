import 'package:caraudit/auth/auth_service.dart';
import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/maintenance/maintenance_model.dart';
import 'package:caraudit/maintenance/maintenance_repository.dart';
import 'package:caraudit/report/car_report.dart';
import 'package:caraudit/ui/insurance/insurance_screen.dart';
import 'package:caraudit/ui/login_screen.dart';
import 'package:caraudit/ui/maintenance/add_maintenance_screen.dart';
import 'package:caraudit/ui/maintenance/maintenance_widgets.dart';
import 'package:caraudit/ui/widgets/ca_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Onglet « Carnet » : mes véhicules et leurs entretiens.
class MaintenanceScreen extends ConsumerWidget {
  const MaintenanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authUserProvider).valueOrNull ??
        ref.watch(authServiceProvider).currentUser;
    void add([String? vin]) => Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => AddMaintenanceScreen(vin: vin)));

    return Scaffold(
      appBar: AppBar(title: Text(context.tr("Carnet d'entretien")), actions: [
        IconButton(
          tooltip: context.tr('Assurance auto'),
          icon: const Icon(Icons.shield_outlined),
          onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const InsuranceScreen())),
        ),
      ]),
      floatingActionButton: user == null
          ? null
          : FloatingActionButton.extended(
              key: const Key('mnt-add'),
              backgroundColor: CaTheme.yellow,
              foregroundColor: CaTheme.ink,
              onPressed: add,
              icon: const Icon(Icons.add),
              label: Text(context.tr('Ajouter un entretien')),
            ),
      body: user == null
          ? _SignInPrompt()
          : RefreshIndicator(
              onRefresh: () => ref.refresh(myMaintenanceProvider.future),
              child: ref.watch(myMaintenanceProvider).when(
                    loading: () => const Center(child: CircularProgressIndicator()),
                    error: (_, __) => ListView(padding: const EdgeInsets.all(16), children: [
                      Callout(
                          level: ReportLevel.unknown,
                          title: context.tr('Carnet indisponible pour le moment.'),
                          body: context.tr('Vérifie ta connexion puis tire vers le bas pour réessayer.')),
                    ]),
                    data: (entries) => _List(entries: entries, onAdd: add),
                  ),
            ),
    );
  }
}

class _SignInPrompt extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const SizedBox(height: 30),
          const Icon(Icons.menu_book_outlined, size: 72, color: CaTheme.yellow),
          const SizedBox(height: 16),
          Text(context.tr("Ton carnet d'entretien numérique"),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text(
              context.tr(
                  "Note chaque vidange, révision ou réparation de ta voiture. Un historique d'entretien vérifié rassure l'acheteur et augmente la valeur de revente."),
              textAlign: TextAlign.center,
              style: TextStyle(color: context.muted, height: 1.4)),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () => Navigator.of(context, rootNavigator: true)
                .push(MaterialPageRoute(builder: (_) => const LoginScreen())),
            child: Text(context.tr('Continuer avec Google')),
          ),
        ],
      );
}

class _List extends StatelessWidget {
  final List<MaintenanceEntry> entries;
  final void Function([String? vin]) onAdd;
  const _List({required this.entries, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return ListView(padding: const EdgeInsets.all(20), children: [
        const SizedBox(height: 40),
        Icon(Icons.menu_book_outlined, size: 64, color: context.muted),
        const SizedBox(height: 12),
        Text(context.tr('Aucun entretien enregistré pour le moment.'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Text(
            context.tr(
                'Ajoute ta première intervention : vidange, freins, pneus, révision…'),
            textAlign: TextAlign.center,
            style: TextStyle(color: context.muted)),
      ]);
    }
    final byVin = <String, List<MaintenanceEntry>>{};
    for (final e in entries) {
      byVin.putIfAbsent(e.vin, () => []).add(e);
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        for (final MapEntry(key: vin, value: list) in byVin.entries) ...[
          CaCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.directions_car),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(vin,
                      style: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: .5)),
                ),
                TextButton.icon(
                  onPressed: () => onAdd(vin),
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(context.tr('Ajouter')),
                ),
              ]),
              Text(
                  context.tr('{n} intervention(s) · dernier relevé {km}', {
                    'n': list.length,
                    'km': formatKm(list.map((e) => e.mileage).reduce((a, b) => a > b ? a : b)),
                  }),
                  style: TextStyle(color: context.muted, fontSize: 13)),
              const Divider(height: 20),
              for (final e in list) MaintenanceTile(e),
            ]),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

/// Section « Entretien » du rapport : interventions vérifiées du VIN.
class ReportMaintenanceSection extends ConsumerWidget {
  final String vin;
  const ReportMaintenanceSection({super.key, required this.vin});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(vinMaintenanceProvider(vin));
    return async.when(
      loading: () => const Padding(
          padding: EdgeInsets.all(16),
          child: Center(child: CircularProgressIndicator())),
      error: (_, __) => Callout(
          level: ReportLevel.unknown,
          title: context.tr('Carnet indisponible pour le moment.')),
      data: (entries) {
        final verified =
            entries.where((e) => e.status == ModerationStatus.approved).toList();
        final bad = mileageInconsistencies(verified);
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (verified.isEmpty)
            Callout(
                level: ReportLevel.unknown,
                title: context.tr("Aucun entretien vérifié dans le carnet CarAudit365."),
                body: context.tr(
                    "Le propriétaire peut ajouter l'historique d'entretien depuis l'onglet Carnet."))
          else ...[
            Callout(
                level: bad.isEmpty ? ReportLevel.ok : ReportLevel.warning,
                title: context.tr('{n} intervention(s) vérifiée(s)', {'n': verified.length}),
                body: bad.isEmpty
                    ? null
                    : context.tr('Kilométrage incohérent dans le carnet : à vérifier.')),
            const SizedBox(height: 8),
            CaCard(
              child: Column(children: [
                for (final e in verified) MaintenanceTile(e),
              ]),
            ),
          ],
          if (entries.any((e) => e.status != ModerationStatus.approved)) ...[
            const SizedBox(height: 8),
            Text(
                context.tr('{n} de tes entretiens sont en cours de vérification.', {
                  'n': entries.where((e) => e.status != ModerationStatus.approved).length
                }),
                style: TextStyle(color: context.muted, fontSize: 12.5)),
          ],
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => AddMaintenanceScreen(vin: vin))),
            icon: const Icon(Icons.add),
            label: Text(context.tr('Ajouter un entretien')),
          ),
        ]);
      },
    );
  }
}
