
import 'package:caraudit/helpers/rear_camera.dart';
import 'package:caraudit/auth/auth_service.dart';
import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/helpers/vin_utils.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/maintenance/maintenance_model.dart';
import 'package:caraudit/maintenance/maintenance_repository.dart';
import 'package:caraudit/maintenance/media_service.dart';
import 'package:caraudit/report/car_report.dart';
import 'package:caraudit/report/offers.dart';
import 'package:caraudit/safety/safety_service.dart';
import 'package:caraudit/ui/check/vin_scanner.dart';
import 'package:caraudit/ui/maintenance/garage_paywall.dart';
import 'package:caraudit/ui/maintenance/maintenance_widgets.dart';
import 'package:caraudit/ui/widgets/responsive.dart';
import 'package:caraudit/ui/widgets/path_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

final _digits = [FilteringTextInputFormatter.digitsOnly];
int? _num(TextEditingController c) =>
    int.tryParse(c.text.replaceAll(RegExp(r'\D'), ''));
String? _txt(TextEditingController c) =>
    c.text.trim().isEmpty ? null : c.text.trim();

/// Nouvelle intervention : travaux, pièces, coûts, échéance et preuves
/// (photos/vidéos avant, pendant, après).
class AddMaintenanceScreen extends ConsumerStatefulWidget {
  final String? vin;
  const AddMaintenanceScreen({super.key, this.vin});

  /// Pour les captures : médias déjà choisis.
  static List<PendingMedia>? debugMedia;

  @override
  ConsumerState<AddMaintenanceScreen> createState() => _AddMaintenanceState();
}

class _AddMaintenanceState extends ConsumerState<AddMaintenanceScreen> {
  late final _vin = TextEditingController(text: widget.vin ?? '');
  final _km = TextEditingController();
  final _garage = TextEditingController();
  final _labour = TextEditingController();
  final _duration = TextEditingController();
  final _warranty = TextEditingController();
  final _nextKm = TextEditingController();
  final _notes = TextEditingController();
  MaintenanceType _type = MaintenanceType.oil;
  DateTime _date = DateTime.now();
  DateTime? _nextDate;
  final List<Part> _parts = [];
  late final List<PendingMedia> _media = [...?AddMaintenanceScreen.debugMedia];
  MediaPhase _phase = MediaPhase.before;
  bool _gps = false;
  bool _certified = false;
  bool _saving = false;
  String? _progress;
  String? _error;

