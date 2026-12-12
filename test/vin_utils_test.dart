import 'package:flutter/services.dart';
import 'package:caraudit/helpers/dz_plate.dart';
import 'package:caraudit/helpers/vin_utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('VinUtils', () {
    test('normalise la saisie', () {
      expect(VinUtils.normalize(' vf15r440-ajd183459 '), 'VF15R440AJD183459');
      // I, O, Q n'existent pas dans un VIN : corrigés en 1, 0, 0.
      expect(VinUtils.normalize('1HGCM82633AOO4352'), '1HGCM82633A004352');
    });

    test('valide la longueur et les caractères', () {
      expect(VinUtils.validate(''), isNotNull);
      expect(VinUtils.validate('VF15R440AJD18345'), contains('17'));
      expect(VinUtils.validate('VF15R440AJD18345#'), isNotNull);
      expect(VinUtils.validate('VF15R440AJD183459'), isNull);
    });

    test('chiffre de contrôle (VIN de référence)', () {
      expect(VinUtils.hasValidCheckDigit('1HGCM82633A004352'), isTrue);
      expect(VinUtils.computeCheckDigit('1M8GDM9AXKP042788'), 'X');
      expect(VinUtils.hasValidCheckDigit('1HGCM82643A004352'), isFalse);
    });

    test('constructeur d\'après le WMI', () {
      expect(VinUtils.manufacturerFromWmi('VF15R440AJD183459'), 'Renault');
      expect(VinUtils.manufacturerFromWmi('VF37A9HKCF3554228'), 'Peugeot');
      expect(VinUtils.manufacturerFromWmi('UU14SDAP452363381'), 'Dacia');
      expect(VinUtils.regionOf('VF15R440AJD183459'), 'Europe');
    });

    test('année modèle', () {
      final now = DateTime(2026, 12, 11);
      expect(VinUtils.probableModelYear('1HGCM82633A004352', now: now), 2003);
      expect(VinUtils.probableModelYear('1M8GDM9AXKP042788', now: now), 1989);
      expect(VinUtils.possibleModelYears('VF15R440AJD183459', now: now),
          [2018, 1988]);
    });

    test('décodage hors ligne d\'un VIN européen', () {
      final r = VinUtils.decodeOffline('VF15R440AJD183459');
      expect(r.make, 'Renault');
      expect(r.modelYear, isNull); // non fiable hors Amérique du Nord
      expect(r.warning, isNull);
    });
  });

  group('DzPlate', () {
    final now = DateTime(2026, 12, 11);

    test('analyse une plaque complète', () {
      final p = DzPlate.tryParse('01750-108-25', now: now)!;
      expect(p.serial, '01750');
      expect(p.category, 1);
      expect(p.year, 2008);
      expect(p.wilayaCode, 25);
      expect(p.wilayaName, 'Constantine');
      expect(p.formatted, '01750-108-25');
    });

    test('accepte les espaces et les années 1900', () {
      final p = DzPlate.tryParse('12345 198 16', now: now)!;
      expect(p.year, 1998);
      expect(p.wilayaName, 'Alger');
    });

    test('reconstruit la plaque depuis les trois champs', () {
      final p = DzPlate.fromParts(
          serial: '01750', categoryAndYear: '108', wilaya: '25', now: now);
      expect(p?.formatted, '01750-108-25');
      final padded = DzPlate.fromParts(
          serial: '00318', categoryAndYear: '315', wilaya: '5', now: now);
      expect(padded?.formatted, '00318-315-05');
    });

    test('rejette les plaques invalides', () {
      expect(DzPlate.tryParse('ABC-108-25'), isNull);
      expect(DzPlate.tryParse('01750-108-99'), isNull);
      expect(DzPlate.validateWilaya('0'), isNotNull);
      expect(DzPlate.validateCategoryYear('12'), isNotNull);
    });
  });

  test('saisie VIN : 17 caractères ISO 3779 maximum, sans I/O/Q', () {
    final f = VinInputFormatter();
    String type(String t) => f
        .formatEditUpdate(TextEditingValue.empty, TextEditingValue(text: t))
        .text;
    expect(type('uudjr3827ckfokdkfkdllllll'), 'UUDJR3827CKFKDKFK');
    expect(type('vf1-5r 440'), 'VF15R440');
    expect(type('IOQ'), '');
    expect(VinUtils.validate('UUDJR3827CKF'), isNotNull);
  });
}
