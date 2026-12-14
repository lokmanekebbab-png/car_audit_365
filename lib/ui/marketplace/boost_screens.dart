// Boost : mise en avant payante d'un Reel, d'une annonce voiture ou d'une
// pièce. Prix choisis par Luka (2026-12-13), identiques au serveur.

import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/marketplace/pro_cloud.dart';
import 'package:caraudit/report/car_report.dart';
import 'package:caraudit/report/offers.dart';
import 'package:caraudit/ui/payment/chargily_payment.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum BoostTarget { reel, car, part }

class BoostPlan {
  final int days;
  final int price; // DA
  const BoostPlan(this.days, this.price);

  int priceFor({required bool pro}) =>
      pro ? (price * (100 - kBoostProDiscount) / 100).round() : price;

  String label(BuildContext context) => days == 1
      ? context.tr('24 heures')
      : context.tr('{n} jours', {'n': days});
}

const kBoostPlans = [
  BoostPlan(1, 200),
  BoostPlan(3, 500),
  BoostPlan(7, 1000),
  BoostPlan(30, 3000),
];
const kBoostProDiscount = 20; // %

bool isBoosted(DateTime? until) => until?.isAfter(DateTime.now()) ?? false;

/// Petite étiquette « Sponsorisé ».
class SponsoredTag extends StatelessWidget {
  final bool dark;
  const SponsoredTag({super.key, this.dark = false});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
            color: CaTheme.yellow, borderRadius: BorderRadius.circular(6)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.bolt, size: 14, color: CaTheme.ink),
          const SizedBox(width: 2),
          Text(context.tr('Sponsorisé'),
              style: const TextStyle(
                  color: CaTheme.ink,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800)),
        ]),
      );
}

/// Bouton « Booster » (ou « Boosté jusqu'au … · Prolonger »).
class BoostButton extends ConsumerWidget {
  final BoostTarget target;
  final String id;
  final String title;
  final DateTime? until;
  const BoostButton(
      {super.key,
      required this.target,
      required this.id,
      required this.title,
      this.until});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final on = isBoosted(until);
    void open() => showBoostSheet(context, ref,
        target: target, id: id, title: title, until: until);
    if (!on) {
      return OutlinedButton.icon(
        key: Key('boost-$id'),
        onPressed: open,
        icon: const Icon(Icons.bolt),
        label: Text(context.tr('Booster pour plus de visibilité')),
      );
    }
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
      decoration: BoxDecoration(
          color: CaTheme.yellow.withValues(alpha: .18),
          borderRadius: BorderRadius.circular(12)),
      child: Row(children: [
        const Icon(Icons.bolt, size: 20),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
              context.tr('Boosté jusqu\'au {date}',
                  {'date': formatDateTime(until!.toLocal())}),
              style: const TextStyle(fontWeight: FontWeight.w600)),
        ),
        TextButton(
            key: Key('boost-$id'),
            onPressed: open,
            child: Text(context.tr('Prolonger'))),
      ]),
    );
  }
}

/// Choix de la durée puis paiement Chargily.
Future<void> showBoostSheet(BuildContext context, WidgetRef ref,
    {required BoostTarget target,
    required String id,
    required String title,
    DateTime? until}) async {
  final pro = ref.read(proActiveProvider);
  final plan = await showModalBottomSheet<BoostPlan>(
    context: context,
    isScrollControlled: true,
    builder: (_) => BoostSheet(target: target, pro: pro, until: until),
  );
  if (plan == null || !context.mounted) return;
  final price = plan.priceFor(pro: pro);
  final pay = await payOnServer(context, ref,
      summary:
          '${context.tr('Boost')} · ${plan.label(context)} · ${formatDa(price)}',
      checkout: (api, method, locale) => api.boostCheckout(
          target: target.name,
          id: id,
          days: plan.days,
          method: method,
          locale: locale));
  if (pay == null || !pay.paid || !context.mounted) return;
  final e = pay.expiresAt;
  await showPaymentResult(
      context,
      true,
      context.tr('Ta publication est boostée jusqu\'au {date}.',
          {'date': e == null ? '—' : formatDateTime(e.toLocal())}));
}

class BoostSheet extends StatefulWidget {
  final BoostTarget target;
  final bool pro;
  final DateTime? until;
  const BoostSheet(
      {super.key, required this.target, required this.pro, this.until});

