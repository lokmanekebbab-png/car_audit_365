import 'package:caraudit/helpers/hidden_vins.dart';
import 'package:caraudit/maintenance/media_service.dart';
import 'package:caraudit/maintenance/catalog.dart';
import 'dart:ui' show ImageFilter;
import 'package:caraudit/api/credits/credits_api.dart';
import 'package:caraudit/auth/auth_service.dart';
import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/models/vehicle_catalog.dart';
import 'package:caraudit/report/account_store.dart';
import 'package:caraudit/report/car_report.dart';
import 'package:caraudit/report/local_vehicle_db.dart';
import 'package:caraudit/report/report_providers.dart';
import 'package:caraudit/ui/payment/offers_screen.dart';
import 'package:caraudit/providers/vehicle_history_provider.dart';
import 'package:caraudit/ui/report/report_screen.dart';
import 'package:caraudit/ui/safety/wanted_alert.dart';
import 'package:caraudit/ui/widgets/ca_widgets.dart';
import 'package:caraudit/ui/widgets/radar_scope.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Aperçu gratuit d'un VIN, puis déblocage du rapport complet.
class VehiclePreviewScreen extends ConsumerStatefulWidget {
  final String vin;
  const VehiclePreviewScreen({super.key, required this.vin});

  /// Durée minimale de l'écran radar (0 dans les captures d'écran).
  static Duration minScan = const Duration(milliseconds: 1800);

  @override
  ConsumerState<VehiclePreviewScreen> createState() =>
      _VehiclePreviewScreenState();
}

class _VehiclePreviewScreenState extends ConsumerState<VehiclePreviewScreen> {
  bool _building = false;
  bool _wantedShown = false;

  /// Le radar reste visible au moins ce temps, pour que l'effet (animation
  /// + son) soit perçu même quand la réponse est immédiate.
  bool _scanning = VehiclePreviewScreen.minScan > Duration.zero;

  @override
  void initState() {
    super.initState();
    if (_scanning) {
      Future.delayed(VehiclePreviewScreen.minScan, () {
        if (mounted) setState(() => _scanning = false);
      });
    }
  }

