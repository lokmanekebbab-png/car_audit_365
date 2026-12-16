import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/maintenance/deadlines.dart';
import 'package:caraudit/maintenance/maintenance_model.dart';
import 'package:caraudit/maintenance/maintenance_repository.dart';
import 'package:caraudit/ui/maintenance/garage_paywall.dart';
import 'package:caraudit/maintenance/media_service.dart';
import 'package:caraudit/report/car_report.dart';
import 'package:caraudit/report/offers.dart';
import 'package:caraudit/safety/safety_service.dart';
import 'package:caraudit/ui/widgets/ca_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

IconData maintenanceIcon(MaintenanceType t) => switch (t) {
      MaintenanceType.oil => Icons.oil_barrel_outlined,
      MaintenanceType.filters => Icons.filter_alt_outlined,
      MaintenanceType.brakes => Icons.album_outlined,
      MaintenanceType.tires => Icons.trip_origin,
      MaintenanceType.timing => Icons.settings_outlined,
      MaintenanceType.engine => Icons.engineering_outlined,
      MaintenanceType.cooling => Icons.ac_unit,
      MaintenanceType.transmission => Icons.settings_applications_outlined,
      MaintenanceType.suspension => Icons.height,
      MaintenanceType.battery => Icons.battery_charging_full,
      MaintenanceType.aircon => Icons.air,
      MaintenanceType.electrical => Icons.electrical_services,
      MaintenanceType.body => Icons.format_paint_outlined,
      MaintenanceType.diagnostic => Icons.monitor_heart_outlined,
      MaintenanceType.service => Icons.build_outlined,
      MaintenanceType.inspection => Icons.fact_check_outlined,
      MaintenanceType.repair => Icons.car_repair,
      MaintenanceType.accident => Icons.car_crash_outlined,
      MaintenanceType.theft => Icons.no_crash_outlined,
      MaintenanceType.clutch => Icons.settings_input_component_outlined,
      MaintenanceType.exhaust => Icons.air_outlined,
      MaintenanceType.steering => Icons.sports_motorsports_outlined,
      MaintenanceType.ignition => Icons.flash_on_outlined,
      MaintenanceType.fuelSystem => Icons.local_gas_station_outlined,
      MaintenanceType.lpg => Icons.propane_tank_outlined,
      MaintenanceType.lighting => Icons.lightbulb_outline,
      MaintenanceType.glass => Icons.window_outlined,
      MaintenanceType.wipers => Icons.water_drop_outlined,
      MaintenanceType.interior => Icons.event_seat_outlined,
      MaintenanceType.fluids => Icons.opacity,
      MaintenanceType.recall => Icons.campaign_outlined,
      MaintenanceType.other => Icons.more_horiz,
    };

/// Illustration (faite maison) d'une catégorie d'intervention.
class CategoryArt extends StatelessWidget {
  final MaintenanceType type;
  final double size;
  const CategoryArt(this.type, {super.key, this.size = 44});

  @override
  Widget build(BuildContext context) =>
      SvgPicture.asset('assets/illustrations/cat_${type.code}.svg',
          width: size, height: size, semanticsLabel: type.label);
}

/// Illustration d'une dépense (carburant, assurance…).
class ExpenseArt extends StatelessWidget {
  final ExpenseKind kind;
  final double size;
  const ExpenseArt(this.kind, {super.key, this.size = 40});

  @override
  Widget build(BuildContext context) =>
      SvgPicture.asset('assets/illustrations/exp_${kind.name}.svg',
          width: size, height: size, semanticsLabel: kind.label);
}

/// Illustrations de voitures (pas forcément le modèle exact).
const kCarArts = [
  'car_citadine',
  'car_berline',
  'car_suv',
  'car_pickup',
  'car_utilitaire',
  'car_coupe',
  'car_gris',
  'car_bleu',
];

/// Choisit une voiture : d'abord selon la couleur déclarée, sinon au hasard
/// (mais toujours la même pour un VIN donné).
String carArtFor(String vin, {String? color}) {
  final c = (color ?? '').toLowerCase();
  if (c.contains('gris') || c.contains('argent')) return 'car_gris';
  if (c.contains('bleu')) return 'car_bleu';
  if (c.contains('rouge')) return 'car_citadine';
  if (c.contains('noir')) return 'car_berline';
  if (c.contains('jaune')) return 'car_coupe';
  if (c.contains('blanc')) return 'car_suv';
  if (c.contains('vert')) return 'car_pickup';
  final h = vin.codeUnits.fold<int>(7, (a, b) => (a * 31 + b) & 0x7fffffff);
  return kCarArts[h % kCarArts.length];
}

class CarArt extends StatelessWidget {
  final String vin;
  final String? color;
  final double size;
  const CarArt({super.key, required this.vin, this.color, this.size = 64});

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
      'assets/illustrations/${carArtFor(vin, color: color)}.svg',
      width: size,
      height: size);
}

