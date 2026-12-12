import 'package:caraudit/api/vehicle/regcheck_service.dart';
import 'package:caraudit/helpers/vin_ocr.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('OCR : VIN de carte grise retrouvé malgré O/I', () {
    const text = 'CERTIFICAT D IMMATRICULATION\nE VF1JZ89OH55864144\nD.1 RENAULT';
    expect(findVinCandidates(text).first, 'VF1JZ890H55864144');
  });

  test('OCR : VIN avec chiffre de contrôle prioritaire', () {
    // 1HGCM82633A004352 a un chiffre de contrôle valide.
    const text = 'xx 1HGCM82633A004352 yy\nABCDEFGHJKLMNPRST';
    expect(findVinCandidates(text).first, '1HGCM82633A004352');
  });

  test('OCR : aucun VIN', () {
    expect(findVinCandidates('Bonjour 12345'), isEmpty);
  });

  test('RegCheck : lecture du XML France avec VIN', () {
    const xml = '<?xml version="1.0"?><Vehicle><vehicleJson>'
        '{&quot;Description&quot;: &quot;RENAULT SCÉNIC III&quot;,'
        '&quot;RegistrationYear&quot;: &quot;2016&quot;,'
        '&quot;CarMake&quot;: {&quot;CurrentTextValue&quot;: &quot;RENAULT&quot;},'
        '&quot;CarModel&quot;: {&quot;CurrentTextValue&quot;: &quot;SCÉNIC III&quot;},'
        '&quot;ExtendedData&quot;: {&quot;numSerieMoteur&quot;: &quot;VF1JZ890H55864144&quot;}}'
        '</vehicleJson></Vehicle>';
    final r = RegCheckService.parse(xml);
    expect(r.make, 'RENAULT');
    expect(r.model, 'SCÉNIC III');
    expect(r.year, '2016');
    expect(r.vin, 'VF1JZ890H55864144');
  });

  test('RegCheck : sans identifiant, pas configuré', () {
    expect(RegCheckService(user: '').isConfigured, isFalse);
  });
}
