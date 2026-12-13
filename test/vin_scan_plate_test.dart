import 'dart:convert';

import 'package:caraudit/api/vehicle/api_exception.dart';
import 'package:caraudit/api/vehicle/regcheck_service.dart';
import 'package:caraudit/helpers/vin_ocr.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('OCR : VIN de carte grise retrouvé malgré O/I', () {
    const text =
        'CERTIFICAT D IMMATRICULATION\nE VF1JZ89OH55864144\nD.1 RENAULT';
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
    expect(RegCheckService(user: '', key: '').isConfigured, isFalse);
    expect(RegCheckService(user: 'u', key: '').isConfigured, isFalse);
  });

  test('RegCheck REST : URL, Basic auth et JSON', () async {
    late http.Request sent;
    final svc = RegCheckService(
      user: 'luka',
      key: 'k3y',
      client: MockClient((r) async {
        sent = r;
        return http.Response(
            '{"Description":"KIA PICANTO","RegistrationYear":"2019",'
            '"CarMake":{"CurrentTextValue":"Kia"},'
            '"CarModel":{"CurrentTextValue":"PICANTO"}}',
            200);
      }),
    );
    final r = await svc.lookup(
        '818 TU 223', kPlateCountries.firstWhere((c) => c.code == 'TN'));
    expect(sent.url.toString(),
        'https://www.regcheck.org.uk/api/json.aspx/CheckTunisia/818TU223');
    expect(sent.headers['Authorization'],
        'Basic ${base64Encode(utf8.encode('luka:k3y'))}');
    expect(r.make, 'Kia');
    expect(r.vin, isNull);
  });

  test('RegCheck REST : Allemagne préfixe/suffixe', () {
    final de = kPlateCountries.firstWhere((c) => c.code == 'DE');
    expect(RegCheckService(user: 'a', key: 'b').buildUri('B/AB1234', de).path,
        '/api/json.aspx/CheckGermany/B/AB1234');
  });

  test('RegCheck REST : erreur 500 = introuvable', () async {
    final svc = RegCheckService(
        user: 'a',
        key: 'b',
        client:
            MockClient((_) async => http.Response('No vehicle found', 500)));
    expect(
        () => svc.lookup('XX', kPlateCountries.first),
        throwsA(isA<ApiException>()
            .having((e) => e.type, 'type', ApiErrorType.notFound)));
  });

  test('RegCheck via le serveur CarAudit365 : jeton, État US, limite',
      () async {
    late http.Request sent;
    var status = 200;
    final svc = RegCheckService(
      user: '',
      key: '',
      server: 'https://api.test/',
      token: () async => 'tok',
      client: MockClient((r) async {
        sent = r;
        return http.Response('{"Description":"FORD F-150"}', status);
      }),
    );
    expect(svc.isConfigured, isTrue);
    final us = kPlateCountries.firstWhere((c) => c.code == 'US');
    final r = await svc.lookup('JXV 7422', us, extra: 'pa');
    expect(sent.url.toString(), 'https://api.test/plate/CheckUSA/JXV7422/PA');
    expect(sent.headers['authorization'], 'Bearer tok');
    expect(r.description, 'FORD F-150');
    status = 429;
    await expectLater(
        svc.lookup('JXV 7422', us, extra: 'PA'),
        throwsA(isA<ApiException>()
            .having((e) => e.type, 'type', ApiErrorType.rateLimited)));
    final noLogin = RegCheckService(
        user: '', key: '', server: 'https://api.test', token: () async => null);
    await expectLater(
        noLogin.lookup('HG647QY', kPlateCountries.first),
        throwsA(isA<ApiException>()
            .having((e) => e.message, 'msg', 'login_required')));
  });
}
