import 'dart:math' as math;

import 'package:caraudit/auth/auth_service.dart';
import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/maintenance/carnet_pdf.dart';
import 'package:caraudit/maintenance/deadlines.dart';
import 'package:caraudit/maintenance/fuel_stats.dart';
import 'package:caraudit/maintenance/maintenance_model.dart';
import 'package:caraudit/maintenance/maintenance_repository.dart';
import 'package:caraudit/maintenance/vehicle_care.dart';
import 'package:caraudit/report/car_report.dart';
import 'package:caraudit/report/offers.dart';
import 'package:caraudit/ui/maintenance/garage_paywall.dart';
import 'package:caraudit/ui/widgets/ca_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';

/// Nombre décimal à la française (virgule) sauf en anglais et chinois.
String fmtNum(BuildContext c, double v, [int digits = 1]) {
  final s = v.toStringAsFixed(digits);
  return c.lang == AppLang.en || c.lang == AppLang.zh
      ? s
      : s.replaceAll('.', ',');
}

double? _parseNum(String s) => double.tryParse(s.trim().replaceAll(',', '.'));

Color healthColor(int s) => s >= 70
    ? CaTheme.success
    : s >= 50
        ? CaTheme.warning
        : CaTheme.danger;

IconData areaIcon(CareArea a) => switch (a) {
      CareArea.engine => Icons.settings_suggest_outlined,
      CareArea.brakes => Icons.album_outlined,
      CareArea.tires => Icons.tire_repair,
      CareArea.battery => Icons.battery_charging_full,
      CareArea.body => Icons.directions_car_outlined,
      CareArea.visibility => Icons.highlight_outlined,
      CareArea.interior => Icons.airline_seat_recline_normal,
      CareArea.aircon => Icons.ac_unit,
    };

/// Traduit un texte de conseil et ses valeurs texte.
String _trAdvice(BuildContext c, String fr, Map<String, Object> args) =>
    c.tr(fr, {
      for (final e in args.entries)
        e.key: e.value is String ? c.tr(e.value as String) : e.value
    });

// ================================================================ Note /100

/// Anneau de la note de santé.
class HealthRing extends StatelessWidget {
  final int score;
  final double size;
  const HealthRing(this.score, {super.key, this.size = 96});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter:
              _RingPainter(score / 100, healthColor(score), context.surfaceAlt),
          child: Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text('$score',
                  style: TextStyle(
                      fontSize: size * .3,
                      height: 1,
                      fontWeight: FontWeight.w800)),
              Text('/100',
                  style: TextStyle(color: context.muted, fontSize: size * .12)),
            ]),
          ),
        ),
      );
}

class _RingPainter extends CustomPainter {
  final double v;
  final Color color;
  final Color track;
  _RingPainter(this.v, this.color, this.track);

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width * .09;
    final r = Rect.fromLTWH(w / 2, w / 2, s.width - w, s.height - w);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(r, 0, math.pi * 2, false, p..color = track);
    canvas.drawArc(
        r, -math.pi / 2, math.pi * 2 * v.clamp(0, 1), false, p..color = color);
  }

  @override
  bool shouldRepaint(_RingPainter o) => o.v != v || o.color != color;
}

