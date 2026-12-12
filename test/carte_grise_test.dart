import 'package:caraudit/helpers/brand_aliases.dart';
import 'package:caraudit/helpers/carte_grise_ocr.dart';
import 'package:flutter_test/flutter_test.dart';

// Texte OCR fictif au format d'une carte grise algérienne (aucune donnée réelle).
const _card = '''
DZ WILAYA DE ORAN
00123-115-31
NUMERO D'IMMATRICULATION
DATE 03/05/2019 QUITTANCE 800 DA
M TESTEUR
PRENOM FICTIF
01/01/1990
PROFESSION
ADRESSE 12 RUE IMAGINAIRE
COMMUNE
VF1LM1B0H4
2345678ANS LA SERIE DU TYPE
C4C2HM
TYPE
007
005
00000
00123-115-31
00123-115-31
PRECEDENT NUMERO
2015
ANNEE DE PREMIERE MISE EN CIRCULATION
''';

void main() {
  final now = DateTime(2026, 12, 12);

  test('carte grise : VIN recollé sur 2 lignes, plaque, année', () {
    final d = parseCarteGrise(_card, now: now);
    expect(d.vin, 'VF1LM1B0H42345678');
    expect(d.plate, '00123-115-31');
    expect(d.firstYear, 2015);
    expect(d.firstRegistration, DateTime(2015, 1, 1));
  });

  test('carte grise : ignore la date de naissance et la date de délivrance',
      () {
    final d =
        parseCarteGrise('DATE 03/05/2019\n01/01/1990\n00123-108-31', now: now);
    // Pas d'année seule : on prend l'année codée dans la plaque (108 → 2008).
    expect(d.firstYear, 2008);
    expect(d.vin, isNull);
  });

  test('carte grise : VIN sur une seule ligne, O lu à la place de 0', () {
    final d = parseCarteGrise('VF1LM1BOH42345678\n2010', now: now);
    expect(d.vin, 'VF1LM1B0H42345678');
    expect(d.firstYear, 2010);
  });

  test('carte grise : texte sans rapport → rien', () {
    expect(
        parseCarteGrise('BONJOUR\nIMMATRICULATION', now: now).isEmpty, isTrue);
  });

  test('carte grise : marque et énergie lues en arabe', () {
    final d =
        parseCarteGrise(_card, arabic: 'الصنف\nنيسان\nالطاقة\nبنزين', now: now);
    expect(d.make, 'Nissan');
    expect(d.fuel, 'Essence');
    expect(findMake('رونو'), 'Renault');
    expect(findMake('هيونداي'), 'Hyundai');
    expect(findMake('مرسيدس بنز'), 'Mercedes-Benz');
    expect(findMake('فولكس فاغن'), 'Volkswagen');
    expect(findMake('بيجو'), 'Peugeot');
    expect(findMake('سيتروان'), 'Citroën');
    expect(findMake('PEUGEOT'), 'Peugeot');
    expect(findMake('شيفروليه'), 'Chevrolet');
    expect(findMake('غاز'), isNull); // énergie, pas la marque GAZ
    expect(findFuel('ديزل'), 'Diesel');
    expect(findFuel('مازوت'), 'Diesel');
    expect(findFuel('بنزين / غاز'), 'GPL');
    expect(findFuel('بنزين'), 'Essence');
  });

  test('chaque marque du catalogue est reconnue par son nom', () {
    for (final m in kMakeAliases.keys.where((m) => m != 'GAZ')) {
      expect(findMake(m), m, reason: m);
    }
  });
}