/// Photo du véhicule prise par l'utilisateur (face avant de préférence),
/// sinon une illustration de voiture.
class VehicleAvatar extends ConsumerWidget {
  final String vin;
  final VehicleCard? card;
  final double size;
  const VehicleAvatar(
      {super.key, required this.vin, this.card, this.size = 64});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final photos = card?.photos ?? const <MediaItem>[];
    final art = CarArt(vin: vin, color: card?.color, size: size);
    if (photos.isEmpty) return art;
    final m = photos.firstWhere((p) => p.note == 'Face avant',
        orElse: () => photos.first);
    final bytes = ref.watch(mediaBytesProvider(m.key)).valueOrNull;
    if (bytes == null) return art;
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * .18),
      child: Image.memory(bytes, width: size, height: size, fit: BoxFit.cover),
    );
  }
}

/// Badge « Déclaré par le propriétaire » / « Vérifié par un professionnel ».
class VerificationBadge extends StatelessWidget {
  final Verification v;
  const VerificationBadge(this.v, {super.key});

  @override
  Widget build(BuildContext context) {
    final pro = v == Verification.pro;
    final c = pro ? CaTheme.success : context.muted;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(pro ? Icons.verified : Icons.person_outline, size: 14, color: c),
      const SizedBox(width: 4),
      Flexible(
        child: Text(context.tr(v.label),
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                fontSize: 11.5, color: c, fontWeight: FontWeight.w600)),
      ),
    ]);
  }
}

class MaintenanceTile extends StatelessWidget {
  final MaintenanceEntry e;
  final bool showVin;
  final VoidCallback? onDelete;
  final VoidCallback? onTap;
  const MaintenanceTile(this.e,
      {super.key, this.showVin = false, this.onDelete, this.onTap});

  @override
  Widget build(BuildContext context) {
    final (String label, Color color) = switch (e.status) {
      ModerationStatus.approved => ('Vérifié', CaTheme.success),
      ModerationStatus.pending => ('En vérification', CaTheme.warning),
      ModerationStatus.rejected => ('Refusé', CaTheme.danger),
    };
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          CategoryArt(e.type, size: 46),
          const SizedBox(width: 12),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: Text(context.tr(e.type.label),
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                      color: color.withOpacity(.15),
                      borderRadius: BorderRadius.circular(20)),
                  child: Text(context.tr(label),
                      style: TextStyle(
                          fontSize: 11.5,
                          color: color,
                          fontWeight: FontWeight.w700)),
                ),
              ]),
              const SizedBox(height: 2),
              Text('${formatDate(e.date)} · ${formatKm(e.mileage)}',
                  style: TextStyle(color: context.muted, fontSize: 13)),
              if (showVin)
                Text('VIN ${e.vin}',
                    style: TextStyle(color: context.muted, fontSize: 12.5)),
              if ((e.garage ?? '').isNotEmpty || e.totalCost > 0)
                Text(
                    [
                      if ((e.garage ?? '').isNotEmpty) e.garage!,
                      if (e.totalCost > 0)
                        '\u2066${formatDa(e.totalCost)}\u2069',
                    ].join(' · '),
                    style: const TextStyle(fontSize: 13)),
              if ((e.notes ?? '').isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(e.notes!,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13)),
                ),
              const SizedBox(height: 4),
              Wrap(
                  spacing: 10,
                  runSpacing: 2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    VerificationBadge(e.verification),
                    if (e.parts.isNotEmpty)
                      _Meta(Icons.settings_suggest_outlined,
                          context.tr('{n} pièce(s)', {'n': e.parts.length})),
                    if (e.photoCount > 0)
                      _Meta(Icons.photo_outlined, '${e.photoCount}'),
                    if (e.videoCount > 0)
                      _Meta(Icons.videocam_outlined, '${e.videoCount}'),
                    if (e.hasInvoice)
                      _Meta(Icons.receipt_long,
                          context.tr('Justificatif joint (privé)')),
                  ]),
            ]),
          ),
          if (onDelete != null)
            IconButton(
                tooltip: context.tr('Supprimer'),
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline)),
        ]),
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Meta(this.icon, this.text);

  @override
  Widget build(BuildContext context) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 14, color: context.muted),
        const SizedBox(width: 3),
        Text(text, style: TextStyle(color: context.muted, fontSize: 12)),
      ]);
}

/// Badge « Direct » (pris dans l'app) / « Importé ».
class SourceBadge extends StatelessWidget {
  final bool live;
  const SourceBadge(this.live, {super.key});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: live ? CaTheme.success : const Color(0xFF6B7280),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(context.tr(live ? 'Direct' : 'Importé'),
            style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w700)),
      );
}