/// Résumé de la note sur le tableau de bord du carnet.
class HealthSummaryCard extends StatelessWidget {
  final HealthReport health;
  final VoidCallback onTap;
  const HealthSummaryCard(
      {super.key, required this.health, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final urgent =
        health.advice.where((a) => a.level == AdviceLevel.urgent).length;
    return CaCard(
      onTap: onTap,
      child: Row(children: [
        HealthRing(health.score, size: 72),
        const SizedBox(width: 14),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(context.tr('Santé du véhicule'),
                style:
                    const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            Text(context.tr(HealthReport.labelFor(health.score)),
                style: TextStyle(
                    color: healthColor(health.score),
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Text(
                urgent > 0
                    ? context
                        .tr('{n} point(s) urgent(s) à traiter', {'n': urgent})
                    : health.lastCheck == null
                        ? context.tr('Fais ton premier contrôle')
                        : context.tr('Dernier contrôle le {date}',
                            {'date': formatDate(health.lastCheck!.date)}),
                style: TextStyle(color: context.muted, fontSize: 12.5)),
          ]),
        ),
        const Icon(Icons.chevron_right),
      ]),
    );
  }
}

// ================================================================ Onglet Santé

class HealthTab extends ConsumerWidget {
  final String vin;
  final VehicleCard? card;
  final List<MaintenanceEntry> entries;
  final List<Expense> expenses;
  final CarnetStats stats;
  const HealthTab(
      {super.key,
      required this.vin,
      required this.card,
      required this.entries,
      required this.expenses,
      required this.stats});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final checks = ref.watch(vehicleCareChecksProvider(vin)).valueOrNull ??
        const <CareCheck>[];
    final fuel = computeFuelStats(expenses, cardFuel: card?.fuel);
    final h = computeHealth(
        entries: entries, stats: stats, fuel: fuel, card: card, checks: checks);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        CaCard(
          child: Column(children: [
            Row(children: [
              HealthRing(h.score),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(context.tr('Note de santé'),
                          style: TextStyle(color: context.muted)),
                      Text(context.tr(HealthReport.labelFor(h.score)),
                          style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: healthColor(h.score))),
                      const SizedBox(height: 4),
                      Text(
                          h.lastCheck == null
                              ? context.tr(
                                  'Calculée avec ton carnet. Fais le contrôle du mois pour la rendre précise.')
                              : context.tr('Dernier contrôle le {date}',
                                  {'date': formatDate(h.lastCheck!.date)}),
                          style:
                              TextStyle(color: context.muted, fontSize: 12.5)),
                    ]),
              ),
            ]),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                key: const Key('care-check-start'),
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => CareCheckScreen(
                        vin: vin,
                        card: card,
                        km: stats.lastKm,
                        previous: h.lastCheck))),
                icon: const Icon(Icons.fact_check_outlined),
                label: Text(context.tr('Faire le contrôle du mois (5 min)')),
              ),
            ),
            if (h.nextCheck != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                    context.tr('Prochain contrôle conseillé : {date}',
                        {'date': formatDate(h.nextCheck!)}),
                    style: TextStyle(color: context.muted, fontSize: 12)),
              ),
          ]),
        ),
        const SizedBox(height: 12),
        CaCard(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(context.tr('État par partie'),
                style:
                    const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 8),
            for (final a in h.areas) ...[
              Row(children: [
                Icon(areaIcon(a.area), size: 20, color: context.muted),
                const SizedBox(width: 8),
                Expanded(
                    child: Text(context.tr(a.area.label),
                        style: const TextStyle(fontSize: 13.5))),
                if (!a.known)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: Text(context.tr('non vérifié'),
                        style: TextStyle(color: context.muted, fontSize: 11)),
                  ),
                Text('${a.score}',
                    style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: healthColor(a.score))),
              ]),
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                    value: a.score / 100,
                    minHeight: 6,
                    color: healthColor(a.score),
                    backgroundColor: context.surfaceAlt),
              ),
              const SizedBox(height: 10),
            ],
          ]),
        ),
        const SizedBox(height: 12),
        Text(context.tr('Conseils pour ta voiture'),
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        const SizedBox(height: 8),
        if (h.advice.isEmpty)
          Callout(
              level: ReportLevel.ok,
              title: context.tr('Rien d\'urgent. Continue comme ça !')),
        for (final a in h.advice) ...[
          Callout(
              level: a.level == AdviceLevel.tip
                  ? ReportLevel.unknown
                  : a.level == AdviceLevel.urgent
                      ? ReportLevel.warning
                      : ReportLevel.warning,
              title: _trAdvice(context, a.title, a.args),
              body: _trAdvice(context, a.body, a.args)),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 4),
        Text(context.tr('Fiches pratiques : de la mécanique à la tôlerie'),
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        const SizedBox(height: 8),
        for (final g in kCareGuides)
          Card(
            margin: const EdgeInsets.only(bottom: 6),
            child: ListTile(
              key: Key('guide-${g.code}'),
              leading: Icon(areaIcon(g.area), color: CaTheme.yellow),
              title: Text(context.tr(g.title)),
              subtitle: g.title == g.area.label
                  ? null
                  : Text(context.tr(g.area.label),
                      style: TextStyle(color: context.muted, fontSize: 12)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => CareGuideScreen(guide: g))),
            ),
          ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          key: const Key('carnet-pdf'),
          onPressed: () => _sharePdf(context, h, fuel, checks),
          icon: const Icon(Icons.picture_as_pdf_outlined),
          label: Text(context.tr('Carnet en PDF avec la note de santé')),
        ),
      ],
    );
  }

  Future<void> _sharePdf(BuildContext context, HealthReport h, FuelStats fuel,
      List<CareCheck> checks) async {
    final bytes = await CarnetPdf.build(
        vin: vin,
        card: card,
        entries: entries,
        stats: stats,
        health: h,
        fuel: fuel,
        lang: context.lang);
    await Printing.sharePdf(
        bytes: bytes,
        filename:
            'Carnet_CarAudit365_${vin.substring(0, 3)}_${DateTime.now().toIso8601String().substring(0, 10)}.pdf');
  }
}

