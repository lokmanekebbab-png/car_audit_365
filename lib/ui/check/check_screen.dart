import 'package:caraudit/api/vehicle/api_exception.dart';
import 'package:caraudit/api/vehicle/regcheck_service.dart';
import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/report/car_report.dart';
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
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Onglet « Vérifie une auto » : saisie du VIN (ou de l'immatriculation).
class CheckScreen extends ConsumerStatefulWidget {
  const CheckScreen({super.key});

  @override
  ConsumerState<CheckScreen> createState() => _CheckScreenState();
}

class _CheckScreenState extends ConsumerState<CheckScreen> {
  final _vin = TextEditingController();
  bool _usePlate = false;
  String? _error;
  bool _busy = false;

  /// null = Algérie (aucune base publique pour les plaques algériennes).
  PlateCountry? _country;
  final _regcheck = RegCheckService();

  @override
  void dispose() {
    _vin.dispose();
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
    if (country == null) return;
    if (_vin.text.trim().length < 4) {
      setState(() => _error = context.tr("Saisis l'immatriculation complète."));
      return;
    }
    if (!_regcheck.isConfigured) {
      setState(() => _error = context.tr(
          'Recherche par immatriculation indisponible : identifiants RegCheck non configurés.'));
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final r = await _regcheck.lookup(_vin.text, country);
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
        setState(() => _error = e.type == ApiErrorType.notFound
            ? context.tr('Immatriculation introuvable.')
            : context.tr(
                'Recherche impossible pour le moment. Réessaie plus tard.'));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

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
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          Container(
            color: context.cs.surface,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Row(children: [
              CreditsChip(credits: account.credits),
              const Spacer(),
              PillButton(
                label: context.tr('Acheter des rapports'),
                onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const OffersScreen())),
              ),
            ]),
          ),
          _Hero(),
          Container(
            color: context.cs.surface,
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            child: Column(children: [
              Text(context.tr("Vérifie l'historique d'une voiture"),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.w700)),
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
                style: SegmentedButton.styleFrom(
                  selectedBackgroundColor: CaTheme.yellow,
                  selectedForegroundColor: CaTheme.ink,
                ),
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
                  value: _country,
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
                  }),
                ),
                const SizedBox(height: 14),
              ],
              if (_usePlate && _country == null)
                Callout(
                  level: ReportLevel.unknown,
                  title: context
                      .tr("Pas de base publique pour les plaques algériennes"),
                  body: context.tr(
                      'Scanne ou saisis le numéro VIN (carte grise, case E) pour obtenir le rapport. La recherche par plaque fonctionne pour les véhicules immatriculés en France, Espagne, Italie, Portugal, Allemagne, Tunisie, Royaume-Uni et Irlande.'),
                )
              else
                TextField(
                  controller: _vin,
                  textCapitalization: TextCapitalization.characters,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9 /-]')),
                    LengthLimitingTextInputFormatter(_usePlate ? 14 : 17),
                  ],
                  style: const TextStyle(fontSize: 18, letterSpacing: 1),
                  onSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    hintText: context.tr(_usePlate
                        ? "Entrer l'immatriculation"
                        : 'Entrer le VIN ici'),
                    errorText: _error,
                    errorMaxLines: 3,
                    suffixIcon: IconButton(
                        onPressed: _vinHelp,
                        icon: Icon(Icons.help, color: context.muted)),
                  ),
                ),
              const SizedBox(height: 16),
              if (!(_usePlate && _country == null))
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
                              Text(context.tr('Vérifie une auto')),
                              const SizedBox(width: 8),
                              const Icon(Icons.chevron_right),
                            ]),
                ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _scan,
                icon: const Icon(Icons.photo_camera_outlined),
                label: Text(context.tr('Scanner le code VIN')),
              ),
            ]),
          ),
        ],
      ),
    );
  }
}

/// Bandeau illustré : extraits d'un rapport.
class _Hero extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    Widget line(IconData i, Color c, String t) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(children: [
            Icon(i, size: 16, color: c),
            const SizedBox(width: 8),
            Expanded(
                child: Text(context.tr(t),
                    style: const TextStyle(fontSize: 12.5),
                    overflow: TextOverflow.ellipsis)),
          ]),
        );
    return Container(
      height: 190,
      color: CaTheme.yellow.withOpacity(context.isDark ? .12 : .22),
      padding: const EdgeInsets.fromLTRB(28, 22, 28, 0),
      child: Stack(children: [
        Positioned(
          left: 0,
          right: 0,
          top: 26,
          child: Transform.rotate(
            angle: -.06,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(children: [
                  line(Icons.warning_amber_rounded, CaTheme.warning,
                      'Ce véhicule pourrait avoir un kilométrage falsifié'),
                  line(Icons.info_outline, Colors.blue,
                      'Dernier kilométrage connu : 137 000 km'),
                  line(Icons.check_circle_outline, CaTheme.success,
                      'Aucun signalement de vol'),
                ]),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}
