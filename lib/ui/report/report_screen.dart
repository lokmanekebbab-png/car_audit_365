import 'package:caraudit/helpers/hidden_vins.dart';
import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/report/car_report.dart';
import 'package:caraudit/report/report_pdf.dart';
import 'package:caraudit/ui/report/mileage_chart.dart';
import 'package:caraudit/ui/widgets/ca_widgets.dart';
import 'package:caraudit/ui/maintenance/maintenance_screen.dart';
import 'package:caraudit/ui/safety/wanted_alert.dart';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

/// Rapport complet : onglets en haut, sections les unes sous les autres.
class ReportScreen extends StatefulWidget {
  final CarReport report;
  const ReportScreen({super.key, required this.report});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

enum _Section {
  overview('Aperçu'),
  photos('Photos'),
  mileage('Kilométrage'),
  damage('Dommage'),
  theft('Vol'),
  recalls('Rappels'),
  maintenance('Entretien'),
  timeline('Chronologie'),
  specs('Spécifications');

  final String label;
  const _Section(this.label);
}

class _ReportScreenState extends State<ReportScreen> {
  final _scroll = ScrollController();
  bool _allServices = false;
  final _keys = {for (final s in _Section.values) s: GlobalKey()};
  final _chipKeys = {for (final s in _Section.values) s: GlobalKey()};
  _Section _current = _Section.overview;
  bool _jumping = false;
  bool _pdfBusy = false;