class CareGuideScreen extends StatelessWidget {
  final CareGuide guide;
  const CareGuideScreen({super.key, required this.guide});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(context.tr(guide.title))),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          Row(children: [
            Icon(areaIcon(guide.area), color: CaTheme.yellow, size: 32),
            const SizedBox(width: 10),
            Expanded(
                child: Text(context.tr(guide.area.label),
                    style: TextStyle(color: context.muted))),
          ]),
          const SizedBox(height: 12),
          for (final t in guide.tips)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: CaCard(
                child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.check_circle,
                          color: CaTheme.success, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                          child: Text(context.tr(t),
                              style: const TextStyle(height: 1.4))),
                    ]),
              ),
            ),
          const SizedBox(height: 8),
          Text(
              context.tr(
                  'Conseils généraux rédigés par CarAudit365. Suis toujours le manuel de ton véhicule et l\'avis de ton garagiste.'),
              style: TextStyle(color: context.muted, fontSize: 12)),
        ]),
      );
}

// ======================================================= Contrôle du mois

class CareCheckScreen extends ConsumerStatefulWidget {
  final String vin;
  final VehicleCard? card;
  final int km;
  final CareCheck? previous;
  const CareCheckScreen(
      {super.key,
      required this.vin,
      required this.card,
      required this.km,
      this.previous});

  @override
  ConsumerState<CareCheckScreen> createState() => _CareCheckScreenState();
}

class _CareCheckScreenState extends ConsumerState<CareCheckScreen> {
  final _states = <String, CheckState>{};
  late final _km =
      TextEditingController(text: widget.km > 0 ? '${widget.km}' : '');
  late final _p = List.generate(4, (_) => TextEditingController());
  late final _recF =
      TextEditingController(text: _fmt(widget.previous?.recFront));
  late final _recR =
      TextEditingController(text: _fmt(widget.previous?.recRear));
  final _volts = TextEditingController();
  bool _saving = false;

  static String _fmt(double? v) => v == null ? '' : v.toStringAsFixed(1);