  @override
  State<BoostSheet> createState() => _BoostSheetState();
}

class _BoostSheetState extends State<BoostSheet> {
  BoostPlan _plan = kBoostPlans[2];

  @override
  Widget build(BuildContext context) {
    final where = switch (widget.target) {
      BoostTarget.reel => 'Ton Reel passe en premier dans le fil des Reels.',
      BoostTarget.car =>
        'Ton annonce passe en tête des résultats et de l\'accueil Marketplace.',
      BoostTarget.part =>
        'Ta pièce passe en tête de la liste des pièces et accessoires.',
    };
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        child: SingleChildScrollView(child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                const Icon(Icons.bolt, size: 28),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(context.tr('Booster ma publication'),
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.w800)),
                ),
              ]),
              const SizedBox(height: 6),
              Text(context.tr(where), style: TextStyle(color: context.muted)),
              const SizedBox(height: 4),
              Text(
                  context.tr(
                      'Badge « Sponsorisé », plus de vues, plus de contacts.'),
                  style: TextStyle(color: context.muted)),
              if (isBoosted(widget.until)) ...[
                const SizedBox(height: 6),
                Text(
                    context.tr(
                        'Déjà boostée : la durée choisie s\'ajoute à la fin du boost en cours.'),
                    style: const TextStyle(fontWeight: FontWeight.w600)),
              ],
              const SizedBox(height: 14),
              for (final p in kBoostPlans)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _PlanTile(
                    plan: p,
                    pro: widget.pro,
                    selected: p == _plan,
                    best: p.days == 7,
                    onTap: () => setState(() => _plan = p),
                  ),
                ),
              if (widget.pro)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                      context.tr('Remise professionnelle de {n} % appliquée.',
                          {'n': kBoostProDiscount}),
                      style: const TextStyle(
                          color: Color(0xFF2E7D32),
                          fontWeight: FontWeight.w600)),
                )
              else
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                      context.tr(
                          'Professionnel abonné ? -{n} % sur tous les boosts.',
                          {'n': kBoostProDiscount}),
                      style: TextStyle(color: context.muted, fontSize: 13)),
                ),
              FilledButton(
                key: const Key('boost-pay'),
                onPressed: () => Navigator.pop(context, _plan),
                child: Text(
                    '${context.tr('Payer')} ${formatDa(_plan.priceFor(pro: widget.pro))}'),
              ),
              const SizedBox(height: 6),
              Text(
                  context.tr(
                      'Paiement sécurisé Edahabia ou CIB. Le boost démarre dès la confirmation du paiement.'),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: context.muted, fontSize: 12)),
            ])),
      ),
    );
  }
}

class _PlanTile extends StatelessWidget {
  final BoostPlan plan;
  final bool pro, selected, best;
  final VoidCallback onTap;
  const _PlanTile(
      {required this.plan,
      required this.pro,
      required this.selected,
      required this.best,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    final price = plan.priceFor(pro: pro);
    final perDay = (price / plan.days).round();
    return InkWell(
      key: Key('boost-plan-${plan.days}'),
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
              color: selected ? CaTheme.yellow : Theme.of(context).dividerColor,
              width: selected ? 2.5 : 1),
          color: selected ? CaTheme.yellow.withValues(alpha: .12) : null,
        ),
        child: Row(children: [
          Icon(selected ? Icons.radio_button_checked : Icons.radio_button_off),
          const SizedBox(width: 10),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Flexible(
                  child: Text(plan.label(context),
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 16)),
                ),
                if (best) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                        color: CaTheme.ink,
                        borderRadius: BorderRadius.circular(5)),
                    child: Text(context.tr('Populaire'),
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700)),
                  ),
                ],
              ]),
              Text(context.tr('{p} / jour', {'p': formatDa(perDay)}),
                  style: TextStyle(color: context.muted, fontSize: 12.5)),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(formatDa(price),
                style: CaTheme.mono(size: 16, weight: FontWeight.w700)),
            if (pro)
              Text(formatDa(plan.price),
                  style: TextStyle(
                      color: context.muted,
                      fontSize: 12,
                      decoration: TextDecoration.lineThrough)),
          ]),
        ]),
      ),
    );
  }
}