  @override
  void dispose() {
    for (final c in [
      _vin,
      _km,
      _garage,
      _labour,
      _duration,
      _warranty,
      _nextKm,
      _notes
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  int get _total =>
      _parts.fold(0, (a, p) => a + p.total) + (_num(_labour) ?? 0);

  Future<DateTime?> _pick(DateTime initial, {bool future = false}) =>
      showDatePicker(
          context: context,
          initialDate: initial,
          firstDate: future ? DateTime.now() : DateTime(1980),
          lastDate: future
              ? DateTime.now().add(const Duration(days: 3650))
              : DateTime.now());

  // ------------------------------------------------------------ Médias
  Future<void> _addMedia({required bool video, required bool live}) async {
    if (_media.length >= MaintenanceEntry.maxMedia) return;
    final source = live ? ImageSource.camera : ImageSource.gallery;
    final XFile? x = await RearCamera.pick(
        source: source, video: video, maxWidth: 2000, imageQuality: 80);
    if (x == null) return;
    final file = x;
    final size = await file.length();
    if (size > (video ? MediaService.maxVideo : MediaService.maxPhoto)) {
      setState(() => _error = video
          ? 'Vidéo trop lourde (60 Mo maximum) : filme moins longtemps.'
          : 'Photo trop lourde (10 Mo maximum).');
      return;
    }
    double? lat, lng;
    if (_gps && live) {
      final g = await SafetyService().location();
      lat = g.fix?.lat;
      lng = g.fix?.lng;
    }
    final when = live ? DateTime.now() : await file.lastModified();
    setState(() {
      _error = null;
      _media.add(PendingMedia(
        file: file,
        video: video,
        live: live,
        phase: _phase,
        category: video ? 'Démarrage à froid' : 'Extérieur',
        capturedAt: when,
        lat: lat,
        lng: lng,
      ));
    });
  }

  void _mediaMenu() => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (c) => SafeArea(
          child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
            ListTile(
                leading: const Icon(Icons.photo_camera),
                title: Text(c.tr('Prendre une photo')),
                subtitle: Text(c.tr('Prise en direct')),
                onTap: () {
                  Navigator.pop(c);
                  _addMedia(video: false, live: true);
                }),
            ListTile(
                leading: const Icon(Icons.videocam),
                title: Text(c.tr('Filmer une vidéo (60 s max)')),
                subtitle: Text(c.tr('Prise en direct')),
                onTap: () {
                  Navigator.pop(c);
                  _addMedia(video: true, live: true);
                }),
            ListTile(
                leading: const Icon(Icons.photo_library),
                title: Text(c.tr('Importer une photo')),
                subtitle: Text(c.tr('Marquée « Importé »')),
                onTap: () {
                  Navigator.pop(c);
                  _addMedia(video: false, live: false);
                }),
            ListTile(
                leading: const Icon(Icons.video_library),
                title: Text(c.tr('Importer une vidéo')),
                subtitle: Text(c.tr('Marquée « Importé »')),
                onTap: () {
                  Navigator.pop(c);
                  _addMedia(video: true, live: false);
                }),
          ])),
        ),
      );

  // ------------------------------------------------------------ Pièces
  Future<void> _editPart([int? index]) async {
    final p = await showModalBottomSheet<Part>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _PartSheet(initial: index == null ? null : _parts[index]),
    );
    if (p == null) return;
    setState(() => index == null ? _parts.add(p) : _parts[index] = p);
  }

  // ------------------------------------------------------------ Envoi
  Future<void> _save() async {
    final user = ref.read(authServiceProvider).currentUser;
    if (user == null) return;
    final vinErr = VinUtils.validate(_vin.text);
    final km = _num(_km);
    final err = vinErr != null
        ? 'Numéro VIN invalide : 17 caractères, lettres et chiffres.'
        : MaintenanceEntry.validate(
            mileage: km,
            date: _date,
            notes: _notes.text,
            garage: _garage.text,
            parts: _parts.length,
            media: _media.length);
    if (err != null) return setState(() => _error = err);
    if (!_certified)
      return setState(() => _error = 'Coche la case de confirmation.');
    final vin = VinUtils.normalize(_vin.text);
    setState(() {
      _saving = true;
      _error = null;
    });
    final media = ref.read(mediaServiceProvider);
    final uploaded = <MediaItem>[];
    var retry = false;
    try {
      await ref.read(garageRepositoryProvider).claimSlot(user.uid, vin);
      final id = ref.read(garageRepositoryProvider).newEntryId(vin);
      for (var i = 0; i < _media.length; i++) {
        setState(() => _progress = context
            .tr('Envoi des médias {i}/{n}…', {'i': i + 1, 'n': _media.length}));
        uploaded.add(
            await media.upload(_media[i], vin: vin, entryId: id, mileage: km));
      }
      setState(() => _progress = context.tr('Enregistrement…'));
      await ref.read(maintenanceRepositoryProvider).add(MaintenanceEntry(
            id: id,
            vin: vin,
            uid: user.uid,
            type: _type,
            date: _date,
            mileage: km!,
            garage: _txt(_garage),
            notes: _txt(_notes),
            parts: _parts,
            labourCost: _num(_labour),
            durationHours: double.tryParse(_duration.text.replaceAll(',', '.')),
            warrantyMonths: _num(_warranty),
            nextDueKm: _num(_nextKm),
            nextDueDate: _nextDate,
            media: uploaded,
          ));
      ref.invalidate(myMaintenanceProvider);
      ref.invalidate(vinMaintenanceProvider(vin));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(context
              .tr('Merci ! Ton entretien sera visible après vérification.'))));
      Navigator.of(context).pop(true);
    } on GarageLimitReached {
      setState(() => _saving = false);
      retry = await askGarageUpgrade(context, ref, vin);
    } on MediaException catch (e) {
      for (final m in uploaded) {
        media.delete(m.key).ignore();
      }
      setState(() => _error = switch (e.code) {
            'storage_not_configured' =>
              "Le stockage des photos n'est pas encore activé sur le serveur.",
            'too_large' => 'Fichier trop lourd.',
            'hash_mismatch' => 'Fichier altéré pendant l’envoi : réessaie.',
            _ => 'Envoi des médias impossible. Vérifie ta connexion.',
          });
    } catch (_) {
      setState(
          () => _error = 'Enregistrement impossible. Vérifie ta connexion.');
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
          _progress = null;
        });
      }
    }
    if (retry && mounted) await _save();
  }

  @override
  Widget build(BuildContext context) {
    Widget title(String t) => Padding(
          padding: const EdgeInsets.only(top: 20, bottom: 8),
          child: Text(context.tr(t),
              style:
                  const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        );
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Ajouter un entretien'))),
      body: ListView(
        key: const Key('mnt-scroll'),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          TextField(
            key: const Key('mnt-vin'),
            controller: _vin,
            enabled: widget.vin == null,
            textCapitalization: TextCapitalization.characters,
            inputFormatters: [VinInputFormatter()],
            maxLength: 17,
            decoration: InputDecoration(
              labelText: 'VIN',
              suffixIcon: widget.vin == null
                  ? IconButton(
                      tooltip: context.tr('Scanner le code VIN'),
                      icon: const Icon(Icons.document_scanner_outlined),
                      onPressed: () async {
                        final v = await scanVinWithCamera(context);
                        if (v != null) setState(() => _vin.text = v);
                      })
                  : null,
            ),
          ),
          title("Type d'intervention"),
          GridView.count(
            crossAxisCount: 4,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: gridRatio(context, .78),
            children: [
              for (final t in MaintenanceType.values)
                InkWell(
                  key: ValueKey('mnt-type-${t.code}'),
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => setState(() => _type = t),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color:
                              _type == t ? CaTheme.yellow : Colors.transparent,
                          width: 2.5),
                    ),
                    child: Column(children: [
                      Expanded(child: CategoryArt(t, size: 64)),
                      const SizedBox(height: 4),
                      Builder(builder: (context) {
                        final label = Text(context.tr(t.label),
                            maxLines: 2,
                            textAlign: TextAlign.center,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 11,
                                height: 1.1,
                                fontWeight: _type == t
                                    ? FontWeight.w800
                                    : FontWeight.w500));
                        // Un seul mot long (ex. Refroidissement) : réduit plutôt que coupé.
                        return context.tr(t.label).contains(' ')
                            ? label
                            : FittedBox(fit: BoxFit.scaleDown, child: label);
                      }),
                    ]),
                  ),
                ),
            ],
          ),
          title('Intervention'),
          Row(children: [
            Expanded(
              child: InkWell(
                onTap: () async {
                  final d = await _pick(_date);
                  if (d != null) setState(() => _date = d);
                },
                child: InputDecorator(
                  decoration: InputDecoration(labelText: context.tr('Date')),
                  child: Text(formatDate(_date)),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                key: const Key('mnt-km'),
                controller: _km,
                keyboardType: TextInputType.number,
                inputFormatters: _digits,
                decoration: InputDecoration(
                    labelText: context.tr('Kilométrage'), suffixText: 'km'),
              ),
            ),
          ]),
          const SizedBox(height: 12),
          TextField(
            key: const Key('mnt-notes'),
            controller: _notes,
            maxLines: 3,
            maxLength: MaintenanceEntry.maxNotes,
            decoration: InputDecoration(
                labelText: context.tr('Description des travaux')),
          ),
          Row(children: [
            Expanded(
              flex: 3,
              child: TextField(
                controller: _garage,
                maxLength: MaintenanceEntry.maxGarage,
                decoration: InputDecoration(
                    labelText: context.tr('Garage ou mécanicien'),
                    counterText: ''),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: TextField(
                controller: _duration,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                    labelText: context.tr('Durée'), suffixText: 'h'),
              ),
            ),
          ]),
          title('Pièces remplacées'),
          for (var i = 0; i < _parts.length; i++)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: const Icon(Icons.settings_suggest_outlined),
                title: Text('${_parts[i].qty} × ${_parts[i].name}',
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text([
                  if (_parts[i].brand != null) _parts[i].brand!,
                  if (_parts[i].ref != null) 'Réf. ${_parts[i].ref}',
                  if (_parts[i].nextDueKm != null)
                    '→ ${formatKm(_parts[i].nextDueKm!)}',
                ].join(' · ')),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  if (_parts[i].total > 0) Text(formatDa(_parts[i].total)),
                  IconButton(
                      onPressed: () => setState(() => _parts.removeAt(i)),
                      icon: const Icon(Icons.close)),
                ]),
                onTap: () => _editPart(i),
              ),
            ),
          OutlinedButton.icon(
            key: const Key('mnt-add-part'),
            onPressed: () => _editPart(),
            icon: const Icon(Icons.add),
            label: Text(context.tr('Ajouter une pièce')),
          ),
          title('Coûts et garantie'),
          Row(children: [
            Expanded(
              child: TextField(
                controller: _labour,
                keyboardType: TextInputType.number,
                inputFormatters: _digits,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                    labelText: context.tr("Main-d'œuvre"), suffixText: 'DA'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _warranty,
                keyboardType: TextInputType.number,
                inputFormatters: _digits,
                decoration: InputDecoration(
                    labelText: context.tr('Garantie travaux'),
                    suffixText: context.tr('mois')),
              ),
            ),
          ]),
          const SizedBox(height: 8),
          Text(context.tr('Total : {t}', {'t': formatDa(_total)}),
              style: const TextStyle(fontWeight: FontWeight.w700)),
          title('Prochaine échéance'),
          Row(children: [
            Expanded(
              child: TextField(
                controller: _nextKm,
                keyboardType: TextInputType.number,
                inputFormatters: _digits,
                decoration: InputDecoration(
                    labelText: context.tr('À'), suffixText: 'km'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: InkWell(
                onTap: () async {
                  final d = await _pick(
                      _nextDate ??
                          DateTime.now().add(const Duration(days: 365)),
                      future: true);
                  if (d != null) setState(() => _nextDate = d);
                },
                child: InputDecorator(
                  decoration: InputDecoration(labelText: context.tr('ou le')),
                  child: Text(_nextDate == null ? '—' : formatDate(_nextDate!)),
                ),
              ),
            ),
          ]),
          title('Photos et vidéos'),
          Text(
              context.tr(
                  "Ajoute des preuves avant, pendant et après les travaux. Elles restent privées et servent uniquement à la vérification."),
              style: TextStyle(color: context.muted, fontSize: 13)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final p in MediaPhase.values)
                ChoiceChip(
                  key: ValueKey('mnt-phase-${p.name}'),
                  label: Text(context.tr(p.label)),
                  selected: _phase == p,
                  showCheckmark: false,
                  selectedColor: CaTheme.yellow,
                  labelStyle: TextStyle(
                      color: _phase == p ? CaTheme.ink : null,
                      fontWeight: _phase == p ? FontWeight.w700 : null),
                  onSelected: (_) => setState(() => _phase = p),
                ),
            ],
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _gps,
            onChanged: (v) => setState(() => _gps = v),
            title: Text(context.tr('Ajouter la position GPS')),
            subtitle: Text(context
                .tr('Seulement pour les prises en direct, si tu l’autorises.')),
          ),
          for (final m in _media.where((m) => m.phase == _phase))
            _PendingTile(
              m: m,
              onRemove: () => setState(() => _media.remove(m)),
              onChanged: () => setState(() {}),
            ),
          OutlinedButton.icon(
            key: const Key('mnt-add-media'),
            onPressed: _mediaMenu,
            icon: const Icon(Icons.add_a_photo_outlined),
            label: Text(context.tr('Ajouter photo ou vidéo ({phase})',
                {'phase': context.tr(_phase.label)})),
          ),
          if (_media.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                  context.tr('{p} photo(s), {v} vidéo(s) au total', {
                    'p': _media.where((m) => !m.video).length,
                    'v': _media.where((m) => m.video).length
                  }),
                  style: TextStyle(color: context.muted, fontSize: 12.5)),
            ),
          const SizedBox(height: 16),
          CheckboxListTile(
            key: const Key('mnt-certify'),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _certified,
            onChanged: (v) => setState(() => _certified = v ?? false),
            title: Text(
                context.tr(
                    "Je certifie que ces informations sont exactes et qu'elles ne contiennent aucune donnée personnelle (nom, téléphone, adresse)."),
                style: const TextStyle(fontSize: 13)),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(context.tr(_error!),
                style: const TextStyle(color: CaTheme.danger)),
          ],
          const SizedBox(height: 12),
          ElevatedButton(
            key: const Key('mnt-save'),
            onPressed: _saving ? null : _save,
            child: _saving
                ? Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.5)),
                    const SizedBox(width: 10),
                    Flexible(child: Text(_progress ?? '')),
                  ])
                : Text(context.tr('Enregistrer')),
          ),
          const SizedBox(height: 10),
          Text(
              context.tr(
                  "Chaque entretien est vérifié par CarAudit365 avant d'apparaître dans les rapports du véhicule."),
              textAlign: TextAlign.center,
              style: TextStyle(color: context.muted, fontSize: 12)),
        ],
      ),
    );
  }
}