  Widget _num(TextEditingController c, String label, {String? suffix}) =>
      TextField(
        controller: c,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))
        ],
        decoration: InputDecoration(
            labelText: label, suffixText: suffix, isDense: true),
      );

  Future<void> _save() async {
    final uid = ref.read(authServiceProvider).currentUser?.uid;
    if (uid == null) return;
    setState(() => _saving = true);
    final tr = context.tr;
    final c = CareCheck(
      date: DateTime.now(),
      km: int.tryParse(_km.text),
      items: {..._states},
      pressures: [for (final x in _p) _parseNum(x.text)],
      recFront: _parseNum(_recF.text),
      recRear: _parseNum(_recR.text),
      batteryVolts: _parseNum(_volts.text),
    );
    try {
      try {
        await ref.read(garageRepositoryProvider).claimSlot(uid, widget.vin);
      } on GarageLimitReached {
        if (!mounted) return;
        setState(() => _saving = false);
        if (!await askGarageUpgrade(context, ref, widget.vin)) return;
        if (!mounted) return;
        setState(() => _saving = true);
      }
      await ref.read(garageRepositoryProvider).addCareCheck(uid, widget.vin, c);
      await CareReminders.schedule(
          widget.vin, widget.card?.title ?? 'VIN', c.date, tr);
      ref.invalidate(vehicleCareChecksProvider(widget.vin));
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(context.tr('Carnet indisponible pour le moment.'))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final done = _states.length;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Contrôle du mois'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
        children: [
          Text(
              context.tr(
                  'Moteur froid, voiture garée à plat. Pour chaque point, choisis Bon, À surveiller ou À réparer. Tu peux en sauter.'),
              style: TextStyle(color: context.muted)),
          const SizedBox(height: 10),
          _num(_km, context.tr('Kilométrage actuel'), suffix: 'km'),
          for (final area in CareArea.values) ...[
            const SizedBox(height: 18),
            Row(children: [
              Icon(areaIcon(area), color: CaTheme.yellow),
              const SizedBox(width: 8),
              Text(context.tr(area.label),
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 16)),
            ]),
            for (final item in kCheckItems.where((i) => i.area == area))
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: CaCard(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(context.tr(item.label),
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 2),
                        Text(context.tr(item.how),
                            style: TextStyle(
                                color: context.muted, fontSize: 12.5)),
                        const SizedBox(height: 8),
                        Wrap(spacing: 6, runSpacing: 6, children: [
                          for (final s in CheckState.values)
                            ChoiceChip(
                              key: Key('chk-${item.code}-${s.code}'),
                              label: Text(context.tr(s.label)),
                              selected: _states[item.code] == s,
                              showCheckmark: false,
                              selectedColor: switch (s) {
                                CheckState.ok => CaTheme.success,
                                CheckState.watch => CaTheme.warning,
                                CheckState.bad => CaTheme.danger,
                              },
                              labelStyle: TextStyle(
                                  color: _states[item.code] == s
                                      ? Colors.white
                                      : null,
                                  fontWeight: FontWeight.w600),
                              onSelected: (on) => setState(() => on
                                  ? _states[item.code] = s
                                  : _states.remove(item.code)),
                            ),
                        ]),
                        if (item.code == 'tyre_pressure') ...[
                          const SizedBox(height: 10),
                          Text(context.tr('Pressions mesurées (facultatif)'),
                              style: TextStyle(
                                  color: context.muted, fontSize: 12.5)),
                          const SizedBox(height: 6),
                          Row(children: [
                            Expanded(
                                child: _num(_p[0], context.tr('Avant G'),
                                    suffix: 'bar')),
                            const SizedBox(width: 8),
                            Expanded(
                                child: _num(_p[1], context.tr('Avant D'),
                                    suffix: 'bar')),
                          ]),
                          const SizedBox(height: 6),
                          Row(children: [
                            Expanded(
                                child: _num(_p[2], context.tr('Arrière G'),
                                    suffix: 'bar')),
                            const SizedBox(width: 8),
                            Expanded(
                                child: _num(_p[3], context.tr('Arrière D'),
                                    suffix: 'bar')),
                          ]),
                          const SizedBox(height: 6),
                          Row(children: [
                            Expanded(
                                child: _num(
                                    _recF, context.tr('Conseillé avant'),
                                    suffix: 'bar')),
                            const SizedBox(width: 8),
                            Expanded(
                                child: _num(
                                    _recR, context.tr('Conseillé arrière'),
                                    suffix: 'bar')),
                          ]),
                        ],
                        if (item.code == 'battery_start') ...[
                          const SizedBox(height: 10),
                          _num(_volts,
                              context.tr('Tension au multimètre (facultatif)'),
                              suffix: 'V'),
                          const SizedBox(height: 4),
                          Text(
                              context.tr(
                                  'Moteur coupé depuis 1 h : 12,6 V = pleine, moins de 12,2 V = faible.'),
                              style: TextStyle(
                                  color: context.muted, fontSize: 11.5)),
                        ],
                      ]),
                ),
              ),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: ElevatedButton(
            key: const Key('care-check-save'),
            onPressed: _saving ? null : _save,
            child: Text(context.tr('Enregistrer le contrôle ({n}/{t})',
                {'n': done, 't': kCheckItems.length})),
          ),
        ),
      ),
    );
  }
}

