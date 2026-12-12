import 'package:caraudit/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Conditions d'utilisation / Politique de confidentialité.
///
/// TEXTE PROVISOIRE : à remplacer par le texte juridique validé de
/// CarAudit365 avant la mise en ligne.
class LegalScreen extends StatelessWidget {
  final bool terms;
  const LegalScreen({super.key, required this.terms});

  @override
  Widget build(BuildContext context) {
    final sections = terms ? _terms : _privacy;
    return Scaffold(
      appBar: AppBar(
          title: Text(context.tr(terms
              ? "Conditions d'utilisation"
              : 'Politique de confidentialité'))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          for (final (t, b) in sections) ...[
            Text(t,
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text(b, style: const TextStyle(height: 1.5)),
            const SizedBox(height: 20),
          ],
        ],
      ),
    );
  }

  static const _terms = [
    (
      '1. Objet',
      "CarAudit365 fournit des rapports d'historique de véhicules à partir du numéro VIN, en rassemblant des données issues de bases de données tierces."
    ),
    (
      '2. Achat de rapports',
      'Les rapports sont achetés à l’unité ou par lot et payés par carte CIB ou Edahabia via Chargily Pay. Un rapport acheté est à utiliser dans les 6 mois.'
    ),
    (
      '3. Fiabilité des informations',
      'Les informations proviennent de diverses sources légales et ne sont pas garanties à 100 %. Elles constituent une aide à la décision.'
    ),
    (
      '4. Contact',
      'Pour toute question ou réclamation, utilisez la rubrique « Contacte-nous » de l’application.'
    ),
  ];

  static const _privacy = [
    (
      '1. Données collectées',
      "Nous traitons les numéros VIN saisis, l'historique de vos achats et les informations nécessaires au paiement (traitées par Chargily Pay)."
    ),
    (
      '2. Utilisation',
      'Ces données servent uniquement à générer vos rapports, à gérer vos achats et à répondre à vos demandes.'
    ),
    (
      '3. Conservation',
      'Vos rapports et factures sont conservés sur votre téléphone. Les données de paiement ne sont jamais stockées par CarAudit365.'
    ),
    (
      '4. Vos droits',
      'Vous pouvez demander l’accès ou la suppression de vos données via la rubrique « Contacte-nous ».'
    ),
  ];
}