class _PendingTile extends StatelessWidget {
  final PendingMedia m;
  final VoidCallback onRemove;
  final VoidCallback onChanged;
  const _PendingTile(
      {required this.m, required this.onRemove, required this.onChanged});

  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Row(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                width: 64,
                height: 64,
                child: Stack(fit: StackFit.expand, children: [
                  m.video
                      ? Container(
                          color: const Color(0xFF1F2937),
                          child: const Icon(Icons.play_circle_fill,
                              color: Colors.white))
                      : PathImage(m.file.path,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              Container(color: context.surfaceAlt)),
                  Positioned(left: 3, top: 3, child: SourceBadge(m.live)),
                ]),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DropdownButton<String>(
                      isExpanded: true,
                      isDense: true,
                      value: m.category,
                      underline: const SizedBox.shrink(),
                      items: [
                        for (final c in kMediaCategories)
                          DropdownMenuItem(
                              value: c, child: Text(context.tr(c))),
                      ],
                      onChanged: (c) {
                        if (c == null) return;
                        m.category = c;
                        onChanged();
                      },
                    ),
                    Text(
                        [
                          formatDateTime(m.capturedAt),
                          if (m.lat != null) 'GPS',
                        ].join(' · '),
                        style: TextStyle(color: context.muted, fontSize: 12)),
                  ]),
            ),
            IconButton(onPressed: onRemove, icon: const Icon(Icons.close)),
          ]),
        ),
      );
}

