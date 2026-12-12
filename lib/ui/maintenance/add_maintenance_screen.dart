import 'dart:io';

import 'package:caraudit/auth/auth_service.dart';
import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/helpers/vin_utils.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/maintenance/maintenance_model.dart';
import 'package:caraudit/maintenance/maintenance_repository.dart';
import 'package:caraudit/report/car_report.dart';
import 'package:caraudit/ui/check/vin_scanner.dart';
import 'package:caraudit/ui/maintenance/maintenance_widgets.dart';
import 'package:caraudit/ui/widgets/ca_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

/// Ajouter une intervention au carnet d'entretien d'un véhicule.
class AddMaintenanceScreen extends ConsumerStatefulWidget {
  final String? vin;
  const AddMaintenanceScreen({super.key, this.vin});

  @override
  ConsumerState<AddMaintenanceScreen> createState() => _AddMaintenanceState();
}

class _AddMaintenanceState extends ConsumerState<AddMaintenanceScreen> {
  late final _vin = TextEditingController(text: widget.vin ?? '');
  final _km = TextEditingController();
  final _garage = TextEditingController();
  final _cost = TextEditingController();
  final _notes = TextEditingController();
  MaintenanceType _type = MaintenanceType.oil;
  DateTime _date = DateTime.now();
  File? _invoice;
  bool _certified = false;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_vin, _km, _garage, _cost, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
        context: context,
        initialDate: _date,
        firstDate: DateTime(1980),
        lastDate: DateTime.now());
    if (d != null) setState(() => _date = d);
  }

  Future<void> _photo() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
              leading: const Icon(Icons.photo_camera),
              title: Text(c.tr('Prendre une photo')),
              onTap: () => Navigator.pop(c, ImageSource.camera)),
          ListTile(
              leading: const Icon(Icons.photo_library),
              title: Text(c.tr('Choisir dans la galerie')),
              onTap: () => Navigator.pop(c, ImageSource.gallery)),
        ]),
      ),
    );
    if (source == null) return;
    // Compressée pour tenir dans un document Firestore privé.
    final f = await ImagePicker()
        .pickImage(source: source, maxWidth: 1100, imageQuality: 55);
    if (f == null) return;
    final file = File(f.path);
    if (await file.length() > 650 * 1024) {
      if (mounted) setState(() => _error = 'Photo trop lourde, reprends-la de plus loin.');
      return;
    }
    setState(() => _invoice = file);
  }

  Future<void> _save() async {
    final user = ref.read(authServiceProvider).currentUser;
    if (user == null) return;
    final vinErr = VinUtils.validate(_vin.text);
    final km = int.tryParse(_km.text.replaceAll(RegExp(r'\D'), ''));
    final err = vinErr != null
        ? 'Numéro VIN invalide : 17 caractères, lettres et chiffres.'
        : MaintenanceEntry.validate(
            mileage: km, date: _date, notes: _notes.text, garage: _garage.text);
    if (err != null) {
      setState(() => _error = err);
      return;
    }
    if (!_certified) {
      setState(() => _error = 'Coche la case de confirmation.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(maintenanceRepositoryProvider).add(
          MaintenanceEntry(
            id: '',
            vin: VinUtils.normalize(_vin.text),
            uid: user.uid,
            type: _type,
            date: _date,
            mileage: km!,
            garage: _garage.text.trim().isEmpty ? null : _garage.text.trim(),
            cost: int.tryParse(_cost.text.replaceAll(RegExp(r'\D'), '')),
            notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
          ),
          invoice: _invoice);
      ref.invalidate(myMaintenanceProvider);
      ref.invalidate(vinMaintenanceProvider(VinUtils.normalize(_vin.text)));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(context.tr(
              'Merci ! Ton entretien sera visible après vérification.'))));
      Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Enregistrement impossible. Vérifie ta connexion.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final digits = [FilteringTextInputFormatter.digitsOnly];
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Ajouter un entretien'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            key: const Key('mnt-vin'),
            controller: _vin,
            enabled: widget.vin == null,
            textCapitalization: TextCapitalization.characters,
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
          const SizedBox(height: 16),
          Text(context.tr("Type d'intervention"),
              style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final t in MaintenanceType.values)
              ChoiceChip(
                avatar: Icon(maintenanceIcon(t), size: 18),
                label: Text(context.tr(t.label)),
                selected: _type == t,
                selectedColor: CaTheme.yellow,
                labelStyle: TextStyle(color: _type == t ? CaTheme.ink : null),
                onSelected: (_) => setState(() => _type = t),
              ),
          ]),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
              child: InkWell(
                onTap: _pickDate,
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
                inputFormatters: digits,
                decoration: InputDecoration(
                    labelText: context.tr('Kilométrage'), suffixText: 'km'),
              ),
            ),
          ]),
          const SizedBox(height: 12),
          TextField(
            controller: _garage,
            maxLength: MaintenanceEntry.maxGarage,
            decoration: InputDecoration(
                labelText: context.tr('Garage (facultatif)'), counterText: ''),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _cost,
            keyboardType: TextInputType.number,
            inputFormatters: digits,
            decoration: InputDecoration(
                labelText: context.tr('Coût (facultatif)'), suffixText: 'DA'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _notes,
            minLines: 2,
            maxLines: 4,
            maxLength: MaintenanceEntry.maxNotes,
            decoration: InputDecoration(
                labelText: context.tr('Pièces changées, remarques (facultatif)')),
          ),
          const SizedBox(height: 8),
          CaCard(
            onTap: _photo,
            child: Row(children: [
              if (_invoice != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.file(_invoice!, width: 56, height: 56, fit: BoxFit.cover),
                )
              else
                const Icon(Icons.receipt_long, size: 32),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(context.tr(_invoice == null
                      ? 'Ajouter un justificatif (facture, constat, PV)'
                      : 'Justificatif ajouté'),
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text(
                      context.tr(
                          'Facultatif. Elle sert uniquement à la vérification et ne sera jamais publiée.'),
                      style: TextStyle(color: context.muted, fontSize: 12.5)),
                ]),
              ),
              if (_invoice != null)
                IconButton(
                    onPressed: () => setState(() => _invoice = null),
                    icon: const Icon(Icons.close)),
            ]),
          ),
          const SizedBox(height: 8),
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
            const SizedBox(height: 6),
            Text(context.tr(_error!),
                style: const TextStyle(color: CaTheme.danger)),
          ],
          const SizedBox(height: 14),
          ElevatedButton(
            key: const Key('mnt-save'),
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                : Text(context.tr('Enregistrer')),
          ),
          const SizedBox(height: 10),
          Text(
              context.tr(
                  'Chaque entretien est vérifié par CarAudit365 avant d\'apparaître dans les rapports du véhicule.'),
              textAlign: TextAlign.center,
              style: TextStyle(color: context.muted, fontSize: 12.5)),
        ],
      ),
    );
  }
}