// =========================================================== Consommation

class FuelTab extends ConsumerWidget {
  final String vin;
  final VehicleCard? card;
  final List<Expense> expenses;
  final int lastKm;
  const FuelTab(
      {super.key,
      required this.vin,
      required this.card,
      required this.expenses,
      required this.lastKm});

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final e = await showModalBottomSheet<Expense>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (_) => FuelFillSheet(
            vin: vin, card: card, expenses: expenses, lastKm: lastKm));
    final uid = ref.read(authServiceProvider).currentUser?.uid;
    if (e == null || uid == null) return;
    await ref.read(garageRepositoryProvider).addExpense(uid, e);
    ref.invalidate(vehicleExpensesProvider(vin));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final f = computeFuelStats(expenses, cardFuel: card?.fuel);
    final fills = expenses.where((x) => x.kind == ExpenseKind.fuel).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    final main = f.main;
    Widget kpi(String v, String label, IconData i) => Expanded(
          child: CaCard(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
            child: Column(children: [
              Icon(i, color: CaTheme.yellow),
              const SizedBox(height: 4),
              FittedBox(
                child: Text(v,
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w800)),
              ),
              Text(context.tr(label),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: TextStyle(color: context.muted, fontSize: 11.5)),
            ]),
          ),
        );
    String l100(double? v) => v == null ? '—' : '${fmtNum(context, v)} L';
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        ElevatedButton.icon(
          key: const Key('fuel-add'),
          onPressed: () => _add(context, ref),
          icon: const Icon(Icons.local_gas_station),
          label: Text(context.tr('Ajouter un plein')),
        ),
        const SizedBox(height: 12),
        if (f.isEmpty)
          Callout(
              level: ReportLevel.unknown,
              title: context.tr('Suis ta consommation réelle'),
              body: context.tr(
                  'À chaque passage à la pompe, note le montant, le prix au litre et le kilométrage. Après deux pleins complets, tu vois ta consommation aux 100 km et ce que te coûte chaque kilomètre.'))
        else ...[
          if (f.drifting != null) ...[
            Callout(
                level: ReportLevel.warning,
                title: context.tr('Consommation en hausse de {p} %',
                    {'p': (f.drifting!.lastDrift! * 100).round()}),
                body: context.tr(
                    'Vérifie d\'abord la pression des pneus, puis le filtre à air, les bougies (essence) ou les injecteurs (gasoil). Un frein qui frotte fait aussi consommer plus.')),
            const SizedBox(height: 12),
          ],
          Row(children: [
            kpi(l100(main?.avgLPer100), 'Moyenne aux 100 km', Icons.speed),
            const SizedBox(width: 8),
            kpi(l100(main?.lastLPer100), 'Dernier plein aux 100 km',
                Icons.local_gas_station_outlined),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            kpi(
                main?.avgDaPer100 == null
                    ? '—'
                    : formatDa(main!.avgDaPer100!.round()),
                'Coût aux 100 km',
                Icons.payments_outlined),
            const SizedBox(width: 8),
            kpi(f.kmPerMonth == null ? '—' : formatKm(f.kmPerMonth!.round()),
                'Parcourus par mois', Icons.route_outlined),
          ]),
          if (main != null && main.avgLPer100 == null) ...[
            const SizedBox(height: 8),
            Text(
                context.tr(
                    'Encore un plein complet avec le kilométrage pour calculer ta consommation.'),
                style: TextStyle(color: context.muted, fontSize: 12.5)),
          ],
          const SizedBox(height: 12),
          CaCard(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(context.tr('Carburant par mois'),
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 16)),
              const SizedBox(height: 10),
              _MonthBars(f.lastMonths(DateTime.now())),
              const SizedBox(height: 8),
              Text(
                  context.tr('Total : {a} · {l} litres · {n} plein(s)', {
                    'a': formatDa(f.totalAmount),
                    'l': fmtNum(context, f.totalLiters, 0),
                    'n': f.fills
                  }),
                  style: TextStyle(color: context.muted, fontSize: 12.5)),
            ]),
          ),
          if (f.byEnergy.length > 1 || f.lpgSavings != null) ...[
            const SizedBox(height: 12),
            CaCard(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.tr('Par énergie'),
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 16)),
                    for (final e in f.byEnergy.values)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Row(children: [
                          Expanded(child: Text(context.tr(e.energy.label))),
                          Text(
                              '${l100(e.avgLPer100)} · ${e.avgDaPer100 == null ? '—' : formatDa(e.avgDaPer100!.round())}',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700)),
                        ]),
                      ),
                    if (f.lpgSavings != null) ...[
                      const SizedBox(height: 10),
                      Callout(
                          level: ReportLevel.ok,
                          title: context.tr(
                              'Le GPL t\'a fait économiser environ {a}',
                              {'a': formatDa(f.lpgSavings!)}),
                          body: context.tr(
                              'Comparé au coût aux 100 km de tes pleins d\'essence.')),
                    ],
                  ]),
            ),
          ],
          if (main != null && main.segments.length >= 2) ...[
            const SizedBox(height: 12),
            CaCard(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.tr('Évolution de la consommation'),
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 16)),
                    const SizedBox(height: 10),
                    SizedBox(
                        height: 120,
                        width: double.infinity,
                        child: CustomPaint(
                            painter: _TrendPainter(
                                [for (final s in main.segments) s.lPer100],
                                CaTheme.yellow,
                                context.muted))),
                    const SizedBox(height: 6),
                    Text(
                        context.tr('Meilleur : {b} L/100 km',
                            {'b': fmtNum(context, main.bestLPer100!)}),
                        style: TextStyle(color: context.muted, fontSize: 12.5)),
                  ]),
            ),
          ],
          const SizedBox(height: 12),
          Text(context.tr('Mes pleins'),
              style:
                  const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          const SizedBox(height: 6),
          for (final x in fills)
            Card(
              margin: const EdgeInsets.only(bottom: 6),
              child: ListTile(
                dense: true,
                leading:
                    const Icon(Icons.local_gas_station, color: CaTheme.yellow),
                title: Text([
                  formatDate(x.date),
                  if (x.liters != null) '${fmtNum(context, x.liters!)} L',
                  if (x.energy != null) context.tr(x.energy!.label),
                ].join(' · ')),
                subtitle: Text([
                  if (x.mileage != null) formatKm(x.mileage!),
                  if (x.pricePerLiter != null)
                    '${fmtNum(context, x.pricePerLiter!, 2)} DA/L',
                  if (x.isFill && !x.fullTank) context.tr('plein partiel'),
                ].join(' · ')),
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
          if (fills.isNotEmpty)
            Text(context.tr('Appui long sur un plein pour le supprimer.'),
                style: TextStyle(color: context.muted, fontSize: 11.5)),
        ],
      ],
    );
  }
}

