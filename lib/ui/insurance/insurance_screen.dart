import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/report/car_report.dart';
import 'package:caraudit/safety/safety_service.dart';
import 'package:caraudit/ui/widgets/ca_widgets.dart';
import 'package:flutter/material.dart';

/// Ce que le site officiel de la compagnie permet en ligne (vérifié le
/// 12/12/2026 sur leurs pages auto).
enum OnlineLevel { payment, quote, agency }

class Insurer {
  final String short;
  final String name;
  final Color color;
  final String site;
  final String autoPage;
  final String? quoteUrl;
  final OnlineLevel level;
  const Insurer(this.short, this.name, this.color, this.site, this.autoPage,
      {this.quoteUrl, required this.level});
}

/// Compagnies d'assurance automobile en Algérie (liens officiels).
const kInsurers = [
  Insurer('SAA', "Société Nationale d'Assurance", Color(0xFF0B6E3A),
      'https://www.saa.dz/', 'https://www.saa.dz/fr/offer/auto',
      quoteUrl: 'https://www.saa.dz/fr/offer/auto', level: OnlineLevel.payment),
  Insurer(
      'CAAT',
      'Compagnie Algérienne des Assurances',
      Color(0xFF1D4E89),
      'https://www.caat.dz/',
      'https://www.caat.dz/index.php/fr/entreprise.html',
      level: OnlineLevel.agency),
  Insurer(
      'CAAR',
      "Compagnie Algérienne d'Assurances et de Réassurances",
      Color(0xFF8C1C13),
      'https://caar.dz/',
      'https://caar.dz/assurance-automobile/',
      level: OnlineLevel.agency),
  Insurer('CASH', 'CASH Assurances', Color(0xFF0E7490),
      'https://cash-assurances.dz/', 'https://cash-assurances.dz/notre-reseau',
      level: OnlineLevel.agency),
  Insurer(
      'CIAR',
      "Compagnie Internationale d'Assurance et de Réassurance",
      Color(0xFF6D28D9),
      'https://www.laciar.com/',
      'https://www.laciar.com/nos-produits/assurance-particuliers/assurance-automobile-ciarati',
      level: OnlineLevel.agency),
  Insurer(
      'AXA',
      'AXA Assurances Algérie',
      Color(0xFF00008F),
      'https://www.axa.dz/',
      'https://www.axa.dz/particuliers/assurance-automobile/',
      quoteUrl: 'https://services.axa.dz/auto',
      level: OnlineLevel.quote),
  Insurer('GAM', 'GAM Assurances', Color(0xFFB45309), 'https://gam.dz/',
      'https://gam.dz/particuliers/automobile/',
      quoteUrl: 'https://gam.dz/demandez-votre-devis-automobile/',
      level: OnlineLevel.quote),
  Insurer(
      'SALAMA',
      'Salama Assurances Algérie',
      Color(0xFF047857),
      'https://salama-assurances.dz/',
      'https://salama-assurances.dz/particuliers/multirisque-auto/',
      quoteUrl: 'https://salama-assurances.dz/devis/',
      level: OnlineLevel.quote),
];

/// Assurance auto : devis et paiement sur le site officiel de chaque
/// compagnie (pas encore de paiement direct dans CarAudit365).
class InsuranceScreen extends StatelessWidget {
  const InsuranceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const safety = SafetyService();
    Future<void> open(String url) async {
      final ok = await safety.openUrl(url);
      if (!ok && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(context
                .tr('Aucune application disponible pour cette action.'))));
      }
    }

    final sorted = [...kInsurers]
      ..sort((a, b) => a.level.index.compareTo(b.level.index));
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Assurance auto'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Callout(
            level: ReportLevel.unknown,
            title: context.tr('Devis et paiement sur le site officiel'),
            body: context.tr(
                "Choisis ta compagnie : le bouton ouvre sa page officielle. Le paiement direct dans CarAudit365 arrivera avec nos partenariats assureurs."),
          ),
          const SizedBox(height: 14),
          for (final i in sorted) ...[
            CaCard(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Container(
                        width: 52,
                        height: 52,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                            color: i.color,
                            borderRadius: BorderRadius.circular(12)),
                        child: Text(i.short,
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: i.short.length > 4 ? 11 : 15)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(i.short,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 16)),
                              Text(context.tr(i.name),
                                  style: TextStyle(
                                      color: context.muted, fontSize: 12.5)),
                            ]),
                      ),
                    ]),
                    const SizedBox(height: 10),
                    _LevelBadge(i.level),
                    const SizedBox(height: 10),
                    Row(children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          key: Key('ins-${i.short}'),
                          onPressed: () => open(i.quoteUrl ?? i.autoPage),
                          icon: Icon(i.level == OnlineLevel.payment
                              ? Icons.payments_outlined
                              : i.level == OnlineLevel.quote
                                  ? Icons.request_quote_outlined
                                  : Icons.open_in_new),
                          label: Text(context.tr(switch (i.level) {
                            OnlineLevel.payment => 'Devis et paiement',
                            OnlineLevel.quote => 'Demander un devis',
                            OnlineLevel.agency => 'Voir l\'offre auto',
                          })),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.outlined(
                        tooltip: context.tr('Site officiel'),
                        onPressed: () => open(i.site),
                        icon: const Icon(Icons.language),
                      ),
                    ]),
                  ]),
            ),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 6),
          Text(
              context.tr(
                  "CarAudit365 n'est pas intermédiaire d'assurance : le contrat et le paiement se font directement avec la compagnie."),
              textAlign: TextAlign.center,
              style: TextStyle(color: context.muted, fontSize: 12)),
        ],
      ),
    );
  }
}

class _LevelBadge extends StatelessWidget {
  final OnlineLevel level;
  const _LevelBadge(this.level);

  @override
  Widget build(BuildContext context) {
    final (String t, Color c, IconData i) = switch (level) {
      OnlineLevel.payment => (
          'Devis et paiement en ligne',
          CaTheme.success,
          Icons.check_circle
        ),
      OnlineLevel.quote => (
          'Devis en ligne, paiement en agence',
          CaTheme.warning,
          Icons.schedule
        ),
      OnlineLevel.agency => (
          'Souscription en agence',
          CaTheme.danger,
          Icons.storefront
        ),
    };
    return Row(children: [
      Icon(i, size: 16, color: c),
      const SizedBox(width: 6),
      Flexible(
        child: Text(context.tr(t),
            style: TextStyle(
                fontSize: 12.5, color: c, fontWeight: FontWeight.w600)),
      ),
    ]);
  }
}
