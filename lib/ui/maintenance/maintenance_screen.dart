import 'package:caraudit/auth/auth_service.dart';
import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/maintenance/maintenance_model.dart';
import 'package:caraudit/maintenance/maintenance_repository.dart';
import 'package:caraudit/report/car_report.dart';
import 'package:caraudit/report/offers.dart';
import 'package:caraudit/ui/diagnostic/diagnostic_screen.dart';
import 'package:caraudit/ui/insurance/insurance_screen.dart';
import 'package:caraudit/ui/login_screen.dart';
import 'package:caraudit/ui/maintenance/add_maintenance_screen.dart';
import 'package:caraudit/ui/maintenance/care_screens.dart';
import 'package:caraudit/maintenance/fuel_stats.dart';
import 'package:caraudit/maintenance/vehicle_care.dart';
import 'package:caraudit/ui/maintenance/maintenance_widgets.dart';
import 'package:caraudit/ui/maintenance/vehicle_form_screen.dart';
import 'package:caraudit/ui/widgets/ca_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

void _push(BuildContext c, Widget w) =>
    Navigator.of(c).push(MaterialPageRoute(builder: (_) => w));

/// Onglet « Carnet » : mes véhicules et leur carnet numérique.
class MaintenanceScreen extends ConsumerWidget {
  const MaintenanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authUserProvider).valueOrNull ??
        ref.watch(authServiceProvider).currentUser;
    Future<void> refresh() async {
      ref.invalidate(myVehiclesProvider);
      ref.invalidate(myMaintenanceProvider);
      await ref.read(myMaintenanceProvider.future);
    }

    return Scaffold(
      appBar: AppBar(title: Text(context.tr("Carnet d'entretien")), actions: [
        IconButton(
          key: const Key('mnt-diag'),
          tooltip: context.tr('Diagnostic IA'),
          icon: const Icon(Icons.troubleshoot),
          onPressed: () => _push(context, const DiagnosticScreen()),
        ),
        IconButton(
          tooltip: context.tr('Assurance auto'),
          icon: const Icon(Icons.shield_outlined),
          onPressed: () => _push(context, const InsuranceScreen()),
        ),
      ]),
      floatingActionButton: user == null
          ? null
          : FloatingActionButton.extended(
              key: const Key('mnt-add'),
              backgroundColor: CaTheme.yellow,
              foregroundColor: CaTheme.ink,
              onPressed: () => _push(context, const VehicleFormScreen()),
              icon: const Icon(Icons.add),
              label: Text(context.tr('Ajouter un véhicule')),
            ),
      body: user == null
          ? _SignInPrompt()
          : RefreshIndicator(
              onRefresh: refresh,
              child: Builder(builder: (context) {
                final entries = ref.watch(myMaintenanceProvider);
                final cards = ref.watch(myVehiclesProvider);
                if (entries.isLoading || cards.isLoading) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (entries.hasError && cards.hasError) {
                  return ListView(padding: const EdgeInsets.all(16), children: [
                    Callout(
                        level: ReportLevel.unknown,
                        title:
                            context.tr('Carnet indisponible pour le moment.'),
                        body: context.tr(
                            'Vérifie ta connexion puis tire vers le bas pour réessayer.')),
                  ]);
                }
                return _Garage(
                    entries: entries.valueOrNull ?? const [],
                    cards: cards.valueOrNull ?? const []);
              }),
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
              style:
                  const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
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

class _Garage extends StatelessWidget {
  final List<MaintenanceEntry> entries;
  final List<VehicleCard> cards;
  const _Garage({required this.entries, required this.cards});

  @override
  Widget build(BuildContext context) {
    final vins = <String>{
      ...cards.map((c) => c.vin),
      ...entries.map((e) => e.vin)
    }.toList();
    if (vins.isEmpty) {
      return ListView(padding: const EdgeInsets.all(20), children: [
        const SizedBox(height: 40),
        Icon(Icons.directions_car_outlined, size: 64, color: context.muted),
        const SizedBox(height: 12),
        Text(context.tr('Aucun véhicule dans ton carnet.'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Text(
            context.tr(
                'Ajoute ta voiture puis enregistre chaque intervention avec ses preuves.'),
            textAlign: TextAlign.center,
            style: TextStyle(color: context.muted)),
      ]);
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        for (final vin in vins) ...[
          Builder(builder: (context) {
            final card = cards.where((c) => c.vin == vin).firstOrNull;
            final list = entries.where((e) => e.vin == vin).toList();
            final stats =
                computeStats(list, const [], currentKm: card?.currentKm);
            return CaCard(
              child: InkWell(
                key: Key('vehicle-$vin'),
                onTap: () => _push(context, VehicleCarnetScreen(vin: vin)),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        VehicleAvatar(vin: vin, card: card, size: 64),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(card?.title ?? 'VIN $vin',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 16)),
                                Text(card?.plate ?? vin,
                                    style: TextStyle(
                                        color: context.muted,
                                        fontSize: 12.5,
                                        letterSpacing: .5)),
                              ]),
                        ),
                        const Icon(Icons.chevron_right),
                      ]),
                      const SizedBox(height: 10),
                      Text(
                          context
                              .tr('{n} intervention(s) · dernier relevé {km}', {
                            'n': list.length,
                            'km': formatKm(stats.lastKm),
                          }),
                          style: TextStyle(color: context.muted, fontSize: 13)),
                      const SizedBox(height: 4),
                      GarageStatusLine(vin: vin),
                      if (stats.due.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        _DueLine(stats.due.first),
                      ],
                    ]),
              ),
            );
          }),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _DueLine extends StatelessWidget {
  final DueItem d;
  const _DueLine(this.d);

  @override
  Widget build(BuildContext context) {
    final c = d.overdue
        ? CaTheme.danger
        : d.soon
            ? CaTheme.warning
            : CaTheme.success;
    return Row(children: [
      Icon(Icons.event_repeat, size: 16, color: c),
      const SizedBox(width: 6),
      Expanded(
        child: Text(
            '${context.tr(d.label)} · ${[
              if (d.km != null) formatKm(d.km!),
              if (d.date != null) formatDate(d.date!),
            ].join(' / ')}',
            style:
                TextStyle(color: c, fontWeight: FontWeight.w600, fontSize: 13)),
      ),
    ]);
  }
}

