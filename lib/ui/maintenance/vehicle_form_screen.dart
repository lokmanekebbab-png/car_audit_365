
import 'package:caraudit/helpers/rear_camera.dart';
import 'package:caraudit/auth/auth_service.dart';
import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/helpers/vin_utils.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/maintenance/deadlines.dart';
import 'package:caraudit/maintenance/maintenance_model.dart';
import 'package:caraudit/maintenance/maintenance_repository.dart';
import 'package:caraudit/maintenance/media_service.dart';
import 'package:caraudit/report/car_report.dart';
import 'package:caraudit/report/report_providers.dart';
import 'package:caraudit/ui/check/vin_scanner.dart';
import 'package:caraudit/ui/maintenance/maintenance_widgets.dart';
import 'package:caraudit/ui/maintenance/car_picker.dart';
import 'package:caraudit/ui/maintenance/garage_paywall.dart';
import 'package:caraudit/ui/widgets/ca_widgets.dart';
import 'package:caraudit/ui/widgets/dz_plate_field.dart';
import 'package:caraudit/maintenance/plate_index.dart';
import 'package:caraudit/ui/widgets/path_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:caraudit/maintenance/catalog.dart';

/// Fiche d'identité du véhicule (privée : la plaque et les photos restent
/// dans l'espace de l'utilisateur).
class VehicleFormScreen extends ConsumerStatefulWidget {
  final VehicleCard? initial;
  final String? vin;

  /// Pré-remplissage d'un nouveau véhicule (ex. après un diagnostic IA) :
  /// marque, modèle, année, km… ; le VIN reste à saisir.
  final VehicleCard? prefill;
  const VehicleFormScreen({super.key, this.initial, this.vin, this.prefill});

  @override
  ConsumerState<VehicleFormScreen> createState() => _VehicleFormState();
}

class _VehicleFormState extends ConsumerState<VehicleFormScreen> {
  late final VehicleCard? i = widget.initial ?? widget.prefill;
  bool get _isNew => widget.initial == null;
  late final _vin = TextEditingController(text: i?.vin ?? widget.vin ?? '');
  late final _make = TextEditingController(text: i?.make);
  late final _model = TextEditingController(text: i?.model);
  late final _version = TextEditingController(text: i?.version);
  late final _year = TextEditingController(text: i?.year?.toString());
  late final _plate = TextEditingController(text: i?.plate);
  late bool _plateSearchable = i?.plateSearchable ?? false;
  late final _displacement = TextEditingController(text: i?.displacement);
  late final _power = TextEditingController(text: i?.powerHp?.toString());
  late final _color = TextEditingController(text: i?.color);
  late final _km = TextEditingController(text: i?.currentKm?.toString());
  late final _owners = TextEditingController(text: i?.owners?.toString());
  late String? _fuel = i?.fuel;
  late String? _gearbox = i?.gearbox;
  late String? _engine = i?.engine;
  late DateTime? _firstReg = i?.firstRegistration;
  late DateTime? _ct = i?.ctExpiry;
  late DateTime? _insurance = i?.insuranceExpiry;
  late DateTime? _vignette = i?.vignetteExpiry;
  late final List<MediaItem> _photos = [...?i?.photos];
  final Map<String, PendingMedia> _pending = {};
  bool _saving = false;
  bool _share = true;
  bool _vinError = false;
  final _scroll = ScrollController();
  String? _error;

  static const _fuels = ['Essence', 'Diesel', 'GPL', 'Hybride', 'Électrique'];
  static const _gearboxes = ['Manuelle', 'Automatique'];
  static const _views = ['Face avant', 'Arrière', 'Profil'];

  String? _t(TextEditingController c) =>
      c.text.trim().isEmpty ? null : c.text.trim();
  int? _n(TextEditingController c) =>
      int.tryParse(c.text.replaceAll(RegExp(r'\D'), ''));

