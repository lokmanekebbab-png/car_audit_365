import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/maintenance/maintenance_model.dart';
import 'package:caraudit/report/car_report.dart';
import 'package:flutter/material.dart';

IconData maintenanceIcon(MaintenanceType t) => switch (t) {
      MaintenanceType.oil => Icons.oil_barrel_outlined,
      MaintenanceType.brakes => Icons.album_outlined,
      MaintenanceType.tires => Icons.trip_origin,
      MaintenanceType.timing => Icons.settings_outlined,
      MaintenanceType.battery => Icons.battery_charging_full,
      MaintenanceType.service => Icons.build_outlined,
      MaintenanceType.inspection => Icons.fact_check_outlined,
      MaintenanceType.body => Icons.format_paint_outlined,
      MaintenanceType.repair => Icons.car_repair,
      MaintenanceType.accident => Icons.car_crash_outlined,
      MaintenanceType.theft => Icons.no_crash_outlined,
      MaintenanceType.other => Icons.more_horiz,
    };

/// Une intervention du carnet, avec son état de vérification.
class MaintenanceTile extends StatelessWidget {
  final MaintenanceEntry e;
  final bool showVin;
  final VoidCallback? onDelete;
  const MaintenanceTile(this.e, {super.key, this.showVin = false, this.onDelete});

  @override
  Widget build(BuildContext context) {
    final (String label, Color color) = switch (e.status) {
      ModerationStatus.approved => ('Vérifié', CaTheme.success),
      ModerationStatus.pending => ('En vérification', CaTheme.warning),
      ModerationStatus.rejected => ('Refusé', CaTheme.danger),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        CircleAvatar(
          radius: 20,
          backgroundColor: CaTheme.yellow.withOpacity(.3),
          child: Icon(maintenanceIcon(e.type), color: context.cs.onSurface, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: Text(context.tr(e.type.label),
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                    color: color.withOpacity(.15),
                    borderRadius: BorderRadius.circular(20)),
                child: Text(context.tr(label),
                    style: TextStyle(
                        fontSize: 11.5, color: color, fontWeight: FontWeight.w700)),
              ),
            ]),
            const SizedBox(height: 2),
            Text('${formatDate(e.date)} · ${formatKm(e.mileage)}',
                style: TextStyle(color: context.muted, fontSize: 13)),
            if (showVin)
              Text('VIN ${e.vin}',
                  style: TextStyle(color: context.muted, fontSize: 12.5)),
            if ((e.garage ?? '').isNotEmpty || e.cost != null)
              Text(
                  [
                    if ((e.garage ?? '').isNotEmpty) e.garage!,
                    if (e.cost != null) '\u2066${e.cost} DA\u2069',
                  ].join(' · '),
                  style: const TextStyle(fontSize: 13)),
            if ((e.notes ?? '').isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(e.notes!, style: const TextStyle(fontSize: 13)),
              ),
            if (e.hasInvoice)
              Row(children: [
                Icon(Icons.receipt_long, size: 14, color: context.muted),
                const SizedBox(width: 4),
                Text(context.tr('Justificatif joint (privé)'),
                    style: TextStyle(color: context.muted, fontSize: 12)),
              ]),
          ]),
        ),
        if (onDelete != null)
          IconButton(
              tooltip: context.tr('Supprimer'),
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline)),
      ]),
    );
  }
}
