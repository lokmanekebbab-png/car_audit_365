import 'dart:convert';

import 'package:caraudit/diagnostic/diag_api.dart';
import 'package:caraudit/diagnostic/diag_models.dart';
import 'package:caraudit/diagnostic/diag_pdf.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _car = DiagCar(
    vin: 'VF15R0J0H62012345',
    make: 'Renault',
    model: 'Clio 4',
    year: 2016,
    engine: '1.5 dCi 90 ch',
    km: 120000);

final _result = DiagResult.fromJson({
  'urgency': 'red',
  'urgencyText': 'Arrête-toi',
  'summary': 'Pompe probable',
  'causes': [
    {'title': 'Pompe à carburant', 'likelihood': 'high', 'why': 'w', 'check': 'c'}
  ],
  'parts': [
    {'name': 'Pompe', 'minDa': 12000, 'maxDa': 25000}
  ],
  'mechanicNotes': 'Calage à chaud.',
});

void main() {
  test('réponse du serveur : questions puis résultat', () {
    final q = DiagReply.fromJson({
      'kind': 'questions',
      'session': 'S' * 22,
      'diagCredits': 2,
      'questions': [
        {'q': 'À chaud ?', 'options': ['Oui', 'Non']}
      ],
    });
    expect(q.isResult, isFalse);
    expect(q.questions.single.options, ['Oui', 'Non']);
    expect(q.session, 'S' * 22);
    expect(q.diagCredits, 2);
    final r = DiagReply.fromJson({'kind': 'result', 'result': _result.toJson()});
    expect(r.result!.urgency, DiagUrgency.red);
    expect(r.result!.parts.single.maxDa, 25000);
  });

  test('envoi au serveur : VIN pour le carnet, son en base64, session', () async {
    late Map<String, dynamic> sent;
    late http.Request req;
    final api = DiagApi(
      baseUrl: 'https://api.test/',
      token: () async => 'tok',
      client: MockClient((r) async {
        req = r;
        sent = jsonDecode(r.body) as Map<String, dynamic>;
        return http.Response(
            jsonEncode({'kind': 'result', 'result': _result.toJson(), 'session': 'x'}),
            200);
      }),
    );
    final reply = await api.ask(
        lang: 'fr',
        car: _car,
        symptoms: ['stall'],
        audio: [82, 73, 70, 70],
        answers: const [DiagAnswer('À chaud ?', 'Oui')]);
    expect(req.url.toString(), 'https://api.test/diag');
    expect(req.headers['authorization'], 'Bearer tok');
    expect(sent['vin'], 'VF15R0J0H62012345');
    expect((sent['car'] as Map).containsKey('vin'), isFalse);
    expect(sent['audio'], 'UklGRg==');
    expect(sent['answers'], [
      {'q': 'À chaud ?', 'a': 'Oui'}
    ]);
    expect(reply.isResult, isTrue);
  });

  test('erreurs du serveur', () async {
    final api = DiagApi(
        baseUrl: 'https://api.test',
        token: () async => 'tok',
        client: MockClient((_) async =>
            http.Response('{"error":"no_diag_credits"}', 402)));
    expect(() => api.ask(lang: 'fr', car: _car, text: 'x'),
        throwsA(isA<DiagException>().having((e) => e.code, 'code', 'no_diag_credits')));
    final noLogin = DiagApi(baseUrl: 'https://api.test', token: () async => null);
    expect(() => noLogin.ask(lang: 'fr', car: _car, text: 'x'),
        throwsA(isA<DiagException>().having((e) => e.code, 'code', 'login_required')));
  });

  test('fiche garagiste : texte et historique', () {
    final rec = DiagRecord(
      id: '1',
      at: DateTime(2026, 12, 16),
      car: _car,
      symptoms: const ['stall'],
      text: 'Le moteur coupe',
      answers: const [DiagAnswer('À chaud ?', 'Oui')],
      result: _result,
      audioNotes: 'Ralenti stable',
    );
    final fr = diagGarageText(rec, AppLang.fr);
    expect(fr, contains('Renault Clio 4 2016 · 1.5 dCi 90 ch · 120000 km'));
    expect(fr, contains('Le moteur coupe'));
    expect(fr, contains('1. Pompe à carburant (Très probable)'));
    expect(fr, contains('Arrête-toi dès que possible'));
    expect(fr, isNot(contains('VF15R0J0H62012345')));
    expect(diagGarageText(rec, AppLang.ar), contains('توقف في أقرب وقت ممكن'));
    final back = DiagRecord.fromJson(
        jsonDecode(jsonEncode(rec.toJson())) as Map<String, dynamic>);
    expect(back.result.causes.single.title, 'Pompe à carburant');
    expect(back.car.vin, 'VF15R0J0H62012345');
    expect(diagPriceRange(_result.parts.single), '12 000 DA – 25 000 DA');
  });
}