  Future<void> _fromCarteGrise() async {
    final d = await scanCarteGrise(context);
    if (d == null || !mounted) return;
    setState(() {
      final vinEditable = _isNew && widget.vin == null;
      if (d.vin != null && vinEditable) {
        _vin.text = d.vin!;
        _vinError = false;
      }
      if (d.plate != null) _plate.text = d.plate!;
      if (d.firstYear != null) {
        _year.text = '${d.firstYear}';
        _firstReg = d.firstRegistration;
      }
      if (d.fuel != null && _fuels.contains(d.fuel)) _fuel = d.fuel;
      if (d.make != null && d.make != _t(_make)) {
        _make.text = d.make!;
        _model.clear();
        _engine = null;
      }
    });
    if (d.vin != null &&
        !(_isNew && widget.vin == null) &&
        VinUtils.normalize(d.vin!) != VinUtils.normalize(_vin.text)) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(context.tr(
              'Le VIN de la carte grise ne correspond pas à ce véhicule.'))));
    }
  }

  Future<void> _fromVin() async {
    if (VinUtils.validate(_vin.text) != null) {
      return setState(() =>
          _error = 'Numéro VIN invalide : 17 caractères, lettres et chiffres.');
    }
    try {
      final d = await ref
          .read(vinPreviewProvider(VinUtils.normalize(_vin.text)).future);
      setState(() {
        _error = null;
        if (_make.text.isEmpty) _make.text = d.make ?? '';
        if (_model.text.isEmpty) _model.text = d.model ?? '';
        if (_year.text.isEmpty && d.modelYear != null)
          _year.text = '${d.modelYear}';
        if (_displacement.text.isEmpty && d.displacementL != null) {
          _displacement.text = d.displacementL!.toStringAsFixed(1);
        }
        if (_power.text.isEmpty && d.horsepower != null)
          _power.text = '${d.horsepower}';
      });
    } catch (_) {
      setState(() => _error = 'Décodage du VIN impossible pour le moment.');
    }
  }

  Future<void> _pickMake() async {
    final v = await pickFromList(context,
        title: 'Marque',
        items: catalogMakes(),
        leading: (m) => BrandLogo(m, size: 36),
        subtitle: (m) => [
              context.tr('{n} modèles', {'n': catalogModels(m).length}),
              if (makeKind(m) != null) context.tr(makeKind(m)!),
            ].join(' · '));
    if (v == null) return;
    setState(() {
      if (v != _make.text) {
        _model.clear();
        _engine = null;
      }
      _make.text = v;
    });
  }

  Future<void> _pickModel() async {
    final models = catalogModels(_t(_make));
    final v = await pickFromList(context, title: 'Modèle', items: models,
        subtitle: (m) {
      final e = catalogEngines(_t(_make), m);
      return e.isEmpty ? null : e.map((x) => x.label).take(3).join(' · ');
    });
    if (v == null) return;
    setState(() {
      if (v != _model.text) _engine = null;
      _model.text = v;
    });
  }

  Future<void> _pickEngine() async {
    final engines = catalogEngines(_t(_make), _t(_model));
    final v = await pickFromList(context,
        title: 'Moteur',
        items: [for (final e in engines) e.label],
        subtitle: (l) => engines.firstWhere((e) => e.label == l).summary);
    if (v == null) return;
    final e = engines.where((e) => e.label == v).firstOrNull;
    setState(() {
      _engine = v;
      if (e != null) {
        if (_fuels.contains(e.fuel)) _fuel = e.fuel;
        _displacement.text = e.displacement;
        if (e.hp != null) _power.text = '${e.hp}';
      }
    });
  }

  Future<void> _photo(String view) async {
    final src = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (c) => SafeArea(
        child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: Text(c.tr('Prendre une photo')),
              onTap: () => Navigator.pop(c, ImageSource.camera)),
          ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(c.tr('Choisir dans la galerie')),
              onTap: () => Navigator.pop(c, ImageSource.gallery)),
        ])),
      ),
    );
    if (src == null) return;
    final x =
        await RearCamera.pick(source: src, maxWidth: 2000, imageQuality: 80);
    if (x == null) return;
    setState(() => _pending[view] = PendingMedia(
        file: x,
        video: false,
        live: src == ImageSource.camera,
        phase: MediaPhase.after,
        category: 'Extérieur',
        note: view,
        capturedAt: DateTime.now()));
  }

  /// Envoie une copie floutée (plaque masquée) dans la base partagée,
  /// classée par marque et modèle. Un échec ici ne bloque pas la fiche.
  Future<int> _shareToCatalog(String uid) async {
    final (make, model) = catalogFamily(_t(_make), _t(_model));
    if (!_share || make.isEmpty || model.isEmpty) return 0;
    var n = 0;
    for (final MapEntry(key: view, value: p) in _pending.entries) {
      try {
        final b = await ref.read(plateBlurrerProvider).blur(p.file);
        final key = await ref
            .read(mediaServiceProvider)
            .uploadCatalog(b.jpeg, make: make, model: model);
        await ref.read(catalogRepositoryProvider).add(CatalogPhoto(
              id: '',
              make: make,
              model: model,
              makeLabel: _t(_make),
              modelLabel: _t(_model),
              year: _n(_year),
              color: _t(_color),
              view: view,
              key: key,
              uid: uid,
              platesBlurred: b.plates,
              createdAt: DateTime.now(),
            ));
        n++;
      } catch (_) {}
    }
    return n;
  }

  Widget _deadlineField(String key, String label, IconData icon,
          DateTime? value, ValueChanged<DateTime?> onChanged) =>
      InkWell(
        key: Key(key),
        onTap: () async {
          final now = DateTime.now();
          final d = await showDatePicker(
              context: context,
              initialDate: value ?? now,
              firstDate: DateTime(now.year - 2),
              lastDate: DateTime(now.year + 10));
          if (d != null) onChanged(d);
        },
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: context.tr(label),
            prefixIcon: Icon(icon, size: 20),
            suffixIcon: value == null
                ? const Icon(Icons.calendar_today_outlined, size: 18)
                : IconButton(
                    tooltip: context.tr('Effacer'),
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: () => onChanged(null)),
          ),
          child: Text(value == null ? '—' : formatDate(value)),
        ),
      );

  Future<void> _delete() async {
    final uid = ref.read(authServiceProvider).currentUser?.uid;
    final card = i;
    if (uid == null || card == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        icon: const Icon(Icons.delete_outline, size: 40, color: CaTheme.danger),
        title: Text(c.tr('Supprimer ce véhicule ?')),
        content: Text(c.tr(
            '{car} sera retiré de ton carnet avec sa fiche, ses photos et ses dépenses. Les interventions déjà publiées restent dans l’historique du VIN. Cette action est définitive.',
            {'car': card.title})),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(c.tr('Annuler'))),
          FilledButton(
              key: const Key('veh-delete-confirm'),
              style: FilledButton.styleFrom(
                  backgroundColor: CaTheme.ink, foregroundColor: CaTheme.yellow),
              onPressed: () => Navigator.pop(c, true),
              child: Text(c.tr('Supprimer'))),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _saving = true);
    try {
      final media = ref.read(mediaServiceProvider);
      for (final p in card.photos) {
        media.delete(p.key).ignore();
      }
      await DeadlineReminders.sync(
          VehicleCard(vin: card.vin, createdAt: card.createdAt), context.tr);
      await ref.read(garageRepositoryProvider).deleteVehicle(uid, card.vin);
      ref.invalidate(myVehiclesProvider);
      ref.invalidate(vehicleCardProvider(card.vin));
      ref.invalidate(garageQuotaProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.tr('Véhicule supprimé du carnet.'))));
      // Retour à la liste des véhicules.
      Navigator.of(context).popUntil((r) => r.isFirst);
    } catch (e) {
      debugPrint('deleteVehicle: $e');
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(
                context.tr('Suppression impossible. Vérifie ta connexion.'))));
      }
    }
  }

  Future<void> _save() async {
    final uid = ref.read(authServiceProvider).currentUser?.uid;
    if (uid == null) return;
    if (VinUtils.validate(_vin.text) != null) {
      setState(() => _vinError = true);
      _scroll.animateTo(0,
          duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      return;
    }
    if (_plate.text.isNotEmpty && !DzPlateField.isComplete(_plate.text)) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(context
              .tr('Plaque incomplète : 3 à 6 chiffres, puis 3, puis 2.'))));
      return;
    }
    final vin = VinUtils.normalize(_vin.text);
    setState(() {
      _saving = true;
      _error = null;
    });
    var retry = false;
    try {
      // Place dans le carnet (2 gratuites) avant d'envoyer les photos.
      await ref.read(garageRepositoryProvider).claimSlot(uid, vin);
      final media = ref.read(mediaServiceProvider);
      for (final MapEntry(key: view, value: p) in _pending.entries) {
        _photos.removeWhere((m) => m.note == view);
        _photos.add(await media.upload(p,
            vin: vin, entryId: 'vehicle', mileage: _n(_km)));
      }
      final card = VehicleCard(
        vin: vin,
        createdAt: widget.initial?.createdAt ?? DateTime.now(),
        make: _t(_make),
        model: _t(_model),
        version: _t(_version),
        year: _n(_year),
        firstRegistration: _firstReg,
        plate: _t(_plate),
        plateSearchable: _plateSearchable && _t(_plate) != null,
        fuel: _fuel,
        displacement: _t(_displacement),
        engine: _engine,
        powerHp: _n(_power),
        gearbox: _gearbox,
        color: _t(_color),
        currentKm: _n(_km),
        owners: _n(_owners),
        status: 'En circulation',
        photos: _photos,
        ctExpiry: _ct,
        insuranceExpiry: _insurance,
        vignetteExpiry: _vignette,
      );
      await ref.read(garageRepositoryProvider).saveVehicle(uid, card);
      await _syncPlateIndex(uid, card);
      if (mounted) await DeadlineReminders.sync(card, context.tr);
      final q = await ref.read(garageRepositoryProvider).quota(uid);
      if (mounted && q.trialActive()) {
        await TrialReminders.sync(q.trialEnd, context.tr);
      }
      ref.invalidate(garageQuotaProvider);
      await _shareToCatalog(uid);
      ref.invalidate(myVehiclesProvider);
      ref.invalidate(vehicleCardProvider(vin));
      if (mounted) Navigator.of(context).pop(true);
    } on GarageLimitReached {
      setState(() => _saving = false);
      retry = await askGarageUpgrade(context, ref, vin);
    } on MediaException {
      setState(
          () => _error = 'Envoi des médias impossible. Vérifie ta connexion.');
    } catch (e) {
      debugPrint('saveVehicle: $e');
      setState(
          () => _error = 'Enregistrement impossible. Vérifie ta connexion.');
    } finally {
      if (mounted) setState(() => _saving = false);
      if (mounted && _error != null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(context.tr(_error!))));
      }
    }
    if (retry && mounted) await _save();
  }

  /// Base plaque → VIN : ajout si le propriétaire l'accepte, retrait sinon
  /// (et retrait de l'ancienne plaque si elle a changé).
  Future<void> _syncPlateIndex(String uid, VehicleCard card) async {
    final idx = ref.read(plateIndexProvider);
    final old = widget.initial;
    try {
      final oldPlate = old?.plate ?? '';
      if (old?.plateSearchable == true &&
          oldPlate.isNotEmpty &&
          (!card.plateSearchable || oldPlate != card.plate)) {
        await idx.remove(uid, oldPlate);
      }
      if (card.plateSearchable && DzPlateField.isComplete(card.plate ?? '')) {
        await idx.publish(uid, card.plate!, card.vin);
      }
    } catch (e) {
      debugPrint('plateIndex: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final digits = [FilteringTextInputFormatter.digitsOnly];
    Widget field(TextEditingController c, String label,
            {String? suffix, bool number = false, Key? key}) =>
        TextField(
          key: key,
          controller: c,
          keyboardType: number ? TextInputType.number : TextInputType.text,
          inputFormatters: number ? digits : null,
          textCapitalization: TextCapitalization.words,
          decoration:
              InputDecoration(labelText: context.tr(label), suffixText: suffix),
        );
    Widget pair(Widget a, Widget b) => Row(children: [
          Expanded(child: a),
          const SizedBox(width: 12),
          Expanded(child: b)
        ]);
    const gap = SizedBox(height: 12);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Fiche du véhicule'))),
      body: ListView(
          controller: _scroll,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            TextField(
              key: const Key('veh-vin'),
              controller: _vin,
              enabled: _isNew && widget.vin == null,
              textCapitalization: TextCapitalization.characters,
              inputFormatters: [VinInputFormatter()],
              maxLength: 17,
              style: const TextStyle(letterSpacing: 1.2),
              onChanged: (_) => setState(() => _vinError = false),
              decoration: InputDecoration(
                labelText: '${context.tr('Numéro VIN')} *',
                helperText: context.tr(
                    'Obligatoire : 17 caractères, sur la carte grise (numéro de série).'),
                helperMaxLines: 2,
                errorText: _vinError
                    ? context.tr(
                        'Numéro VIN invalide : exactement 17 caractères (lettres et chiffres, sans I, O ni Q).')
                    : null,
                errorMaxLines: 2,
                suffixIcon: _isNew && widget.vin == null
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
            const SizedBox(height: 8),
            OutlinedButton.icon(
              key: const Key('veh-scan-cg'),
              onPressed: _fromCarteGrise,
              icon: const Icon(Icons.badge_outlined, size: 20),
              label: Text(context.tr('Scanner la carte grise')),
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: _fromVin,
                icon: const Icon(Icons.auto_fix_high, size: 18),
                label: Text(context.tr('Remplir depuis le VIN')),
              ),
            ),
            pair(
                PickerField(
                  key: const Key('veh-make'),
                  label: 'Marque',
                  value: _t(_make),
                  leading: BrandLogo(_t(_make), size: 24),
                  onTap: _pickMake,
                ),
                PickerField(
                  key: const Key('veh-model'),
                  label: 'Modèle',
                  value: _t(_model),
                  onTap: _pickModel,
                )),
            gap,
            PickerField(
              key: const Key('veh-engine'),
              label: 'Moteur',
              value: _engine,
              onTap: _pickEngine,
            ),
            gap,
            pair(field(_version, 'Version / finition'),
                field(_year, 'Année', number: true)),
            gap,
            InkWell(
              onTap: () async {
                final d = await showDatePicker(
                    context: context,
                    initialDate: _firstReg ?? DateTime.now(),
                    firstDate: DateTime(1960),
                    lastDate: DateTime.now());
                if (d != null) setState(() => _firstReg = d);
              },
              child: InputDecorator(
                decoration: InputDecoration(
                    labelText: context.tr('Date de mise en circulation')),
                child: Text(_firstReg == null ? '—' : formatDate(_firstReg!)),
              ),
            ),
            gap,
            DzPlateField(
              key: const Key('veh-plate'),
              controller: _plate,
              helper: _plateSearchable
                  ? 'Jamais affichée : sert seulement à retrouver le VIN.'
                  : 'Privée : jamais partagée ni publiée.',
            ),
            CheckboxListTile(
              key: const Key('veh-plate-search'),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _plateSearchable,
              onChanged: (v) => setState(() => _plateSearchable = v ?? false),
              title: Text(
                  context.tr('Rendre ma voiture trouvable par sa plaque'),
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(context.tr(
                  "Un acheteur qui tape ta plaque retrouve le VIN et l'historique de la voiture. Ni ton nom ni ta plaque ne sont affichés. Tu peux décocher à tout moment.")),
            ),
            gap,
            pair(
              DropdownButtonFormField<String>(
                isExpanded: true,
                value: _fuel,
                decoration: InputDecoration(labelText: context.tr('Carburant')),
                items: [
                  for (final f in _fuels)
                    DropdownMenuItem(value: f, child: Text(context.tr(f)))
                ],
                onChanged: (v) => setState(() => _fuel = v),
              ),
              DropdownButtonFormField<String>(
                isExpanded: true,
                value: _gearbox,
                decoration:
                    InputDecoration(labelText: context.tr('Boîte de vitesses')),
                items: [
                  for (final g in _gearboxes)
                    DropdownMenuItem(value: g, child: Text(context.tr(g)))
                ],
                onChanged: (v) => setState(() => _gearbox = v),
              ),
            ),
            gap,
            pair(field(_displacement, 'Cylindrée', suffix: 'L'),
                field(_power, 'Puissance', suffix: 'ch', number: true)),
            gap,
            pair(field(_color, 'Couleur'),
                field(_km, 'Kilométrage actuel', suffix: 'km', number: true)),
            gap,
            field(_owners, 'Nombre de propriétaires', number: true),
            const SizedBox(height: 18),
            Text(context.tr('Échéances et rappels'),
                style:
                    const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 4),
            Text(
                context.tr(
                    'Une notification avec son te prévient 30 jours, 7 jours, 1 jour avant et le jour même, même si l’application est fermée.'),
                style: TextStyle(color: context.muted, fontSize: 12.5)),
            const SizedBox(height: 10),
            _deadlineField('deadline-ct', 'Contrôle technique : expire le',
                Icons.fact_check_outlined, _ct, (d) => setState(() => _ct = d)),
            gap,
            _deadlineField(
                'deadline-insurance',
                'Assurance : expire le',
                Icons.shield_outlined,
                _insurance,
                (d) => setState(() => _insurance = d)),
            gap,
            _deadlineField(
                'deadline-vignette',
                'Vignette : expire le',
                Icons.receipt_long_outlined,
                _vignette,
                (d) => setState(() => _vignette = d)),
            const SizedBox(height: 18),
            Text(context.tr('Photos du véhicule'),
                style:
                    const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 8),
            Row(children: [
              for (final v in _views) ...[
                Expanded(
                  child: Column(children: [
                    AspectRatio(
                      aspectRatio: 1,
                      child: InkWell(
                        onTap: () => _photo(v),
                        borderRadius: BorderRadius.circular(12),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: _pending[v] != null
                              ? PathImage(_pending[v]!.file.path, fit: BoxFit.cover)
                              : _photos.where((m) => m.note == v).isNotEmpty
                                  ? MediaThumb(
                                      _photos.firstWhere((m) => m.note == v),
                                      size: 200)
                                  : Container(
                                      color: context.surfaceAlt,
                                      child: Icon(Icons.add_a_photo_outlined,
                                          color: context.muted)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(context.tr(v == 'Profil' ? 'Vue de profil' : v),
                        style: TextStyle(color: context.muted, fontSize: 12)),
                  ]),
                ),
                if (v != _views.last) const SizedBox(width: 8),
              ],
            ]),
            const SizedBox(height: 8),
            CheckboxListTile(
              key: const Key('veh-share'),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _share,
              onChanged: (v) => setState(() => _share = v ?? false),
              title: Text(
                  context.tr('Partager mes photos avec la base CarAudit365'),
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(context.tr(
                  'La plaque est floutée sur ton téléphone avant l’envoi. Ni ton nom, ni la plaque, ni le VIN ne sont partagés. Les photos sont classées par marque et modèle et vérifiées avant publication.')),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(context.tr(_error!),
                  style: const TextStyle(color: CaTheme.danger)),
            ],
            const SizedBox(height: 18),
            ElevatedButton(
              key: const Key('veh-save'),
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5))
                  : Text(context.tr('Enregistrer')),
            ),
            if (!_isNew) ...[
              const SizedBox(height: 12),
              TextButton.icon(
                key: const Key('veh-delete'),
                style: TextButton.styleFrom(foregroundColor: CaTheme.danger),
                onPressed: _saving ? null : _delete,
                icon: const Icon(Icons.delete_outline),
                label: Text(context.tr('Supprimer ce véhicule du carnet')),
              ),
            ],
          ]),
    );
  }
}