// ======================================================= Carnet d'un véhicule

/// Tableau de bord du véhicule : chiffres clés, prochain entretien,
/// chronologie, pièces suivies, dépenses et fiche d'identité.
class VehicleCarnetScreen extends ConsumerWidget {
  final String vin;
  const VehicleCarnetScreen({super.key, required this.vin});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final card = ref.watch(vehicleCardProvider(vin)).valueOrNull;
    final entries = (ref.watch(myMaintenanceProvider).valueOrNull ?? const [])
        .where((e) => e.vin == vin)
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    final expenses =
        ref.watch(vehicleExpensesProvider(vin)).valueOrNull ?? const [];
    final stats = computeStats(entries, expenses, currentKm: card?.currentKm);
    final checks =
        ref.watch(vehicleCareChecksProvider(vin)).valueOrNull ?? const [];
    final health = computeHealth(
        entries: entries,
        stats: stats,
        fuel: computeFuelStats(expenses, cardFuel: card?.fuel),
        card: card,
        checks: checks);

    return DefaultTabController(
      length: 6,
      child: Scaffold(
        appBar: AppBar(
          title: Text(card?.title ?? vin),
          actions: [
            IconButton(
              key: const Key('carnet-diag'),
              tooltip: context.tr('Diagnostic IA'),
              icon: const Icon(Icons.troubleshoot),
              onPressed: () => _push(context, DiagnosticScreen(vin: vin)),
            ),
            IconButton(
              tooltip: context.tr('Fiche du véhicule'),
              icon: const Icon(Icons.edit_note),
              onPressed: () =>
                  _push(context, VehicleFormScreen(initial: card, vin: vin)),
            ),
          ],
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            indicatorColor: CaTheme.yellow,
            tabs: [
              Tab(text: context.tr('Tableau de bord')),
              Tab(key: const Key('tab-health'), text: context.tr('Santé')),
              Tab(key: const Key('tab-fuel'), text: context.tr('Consommation')),
              Tab(text: context.tr('Chronologie')),
              Tab(text: context.tr('Pièces')),
              Tab(text: context.tr('Dépenses')),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          key: const Key('mnt-add-entry'),
          backgroundColor: CaTheme.yellow,
          foregroundColor: CaTheme.ink,
          onPressed: () => _push(context, AddMaintenanceScreen(vin: vin)),
          icon: const Icon(Icons.add),
          label: Text(context.tr('Intervention')),
        ),
        body: TabBarView(children: [
          _Dashboard(
              vin: vin,
              card: card,
              entries: entries,
              stats: stats,
              health: health),
          HealthTab(
              vin: vin,
              card: card,
              entries: entries,
              expenses: expenses,
              stats: stats),
          FuelTab(
              vin: vin, card: card, expenses: expenses, lastKm: stats.lastKm),
          _Timeline(entries: entries),
          _Parts(entries: entries, stats: stats),
          _Expenses(
              vin: vin, stats: stats, expenses: expenses, entries: entries),
        ]),
      ),
    );
  }
}