/// Saisie d'une pièce.
class _PartSheet extends StatefulWidget {
  final Part? initial;
  const _PartSheet({this.initial});

  @override
  State<_PartSheet> createState() => _PartSheetState();
}

class _PartSheetState extends State<_PartSheet> {
  late final _name = TextEditingController(text: widget.initial?.name);
  late final _ref = TextEditingController(text: widget.initial?.ref);
  late final _brand = TextEditingController(text: widget.initial?.brand);
  late final _qty = TextEditingController(text: '${widget.initial?.qty ?? 1}');
  late final _price =
      TextEditingController(text: widget.initial?.unitPrice?.toString());
  late final _warranty =
      TextEditingController(text: widget.initial?.warrantyMonths?.toString());
  late final _nextKm =
      TextEditingController(text: widget.initial?.nextDueKm?.toString());

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(
            16, 0, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(context.tr('Pièce remplacée'),
                style:
                    const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
            const SizedBox(height: 12),
            TextField(
                controller: _name,
                maxLength: 80,
                decoration: InputDecoration(
                    labelText: context.tr('Pièce (ex. filtre à huile)'),
                    counterText: '')),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                  child: TextField(
                      controller: _brand,
                      decoration:
                          InputDecoration(labelText: context.tr('Marque')))),
              const SizedBox(width: 10),
              Expanded(
                  child: TextField(
                      controller: _ref,
                      decoration: InputDecoration(
                          labelText: context.tr('Référence (OEM)')))),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                  child: TextField(
                      controller: _qty,
                      keyboardType: TextInputType.number,
                      inputFormatters: _digits,
                      decoration:
                          InputDecoration(labelText: context.tr('Quantité')))),
              const SizedBox(width: 10),
              Expanded(
                  flex: 2,
                  child: TextField(
                      controller: _price,
                      keyboardType: TextInputType.number,
                      inputFormatters: _digits,
                      decoration: InputDecoration(
                          labelText: context.tr('Prix unitaire'),
                          suffixText: 'DA'))),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                  child: TextField(
                      controller: _warranty,
                      keyboardType: TextInputType.number,
                      inputFormatters: _digits,
                      decoration: InputDecoration(
                          labelText: context.tr('Garantie'),
                          suffixText: context.tr('mois')))),
              const SizedBox(width: 10),
              Expanded(
                  child: TextField(
                      controller: _nextKm,
                      keyboardType: TextInputType.number,
                      inputFormatters: _digits,
                      decoration: InputDecoration(
                          labelText: context.tr('À remplacer à'),
                          suffixText: 'km'))),
            ]),
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: () {
                if (_name.text.trim().isEmpty) return;
                Navigator.pop(
                    context,
                    Part(
                      name: _name.text.trim(),
                      brand: _txt(_brand),
                      ref: _txt(_ref),
                      qty: (_num(_qty) ?? 1).clamp(1, 999),
                      unitPrice: _num(_price),
                      warrantyMonths: _num(_warranty),
                      nextDueKm: _num(_nextKm),
                    ));
              },
              child: Text(context.tr('Valider')),
            ),
          ]),
        ),
      );
}