class _MonthBars extends StatelessWidget {
  final List<MapEntry<String, int>> months;
  const _MonthBars(this.months);

  @override
  Widget build(BuildContext context) {
    final max = months.fold(0, (a, m) => m.value > a ? m.value : a);
    return SizedBox(
      height: 130,
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        for (final m in months)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child:
                  Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                if (m.value > 0)
                  FittedBox(
                    child: Text('${(m.value / 1000).toStringAsFixed(1)}k',
                        style: TextStyle(color: context.muted, fontSize: 10)),
                  ),
                const SizedBox(height: 2),
                Container(
                  height: max == 0 ? 2 : 2 + 86 * m.value / max,
                  decoration: BoxDecoration(
                      color: m.value > 0 ? CaTheme.yellow : context.surfaceAlt,
                      borderRadius:
                          const BorderRadius.vertical(top: Radius.circular(4))),
                ),
                const SizedBox(height: 4),
                Text(m.key.substring(5),
                    style: TextStyle(color: context.muted, fontSize: 11)),
              ]),
            ),
          ),
      ]),
    );
  }
}

class _TrendPainter extends CustomPainter {
  final List<double> v;
  final Color color;
  final Color axis;
  _TrendPainter(this.v, this.color, this.axis);

  @override
  void paint(Canvas canvas, Size s) {
    if (v.length < 2) return;
    final lo = v.reduce(math.min) * .9, hi = v.reduce(math.max) * 1.1;
    Offset at(int i) => Offset(s.width * i / (v.length - 1),
        s.height - (v[i] - lo) / (hi - lo) * s.height);
    final path = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i < v.length; i++) {
      path.lineTo(at(i).dx, at(i).dy);
    }
    canvas.drawLine(Offset(0, s.height), Offset(s.width, s.height),
        Paint()..color = axis.withOpacity(.4));
    canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeJoin = StrokeJoin.round);
    for (var i = 0; i < v.length; i++) {
      canvas.drawCircle(at(i), 4, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_TrendPainter o) => o.v != v;
}

