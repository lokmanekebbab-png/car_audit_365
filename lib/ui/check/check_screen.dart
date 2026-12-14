import 'package:caraudit/helpers/hidden_vins.dart';
import 'package:caraudit/api/vehicle/api_exception.dart';
import 'package:caraudit/api/credits/credits_api.dart';
import 'package:caraudit/api/vehicle/regcheck_service.dart';
import 'package:caraudit/auth/auth_service.dart';
import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/ui/check/vin_scanner.dart';
import 'package:caraudit/helpers/vin_utils.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/report/account_store.dart';
import 'package:caraudit/report/sample_report.dart';
import 'package:caraudit/ui/check/vehicle_preview_screen.dart';
import 'package:caraudit/ui/payment/offers_screen.dart';
import 'package:caraudit/ui/report/report_screen.dart';
import 'package:caraudit/ui/safety/incident_screen.dart';
import 'package:caraudit/ui/widgets/ca_widgets.dart';
import 'package:caraudit/ui/widgets/foreign_plate_field.dart';
import 'package:caraudit/ui/widgets/dz_plate_field.dart';
import 'package:caraudit/maintenance/plate_index.dart';
import 'package:caraudit/report/local_vehicle_db.dart';
import 'package:caraudit/ui/widgets/radar_scope.dart';
import 'package:caraudit/ui/main/main_screen.dart';
import 'package:caraudit/ui/insurance/insurance_screen.dart';
import 'package:caraudit/ui/widgets/responsive.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Onglet « Vérifie une auto » : saisie du VIN (ou de l'immatriculation).
class CheckScreen extends ConsumerStatefulWidget {
  /// Pays de plaque présélectionné (code ISO), pour les captures d'écran.
  final String? plateCountry;
  const CheckScreen({super.key, this.plateCountry});

  @override
  ConsumerState<CheckScreen> createState() => _CheckScreenState();
}

class _CheckScreenState extends ConsumerState<CheckScreen> {
  final _vin = TextEditingController();
  final _extra = TextEditingController(); // État (USA, Australie) / province
  late bool _usePlate = widget.plateCountry != null;
  String? _error;
  bool _busy = false;

  /// null = Algérie (aucune base publique pour les plaques algériennes).
  late PlateCountry? _country = widget.plateCountry == null
      ? null
      : kPlateCountries.firstWhere((c) => c.code == widget.plateCountry);

  /// Plaque personnalisée ou format inhabituel : une seule case libre.
  bool _freePlate = false;

  PlateFormat get _plateFormat =>
      _freePlate ? kFreePlate : kPlateFormats[_country?.code] ?? kFreePlate;
  late final _regcheck = RegCheckService(
      server: kCarauditApiUrl, token: ref.read(authServiceProvider).idToken);

  @override
  void dispose() {
    _vin.dispose();
    _extra.dispose();
    super.dispose();
  }