/// Miniature d'un média privé (chargée depuis le serveur avec le jeton).
class MediaThumb extends ConsumerWidget {
  final MediaItem m;
  final double size;
  const MediaThumb(this.m, {super.key, this.size = 92});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final child = m.video
        ? Container(
            color: const Color(0xFF1F2937),
            child: const Center(
                child: Icon(Icons.play_circle_fill,
                    color: Colors.white, size: 36)))
        : ref.watch(mediaBytesProvider(m.key)).when(
              data: (b) =>
                  Image.memory(b, fit: BoxFit.cover, gaplessPlayback: true),
              loading: () => Container(color: context.surfaceAlt),
              error: (_, __) => Container(
                  color: context.surfaceAlt,
                  child:
                      Icon(Icons.broken_image_outlined, color: context.muted)),
            );
    return GestureDetector(
      onTap: () => Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => MediaViewerScreen(m: m))),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: size,
          height: size,
          child: Stack(fit: StackFit.expand, children: [
            child,
            Positioned(left: 4, top: 4, child: SourceBadge(m.live)),
          ]),
        ),
      ),
    );
  }
}

/// Galerie d'une intervention, groupée par phase (avant / pendant / après).
class MediaGallery extends StatelessWidget {
  final List<MediaItem> media;
  const MediaGallery(this.media, {super.key});

  @override
  Widget build(BuildContext context) {
    if (media.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (final p in MediaPhase.values)
        if (media.any((m) => m.phase == p)) ...[
          Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 6),
            child: Text(context.tr(p.label),
                style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final m in media.where((m) => m.phase == p)) MediaThumb(m),
          ]),
        ],
    ]);
  }
}

/// Média en grand + ses métadonnées de preuve.
class MediaViewerScreen extends ConsumerWidget {
  final MediaItem m;
  const MediaViewerScreen({super.key, required this.m});

  Future<void> _openVideo(BuildContext context, WidgetRef ref) async {
    try {
      final bytes = await ref.read(mediaServiceProvider).download(m.key);
      final name = m.key.split('/').last;
      final mime = name.endsWith('.mov')
          ? 'video/quicktime'
          : name.endsWith('.3gp')
              ? 'video/3gpp'
              : 'video/mp4';
      await SafetyService().openMedia(bytes, name, mime);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(context.tr('Média indisponible pour le moment.'))));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Widget row(String k, String v) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
                width: 130,
                child: Text(context.tr(k),
                    style: TextStyle(color: context.muted))),
            Expanded(
                child: Text(v,
                    style: const TextStyle(fontWeight: FontWeight.w600))),
          ]),
        );
    return Scaffold(
      appBar: AppBar(title: Text(context.tr(m.category))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        AspectRatio(
          aspectRatio: 4 / 3,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: m.video
                ? Material(
                    color: const Color(0xFF111827),
                    child: InkWell(
                      onTap: () => _openVideo(context, ref),
                      child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.play_circle_fill,
                                color: Colors.white, size: 64),
                            const SizedBox(height: 8),
                            Text(context.tr('Lire la vidéo'),
                                style: const TextStyle(color: Colors.white)),
                          ]),
                    ),
                  )
                : ref.watch(mediaBytesProvider(m.key)).when(
                      data: (b) => InteractiveViewer(
                          child: Image.memory(b, fit: BoxFit.contain)),
                      loading: () =>
                          const Center(child: CircularProgressIndicator()),
                      error: (_, __) => Center(
                          child: Text(context
                              .tr('Média indisponible pour le moment.'))),
                    ),
          ),
        ),
        const SizedBox(height: 14),
        Row(children: [
          SourceBadge(m.live),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
                context.tr(m.live
                    ? "Pris en direct dans l'application"
                    : "Fichier importé : la date est celle du fichier, pas une prise en direct"),
                style: TextStyle(color: context.muted, fontSize: 12.5)),
          ),
        ]),
        const SizedBox(height: 10),
        row('Phase', context.tr(m.phase.label)),
        row('Date et heure', formatDateTime(m.capturedAt)),
        if (m.mileage != null) row('Kilométrage', formatKm(m.mileage!)),
        if (m.lat != null && m.lng != null)
          row('Position GPS',
              '${m.lat!.toStringAsFixed(5)}, ${m.lng!.toStringAsFixed(5)}'),
        if ((m.note ?? '').isNotEmpty) row('Commentaire', m.note!),
        row('Taille', '${(m.size / 1024 / 1024).toStringAsFixed(2)} Mo'),
        row('Empreinte SHA-256', m.sha256),
        const SizedBox(height: 8),
        Text(
            context.tr(
                "L'empreinte numérique change si le fichier est modifié : elle prouve que la photo ou la vidéo est l'originale."),
            style: TextStyle(color: context.muted, fontSize: 12)),
      ]),
    );
  }
}

