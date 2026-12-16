import 'dart:async';
import 'dart:io';

import 'package:caraudit/api/credits/api_endpoint.dart';
import 'package:caraudit/ui/account/network_diagnostic_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

void main() {
  test('diagnostic : serveur OK, Firestore en échec, site bloqué', () async {
    Future<http.Response> fake(Uri u, {Map<String, String>? headers}) async {
      if (u.host.endsWith('workers.dev')) {
        throw const SocketException('Connection reset by peer');
      }
      if (u.host == 'api.caraudit365.com') {
        if (u.path == '/me') return http.Response('{"credits":0}', 200);
        if (u.path == '/turn') {
          return http.Response(
              '{"iceServers":[{"urls":["turn:x"]}],"turn":true}', 200);
        }
        return http.Response(
            '{"ok":true,"service":"caraudit365","version":"v1"}', 200);
      }
      if (u.host == 'pay.chargily.net') {
        return http.Response('error code: 1016', 530);
      }
      if (u.host == 'api.cardog.app') {
        throw const SocketException('Failed host lookup: api.cardog.app');
      }
      if (u.host == 'vehicleapi.dev') throw TimeoutException('t');
      return http.Response('', 404);
    }

    final d = NetworkDiagnostic(
        token: () async => 'tok',
        get: fake,
        db: () async => throw Exception('Connection reset by peer'));
    final checks = d.plan();
    await d.run(checks, () {});
    String of(String l) {
      final c = checks.firstWhere((c) => c.label == l);
      return '${c.state.name} ${c.detail}';
    }

    expect(of('Serveur CarAudit365'), startsWith('ok api.caraudit365.com'));
    expect(of('Serveur CarAudit365 (secours)'), contains('connexion coupée'));
    expect(of('Session du compte'), 'ok OK');
    expect(of('Relais d\'appels (TURN)'), 'ok OK');
    expect(of('Enregistrement des données (Firestore)'),
        contains('connexion coupée'));
    expect(of('Paiement (Chargily Pay)'), 'fail HTTP 530 (Cloudflare 1016)');
    expect(of('Voitures asiatiques (Cardog)'), contains('DNS'));
    expect(of('Voitures coréennes (vehicleapi.dev)'), contains('délai'));
    expect(of('Internet (Google)'), 'ok joignable');
    expect(checks.every((c) => c.state != NetState.waiting), isTrue);
    expect(NetworkDiagnostic.report(checks), contains('[ÉCHEC]'));
  });

  test('adresse du serveur : domaine d\'abord, workers.dev en secours',
      () async {
    await ApiEndpoint.pick(probe: (u) async => u.contains('workers.dev'));
    expect(ApiEndpoint.current, contains('workers.dev'));
    await ApiEndpoint.pick(probe: (u) async => true);
    expect(ApiEndpoint.current, 'https://api.caraudit365.com');
  });
}