  Future<void> _getReport(VinDecodeResult decoded) async {
    final account = ref.read(accountProvider);
    final existing = account.reportFor(decoded.vin);
    if (existing != null) {
      _open(existing.vin);
      return;
    }
    if (account.credits <= 0 && !account.isPaid(decoded.vin)) {
      final bought = await Navigator.of(context)
          .push<bool>(MaterialPageRoute(builder: (_) => const OffersScreen()));
      if (bought != true || !mounted) return;
    }
    setState(() => _building = true);
    try {
      final report = await ref
          .read(reportBuilderProvider)
          .build(decoded.vin, decoded: decoded);
      final api = ref.read(creditsApiProvider);
      final notifier = ref.read(accountProvider.notifier);
      bool ok;
      if (api != null && ref.read(authServiceProvider).currentUser != null) {
        // Le serveur décompte le crédit (gratuit si ce VIN est déjà payé).
        final u = await api.unlock(report.vin);
        ok = u.ok &&
            await notifier.unlockReport(report, serverCredits: u.credits);
        if (!u.ok) await notifier.setServerCredits(u.credits);
      } else {
        ok = await notifier.unlockReport(report);
      }
      if (ok && mounted) _open(report.vin);
    } on CreditsApiException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(context.tr(
                'Recherche impossible pour le moment. Réessaie plus tard.'))));
      }
    } finally {
      if (mounted) setState(() => _building = false);
    }
  }

  Future<void> _open(String vin) async {
    final stored = ref.read(accountProvider).reportFor(vin);
    if (stored == null) return;
    final report =
        await ref.read(accountProvider.notifier).withLatestBaseData(stored);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => ReportScreen(report: report)));
  }

  @override
  Widget build(BuildContext context) {
    final preview = ref.watch(vinPreviewProvider(widget.vin));
    final account = ref.watch(accountProvider);
    // Contrôle de vol dès la recherche : un véhicule recherché est signalé
    // tout de suite, même avant l'achat du rapport.
    final stolen = ref.watch(stolenCheckProvider(widget.vin)).valueOrNull;
    String? vehicleName(VinDecodeResult? d) {
      final n = [d?.make, d?.model, d?.modelYear?.toString()]
          .whereType<String>()
          .join(' ');
      return n.isEmpty ? null : n;
    }

    ref.listen(stolenCheckProvider(widget.vin), (_, next) {
      final s = next.valueOrNull;
      if (s == null || !s.stolen || _wantedShown) return;
      _wantedShown = true;
      showWantedDialog(context,
          vin: widget.vin,
          vehicle: vehicleName(preview.valueOrNull),
          countries: stolenIn(s));
    });
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Aperçu du véhicule'))),
      body: _scanning || preview.isLoading
          ? RadarScanView(vin: widget.vin)
          : preview.when(
              loading: () => RadarScanView(vin: widget.vin),
              error: (e, _) => Padding(
                padding: const EdgeInsets.all(24),
                child: Callout(
                    level: ReportLevel.warning,
                    title: context.tr('Impossible de décoder ce VIN'),
                    body: '$e'),
              ),
              data: (d) => Stack(children: [
                ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (stolen?.stolen == true) ...[
                      WantedBanner(
                          vin: d.vin,
                          vehicle: vehicleName(d),
                          countries: stolenIn(stolen!)),
                      const SizedBox(height: 14),
                    ],
                    _LocalCover(d.vin),
                    CaCard(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              BrandLogo(d.make, size: 60),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                          [
                                            d.make,
                                            d.model,
                                            d.modelYear?.toString()
                                          ]
                                                  .whereType<String>()
                                                  .join(' ')
                                                  .isEmpty
                                              ? context.tr('Véhicule')
                                              : [
                                                  d.make,
                                                  d.model,
                                                  d.modelYear?.toString()
                                                ].whereType<String>().join(' '),
                                          style: const TextStyle(
                                              fontSize: 19,
                                              fontWeight: FontWeight.w700)),
                                      const SizedBox(height: 4),
                                      Text('VIN : ${HiddenVins.show(d.vin)}',
                                          style: TextStyle(
                                              color: context.muted,
                                              letterSpacing: .5)),
                                    ]),
                              ),
                            ]),
                            const SizedBox(height: 12),
                            Wrap(spacing: 8, runSpacing: 8, children: [
                              for (final v in [
                                d.fuelType,
                                d.transmission,
                                d.bodyClass,
                                d.engineLabel
                              ])
                                if (v != null && v.isNotEmpty) _Chip(v),
                            ]),
                          ]),
                    ),
                    const SizedBox(height: 16),
                    _BaseInfo(d),
                    _AccidentsTeaser(d.vin, onUnlock: () => _getReport(d)),
                    _CommunityTeaser(d, onUnlock: () => _getReport(d)),
                    const SizedBox(height: 20),
                    Text(context.tr('Ce que contient le rapport complet'),
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 10),
                    CaCard(
                      padding: EdgeInsets.zero,
                      child: Column(children: [
                        for (final (IconData i, String t) in [
                          (Icons.photo_library_outlined, 'Photos'),
                          (Icons.speed, 'Historique du kilométrage'),
                          (Icons.car_crash_outlined, 'Dommages et sinistres'),
                          (Icons.local_police_outlined, 'Vérification de vol'),
                          (Icons.campaign_outlined, 'Rappels constructeur'),
                          (Icons.timeline, 'Chronologie'),
                          (Icons.tune, 'Spécifications complètes'),
                          (
                            Icons.picture_as_pdf_outlined,
                            'Rapport PDF téléchargeable'
                          ),
                        ])
                          ListTile(
                            onTap: _building ? null : () => _getReport(d),
                            leading: Icon(i),
                            title: Text(context.tr(t)),
                            trailing: Icon(
                                account.reportFor(d.vin) != null
                                    ? Icons.lock_open
                                    : Icons.lock_outline,
                                size: 20,
                                color: context.muted),
                          ),
                      ]),
                    ),
                    const SizedBox(height: 100),
                  ],
                ),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 16,
                  child: SafeArea(
                    child: ElevatedButton(
                      onPressed: _building ? null : () => _getReport(d),
                      child: Text(account.isPaid(d.vin)
                          ? context.tr('Ouvrir le rapport')
                          : account.credits > 0
                              ? context.tr('Obtenir le rapport (1 crédit)')
                              : context.tr('Acheter le rapport complet')),
                    ),
                  ),
                ),
                if (_building)
                  Positioned.fill(
                    child: ColoredBox(
                      color: Theme.of(context).scaffoldBackgroundColor,
                      child: RadarScanView(
                          vin: d.vin,
                          title: context
                              .tr('Recherche dans les bases de données…')),
                    ),
                  ),
              ]),
            ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String text;
  const _Chip(this.text);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
            border: Border.all(color: context.cs.outline),
            borderRadius: BorderRadius.circular(8)),
        child: Text(text, style: const TextStyle(fontSize: 13)),
      );
}