/// Saisie d'un plein : montant, prix au litre (Naftal par défaut ou dernier
/// prix payé), litres calculés, kilométrage, plein complet.
class FuelFillSheet extends StatefulWidget {
  final String vin;
  final VehicleCard? card;
  final List<Expense> expenses;
  final int lastKm;
  const FuelFillSheet(
      {super.key,
      required this.vin,
      required this.card,
      required this.expenses,
      required this.lastKm});

  @override
  State<FuelFillSheet> createState() => _FuelFillSheetState();
}

class _FuelFillSheetState extends State<FuelFillSheet> {
  late FuelEnergy _energy = FuelEnergy.forCard(widget.card?.fuel);
  final _amount = TextEditingController();
  final _price = TextEditingController();
  final _liters = TextEditingController();
  final _km = TextEditingController();
  bool _full = true;
  bool _litersEdited = false;
  DateTime _date = DateTime.now();
  String? _error;

  @override
  void initState() {
    super.initState();
    _setPrice();
  }

  void _setPrice() {
    final last = widget.expenses
        .where((x) => x.isFill && x.energy == _energy)
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    final p =
        ((last.isEmpty ? _energy.defaultPrice : last.first.pricePerLiter!) *
                    100)
                .round() /
            100;
    _price.text = p.toStringAsFixed(p == p.roundToDouble() ? 0 : 2);
    _recalc();
  }

  void _recalc() {
    if (_litersEdited) return;
    final a = _parseNum(_amount.text), p = _parseNum(_price.text);
    _liters.text =
        a != null && p != null && p > 0 ? (a / p).toStringAsFixed(2) : '';
  }

