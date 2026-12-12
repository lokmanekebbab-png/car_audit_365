import 'dart:io';

import 'package:caraudit/auth/auth_service.dart';
import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/helpers/vin_utils.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/maintenance/maintenance_model.dart';
import 'package:caraudit/maintenance/maintenance_repository.dart';
import 'package:caraudit/maintenance/media_service.dart';
import 'package:caraudit/report/car_report.dart';
import 'package:caraudit/report/report_providers.dart';
import 'package:caraudit/ui/check/vin_scanner.dart';
import 'package:caraudit/ui/maintenance/maintenance_widgets.dart';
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
  const VehicleFormScreen({super.key, this.initial, this.vin});

  @override
  ConsumerState<VehicleFormScreen> createState() => _VehicleFormState();
}

class _VehicleFormState extends ConsumerState<VehicleFormScreen> {
  late final VehicleCard? i = widget.initial;
  late final _vin = TextEditingController(text: i?.vin ?? widget.vin ?? '');
  late final _make = TextEditingController(text: i?.make);
  late final _model = TextEditingController(text: i?.model);
  late final _version = TextEditingController(text: i?.version);
  late final _year = TextEditingController(text: i?.year?.toString());
  late final _plate = TextEditingController(text: i?.plate);
  late final _displacement = TextEditingController(text: i?.displacement);
  late final _power = TextEditingController(text: i?.powerHp?.toString());
  late final _color = TextEditingController(text: i?.color);
  late final _km = TextEditingController(text: i?.currentKm?.toString());
  late final _owners = TextEditingController(text: i?.owners?.toString());
  late String? _fuel = i?.fuel;
  late String? _gearbox = i?.gearbox;
  late DateTime? _firstReg = i?.firstRegistration;
  late final List<MediaItem> _photos = [...?i?.photos];
  final Map<String, PendingMedia> _pending = {};
  bool _saving = false;
  bool _share = true;
  String? _error;

  static const _fuels = ['Essence', 'Diesel', 'GPL', 'Hybride', 'Électrique'];
  static const _gearboxes = ['Manuelle', 'Automatique'];
  static const _views = ['Face avant', 'Arrière', 'Profil'];

  String? _t(TextEditingController c) =>
      c.text.trim().isEmpty ? null : c.text.trim();
  int? _n(TextEditingController c) =>
      int.tryParse(c.text.replaceAll(RegExp(r'\D'), ''));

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

  Future<void> _photo(String view) async {
    final src = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: Text(c.tr('Prendre une photo')),
              onTap: () => Navigator.pop(c, ImageSource.camera)),
          ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(c.tr('Choisir dans la galerie')),
              onTap: () => Navigator.pop(c, ImageSource.gallery)),
        ]),
      ),
    );
    if (src == null) return;
    final x = await ImagePicker()
        .pickImage(source: src, maxWidth: 2000, imageQuality: 80);
    if (x == null) return;
    setState(() => _pending[view] = PendingMedia(
        file: File(x.path),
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

  Future<void> _save() async {
    final uid = ref.read(authServiceProvider).currentUser?.uid;
    if (uid == null) return;
    if (VinUtils.validate(_vin.text) != null) {
      return setState(() =>
          _error = 'Numéro VIN invalide : 17 caractères, lettres et chiffres.');
    }
    final vin = VinUtils.normalize(_vin.text);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final media = ref.read(mediaServiceProvider);
      for (final MapEntry(key: view, value: p) in _pending.entries) {
        _photos.removeWhere((m) => m.note == view);
        _photos.add(await media.upload(p,
            vin: vin, entryId: 'vehicle', mileage: _n(_km)));
      }
      await ref.read(garageRepositoryProvider).saveVehicle(
          uid,
          VehicleCard(
            vin: vin,
            createdAt: i?.createdAt ?? DateTime.now(),
            make: _t(_make),
            model: _t(_model),
            version: _t(_version),
            year: _n(_year),
            firstRegistration: _firstReg,
            plate: _t(_plate),
            fuel: _fuel,
            displacement: _t(_displacement),
            powerHp: _n(_power),
            gearbox: _gearbox,
            color: _t(_color),
            currentKm: _n(_km),
            owners: _n(_owners),
            status: 'En circulation',
            photos: _photos,
          ));
      await _shareToCatalog(uid);
      ref.invalidate(myVehiclesProvider);
      ref.invalidate(vehicleCardProvider(vin));
      if (mounted) Navigator.of(context).pop(true);
    } on MediaException {
      setState(
          () => _error = 'Envoi des médias impossible. Vérifie ta connexion.');
    } catch (_) {
      setState(
          () => _error = 'Enregistrement impossible. Vérifie ta connexion.');
    } finally {
      if (mounted) setState(() => _saving = false);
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
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            TextField(
              key: const Key('veh-vin'),
              controller: _vin,
              enabled: i == null && widget.vin == null,
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(
                labelText: 'VIN',
                suffixIcon: i == null && widget.vin == null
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
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: _fromVin,
                icon: const Icon(Icons.auto_fix_high, size: 18),
                label: Text(context.tr('Remplir depuis le VIN')),
              ),
            ),
            pair(field(_make, 'Marque', key: const Key('veh-make')),
                field(_model, 'Modèle')),
            gap,
            pair(field(_version, 'Version'),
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
            TextField(
              controller: _plate,
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(
                labelText: context.tr('Immatriculation'),
                helperText: context.tr('Privée : jamais partagée ni publiée.'),
                prefixIcon: const Icon(Icons.lock_outline, size: 18),
              ),
            ),
            gap,
            pair(
              DropdownButtonFormField<String>(
                value: _fuel,
                decoration:
                    InputDecoration(labelText: context.tr('Motorisation')),
                items: [
                  for (final f in _fuels)
                    DropdownMenuItem(value: f, child: Text(context.tr(f)))
                ],
                onChanged: (v) => setState(() => _fuel = v),
              ),
              DropdownButtonFormField<String>(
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
                              ? Image.file(_pending[v]!.file, fit: BoxFit.cover)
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
                    Text(context.tr(v),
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
          ]),
    );
  }
}