  CarReport get r => widget.report;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_jumping) return;
    _Section? best;
    for (final s in _Section.values) {
      final box = _keys[s]!.currentContext?.findRenderObject() as RenderBox?;
      if (box == null || !box.attached) continue;
      final y = box.localToGlobal(Offset.zero).dy;
      if (y < 220) best = s;
    }
    if (best != null && best != _current) {
      setState(() => _current = best!);
      final chip = _chipKeys[best]!.currentContext;
      if (chip != null) {
        Scrollable.ensureVisible(chip,
            alignment: .5, duration: const Duration(milliseconds: 200));
      }
    }
  }

  Future<void> _jump(_Section s) async {
    final ctx = _keys[s]!.currentContext;
    if (ctx == null) return;
    setState(() => _current = s);
    _jumping = true;
    await Scrollable.ensureVisible(ctx,
        duration: const Duration(milliseconds: 350), curve: Curves.easeOut);
    _jumping = false;
  }

  Future<void> _pdf({required bool share}) async {
    setState(() => _pdfBusy = true);
    try {
      final bytes = await ReportPdf.build(r, lang: context.lang);
      final name =
          'CarAudit365_${HiddenVins.isHidden(r.vin) ? r.vin.substring(0, 3) : r.vin}_${r.generatedAt.toIso8601String().substring(0, 10)}.pdf';
      if (share) {
        await Printing.sharePdf(bytes: bytes, filename: name);
      } else {
        await Printing.layoutPdf(onLayout: (_) async => bytes, name: name);
      }
    } finally {
      if (mounted) setState(() => _pdfBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title:
            Text(context.tr(r.isSample ? 'Échantillon de rapport' : 'Rapport')),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
            child: Row(children: [
              for (final s in _Section.values)
                Padding(
                  key: _chipKeys[s],
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ChoiceChip(
                    label: Text(context.tr(s.label)),
                    selected: _current == s,
                    showCheckmark: false,
                    selectedColor: CaTheme.yellow,
                    labelStyle: TextStyle(
                        color: _current == s ? CaTheme.ink : null,
                        fontWeight: FontWeight.w600),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    onSelected: (_) => _jump(s),
                  ),
                ),
            ]),
          ),
        ),
      ),
      body: Stack(children: [
        const Positioned.fill(child: RadarBackdrop(child: SizedBox.expand())),
        SingleChildScrollView(
          key: const Key('report-scroll'),
          controller: _scroll,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (r.isSample)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Callout(
                      level: ReportLevel.unknown,
                      title: context.tr("Ceci est un rapport d'exemple"),
                      body: context.tr(
                          'Les données servent de démonstration. Un vrai rapport utilise les bases de données en ligne pour le VIN saisi.')),
                ),
              _section(_Section.overview, _header(context)),
              _gap,
              _summary(context),
              _gap,
              _section(_Section.photos, _photos(context)),
              _gap,
              _section(_Section.mileage, _mileage(context)),
              _gap,
              _section(_Section.damage, _damage(context)),
              _gap,
              _section(_Section.theft, _theft(context)),
              _gap,
              _section(_Section.recalls, _recalls(context)),
              _gap,
              _section(
                  _Section.maintenance,
                  Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _title(context, "Carnet d'entretien"),
                        _dossier(context),
                        ReportMaintenanceSection(
                            vin: r.vin, hasDossier: r.services.isNotEmpty),
                      ])),
              _gap,
              _section(_Section.timeline, _timeline(context)),
              _gap,
              _section(_Section.specs, _specs(context)),
              _gap,
              _sources(context),
            ],
          ),
        ),
        if (_pdfBusy)
          Container(
              color: Colors.black38,
              alignment: Alignment.center,
              child: const CircularProgressIndicator()),
      ]),
    );
  }

  static const _gap = SizedBox(height: 22);

  Widget _section(_Section s, Widget child) =>
      KeyedSubtree(key: _keys[s], child: child);

  Widget _title(BuildContext context, String t, {String? count}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(context.tr(t),
              style:
                  const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
          if (count != null) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                  color: context.surfaceAlt,
                  borderRadius: BorderRadius.circular(6)),
              child: Text(count,
                  style: TextStyle(fontSize: 12.5, color: context.muted)),
            ),
          ],
        ]),
      );

  // --------------------------------------------------------------- En-tête
  Widget _header(BuildContext context) {
    final d = r.decode;
    return CaCard(
      padding: EdgeInsets.zero,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        AspectRatio(
          aspectRatio: 16 / 10,
          child: r.photos.isEmpty
              ? Container(
                  color: CaTheme.yellow.withOpacity(.2),
                  child: const Icon(Icons.directions_car, size: 72))
              : SmartImage(r.photos.first),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              BrandLogo(d.make, size: 48),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(r.title,
                          style: const TextStyle(
                              fontSize: 21, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text(r.isSample ? r.maskedVin : HiddenVins.show(r.vin),
                          style: CaTheme.mono(
                              size: 12.5,
                              color: context.muted,
                              letterSpacing: 1)),
                    ]),
              ),
            ]),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final (IconData i, String? v) in [
                (Icons.local_gas_station_outlined, d.fuelType),
                (Icons.settings_outlined, d.transmission),
                (Icons.directions_car_outlined, d.bodyClass),
                (Icons.calendar_today_outlined, d.modelYear?.toString()),
              ])
                if (v != null && v.isNotEmpty)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                    decoration: BoxDecoration(
                        color: context.surfaceAlt,
                        borderRadius: BorderRadius.circular(6)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(i, size: 15),
                      const SizedBox(width: 5),
                      Text(v, style: const TextStyle(fontSize: 13)),
                    ]),
                  ),
            ]),
            const SizedBox(height: 12),
            Text(
                context
                    .tr('Généré le {d}', {'d': formatDateTime(r.generatedAt)}),
                style: TextStyle(color: context.muted)),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _pdfBusy ? null : () => _pdf(share: false),
                  icon: const Icon(Icons.download),
                  label: Text(context.tr('Télécharger le PDF')),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 56,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(padding: EdgeInsets.zero),
                  onPressed: _pdfBusy ? null : () => _pdf(share: true),
                  child: const Icon(Icons.share_outlined),
                ),
              ),
            ]),
          ]),
        ),
      ]),
    );
  }

  // --------------------------------------------------------------- Résumé
  Widget _summary(BuildContext context) {
    final rollbacks = r.mileageRollbacks.length;
    final checks = <(String, ReportLevel, String)>[
      (
        'Kilométrage',
        r.mileageLevel,
        r.mileage.isEmpty
            ? context.tr('Aucun relevé kilométrique trouvé.')
            : rollbacks > 0
                ? context.tr('Possible fraude au kilométrage détectée.')
                : context.tr('{n} relevés, dernier : {km}.',
                    {'n': r.mileage.length, 'km': formatKm(r.lastMileage!)})
      ),
      (
        'Dommage',
        r.damageLevel,
        r.accidents.isNotEmpty
            ? context.tr('Nous avons trouvé {n} entrée(s) pour ce véhicule.',
                {'n': r.accidents.length})
            : context.tr('Aucun dommage enregistré dans les bases consultées.')
      ),
      (
        'Vol',
        r.theftLevel,
        r.stolen == null
            ? context.tr('Contrôle de vol indisponible.')
            : r.stolen!.stolen
                ? context.tr('Ce véhicule est signalé volé !')
                : context.tr('Aucune trace de vol trouvée.')
      ),
      (
        'Rappels constructeur',
        r.recallsLevel,
        r.recalls.isEmpty
            ? context.tr('Aucun rappel constructeur trouvé.')
            : context.tr('{n} rappel(s) de sécurité.', {'n': r.recalls.length})
      ),
    ];
    final ok = checks.where((c) => c.$2 == ReportLevel.ok).length;
    final warn = checks.where((c) => c.$2 == ReportLevel.warning).length;
    final verdictColor = warn > 0 ? CaTheme.warning : CaTheme.success;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _title(context, 'Résumé du rapport'),
      CaCard(
        child: Row(children: [
          SizedBox(
            width: 86,
            height: 86,
            child: CustomPaint(
              painter: _RingPainter(ok / checks.length, context.cs.outline),
              child: Center(
                child: Text('$ok/${checks.length}',
                    style: CaTheme.mono(size: 20, weight: FontWeight.w700)),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              RadarLabel(context.tr('Contrôles sans problème')),
              const SizedBox(height: 6),
              Text(
                  context.tr(warn > 0
                      ? 'Points à vérifier'
                      : 'Aucun problème détecté'),
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              ScanTag(
                  warn > 0
                      ? context.tr('{n} ALERTE(S)', {'n': warn})
                      : context.tr('TOUT EST OK'),
                  color: verdictColor),
            ]),
          ),
        ]),
      ),
      const SizedBox(height: 10),
      CaCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Column(children: [
          for (final (t, l, body) in checks)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                  border: t == checks.last.$1
                      ? null
                      : Border(bottom: BorderSide(color: context.cs.outline))),
              child:
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: GlowDot(levelColor(context, l)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(context.tr(t),
                            style: const TextStyle(
                                fontSize: 15.5, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 3),
                        Text(body,
                            style:
                                CaTheme.mono(size: 12, color: context.muted)),
                      ]),
                ),
                const SizedBox(width: 8),
                ScanTag(
                    switch (l) {
                      ReportLevel.ok => 'OK',
                      ReportLevel.warning => '!',
                      ReportLevel.unknown => '?',
                    },
                    color: levelColor(context, l)),
              ]),
            ),
        ]),
      ),
    ]);
  }

  // --------------------------------------------------------------- Photos
  Widget _photos(BuildContext context) {
    void open(int i) => Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => _Gallery(photos: r.photos, initial: i)));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _title(context, 'Photos'),
      if (r.photos.isEmpty)
        Callout(
            level: ReportLevel.unknown,
            title: context.tr('Aucune photo trouvée pour ce véhicule.'))
      else ...[
        if (!r.photosExact)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(context.tr('Photos du modèle, à titre indicatif.'),
                style: TextStyle(color: context.muted)),
          ),
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: GestureDetector(
            onTap: () => open(0),
            child: AspectRatio(
                aspectRatio: 16 / 10, child: SmartImage(r.photos.first)),
          ),
        ),
        const SizedBox(height: 8),
        Row(children: [
          for (var i = 1; i < 4; i++) ...[
            if (i > 1) const SizedBox(width: 8),
            Expanded(
              child: i < r.photos.length
                  ? GestureDetector(
                      onTap: () => open(i),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: AspectRatio(
                          aspectRatio: 1.2,
                          child: Stack(fit: StackFit.expand, children: [
                            SmartImage(r.photos[i]),
                            if (i == 3 && r.photos.length > 4)
                              Container(
                                color: Colors.black54,
                                alignment: Alignment.center,
                                child: Text('+${r.photos.length - 4}',
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 22,
                                        fontWeight: FontWeight.w700)),
                              ),
                          ]),
                        ),
                      ),
                    )
                  : const SizedBox(),
            ),
          ],
        ]),
      ],
    ]);
  }

  // ----------------------------------------------------------- Kilométrage
  Widget _mileage(BuildContext context) {
    final list = r.mileageChrono;
    final rollbacks = r.mileageRollbacks.toSet();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _title(context, 'Kilométrage'),
      if (list.isEmpty)
        Callout(
            level: ReportLevel.unknown,
            title: context.tr('Aucun relevé kilométrique trouvé.'))
      else ...[
        rollbacks.isEmpty
            ? Callout(
                level: ReportLevel.ok,
                title: context.tr('Aucun problème détecté'),
                body: context
                    .tr('Le compteur augmente normalement entre les relevés.'))
            : Callout(
                level: ReportLevel.warning,
                title: context.tr('Attention'),
                body: context.tr(
                    'Ce véhicule pourrait avoir un kilométrage falsifié !')),
        const SizedBox(height: 12),
        CaCard(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.circle, size: 10, color: Colors.blue),
              const SizedBox(width: 6),
              Text(context.tr('Kilométrage'),
                  style: TextStyle(color: context.muted, fontSize: 13)),
              const Spacer(),
              Text(formatKm(list.last.mileage),
                  style: const TextStyle(fontWeight: FontWeight.w700)),
            ]),
            const SizedBox(height: 12),
            SizedBox(
                height: 190,
                child: MileageChart(records: list, rollbacks: rollbacks)),
          ]),
        ),
        const SizedBox(height: 12),
        CaCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Column(children: [
            for (var i = list.length - 1; i >= 0; i--)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 9),
                child: Row(children: [
                  SizedBox(
                      width: 34,
                      child: Text('#${i + 1}',
                          style: TextStyle(color: context.muted))),
                  Expanded(child: Text(formatDate(list[i].date))),
                  if (rollbacks.contains(list[i]))
                    const Padding(
                      padding: EdgeInsets.only(right: 6),
                      child: Icon(Icons.warning_amber_rounded,
                          size: 18, color: CaTheme.warning),
                    ),
                  Text(formatKm(list[i].mileage),
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ]),
              ),
          ]),
        ),
      ],
    ]);
  }

  // --------------------------------------------------------------- Dommage
  Widget _damage(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _title(context, 'Dommage'),
      if (r.accidents.isEmpty)
        Callout(
          level: r.damageLevel,
          title: context.tr(r.damageLevel == ReportLevel.ok
              ? 'Aucun problème détecté'
              : 'Aucune donnée trouvée'),
          body:
              context.tr('Aucun dommage enregistré dans les bases consultées.'),
        )
      else ...[
        Callout(
            level: ReportLevel.warning,
            title: context.tr('Attention'),
            body: context.tr(
                'Nous avons trouvé {n} entrée(s) pour ce véhicule.',
                {'n': r.accidents.length})),
        for (var i = 0; i < r.accidents.length; i++) ...[
          const SizedBox(height: 12),
          CaCard(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text(context.tr('Dommage #{n}', {'n': i + 1}),
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                const Spacer(),
                if (r.accidents[i].date != null)
                  Text(formatDate(r.accidents[i].date!),
                      style: TextStyle(color: context.muted)),
              ]),
              const SizedBox(height: 10),
              Text(r.accidents[i].description,
                  style: const TextStyle(height: 1.4)),
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 6, children: [
                if (r.accidents[i].severity != null)
                  _tag(context, r.accidents[i].severity!),
                if (r.accidents[i].location != null)
                  _tag(context, r.accidents[i].location!),
                _tag(context, r.accidents[i].source),
              ]),
              if (r.accidents[i].photos.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                    context.tr('Photos du sinistre ({n})',
                        {'n': r.accidents[i].photos.length}),
                    style: TextStyle(color: context.muted, fontSize: 12.5)),
                const SizedBox(height: 6),
                _thumbStrip(context, r.accidents[i].photos,
                    key: Key('accident-photos-$i')),
              ],
            ]),
          ),
        ],
      ],
    ]);
  }

  /// Bande de vignettes défilante ; un appui ouvre la galerie plein écran.
  Widget _thumbStrip(BuildContext context, List<String> photos, {Key? key}) =>
      SizedBox(
        key: key,
        height: 86,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: photos.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (_, i) => GestureDetector(
            onTap: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => _Gallery(photos: photos, initial: i))),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(width: 104, child: SmartImage(photos[i])),
            ),
          ),
        ),
      );

  /// Dossier de la base CarAudit365 : contrôle technique et entretiens.
  Widget _dossier(BuildContext context) {
    if (r.services.isEmpty && r.inspections.isEmpty) {
      return const SizedBox.shrink();
    }
    final mono = CaTheme.mono(size: 13);
    return Column(
        key: const Key('report-dossier'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final c in r.inspections) ...[
            CaCard(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Icon(Icons.fact_check_outlined,
                          color: context.cs.primary),
                      const SizedBox(width: 8),
                      Expanded(
                          child: Text(context.tr('Contrôle technique'),
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700))),
                      _tag(context, c.result),
                    ]),
                    const SizedBox(height: 8),
                    Text(
                        [
                          '${context.tr('Date')} : ${formatDate(c.date)}',
                          if (c.expiry != null)
                            '${context.tr('Expiration')} : ${formatDate(c.expiry!)}',
                          if (c.mileage != null)
                            '${context.tr('Kilométrage')} : ${formatKm(c.mileage!)}',
                          if (c.defects != null) c.defects!,
                        ].join('\n'),
                        style: const TextStyle(height: 1.5)),
                  ]),
            ),
            const SizedBox(height: 12),
          ],
          if (r.services.isNotEmpty) ...[
            Text(
                context
                    .tr('{n} entretiens enregistrés', {'n': r.services.length}),
                style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            for (final sv in r.services.take(_allServices ? 999 : 5)) ...[
              CaCard(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Text(formatDate(sv.date),
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)),
                        const Spacer(),
                        if (sv.mileage != null)
                          Text(formatKm(sv.mileage!), style: mono),
                      ]),
                      const SizedBox(height: 6),
                      Text(sv.work, style: const TextStyle(height: 1.4)),
                      if (sv.nextOilKm != null) ...[
                        const SizedBox(height: 6),
                        Text(
                            context.tr('Prochaine vidange : {km}',
                                {'km': formatKm(sv.nextOilKm!)}),
                            style: TextStyle(
                                color: context.muted, fontSize: 12.5)),
                      ],
                    ]),
              ),
              const SizedBox(height: 8),
            ],
            if (r.services.length > 5)
              TextButton(
                key: const Key('report-services-more'),
                onPressed: () => setState(() => _allServices = !_allServices),
                child: Text(_allServices
                    ? context.tr('Voir moins')
                    : context.tr(
                        'Voir les {n} entretiens', {'n': r.services.length})),
              ),
          ],
          const SizedBox(height: 12),
        ]);
  }

  Widget _tag(BuildContext context, String t) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
            color: CaTheme.yellow.withOpacity(.35),
            borderRadius: BorderRadius.circular(4)),
        child: Text(t, style: const TextStyle(fontSize: 12.5)),
      );

  // ------------------------------------------------------------------ Vol
  Widget _theft(BuildContext context) {
    final s = r.stolen;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _title(context, 'Vol'),
      if (s == null)
        Callout(
            level: ReportLevel.unknown,
            title: context.tr('Contrôle de vol indisponible.'))
      else ...[
        s.stolen
            ? WantedBanner(
                vin: r.vin,
                vehicle: [
                  r.decode.make,
                  r.decode.model,
                  r.decode.modelYear?.toString()
                ].whereType<String>().join(' '),
                countries: stolenIn(s))
            : Callout(
                level: ReportLevel.ok,
                title: context.tr('Aucun problème détecté'),
                body: context.tr(
                    "Nous n'avons trouvé aucune indication démontrant que le véhicule ait été volé.")),
        if (s.countries.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(
              context.tr(
                  'Bases de données policières consultées dans {n} pays :',
                  {'n': s.countries.length}),
              style: const TextStyle(fontWeight: FontWeight.w500)),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final e in s.countries.entries)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                    border: Border.all(color: context.cs.outline),
                    borderRadius: BorderRadius.circular(20)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(e.value ? Icons.error : Icons.check_circle,
                      size: 15,
                      color: e.value ? CaTheme.danger : CaTheme.success),
                  const SizedBox(width: 5),
                  Text(e.key, style: const TextStyle(fontSize: 13)),
                ]),
              ),
          ]),
        ],
      ],
    ]);
  }

  // -------------------------------------------------------------- Rappels
  Widget _recalls(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _title(context, 'Rappels constructeur'),
      if (r.recalls.isEmpty)
        Callout(
            level: ReportLevel.ok,
            title: context.tr('Aucun rappel constructeur trouvé.'))
      else
        for (final x in r.recalls) ...[
          CaCard(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.campaign_outlined, color: CaTheme.warning),
                const SizedBox(width: 8),
                Expanded(
                    child: Text(x.component.isEmpty ? x.campaign : x.component,
                        style: const TextStyle(fontWeight: FontWeight.w600))),
              ]),
              const SizedBox(height: 8),
              Text(x.summary, style: TextStyle(color: context.muted)),
              const SizedBox(height: 6),
              Text('${x.campaign} · ${x.date}',
                  style: TextStyle(color: context.muted, fontSize: 12)),
            ]),
          ),
          const SizedBox(height: 10),
        ],
    ]);
  }

  // ----------------------------------------------------------- Chronologie
  Widget _timeline(BuildContext context) {
    final events = r.timeline;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _title(context, 'Chronologie',
          count:
              context.tr('{n} enregistrements trouvés', {'n': events.length})),
      if (events.isEmpty)
        Callout(
            level: ReportLevel.unknown,
            title: context.tr('Aucun événement trouvé.'))
      else
        for (var i = 0; i < events.length; i++)
          IntrinsicHeight(
            child:
                Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              SizedBox(
                width: 24,
                child: Column(children: [
                  Container(
                    margin: const EdgeInsets.only(top: 22),
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                        color:
                            events[i].warning ? CaTheme.warning : Colors.blue,
                        shape: BoxShape.circle),
                  ),
                  if (i < events.length - 1)
                    Expanded(
                        child:
                            Container(width: 1.5, color: context.cs.outline)),
                ]),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: CaCard(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                                border: Border.all(color: context.cs.outline),
                                borderRadius: BorderRadius.circular(6)),
                            child: Text(formatMonth(events[i].date),
                                style: const TextStyle(fontSize: 12.5)),
                          ),
                          const SizedBox(height: 8),
                          Row(children: [
                            Flexible(
                              child: Text(context.tr(events[i].title),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700)),
                            ),
                            if (events[i].warning) ...[
                              const SizedBox(width: 6),
                              const Icon(Icons.warning_amber_rounded,
                                  size: 18, color: CaTheme.warning),
                            ],
                          ]),
                          const SizedBox(height: 4),
                          Text(events[i].description,
                              style: TextStyle(color: context.muted)),
                        ]),
                  ),
                ),
              ),
            ]),
          ),
    ]);
  }

  // --------------------------------------------------------- Spécifications
  Widget _specs(BuildContext context) {
    final d = r.decode;
    List<Widget> rows(List<(String, Object?)> items) => [
          for (final (l, v) in items)
            if (v != null && '$v'.isNotEmpty) InfoRow(context.tr(l), '$v'),
        ];
    Widget group(IconData i, String t, List<Widget> children) =>
        children.isEmpty
            ? const SizedBox()
            : Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: CaCard(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(i),
                        const SizedBox(height: 6),
                        Text(context.tr(t),
                            style: const TextStyle(
                                fontSize: 17, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        ...children,
                      ]),
                ),
              );
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _title(context, 'Spécifications'),
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Callout(
            level: ReportLevel.unknown,
            title: context.tr('Résumé'),
            body: context.tr(
                'Vérifie que les spécifications du véhicule correspondent à ce que t’a indiqué le vendeur.')),
      ),
      group(
          Icons.directions_car_outlined,
          'Aperçu',
          rows([
            ('Marque', d.make),
            ('Modèle', d.model),
            ('Année du modèle', d.modelYear),
            ('Version', d.trim ?? d.series),
            ('Constructeur', d.manufacturer),
            (
              "Pays d'assemblage",
              [d.plantCity, d.plantCountry].whereType<String>().join(', ')
            ),
          ])),
      group(
          Icons.bolt_outlined,
          'Performance et efficacité',
          rows([
            ('Type de carburant', d.fuelType),
            ('Type de transmission', d.transmission),
            ('Type de conduite', d.driveType),
            (
              'Cylindrée',
              d.displacementL == null
                  ? null
                  : '${d.displacementL!.toStringAsFixed(1)} L'
            ),
            ('Puissance', d.horsepower == null ? null : '${d.horsepower} ch'),
            ('Nombre de cylindres', d.cylinders),
            ('Code du moteur', d.engineModel),
          ])),
      group(
          Icons.airport_shuttle_outlined,
          'Carrosserie et dimensions',
          rows([
            ('Type de carrosserie', d.bodyClass),
            ('Type de véhicule', d.vehicleType),
            ('Nombre de portes', d.doors),
          ])),
      group(Icons.info_outline, 'Informations complémentaires',
          rows([for (final f in r.facts) (f.label, f.value)])),
    ]);
  }

  // --------------------------------------------------------------- Sources
  Widget _sources(BuildContext context) {
    final names = <String>{
      ...r.decode.sources.map(_sourceName),
      ...r.photoSources,
      ...r.mileage.map((m) => m.source).whereType<String>(),
      ...r.accidentSourcesChecked,
    }..removeWhere((s) => s.isEmpty);
    return CaCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.storage_outlined),
          const SizedBox(width: 8),
          Text(context.tr('Sources de données'),
              style: const TextStyle(fontWeight: FontWeight.w700)),
        ]),
        const SizedBox(height: 8),
        Text(names.join(' · '), style: TextStyle(color: context.muted)),
        const SizedBox(height: 12),
        Text(
            context.tr(
                "Les informations proviennent de diverses sources légales et ne sont pas fiables à 100 %. Elles t'aident à prendre une décision éclairée. En cas d'erreur, contacte le support CarAudit365."),
            style: TextStyle(color: context.muted, fontSize: 12.5)),
      ]),
    );
  }

  static String _sourceName(dynamic s) => switch ('$s'.split('.').last) {
        'nhtsaVpic' => 'NHTSA vPIC',
        'apiNinjas' => 'API Ninjas',
        'localWmi' => 'CarAudit365',
        'carApiDev' => 'carapi.dev',
        'autoDev' => 'auto.dev',
        'carsXe' => 'CarsXE',
        'sinoAuto' => 'SinoAuto360',
        'cardog' => 'Cardog',
        'caraudit365' => 'Base CarAudit365',
        final other => other,
      };
}

class _Gallery extends StatelessWidget {
  final List<String> photos;
  final int initial;
  const _Gallery({required this.photos, required this.initial});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
            backgroundColor: Colors.black, foregroundColor: Colors.white),
        body: PageView(
          controller: PageController(initialPage: initial),
          children: [
            for (final p in photos)
              InteractiveViewer(
                  child: Center(child: SmartImage(p, fit: BoxFit.contain))),
          ],
        ),
      );
}

/// Anneau de progression jaune lumineux (résumé du rapport).
class _RingPainter extends CustomPainter {
  final double value;
  final Color track;
  _RingPainter(this.value, this.track);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(5);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, 6.2832, false, base..color = track);
    if (value <= 0) return;
    final sweep = 6.2832 * value;
    canvas.drawArc(
        rect,
        -1.5708,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 9
          ..color = CaTheme.yellow.withOpacity(.35)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
    canvas.drawArc(rect, -1.5708, sweep, false, base..color = CaTheme.yellow);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.value != value;
}