class _Dashboard extends StatelessWidget {
  final String vin;
  final VehicleCard? card;
  final List<MaintenanceEntry> entries;
  final CarnetStats stats;
  final HealthReport health;
  const _Dashboard(
      {required this.vin,
      required this.card,
      required this.entries,
      required this.stats,
      required this.health});

  @override
  Widget build(BuildContext context) {
    Widget tile(String n, String label, IconData i) => Expanded(
          child: CaCard(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
            child: Column(children: [
              Icon(i, color: CaTheme.yellow),
              const SizedBox(height: 4),
              Text(n,
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.w800)),
              Text(context.tr(label),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: TextStyle(color: context.muted, fontSize: 11.5)),
            ]),
          ),
        );
    return ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: [
          CaCard(
            child: Column(children: [
              Center(
                child: InkWell(
                  key: const Key('veh-photo'),
                  borderRadius: BorderRadius.circular(24),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) =>
                          VehicleFormScreen(initial: card, vin: vin))),
                  child: Stack(clipBehavior: Clip.none, children: [
                    VehicleAvatar(vin: vin, card: card, size: 128),
                    Positioned(
                      right: -6,
                      bottom: -6,
                      child: Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                            color: CaTheme.yellow,
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: context.cs.surface, width: 3)),
                        child: const Icon(Icons.photo_camera_outlined,
                            size: 18, color: CaTheme.ink),
                      ),
                    ),
                  ]),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                  context.tr((card?.photos ?? const []).isEmpty
                      ? 'Ajoute la photo de ta voiture'
                      : 'Changer la photo'),
                  style: TextStyle(color: context.muted, fontSize: 12.5)),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(card?.title ?? 'VIN $vin',
                            style: const TextStyle(
                                fontSize: 18, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 2),
                        if (card?.plate != null)
                          Text(
                              '${context.tr('Immatriculation')} : ${card!.plate}',
                              style: TextStyle(
                                  color: context.muted, fontSize: 13)),
                        Text('VIN $vin',
                            style: TextStyle(
                                color: context.muted, fontSize: 12.5)),
                      ]),
                ),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(formatKm(stats.lastKm),
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.w800)),
                  Text(context.tr('Carnet actif'),
                      style: const TextStyle(
                          color: CaTheme.success,
                          fontSize: 12,
                          fontWeight: FontWeight.w700)),
                ]),
              ]),
            ]),
          ),
          const SizedBox(height: 12),
          HealthSummaryCard(
              key: const Key('health-summary'),
              health: health,
              onTap: () => DefaultTabController.of(context).animateTo(1)),
          const SizedBox(height: 12),
          DeadlinesCard(
              card: card,
              onEdit: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => VehicleFormScreen(initial: card, vin: vin)))),
          const SizedBox(height: 12),
          Row(children: [
            tile('${stats.routine}', 'Entretiens enregistrés',
                Icons.oil_barrel_outlined),
            const SizedBox(width: 8),
            tile('${stats.mechanical}', 'Interventions mécaniques',
                Icons.car_repair),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            tile(
                '${stats.photos}', 'Photos enregistrées', Icons.photo_outlined),
            const SizedBox(width: 8),
            tile('${stats.videos}', 'Vidéos enregistrées',
                Icons.videocam_outlined),
          ]),
          const SizedBox(height: 12),
          CaCard(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(context.tr('Prochain entretien'),
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 16)),
              const SizedBox(height: 8),
              if (stats.due.isEmpty)
                Text(
                    context.tr(
                        "Indique la prochaine échéance (km ou date) dans tes interventions pour être prévenu."),
                    style: TextStyle(color: context.muted))
              else
                for (final d in stats.due.take(3))
                  Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: _DueLine(d)),
            ]),
          ),
          const SizedBox(height: 12),
          CaCard(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(context.tr('Dernières interventions'),
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 16)),
              if (entries.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                      context.tr('Aucun entretien enregistré pour le moment.'),
                      style: TextStyle(color: context.muted)),
                ),
              for (final e in entries.take(3))
                MaintenanceTile(e,
                    onTap: () => _push(context, EntryDetailScreen(e: e))),
            ]),
          ),
          const SizedBox(height: 12),
          CaCard(
            child: Row(children: [
              const Icon(Icons.account_balance_wallet_outlined,
                  color: CaTheme.yellow),
              const SizedBox(width: 10),
              Expanded(
                  child: Text(context.tr('Dépenses totales'),
                      style: const TextStyle(fontWeight: FontWeight.w700))),
              Text(formatDa(stats.total),
                  style: const TextStyle(fontWeight: FontWeight.w800)),
            ]),
          ),
        ]);
  }
}

