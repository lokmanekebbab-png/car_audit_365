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
import 'package:caraudit/auth/auth_service.dart';
import 'package:caraudit/ui/insurance/insurance_screen.dart';
import 'package:caraudit/ui/maintenance/maintenance_screen.dart';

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
    final user = ref.watch(authUserProvider).valueOrNull ??
        ref.watch(authServiceProvider).currentUser;
    final first = (user?.name ?? '').trim().split(' ').first;
    const onNight = CaTheme.sand;
    final last = account.reports.isEmpty ? null : account.reports.last;
    void push(Widget w) =>
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => w));

    final fieldDeco = InputDecoration(
      filled: true,
      fillColor: CaTheme.night,
      hintText: context.tr(_usePlate ? "Entrer l'immatriculation" : 'Entrer le VIN ici'),
      hintStyle: const TextStyle(color: Color(0xFF7D879E), letterSpacing: 0),
      errorText: _error,
      errorMaxLines: 3,
      errorStyle: const TextStyle(color: Color(0xFFFF9B8F)),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFF2E3B63))),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: CaTheme.yellow, width: 2)),
      suffixIcon: IconButton(
          onPressed: _vinHelp,
          icon: const Icon(Icons.help_outline, color: Color(0xFF9AA3B8))),
    );

    return Scaffold(
      appBar: AppBar(title: const CaLogoTitle(), actions: [
        IconButton(
          key: const Key('sos-button'),
          tooltip: context.tr('Signaler un incident'),
          icon: const Icon(Icons.sos, color: CaTheme.danger),
          onPressed: () => push(const IncidentScreen()),
        ),
      ]),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 6, 18, 28),
        children: [
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                    first.isEmpty
                        ? context.tr('Saha 👋')
                        : context.tr('Saha, {name} 👋', {'name': first}),
                    style: TextStyle(color: context.muted, fontSize: 13.5)),
                Text(context.tr('Vérifie une auto'),
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
              ]),
            ),
            CreditsChip(credits: account.credits),
          ]),
          const SizedBox(height: 14),
          SaharaPanel(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Expanded(
                  child: Text(
                      context.tr(_usePlate ? 'Immatriculation' : 'Numéro VIN'),
                      style: const TextStyle(
                          color: onNight, fontWeight: FontWeight.w600, fontSize: 15)),
                ),
                SegmentedButton<bool>(
                  showSelectedIcon: false,
                  style: SegmentedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    foregroundColor: onNight,
                    selectedBackgroundColor: CaTheme.yellow,
                    selectedForegroundColor: CaTheme.night,
                    side: const BorderSide(color: Color(0xFF3A4877)),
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
              ]),
              const SizedBox(height: 12),
              if (_usePlate) ...[
                DropdownButtonFormField<PlateCountry?>(
                  value: _country,
                  dropdownColor: CaTheme.nightCard,
                  style: const TextStyle(color: onNight, fontFamily: 'ReadexPro'),
                  iconEnabledColor: onNight,
                  decoration: fieldDeco.copyWith(
                      hintText: null,
                      errorText: null,
                      suffixIcon: null,
                      labelText: context.tr("Pays d'immatriculation"),
                      labelStyle: const TextStyle(color: Color(0xFF9AA3B8))),
                  items: [
                    DropdownMenuItem(value: null, child: Text(context.tr('Algérie'))),
                    for (final c in kPlateCountries)
                      DropdownMenuItem(value: c, child: Text(context.tr(c.name))),
                  ],
                  onChanged: (c) => setState(() {
                    _country = c;
                    _error = null;
                  }),
                ),
                const SizedBox(height: 12),
              ],
              if (_usePlate && _country == null)
                Callout(
                  level: ReportLevel.unknown,
                  title: context.tr("Pas de base publique pour les plaques algériennes"),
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
                  style: const TextStyle(
                      fontSize: 18, letterSpacing: 2, color: onNight, fontWeight: FontWeight.w600),
                  cursorColor: CaTheme.yellow,
                  onSubmitted: (_) => _submit(),
                  decoration: fieldDeco,
                ),
              const SizedBox(height: 14),
              Row(children: [
                if (!(_usePlate && _country == null)) ...[
                  Expanded(
                    child: ElevatedButton(
                      key: const Key('check-submit'),
                      onPressed: _busy ? null : _submit,
                      child: _busy
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2.5))
                          : Text(context.tr('Vérifier')),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                        foregroundColor: onNight,
                        side: const BorderSide(color: Color(0xFF5A6890), width: 1.5)),
                    onPressed: _scan,
                    icon: const Icon(Icons.qr_code_scanner),
                    label: Text(context.tr('Scanner'), overflow: TextOverflow.ellipsis),
                  ),
                ),
              ]),
            ]),
          ),
          const SizedBox(height: 14),
          Row(children: [
            _QuickTile(
                icon: Icons.menu_book_rounded,
                color: CaTheme.yellow,
                label: context.tr('Carnet'),
                onTap: () => push(const MaintenanceScreen())),
            const SizedBox(width: 10),
            _QuickTile(
                icon: Icons.shield_outlined,
                color: CaTheme.gold,
                label: context.tr('Assurance'),
                onTap: () => push(const InsuranceScreen())),
            const SizedBox(width: 10),
            _QuickTile(
                icon: Icons.sos_rounded,
                color: CaTheme.danger,
                label: context.tr('SOS'),
                onTap: () => push(const IncidentScreen())),
          ]),
          const SizedBox(height: 18),
          if (last != null) ...[
            Text(context.tr('Dernier rapport'),
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            const SizedBox(height: 8),
            Card(
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                leading: Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                      color: context.surfaceAlt, borderRadius: BorderRadius.circular(14)),
                  child: const Icon(Icons.description_outlined, color: CaTheme.yellow),
                ),
                title: Text(last.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('VIN ${last.vin}',
                    style: TextStyle(color: context.muted, fontSize: 12.5)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => push(ReportScreen(report: last)),
              ),
            ),
            const SizedBox(height: 14),
          ],
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(context.tr("Vérifie l'historique d'une voiture"),
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text(
                    context.tr(
                        'Nos rapports rassemblent les données de plusieurs bases internationales : kilométrage, dommages, vol, rappels et caractéristiques.'),
                    style: TextStyle(color: context.muted, height: 1.4)),
                Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    children: [
                  TextButton(
                    onPressed: () => push(ReportScreen(report: sampleReport())),
                    child: Text(context.tr('Voir un exemple de rapport')),
                  ),
                  PillButton(
                    label: context.tr('Acheter des rapports'),
                    onPressed: () => push(const OffersScreen()),
                  ),
                ]),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;
  const _QuickTile(
      {required this.icon, required this.color, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => Expanded(
        child: Card(
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Column(children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                  child: Icon(icon, color: CaTheme.night, size: 22),
                ),
                const SizedBox(height: 8),
                Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              ]),
            ),
          ),
        ),
      );
}

