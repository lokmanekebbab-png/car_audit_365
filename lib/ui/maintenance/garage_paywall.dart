import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/maintenance/maintenance_repository.dart';
import 'package:caraudit/report/offers.dart';
import 'package:caraudit/ui/payment/chargily_payment.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Le carnet est plein (2 véhicules gratuits) : propose de payer 500 DA/an
/// pour [vin]. Renvoie true si le paiement est confirmé par le serveur.
Future<bool> askGarageUpgrade(
    BuildContext context, WidgetRef ref, String vin) async {
  final go = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      icon: const Icon(Icons.garage_outlined, size: 44),
      title: Text(c.tr('Carnet complet')),
      content: Text(c.tr(
          'Le carnet d’entretien est gratuit pour {n} véhicules. Pour ajouter ce véhicule : {price} par an. Tu peux aussi supprimer un véhicule pour libérer une place.',
          {'n': kGarageFreeVehicles, 'price': formatDa(kGaragePriceDa)})),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(c.tr('Annuler'))),
        FilledButton(
            key: const Key('garage-pay'),
            onPressed: () => Navigator.pop(c, true),
            child: Text(
                c.tr('Payer {price}', {'price': formatDa(kGaragePriceDa)}))),
      ],
    ),
  );
  if (go != true || !context.mounted) return false;
  final ok = await payGarageVehicle(context, ref, vin);
  ref.invalidate(garageQuotaProvider);
  return ok;
}