class _Timeline extends StatelessWidget {
  final List<MaintenanceEntry> entries;
  const _Timeline({required this.entries});

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return Center(
          child: Text(context.tr('Aucun entretien enregistré pour le moment.'),
              style: TextStyle(color: context.muted)));
    }
    final bad = mileageInconsistencies(entries).map((e) => e.id).toSet();
    return ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: [
          if (bad.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Callout(
                  level: ReportLevel.warning,
                  title: context.tr(
                      'Kilométrage incohérent dans le carnet : à vérifier.')),
            ),
          for (final e in entries)
            IntrinsicHeight(
              child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      width: 22,
                      child: Column(children: [
                        const SizedBox(height: 18),
                        Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                                color: e.type.isIncident
                                    ? CaTheme.danger
                                    : CaTheme.yellow,
                                shape: BoxShape.circle)),
                        Expanded(
                            child:
                                Container(width: 2, color: context.cs.outline)),
                      ]),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                        child: MaintenanceTile(e,
                            onTap: () =>
                                _push(context, EntryDetailScreen(e: e)))),
                  ]),
            ),
        ]);
  }
}

class _Parts extends StatelessWidget {
  final List<MaintenanceEntry> entries;
  final CarnetStats stats;
  const _Parts({required this.entries, required this.stats});

  @override
  Widget build(BuildContext context) {
    final rows = <(Part, MaintenanceEntry)>[
      for (final e in entries)
        for (final p in e.parts) (p, e),
    ];
    if (rows.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
            child: Text(
                context.tr(
                    'Aucune pièce enregistrée. Ajoute les pièces dans tes interventions.'),
                textAlign: TextAlign.center,
                style: TextStyle(color: context.muted))),
      );
    }
    return ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: [
          for (final (p, e) in rows)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: CategoryArt(e.type, size: 42),
                title: Text(p.name,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text([
                  '${formatDate(e.date)} · ${formatKm(e.mileage)}',
                  if (p.brand != null || p.ref != null)
                    [
                      if (p.brand != null) p.brand!,
                      if (p.ref != null) 'Réf. ${p.ref}'
                    ].join(' '),
                  if (p.warrantyMonths != null)
                    context.tr('Garantie {n} mois', {'n': p.warrantyMonths!}),
                ].join('\n')),
                isThreeLine: true,
                trailing: p.nextDueKm == null
                    ? null
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                            Text(context.tr('Prochain'),
                                style: TextStyle(
                                    color: context.muted, fontSize: 11)),
                            Text(formatKm(p.nextDueKm!),
                                style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: p.nextDueKm! <= stats.lastKm
                                        ? CaTheme.danger
                                        : null)),
                          ]),
              ),
            ),
        ]);
  }
}