/// Informations de base, gratuites, issues du décodage du VIN.
class _BaseInfo extends StatelessWidget {
  final VinDecodeResult d;
  const _BaseInfo(this.d);

  @override
  Widget build(BuildContext context) {
    final rows = <(String, String?)>[
      ('Marque', d.make),
      ('Modèle', d.model),
      ('Année', d.modelYear?.toString()),
      ('Version', d.trim ?? d.series),
      ('Carrosserie', d.bodyClass),
      ('Moteur', d.engineLabel),
      ('Carburant', d.fuelType),
      ('Boîte de vitesses', d.transmission),
      ('Transmission', d.driveType),
      ('Nombre de portes', d.doors?.toString()),
      ('Constructeur', d.manufacturer),
      (
        "Pays d'assemblage",
        [d.plantCity, d.plantCountry].whereType<String>().join(', ')
      ),
    ].where((r) => r.$2 != null && r.$2!.trim().isNotEmpty).toList();
    if (rows.isEmpty) return const SizedBox.shrink();
    return CaCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Text(context.tr('Informations de base'),
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
                color: CaTheme.success.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(20)),
            child: Text(context.tr('Gratuit'),
                style: const TextStyle(
                    color: CaTheme.success,
                    fontWeight: FontWeight.w800,
                    fontSize: 12)),
          ),
        ]),
        const SizedBox(height: 8),
        for (final (k, v) in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(
                  width: 140,
                  child: Text(context.tr(k),
                      style: TextStyle(color: context.muted))),
              Expanded(
                  child: Text(v!,
                      style: const TextStyle(fontWeight: FontWeight.w600))),
            ]),
          ),
      ]),
    );
  }
}

/// Véhicule présent dans la base CarAudit365 (ses propres photos).
final _localCarProvider = FutureProvider.family<LocalVehicle?, String>(
    (ref, vin) => LocalVehicleDb.instance.byVin(vin));

/// Photo de présentation d'un véhicule de la base CarAudit365, visible
/// dès la recherche (les autres photos restent réservées au rapport).
class _LocalCover extends ConsumerWidget {
  final String vin;
  const _LocalCover(this.vin);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final own = ref.watch(_localCarProvider(vin)).valueOrNull?.photos ??
        const <String>[];
    if (own.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: AspectRatio(
          aspectRatio: 16 / 10,
          child: Image.asset(own.first,
              key: const Key('preview-cover'), fit: BoxFit.cover),
        ),
      ),
    );
  }
}

