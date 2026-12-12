import 'dart:convert';

import 'package:caraudit/api/credits/credits_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  CreditsApi api(http.Client c, {String? tok = 'tok'}) =>
      CreditsApi(baseUrl: 'https://api.test/', token: () async => tok, client: c);

  test('envoie le jeton et lit le solde', () async {
    late http.Request seen;
    final c = MockClient((r) async {
      seen = r;
      return http.Response(jsonEncode({'credits': 3, 'unlocked': ['VIN1']}), 200);
    });
    final me = await api(c).me();
    expect(seen.url.toString(), 'https://api.test/me');
    expect(seen.headers['authorization'], 'Bearer tok');
    expect(me.credits, 3);
    expect(me.unlocked, ['VIN1']);
  });

  test('paiement : checkout puis vérification', () async {
    final c = MockClient((r) async {
      final b = jsonDecode(r.body) as Map;
      if (r.url.path == '/checkout') {
        expect(b, {'reports': 2, 'method': 'cib', 'locale': 'ar'});
        return http.Response(jsonEncode({'id': 'ch_1', 'checkout_url': 'https://pay/1', 'amount': 9000}), 200);
      }
      expect(b, {'id': 'ch_1'});
      return http.Response(jsonEncode({'status': 'paid', 'reports': 2, 'amount': 9000, 'method': 'cib', 'credits': 2}), 200);
    });
    final a = api(c);
    final co = await a.checkout(reports: 2, method: 'cib', locale: 'ar');
    expect(co.amount, 9000);
    final p = await a.verify(co.id);
    expect(p.paid, isTrue);
    expect(p.credits, 2);
  });

  test('déblocage sans crédit', () async {
    final c = MockClient((r) async =>
        http.Response(jsonEncode({'error': 'no_credits'}), 402));
    final u = await api(c).unlock('VF1BB05CF26012345');
    expect(u.ok, isFalse);
  });

  test('non connecté : erreur claire sans appel réseau', () async {
    var calls = 0;
    final c = MockClient((r) async {
      calls++;
      return http.Response('{}', 200);
    });
    expect(() => api(c, tok: null).me(),
        throwsA(isA<CreditsApiException>().having((e) => e.code, 'code', 'login_required')));
    expect(calls, 0);
  });

  test('suppression du compte : DELETE /account avec le jeton', () async {
    late http.Request seen;
    final c = MockClient((r) async {
      seen = r;
      return http.Response(jsonEncode({'ok': true}), 200);
    });
    await api(c).deleteAccount();
    expect(seen.method, 'DELETE');
    expect(seen.url.path, '/account');
    expect(seen.headers['authorization'], 'Bearer tok');

    final fail = MockClient((r) async =>
        http.Response(jsonEncode({'error': 'auth_delete_403'}), 503));
    await expectLater(api(fail).deleteAccount(),
        throwsA(isA<CreditsApiException>()));
  });
}
