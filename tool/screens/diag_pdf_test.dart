// Fiche PDF du diagnostic (relecture, hors CI) :
//   flutter test tool/screens/diag_pdf_test.dart
import 'dart:io';

import 'package:caraudit/diagnostic/diag_models.dart';
import 'package:caraudit/diagnostic/diag_pdf.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('fiche PDF fr + ar', () async {
    final rec = DiagRecord(
      id: '1',
      at: DateTime(2026, 12, 16),
      car: const DiagCar(make: 'Renault', model: 'Clio 4', year: 2016, engine: '1.5 dCi 90 ch', fuel: 'Diesel', km: 120000),
      symptoms: const ['stall', 'power_loss'],
      text: 'Le moteur coupe d’un coup après 20 minutes de route quand il fait chaud, puis redémarre après 10 minutes.',
      answers: const [DiagAnswer('Le moteur coupe-t-il plutôt à chaud ?', 'Oui, à chaud'), DiagAnswer('Le voyant moteur s’allume-t-il ?', 'Non')],
      result: const DiagResult(
        urgency: DiagUrgency.orange,
        urgencyText: 'Tu peux rouler sur de courtes distances, mais évite l’autoroute.',
        summary: 'Un moteur qui coupe à chaud et redémarre après refroidissement fait penser au capteur PMH ou à la pompe à carburant.',
        causes: [
          DiagCause('Capteur PMH (position vilebrequin)', 'high', 'Panne fréquente sur Clio 4 après 100 000 km.', 'Lecture des codes OBD, test à chaud.'),
          DiagCause('Pompe à carburant fatiguée', 'medium', 'Débit insuffisant à chaud.', 'Mesure de la pression d’essence.'),
        ],
        parts: [DiagPart('Capteur PMH', 3500, 7000), DiagPart('Pompe à carburant', 12000, 25000)],
        mechanicNotes: 'Calage moteur à chaud (après ~20 min), redémarrage après 5–10 min. Pistes : capteur PMH, pompe BP, relais. Lire codes OBD, pression rampe.',
      ),
      audioNotes: 'Ralenti stable, pas de raté audible. Léger sifflement possible de courroie (confiance faible).',
    );
    Directory('tool/screens/out/diag').createSync(recursive: true);
    for (final l in [AppLang.fr, AppLang.ar]) {
      final b = await DiagPdf.build(rec, lang: l);
      File('tool/screens/out/diag/fiche_${l.name}.pdf').writeAsBytesSync(b);
      expect(b.length, greaterThan(1000));
    }
  });
}
