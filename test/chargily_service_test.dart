import 'package:caraudit/ui/payment/chargily_checkout_screen.dart';
import 'dart:convert';

import 'package:caraudit/api/payment/chargily_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  const base = 'https://pay.chargily.net/test/api/v2';

  test('crée un checkout avec le bon corps et la clé en Bearer', () async {
    late http.Request sent;
    final client = MockClient((request) async {
      sent = request;
      return http.Response(
          jsonEncode({
            'id': '01hj5n7cqpaf0mt2d0xx85tgz8',
            'amount': 1800,
            'status': 'pending',
            'livemode': false,
            'checkout_url':
                'https://pay.chargily.dz/test/checkouts/01hj5n7cqpaf0mt2d0xx85tgz8/pay',
          }),
          200);
    });
    final service =
        ChargilyService(client: client, secretKey: 'test_sk_x', baseUrl: base);

    final checkout = await service.createCheckout(
        amount: 1800, method: ChargilyPaymentMethod.cib);

    expect(sent.method, 'POST');
    expect(sent.url.toString(), '$base/checkouts');
    expect(sent.headers['Authorization'], 'Bearer test_sk_x');
    final body = jsonDecode(sent.body) as Map<String, dynamic>;
    expect(body['amount'], 1800);
    expect(body['currency'], 'dzd');
    expect(body['payment_method'], 'cib');
    expect(body['success_url'], isNotEmpty);
    expect(checkout.id, '01hj5n7cqpaf0mt2d0xx85tgz8');
    expect(checkout.status, ChargilyStatus.pending);
    expect(checkout.checkoutUrl, contains('/pay'));
  });

  test('lit l\'état payé', () async {
    final client = MockClient((request) async {
      expect(request.url.toString(), '$base/checkouts/abc');
      return http.Response(
          jsonEncode({'id': 'abc', 'status': 'paid', 'checkout_url': 'x'}),
          200);
    });
    final service =
        ChargilyService(client: client, secretKey: 'test_sk_x', baseUrl: base);
    expect((await service.getCheckout('abc')).status, ChargilyStatus.paid);
  });

  test('sans clé, refuse proprement sans appel réseau', () async {
    final client = MockClient((_) async => fail('aucun appel attendu'));
    final service = ChargilyService(client: client, secretKey: '');
    expect(
        () => service.createCheckout(
            amount: 1200, method: ChargilyPaymentMethod.edahabia),
        throwsA(isA<ChargilyException>()));
  });

  test('clé refusée : message clair', () async {
    final client = MockClient(
        (_) async => http.Response(jsonEncode({'message': 'Unauthenticated.'}), 401));
    final service =
        ChargilyService(client: client, secretKey: 'test_sk_bad', baseUrl: base);
    expect(
        () => service.createCheckout(
            amount: 1200, method: ChargilyPaymentMethod.edahabia),
        throwsA(isA<ChargilyException>()
            .having((e) => e.statusCode, 'statusCode', 401)));
  });

  test('checkout URL is forced to https (no cleartext)', () {
    expect(secureCheckoutUrl('http://pay.chargily.dz/test/checkouts/01abc/pay'),
        'https://pay.chargily.dz/test/checkouts/01abc/pay');
    expect(secureCheckoutUrl('https://pay.chargily.dz/x'), 'https://pay.chargily.dz/x');
    expect(secureCheckoutUrl('HTTP://a.dz'), 'https://a.dz');
  });
}