class _Expenses extends ConsumerWidget {
  final String vin;
  final CarnetStats stats;
  final List<Expense> expenses;
  final List<MaintenanceEntry> entries;
  const _Expenses(
      {required this.vin,
      required this.stats,
      required this.expenses,
      required this.entries});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final firstKm = entries.isEmpty
        ? stats.lastKm
        : entries.map((e) => e.mileage).reduce((a, b) => a < b ? a : b);
    final perKm = stats.costPerKm(firstKm);
    final cats = stats.byCategory.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final years = stats.byYear.entries.toList()
      ..sort((a, b) => b.key.compareTo(a.key));
    final max = cats.isEmpty ? 1 : cats.first.value;
    return ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: [
          CaCard(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                    child: Text(context.tr('Total'),
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 16))),
                Text(formatDa(stats.total),
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 18)),
              ]),
              const SizedBox(height: 4),
              Text(
                  '${context.tr('Atelier')} ${formatDa(stats.totalWorkshop)} · ${context.tr('Autres')} ${formatDa(stats.totalExpenses)}',
                  style: TextStyle(color: context.muted, fontSize: 12.5)),
              if (perKm != null)
                Text(
                    context.tr("Coût d'entretien : {c} DA/km",
                        {'c': perKm.toStringAsFixed(2)}),
                    style: TextStyle(color: context.muted, fontSize: 12.5)),
              const SizedBox(height: 12),
              for (final c in cats) ...[
                Row(children: [
                  Expanded(
                      child: Text(context.tr(c.key),
                          style: const TextStyle(fontSize: 13))),
                  Text(formatDa(c.value),
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 13)),
                ]),
                const SizedBox(height: 3),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                      value: c.value / max,
                      minHeight: 6,
                      color: CaTheme.yellow,
                      backgroundColor: context.surfaceAlt),
                ),
                const SizedBox(height: 8),
              ],
            ]),
          ),
          if (years.length > 1) ...[
            const SizedBox(height: 12),
            CaCard(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.tr('Par année'),
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 16)),
                    for (final y in years)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Row(children: [
                          Expanded(child: Text('${y.key}')),
                          Text(formatDa(y.value),
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700)),
                        ]),
                      ),
                  ]),
            ),
          ],
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
                child: Text(context.tr('Autres dépenses'),
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 16))),
            TextButton.icon(
              key: const Key('expense-add'),
              onPressed: () async {
                final e = await showModalBottomSheet<Expense>(
                    context: context,
                    isScrollControlled: true,
                    showDragHandle: true,
                    builder: (_) => _ExpenseSheet(vin: vin));
                final uid = ref.read(authServiceProvider).currentUser?.uid;
                if (e == null || uid == null) return;
                await ref.read(garageRepositoryProvider).addExpense(uid, e);
                ref.invalidate(vehicleExpensesProvider(vin));
              },
              icon: const Icon(Icons.add),
              label: Text(context.tr('Ajouter')),
            ),
          ]),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              key: const Key('expense-fuel'),
              onPressed: () => DefaultTabController.of(context).animateTo(2),
              icon: const Icon(Icons.local_gas_station_outlined, size: 18),
              label: Text(context.tr('Les pleins se notent dans Consommation')),
            ),
          ),
          if (expenses.isEmpty)
            Text(context.tr('Carburant, assurance, péage, lavage…'),
                style: TextStyle(color: context.muted)),
          for (final x in expenses)
            Card(
              margin: const EdgeInsets.only(bottom: 6),
              child: ListTile(
                dense: true,
                leading: ExpenseArt(x.kind, size: 38),
                title: Text(context.tr(x.kind.label)),
                subtitle: Text([formatDate(x.date), if (x.note != null) x.note!]
                    .join(' · ')),
                trailing: Text(formatDa(x.amount),
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                onLongPress: () async {
                  final uid = ref.read(authServiceProvider).currentUser?.uid;
                  if (uid == null) return;
                  await ref
                      .read(garageRepositoryProvider)
                      .deleteExpense(uid, x);
                  ref.invalidate(vehicleExpensesProvider(vin));
                },
              ),
            ),
        ]);
  }
}

