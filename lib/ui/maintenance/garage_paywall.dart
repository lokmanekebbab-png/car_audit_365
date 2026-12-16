import 'package:caraudit/auth/auth_service.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/maintenance/maintenance_model.dart';
import 'package:caraudit/maintenance/maintenance_repository.dart';
import 'package:caraudit/report/offers.dart';
import 'package:caraudit/ui/payment/chargily_payment.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Véhicules couverts par un abonnement pour [vin] : lui, plus un autre
/// véhicule du carnet sans abonnement actif (2 au plus).
List<String> subscriptionVins(
    String vin, List<VehicleCard> vehicles, GarageQuota q,
    [DateTime? now]) {
  final others = [
    for (final v in vehicles)
      if (v.vin != vin && !q.isPaid(v.vin, now)) v.vin
  ];
  return [vin, ...others.take(kGarageVehiclesPerSub - 1)];
}

/// Le carnet demande un abonnement (essai fini ou 3e véhicule) : propose
/// 500 DA/an pour 2 véhicules. Renvoie true si le paiement est confirmé.
Future<bool> askGarageUpgrade(
    BuildContext context, WidgetRef ref, String vin) async {
  final uid = ref.read(authServiceProvider).currentUser?.uid;
  if (uid == null) return false;
  final repo = ref.read(garageRepositoryProvider);
  final q = await repo.quota(uid);
  final vehicles = await repo.vehicles(uid);
  if (!context.mounted) return false;
  final vins = subscriptionVins(vin, vehicles, q);
  String name(String v) {
    for (final c in vehicles) {
      if (c.vin == v) return c.title;
    }
    return 'VIN $v';
  }

  final trialOver = q.trialUsed && !q.trialActive();
  final go = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      icon: const Icon(Icons.garage_outlined, size: 44),
      title: Text(c.tr(trialOver ? 'Essai gratuit terminé' : 'Carnet complet')),
      content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(c.tr(
                'Abonnement carnet : {price} par an pour {n} véhicules. Ton historique reste visible ; l\'abonnement permet de continuer à ajouter interventions, contrôles et rappels. Le suivi des pleins reste gratuit.',
                {
                  'price': formatDa(kGaragePriceDa),
                  'n': kGarageVehiclesPerSub
                })),
            const SizedBox(height: 10),
            Text(c.tr('Véhicules inclus :'),
                style: const TextStyle(fontWeight: FontWeight.w700)),
            for (final v in vins)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(children: [
                  const Icon(Icons.check_circle, size: 18),
                  const SizedBox(width: 6),
                  Expanded(child: Text(name(v))),
                ]),
              ),
          ]),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(c.tr('Plus tard'))),
        FilledButton(
            key: const Key('garage-pay'),
            onPressed: () => Navigator.pop(c, true),
            child: Text(
                c.tr('Payer {price}', {'price': formatDa(kGaragePriceDa)}))),
      ],
    ),
  );
  if (go != true || !context.mounted) return false;
  final ok = await payGarageVehicle(context, ref, vins);
  ref.invalidate(garageQuotaProvider);
  return ok;
}