/// Sinistres enregistrés dans la base CarAudit365 : nombre et période
/// visibles dès la recherche, détails et photos réservés au rapport.
class _AccidentsTeaser extends ConsumerWidget {
  final String vin;
  final VoidCallback onUnlock;
  const _AccidentsTeaser(this.vin, {required this.onUnlock});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final acc =
        ref.watch(_localCarProvider(vin)).valueOrNull?.accidents ?? const [];
    if (acc.isEmpty) return const SizedBox.shrink();
    final years = acc.map((a) => a.date?.year).whereType<int>().toList()
      ..sort();
    final photos = acc.fold<int>(0, (n, a) => n + a.photos.length);
    final period = years.isEmpty
        ? ''
        : years.first == years.last
            ? ' (${years.first})'
            : ' (${years.first} – ${years.last})';
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Material(
        color: CaTheme.warning.withValues(alpha: .14),
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          key: const Key('preview-accidents'),
          onTap: onUnlock,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              const Icon(Icons.car_crash_outlined,
                  color: CaTheme.warning, size: 34),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                          (acc.length == 1
                                  ? context.tr('1 sinistre enregistré')
                                  : context.tr('{n} sinistres enregistrés',
                                      {'n': acc.length})) +
                              period,
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w800)),
                      if (photos > 0) ...[
                        const SizedBox(height: 2),
                        Text(
                            context.tr(
                                'dont {n} photos des dommages', {'n': photos}),
                            style:
                                const TextStyle(fontWeight: FontWeight.w600)),
                      ],
                      const SizedBox(height: 4),
                      Text(
                          context.tr(
                              'Dates, dégâts, dossiers d\'assurance et photos : débloque-les avec le rapport complet'),
                          style:
                              TextStyle(color: context.muted, fontSize: 12.5)),
                    ]),
              ),
              const SizedBox(width: 8),
              Icon(Icons.lock_outline, color: context.muted),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Photos de CETTE voiture (base CarAudit365) ou, à défaut, du même modèle :
/// visibles floutées, débloquées avec le rapport.
class _CommunityTeaser extends ConsumerWidget {
  final VinDecodeResult d;
  final VoidCallback onUnlock;
  const _CommunityTeaser(this.d, {required this.onUnlock});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final local = ref.watch(_localCarProvider(d.vin)).valueOrNull;
    final own = local?.photos ?? const <String>[];
    final photos = own.isNotEmpty
        ? const []
        : ref.watch(catalogPhotosProvider((d.make, d.model))).valueOrNull ??
            const [];
    final count = own.isNotEmpty ? own.length : photos.length;
    if (count == 0) return const SizedBox.shrink();
    final bytes = own.isNotEmpty
        ? null
        : ref.watch(mediaBytesProvider(photos.first.key)).valueOrNull;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: InkWell(
        key: const Key('preview-community'),
        onTap: onUnlock,
        borderRadius: BorderRadius.circular(18),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: SizedBox(
            height: 150,
            child: Stack(fit: StackFit.expand, children: [
              if (own.isNotEmpty)
                ImageFiltered(
                  imageFilter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                  // La 1re photo est déjà affichée en clair en haut.
                  child: Image.asset(own.length > 1 ? own[1] : own.first,
                      fit: BoxFit.cover),
                )
              else if (bytes != null)
                ImageFiltered(
                  imageFilter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                  child: Image.memory(bytes, fit: BoxFit.cover),
                )
              else
                Container(color: context.surfaceAlt),
              Container(color: Colors.black.withValues(alpha: .35)),
              Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.lock_outline, color: Colors.white, size: 30),
                  const SizedBox(height: 6),
                  Text(
                      own.isNotEmpty
                          ? context.tr(
                              '{n} photo(s) de cette voiture dans la base CarAudit365',
                              {
                                  'n': count
                                })
                          : context.tr(
                              '{n} photo(s) de ce modèle dans la base CarAudit365',
                              {
                                  'n': count
                                }),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 15)),
                  const SizedBox(height: 2),
                  Text(context.tr('Débloque-les avec le rapport complet'),
                      style: const TextStyle(
                          color: Colors.white70, fontSize: 12.5)),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