/// Échéances du véhicule (contrôle technique, assurance, vignette) avec
/// jours restants. Vide → invitation à les ajouter dans la fiche.
class DeadlinesCard extends StatelessWidget {
  final VehicleCard? card;
  final VoidCallback onEdit;
  final DateTime? now;
  const DeadlinesCard(
      {super.key, required this.card, required this.onEdit, this.now});

  static IconData icon(DeadlineKind k) => switch (k) {
        DeadlineKind.ct => Icons.fact_check_outlined,
        DeadlineKind.insurance => Icons.shield_outlined,
        DeadlineKind.vignette => Icons.receipt_long_outlined,
      };

  @override
  Widget build(BuildContext context) {
    final list = deadlinesOf(card);
    final missing = DeadlineKind.values
        .where((k) => !list.any((d) => d.kind == k))
        .toList();
    Widget row(Deadline d) {
      final n = d.daysLeft(now);
      final color = n < 0
          ? CaTheme.danger
          : n <= 7
              ? CaTheme.danger
              : n <= 30
                  ? CaTheme.warning
                  : CaTheme.success;
      final status = n < 0
          ? context.tr('Expiré depuis {n} j', {'n': -n})
          : n == 0
              ? context.tr("Aujourd'hui")
              : context.tr('Dans {n} j', {'n': n});
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
                color: color.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(12)),
            child: Icon(icon(d.kind), color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(context.tr(d.kind.label),
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              Text(formatDate(d.date),
                  style: TextStyle(color: context.muted, fontSize: 12.5)),
            ]),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
                color: color.withValues(alpha: .14),
                borderRadius: BorderRadius.circular(20)),
            child: Text(status,
                style: TextStyle(
                    color: color, fontWeight: FontWeight.w800, fontSize: 12.5)),
          ),
        ]),
      );
    }

    return CaCard(
      key: const Key('deadlines-card'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.notifications_active_outlined,
              color: CaTheme.yellow),
          const SizedBox(width: 8),
          Expanded(
            child: Text(context.tr('Échéances et rappels'),
                style:
                    const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          ),
          TextButton(onPressed: onEdit, child: Text(context.tr('Modifier'))),
        ]),
        for (final d in list) row(d),
        if (missing.isNotEmpty) ...[
          const SizedBox(height: 4),
          InkWell(
            onTap: onEdit,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text(
                  context.tr('Ajoute la date : {what}', {
                    'what': missing.map((k) => context.tr(k.label)).join(', ')
                  }),
                  style: TextStyle(color: context.muted, fontSize: 13)),
            ),
          ),
        ],
      ]),
    );
  }
}

/// Statut du véhicule dans le carnet : gratuit, payé jusqu'au…, ou à payer.
class GarageStatusLine extends ConsumerWidget {
  final String vin;
  const GarageStatusLine({super.key, required this.vin});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final q = ref.watch(garageQuotaProvider).valueOrNull;
    if (q == null) return const SizedBox.shrink();
    final until = q.paidUntilFor(vin);
    final (IconData icon, Color color, String text, bool pay) = q.isPaid(vin)
        ? (
            Icons.verified_outlined,
            CaTheme.success,
            context.tr('Actif jusqu’au {date}', {'date': formatDate(until!)}),
            false
          )
        : q.isFree(vin)
            ? (
                Icons.hourglass_bottom,
                q.trialDaysLeft() <= 7 ? CaTheme.warning : CaTheme.success,
                context.tr('Essai gratuit : encore {n} jour(s)',
                    {'n': q.trialDaysLeft()}),
                q.trialDaysLeft() <= 7
              )
            : q.isPaid(vin)
                ? (
                    Icons.verified_outlined,
                    CaTheme.success,
                    context.tr(
                        'Actif jusqu’au {date}', {'date': formatDate(until!)}),
                    false
                  )
                : (
                    Icons.lock_clock_outlined,
                    CaTheme.danger,
                    until == null
                        ? context.tr(
                            q.trialUsed
                                ? 'Essai terminé · lecture seule · {price}/an'
                                : 'Non activé · {price}/an',
                            {'price': formatDa(kGaragePriceDa)})
                        : context.tr('Expiré le {date} · renouveler',
                            {'date': formatDate(until)}),
                    true
                  );
    final row = Row(children: [
      Icon(icon, size: 16, color: color),
      const SizedBox(width: 6),
      Flexible(
          child: Text(text,
              style: TextStyle(
                  color: color, fontSize: 12.5, fontWeight: FontWeight.w700))),
    ]);
    if (!pay) return row;
    return InkWell(
        key: const Key('garage-status-pay'),
        onTap: () async {
          if (await askGarageUpgrade(context, ref, vin)) {
            ref.invalidate(garageQuotaProvider);
          }
        },
        child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4), child: row));
  }
}