  void _openVin(String vin) => Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => VehiclePreviewScreen(vin: VinUtils.normalize(vin))));

  void _submit() {
    FocusScope.of(context).unfocus();
    if (_usePlate) {
      _searchPlate();
      return;
    }
    final err = VinUtils.validate(_vin.text);
    if (err != null) {
      setState(() => _error = context
          .tr('Numéro VIN invalide : 17 caractères, lettres et chiffres.'));
      return;
    }
    setState(() => _error = null);
    _openVin(_vin.text);
  }

  Future<void> _scan() async {
    final vin = await scanVinWithCamera(context);
    if (vin == null || !mounted) return;
    setState(() {
      _usePlate = false;
      _error = null;
      _vin.text = vin;
    });
    _openVin(vin);
  }

  Future<void> _searchPlate() async {
    final country = _country;
    if (country == null) {
      _searchDzPlate();
      return;
    }
    final typed = _vin.text.replaceAll(RegExp(r'[\s-]'), '');
    final need = _plateFormat.boxes
        .where((b) => b.fixed == null)
        .fold<int>(0, (n, b) => n + b.min)
        .clamp(2, 12);
    if (typed.length < need) {
      setState(() => _error = context.tr("Saisis l'immatriculation complète."));
      return;
    }
    if (country.extra != null &&
        RegCheckService.cleanExtra(_extra.text).length < 2) {
      setState(() => _error = context.tr(country.extra == 'state'
          ? "Indique l'État (ex. CA, TX, NSW)."
          : 'Indique la province (ex. ON, QC).'));
      return;
    }
    if (!_regcheck.isConfigured) {
      setState(() => _error = context.tr(
          'La recherche par immatriculation n\'est pas encore activée sur le serveur.'));
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    SearchSound.play();
    try {
      final r = await _regcheck.lookup(_vin.text, country, extra: _extra.text);
      if (!mounted) return;
      if (r.vin != null) {
        _openVin(r.vin!);
      } else {
        await showDialog<void>(
          context: context,
          builder: (c) => AlertDialog(
            title: Text(r.title.isEmpty ? c.tr('Véhicule trouvé') : r.title),
            content: Text(c.tr(
                "Ce pays ne fournit pas le VIN avec la plaque. Scanne ou saisis le VIN pour obtenir le rapport complet.")),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(c), child: const Text('OK'))
            ],
          ),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _error = switch (e.type) {
              ApiErrorType.notFound =>
                context.tr('Immatriculation introuvable.'),
              ApiErrorType.rateLimited => context.tr(
                  'Limite de 20 recherches par plaque atteinte aujourd\'hui. Réessaie demain ou utilise le VIN.'),
              ApiErrorType.unauthorized => e.message == 'login_required'
                  ? context.tr(
                      'Connecte-toi à ton compte pour chercher par immatriculation.')
                  : context.tr(
                      'La recherche par immatriculation n\'est pas encore activée sur le serveur.'),
              _ => context.tr(
                  'Recherche impossible pour le moment. Réessaie plus tard.'),
            });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Plaque algérienne : pas encore de base publique plaque → VIN.
  Future<void> _searchDzPlate() async {
    if (!DzPlateField.isComplete(_vin.text)) {
      setState(() => _error =
          context.tr('Plaque incomplète : 3 à 6 chiffres, puis 3, puis 2.'));
      return;
    }
    setState(() {
      _error = null;
      _busy = true;
    });
    SearchSound.play();
    String? vin;
    try {
      vin = await LocalVehicleDb.instance.vinForPlate(_vin.text) ??
          await ref.read(plateIndexProvider).find(_vin.text);
    } catch (_) {
      vin = null;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (!mounted) return;
    if (vin != null) {
      // Trouvé par la plaque : le VIN reste masqué partout.
      await HiddenVins.hide(vin);
      _openVin(vin);
      return;
    }
    final scan = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(c.tr('Plaque pas encore dans la base CarAudit365')),
        content: Text(c.tr(
            "Le propriétaire de cette voiture ne l'a pas encore rendue trouvable par sa plaque. Scanne le VIN de la carte grise (case E) ou du pare-brise pour obtenir le rapport complet.")),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(c.tr('Annuler'))),
          FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(c.tr('Scanner le code VIN'))),
        ],
      ),
    );
    if (scan == true && mounted) _scan();
  }

  void _plateHelp() => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (c) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(c.tr("Comment saisir l'immatriculation ?"),
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              Text(c.tr(
                  "Choisis le pays où la voiture est immatriculée, puis tape la plaque telle qu'elle est écrite (ex. France HG-647-QY, Royaume-Uni HN16 OPY). Les espaces et tirets sont ignorés. Pour les États-Unis et l'Australie, indique aussi l'État, pour le Canada la province. Si le pays fournit le VIN, le rapport s'ouvre directement.")),
            ],
          ),
        ),
      );

  void _vinHelp() => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (c) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(c.tr('Où trouver le numéro VIN ?'),
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              Text(c.tr(
                  "Le VIN compte 17 caractères. Tu le trouves sur la carte grise (case E), en bas du pare-brise côté conducteur, ou sur le montant de la portière avant.")),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final account = ref.watch(accountProvider);
    return Scaffold(
      appBar: AppBar(title: const CaLogoTitle(), actions: [
        IconButton(
          key: const Key('sos-button'),
          tooltip: context.tr('Signaler un incident'),
          icon: const Icon(Icons.sos, color: CaTheme.danger),
          onPressed: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const IncidentScreen())),
        ),
      ]),
      body: RadarBackdrop(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: Row(children: [
                CreditsChip(credits: account.credits),
                const SizedBox(width: 8),
                Expanded(
                  child: FitLine(
                    alignment: AlignmentDirectional.centerEnd,
                    PillButton(
                      label: context.tr('Acheter des rapports'),
                      onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const OffersScreen())),
                    ),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 14),
            const Center(child: RadarScope(size: 190, sweep: .93)),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
              child: Column(children: [
                RadarLabel(context.tr('Scanner prêt'),
                    color: context.isDark ? CaTheme.yellow : null),
                const SizedBox(height: 6),
                Text(context.tr("Vérifie l'historique d'une voiture"),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 25,
                        height: 1.15,
                        letterSpacing: -.4,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Text(
                    context.tr(
                        'Nos rapports rassemblent les données de plusieurs bases internationales : kilométrage, dommages, vol, rappels et caractéristiques.'),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: context.muted, height: 1.4)),
                TextButton(
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => ReportScreen(report: sampleReport()))),
                  child: Text(context.tr('Voir un exemple de rapport')),
                ),
                const SizedBox(height: 6),
                SegmentedButton<bool>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(value: false, label: Text(context.tr('VIN'))),
                    ButtonSegment(value: true, label: Text(context.tr('IMM'))),
                  ],
                  selected: {_usePlate},
                  onSelectionChanged: (s) => setState(() {
                    _usePlate = s.first;
                    _error = null;
                    _vin.clear();
                  }),
                ),
                const SizedBox(height: 18),
                if (_usePlate) ...[
                  DropdownButtonFormField<PlateCountry?>(
                    isExpanded: true, value: _country,
                    decoration: InputDecoration(
                        labelText: context.tr("Pays d'immatriculation")),
                    items: [
                      DropdownMenuItem(
                          value: null, child: Text(context.tr('Algérie'))),
                      for (final c in kPlateCountries)
                        DropdownMenuItem(
                            value: c, child: Text(context.tr(c.name))),
                    ],
                    onChanged: (c) => setState(() {
                      _country = c;
                      _error = null;
                      _freePlate = false;
                      _extra.clear();
                      _vin.clear();
                    }),
                  ),
                  const SizedBox(height: 14),
                  if (_country?.extra != null) ...[
                    TextField(
                      key: const Key('plate-extra'),
                      controller: _extra,
                      textCapitalization: TextCapitalization.characters,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp('[A-Za-z]')),
                        LengthLimitingTextInputFormatter(3),
                      ],
                      decoration: InputDecoration(
                          labelText: context.tr(_country!.extra == 'state'
                              ? 'État (ex. CA, TX, NSW)'
                              : 'Province (ex. ON, QC)')),
                    ),
                    const SizedBox(height: 14),
                  ],
                ],
                if (_usePlate && _country == null) ...[
                  DzPlateField(
                    key: const Key('dz-plate'),
                    controller: _vin,
                    label: 'Immatriculation algérienne',
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 4),
                    Text(_error!,
                        style: const TextStyle(
                            color: CaTheme.danger, fontSize: 12.5)),
                  ],
                ] else if (_usePlate) ...[
                  ForeignPlateField(
                    key: ValueKey('${_country!.code}-$_freePlate'),
                    controller: _vin,
                    format: _plateFormat,
                    errorText: _error,
                    onSubmitted: _submit,
                    help: IconButton(
                        onPressed: _plateHelp,
                        icon: Icon(Icons.help, color: context.muted)),
                  ),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton(
                      key: const Key('plate-free'),
                      onPressed: () => setState(() {
                        _freePlate = !_freePlate;
                        _error = null;
                        _vin.clear();
                      }),
                      child: Text(context.tr(_freePlate
                          ? 'Revenir au format du pays'
                          : 'Plaque personnalisée ou autre format ?')),
                    ),
                  ),
                ] else
                  TextField(
                    controller: _vin,
                    textCapitalization: TextCapitalization.characters,
                    inputFormatters: _usePlate
                        ? [
                            FilteringTextInputFormatter.allow(
                                RegExp('[A-Za-z0-9 /-]')),
                            LengthLimitingTextInputFormatter(14),
                          ]
                        : [VinInputFormatter()],
                    style: CaTheme.mono(
                        size: 17, weight: FontWeight.w500, letterSpacing: 2),
                    onSubmitted: (_) => _submit(),
                    decoration: InputDecoration(
                      hintText: context.tr(_usePlate
                          ? "Entrer l'immatriculation"
                          : 'Entrer le VIN ici'),
                      errorText: _error,
                      errorMaxLines: 3,
                      suffixIcon: IconButton(
                          onPressed: _usePlate ? _plateHelp : _vinHelp,
                          icon: Icon(Icons.help, color: context.muted)),
                    ),
                  ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _busy ? null : _submit,
                  child: _busy
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.5))
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                              const Icon(Icons.search, size: 22),
                              const SizedBox(width: 10),
                              Text(context.tr('Lancer le scan')),
                            ]),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _scan,
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: Text(context.tr('Scanner le code VIN')),
                ),
                const SizedBox(height: 18),
                Row(children: [
                  _Quick(
                      icon: Icons.menu_book_outlined,
                      label: 'Carnet',
                      onTap: () => context
                          .findAncestorStateOfType<MainScreenState>()
                          ?.goTo(3)),
                  const SizedBox(width: 10),
                  _Quick(
                      icon: Icons.shield_outlined,
                      label: 'Assurance',
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => const InsuranceScreen()))),
                  const SizedBox(width: 10),
                  _Quick(
                      icon: Icons.sos,
                      label: 'Signaler',
                      color: CaTheme.danger,
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => const IncidentScreen()))),
                ]),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}

/// Raccourci carré (Carnet, Assurance, Signaler).
class _Quick extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? color;
  final VoidCallback onTap;
  const _Quick(
      {required this.icon,
      required this.label,
      required this.onTap,
      this.color});

  @override
  Widget build(BuildContext context) => Expanded(
        child: Material(
          color: context.cs.surface,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                  color: color?.withOpacity(.4) ?? context.cs.outline)),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Column(children: [
                Icon(icon,
                    color: color ??
                        (context.isDark ? CaTheme.yellow : CaTheme.ink)),
                const SizedBox(height: 6),
                Text(context.tr(label),
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600)),
              ]),
            ),
          ),
        ),
      );
}