  @override
  Widget build(BuildContext context) {
    final choices = FuelEnergy.choicesFor(widget.card?.fuel);
    return Padding(
      padding: EdgeInsets.fromLTRB(
          16, 0, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(context.tr('Nouveau plein'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 17)),
              if (choices.length > 1) ...[
                const SizedBox(height: 10),
                Wrap(spacing: 8, children: [
                  for (final e in choices)
                    ChoiceChip(
                      key: Key('fuel-energy-${e.code}'),
                      label: Text(context.tr(e.label)),
                      selected: _energy == e,
                      selectedColor: CaTheme.yellow,
                      labelStyle:
                          TextStyle(color: _energy == e ? CaTheme.ink : null),
                      onSelected: (_) => setState(() {
                        _energy = e;
                        _setPrice();
                      }),
                    ),
                ]),
              ],
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: TextField(
                    key: const Key('fuel-amount'),
                    controller: _amount,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    onChanged: (_) => setState(_recalc),
                    decoration: InputDecoration(
                        labelText: context.tr('Montant payé'),
                        suffixText: 'DA'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    key: const Key('fuel-price'),
                    controller: _price,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (_) => setState(_recalc),
                    decoration: InputDecoration(
                        labelText: context.tr('Prix au litre'),
                        suffixText: 'DA/L'),
                  ),
                ),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                  child: TextField(
                    key: const Key('fuel-liters'),
                    controller: _liters,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (_) => _litersEdited = true,
                    decoration: InputDecoration(
                        labelText: context.tr('Litres'), suffixText: 'L'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    key: const Key('fuel-km'),
                    controller: _km,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(
                        labelText: context.tr('Compteur'),
                        hintText: widget.lastKm > 0 ? '${widget.lastKm}' : null,
                        suffixText: 'km'),
                  ),
                ),
              ]),
              SwitchListTile(
                key: const Key('fuel-full'),
                contentPadding: EdgeInsets.zero,
                value: _full,
                activeColor: CaTheme.yellow,
                onChanged: (v) => setState(() => _full = v),
                title: Text(context.tr('Plein complet (jusqu\'au déclic)')),
                subtitle: Text(
                    context
                        .tr('Nécessaire pour calculer la consommation exacte.'),
                    style: TextStyle(color: context.muted, fontSize: 12)),
              ),
              InkWell(
                onTap: () async {
                  final d = await showDatePicker(
                      context: context,
                      initialDate: _date,
                      firstDate: DateTime(1990),
                      lastDate: DateTime.now());
                  if (d != null) setState(() => _date = d);
                },
                child: InputDecorator(
                    decoration: InputDecoration(labelText: context.tr('Date')),
                    child: Text(formatDate(_date))),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(_error!,
                      style: const TextStyle(color: CaTheme.danger)),
                ),
              const SizedBox(height: 12),
              ElevatedButton(
                key: const Key('fuel-save'),
                onPressed: () {
                  final a = int.tryParse(_amount.text);
                  final l = _parseNum(_liters.text);
                  final km = int.tryParse(_km.text);
                  if (a == null || a <= 0 || l == null || l <= 0 || l >= 500) {
                    setState(() => _error =
                        context.tr('Indique le montant et le prix au litre.'));
                    return;
                  }
                  if (km != null && km > 2000000) {
                    setState(
                        () => _error = context.tr('Kilométrage invalide.'));
                    return;
                  }
                  Navigator.pop(
                      context,
                      Expense(
                          id: '',
                          vin: widget.vin,
                          kind: ExpenseKind.fuel,
                          date: _date,
                          amount: a,
                          liters: double.parse(l.toStringAsFixed(2)),
                          mileage: km,
                          fullTank: _full,
                          energy: _energy));
                },
                child: Text(context.tr('Enregistrer')),
              ),
            ]),
      ),
    );
  }
}