class _ExpenseSheet extends StatefulWidget {
  final String vin;
  const _ExpenseSheet({required this.vin});
  @override
  State<_ExpenseSheet> createState() => _ExpenseSheetState();
}

class _ExpenseSheetState extends State<_ExpenseSheet> {
  ExpenseKind _kind = ExpenseKind.insurance;
  final _amount = TextEditingController();
  final _note = TextEditingController();
  DateTime _date = DateTime.now();

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(
            16, 0, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(context.tr('Nouvelle dépense'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 17)),
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final k in ExpenseKind.values)
                  if (k != ExpenseKind.fuel)
                    ChoiceChip(
                      avatar: ExpenseArt(k, size: 22),
                      label: Text(context.tr(k.label)),
                      selected: _kind == k,
                      selectedColor: CaTheme.yellow,
                      labelStyle:
                          TextStyle(color: _kind == k ? CaTheme.ink : null),
                      onSelected: (_) => setState(() => _kind = k),
                    ),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: TextField(
                    controller: _amount,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(
                        labelText: context.tr('Montant'), suffixText: 'DA'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: InkWell(
                    onTap: () async {
                      final d = await showDatePicker(
                          context: context,
                          initialDate: _date,
                          firstDate: DateTime(1990),
                          lastDate: DateTime.now());
                      if (d != null) setState(() => _date = d);
                    },
                    child: InputDecorator(
                        decoration:
                            InputDecoration(labelText: context.tr('Date')),
                        child: Text(formatDate(_date))),
                  ),
                ),
              ]),
              const SizedBox(height: 10),
              TextField(
                  controller: _note,
                  maxLength: 120,
                  decoration: InputDecoration(
                      labelText: context.tr('Note (facultatif)'),
                      counterText: '')),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () {
                  final a = int.tryParse(_amount.text);
                  if (a == null || a <= 0) return;
                  Navigator.pop(
                      context,
                      Expense(
                          id: '',
                          vin: widget.vin,
                          kind: _kind,
                          date: _date,
                          amount: a,
                          note: _note.text.trim().isEmpty
                              ? null
                              : _note.text.trim()));
                },
                child: Text(context.tr('Enregistrer')),
              ),
            ]),
      );
}

// ========================================================== Détail d'une fiche

class EntryDetailScreen extends StatelessWidget {
  final MaintenanceEntry e;
  const EntryDetailScreen({super.key, required this.e});

