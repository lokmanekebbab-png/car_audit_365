import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/report/offers.dart';
import 'package:caraudit/ui/payment/chargily_payment.dart';
import 'package:caraudit/ui/widgets/ca_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// « Acheter des rapports » : choix de l'offre puis paiement Chargily.
/// Se ferme avec true quand un paiement est confirmé.
class OffersScreen extends ConsumerStatefulWidget {
  const OffersScreen({super.key});

  @override
  ConsumerState<OffersScreen> createState() => _OffersScreenState();
}

class _OffersScreenState extends ConsumerState<OffersScreen> {
  int _selected = 0;

  Future<void> _buy() async {
    final ok =
        await payOfferWithChargily(context, ref, kReportOffers[_selected]);
    if (ok && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final offer = kReportOffers[_selected];
    return Scaffold(
      appBar: AppBar(title: const CaLogoTitle()),
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          Container(
            color: CaTheme.yellow.withOpacity(context.isDark ? .12 : .22),
            padding: const EdgeInsets.fromLTRB(16, 22, 16, 24),
            child: Column(children: [
              Text(
                  context.tr(
                      'Ta prochaine voiture mérite un historique sans mauvaise surprise'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.w700, height: 1.25)),
              const SizedBox(height: 18),
              CaCard(
                padding: const EdgeInsets.all(14),
                child: Column(children: [
                  _OfferTile(
                    offer: kReportOffers[0],
                    selected: _selected == 0,
                    onTap: () => setState(() => _selected = 0),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(context.tr('PLUS TU VÉRIFIES, MOINS TU PAIES'),
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: context.muted)),
                  ),
                  for (var i = 1; i < kReportOffers.length; i++) ...[
                    _OfferTile(
                      offer: kReportOffers[i],
                      selected: _selected == i,
                      onTap: () => setState(() => _selected = i),
                    ),
                    const SizedBox(height: 12),
                  ],
                  const SizedBox(height: 4),
                  for (final t in [
                    'Rapport complet, à utiliser dans les 6 mois',
                    'Kilométrage, dommages, vol, rappels et caractéristiques',
                    'Rapport PDF téléchargeable et partageable',
                  ])
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.check,
                                color: CaTheme.success, size: 20),
                            const SizedBox(width: 10),
                            Expanded(child: Text(context.tr(t))),
                          ]),
                    ),
                ]),
              ),
            ]),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: ElevatedButton(
            onPressed: _buy,
            child: Text(context.tr(
                offer.reports == 1
                    ? 'Acheter 1 rapport · {p}'
                    : 'Acheter {n} rapports · {p}',
                {'n': offer.reports, 'p': formatDa(offer.totalPrice)})),
          ),
        ),
      ),
    );
  }
}

class _OfferTile extends StatelessWidget {
  final ReportOffer offer;
  final bool selected;
  final VoidCallback onTap;
  const _OfferTile(
      {required this.offer, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final border = selected ? CaTheme.yellow : context.cs.outline;
    final tile = InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.fromLTRB(8, 12, 14, 12),
        decoration: BoxDecoration(
          border: Border.all(color: border, width: selected ? 2 : 1),
          borderRadius: offer.popular
              ? const BorderRadius.vertical(bottom: Radius.circular(10))
              : BorderRadius.circular(10),
        ),
        child: Row(children: [
          Radio<bool>(
            value: true,
            groupValue: selected,
            activeColor: context.cs.onSurface,
            onChanged: (_) => onTap(),
          ),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                  context.tr(
                      offer.reports == 1
                          ? 'Vérifier 1 voiture'
                          : 'Vérifier {n} voitures',
                      {'n': offer.reports}),
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              if (offer.fullPrice == null)
                Text(context.tr('Prix total'),
                    style: TextStyle(color: context.muted))
              else
                Text.rich(TextSpan(
                    style: TextStyle(color: context.muted, fontSize: 12.5),
                    children: [
                      TextSpan(
                          text:
                              '${context.tr('Total')} : ${formatDa(offer.totalPrice)} '),
                      TextSpan(
                          text: formatDa(offer.fullPrice!),
                          style: const TextStyle(
                              color: CaTheme.danger,
                              decoration: TextDecoration.lineThrough)),
                    ])),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            if (offer.discountPercent != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                    color: CaTheme.danger,
                    borderRadius: BorderRadius.circular(4)),
                child: Text('-${offer.discountPercent}%',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700)),
              ),
            Text(formatDa(offer.pricePerReport),
                style:
                    const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
            Text(context.tr('/ rapport'),
                style: TextStyle(color: context.muted, fontSize: 12)),
          ]),
        ]),
      ),
    );
    if (!offer.popular) return tile;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: const BoxDecoration(
          color: CaTheme.yellow,
          borderRadius: BorderRadius.vertical(top: Radius.circular(10)),
        ),
        child: Text(context.tr('Le plus populaire'),
            textAlign: TextAlign.center,
            style: const TextStyle(
                color: CaTheme.ink, fontWeight: FontWeight.w700)),
      ),
      tile,
    ]);
  }
}