  @override
  Widget build(BuildContext context) {
    Widget row(String k, String? v) => v == null
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(
                  width: 140,
                  child: Text(context.tr(k),
                      style: TextStyle(color: context.muted))),
              Expanded(
                  child: Text(v,
                      style: const TextStyle(fontWeight: FontWeight.w600))),
            ]),
          );
    return Scaffold(
      appBar: AppBar(title: Text(context.tr(e.type.label))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Center(child: CategoryArt(e.type, size: 132)),
        const SizedBox(height: 12),
        CaCard(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            VerificationBadge(e.verification),
            const SizedBox(height: 8),
            row('Date', formatDate(e.date)),
            row('Kilométrage', formatKm(e.mileage)),
            row('Garage ou mécanicien', e.garage),
            row('Durée',
                e.durationHours == null ? null : '${e.durationHours} h'),
            row('Description des travaux', e.notes),
            row("Main-d'œuvre",
                e.labourCost == null ? null : formatDa(e.labourCost!)),
            row('Pièces', e.partsCost == 0 ? null : formatDa(e.partsCost)),
            row('Total', e.totalCost == 0 ? null : formatDa(e.totalCost)),
            row(
                'Garantie travaux',
                e.warrantyMonths == null
                    ? null
                    : context.tr('{n} mois', {'n': e.warrantyMonths!})),
            row(
                'Prochaine échéance',
                [
                  if (e.nextDueKm != null) formatKm(e.nextDueKm!),
                  if (e.nextDueDate != null) formatDate(e.nextDueDate!),
                ].join(' / ').ifEmptyNull),
          ]),
        ),
        if (e.parts.isNotEmpty) ...[
          const SizedBox(height: 12),
          CaCard(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(context.tr('Pièces remplacées'),
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 16)),
              for (final p in e.parts)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text('${p.qty} × ${p.name}',
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text([
                    if (p.brand != null) p.brand!,
                    if (p.ref != null) 'Réf. ${p.ref}',
                    if (p.warrantyMonths != null)
                      context.tr('Garantie {n} mois', {'n': p.warrantyMonths!}),
                  ].join(' · ')),
                  trailing: p.total > 0 ? Text(formatDa(p.total)) : null,
                ),
            ]),
          ),
        ],
        if (e.media.isNotEmpty) ...[
          const SizedBox(height: 12),
          CaCard(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(context.tr('Photos et vidéos'),
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 16)),
              MediaGallery(e.media),
            ]),
          ),
        ],
      ]),
    );
  }
}

extension on String {
  String? get ifEmptyNull => isEmpty ? null : this;
}

// =================================================== Section du rapport public

/// Section « Entretien » du rapport : interventions vérifiées du VIN.
/// Aucune photo ni donnée du propriétaire n'est montrée publiquement.
class ReportMaintenanceSection extends ConsumerWidget {
  final String vin;

  /// Masque « aucun entretien vérifié » quand le rapport contient déjà
  /// l'historique d'entretien du dossier CarAudit365.
  final bool hasDossier;
  const ReportMaintenanceSection(
      {super.key, required this.vin, this.hasDossier = false});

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
        final verified = entries
            .where((e) => e.status == ModerationStatus.approved)
            .toList();
        final bad = mileageInconsistencies(verified);
        final photos = verified.fold(0, (a, e) => a + e.photoCount);
        final videos = verified.fold(0, (a, e) => a + e.videoCount);
        return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (verified.isEmpty && !hasDossier)
                Callout(
                    level: ReportLevel.unknown,
                    title: context.tr(
                        "Aucun entretien vérifié dans le carnet CarAudit365."),
                    body: context.tr(
                        "Le propriétaire peut ajouter l'historique d'entretien depuis l'onglet Carnet."))
              else ...[
                Callout(
                    level: bad.isEmpty ? ReportLevel.ok : ReportLevel.warning,
                    title: context.tr('{n} intervention(s) vérifiée(s)',
                        {'n': verified.length}),
                    body: [
                      if (photos + videos > 0)
                        context.tr('Preuves : {p} photo(s), {v} vidéo(s).',
                            {'p': photos, 'v': videos}),
                      if (bad.isNotEmpty)
                        context.tr(
                            'Kilométrage incohérent dans le carnet : à vérifier.'),
                    ].join('\n').ifEmptyNull),
                const SizedBox(height: 8),
                CaCard(
                    child: Column(children: [
                  for (final e in verified) MaintenanceTile(e)
                ])),
              ],
              if (entries
                  .any((e) => e.status != ModerationStatus.approved)) ...[
                const SizedBox(height: 8),
                Text(
                    context.tr(
                        '{n} de tes entretiens sont en cours de vérification.',
                        {
                          'n': entries
                              .where(
                                  (e) => e.status != ModerationStatus.approved)
                              .length
                        }),
                    style: TextStyle(color: context.muted, fontSize: 12.5)),
              ],
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => _push(context, AddMaintenanceScreen(vin: vin)),
                icon: const Icon(Icons.add),
                label: Text(context.tr('Ajouter un entretien')),
              ),
            ]);
      },
    );
  }
}
