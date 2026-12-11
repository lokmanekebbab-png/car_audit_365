import 'dart:convert';
import 'dart:io';

import 'package:caraudit/api/vehicle/api_exception.dart';
import 'package:caraudit/api/vehicle/api_ninjas_service.dart';
import 'package:caraudit/api/vehicle/nhtsa_vpic_service.dart';
import 'package:caraudit/api/vehicle/vehicle_api_client.dart';
import 'package:caraudit/models/vehicle_catalog.dart';
import 'package:caraudit/repositories/vehicle_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Tests sans réseau : les réponses vPIC sont simulées avec MockClient.
/// (Sans --dart-define=API_NINJAS_KEY, seul vPIC est interrogé.)
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  VehicleRepository repoWith(MockClient mock) {
    final client = VehicleApiClient(httpClient: mock);
    return VehicleRepository(
      vpic: NhtsaVpicService(client),
      ninjas: ApiNinjasService(client),
    );
  }

  http.Response vpic(List<Map<String, dynamic>> results) => http.Response(
        jsonEncode({'Count': results.length, 'Message': 'ok', 'Results': results}),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );

  test('décode un VIN : vPIC complété par l\'analyse locale', () async {
    late Uri called;
    final repo = repoWith(MockClient((req) async {
      called = req.url;
      return vpic([
        {
          'VIN': 'VF15R440AJD183459',
          'Make': 'RENAULT',
          'Model': '',
          'ModelYear': '',
          'FuelTypePrimary': 'Diesel',
          'ErrorCode': '1',
          'ErrorText': '1 - Check Digit (9th position) does not calculate properly',
        }
      ]);
    }));

    final r = await repo.decodeVin('vf15r440ajd183459');

    expect(called.path, contains('/DecodeVinValues/VF15R440AJD183459'));
    expect(called.queryParameters['format'], 'json');
    expect(r.make, 'Renault');
    expect(r.model, isNull); // "" de l'API = inconnu
    expect(r.fuelType, 'Diesel');
    expect(r.warning, contains('Check Digit'));
    expect(r.sources, {DataSource.nhtsaVpic, DataSource.localWmi});
  });

  test('sans réseau : renvoie l\'analyse locale', () async {
    final repo = repoWith(
        MockClient((_) async => throw const SocketException('offline')));

    final r = await repo.decodeVin('UU14SDAP452363381');

    expect(r.make, 'Dacia');
    expect(r.warning, contains('hors ligne'));
  });

  test('VIN invalide : erreur sans appel réseau', () async {
    var calls = 0;
    final repo = repoWith(MockClient((_) async {
      calls++;
      return vpic([]);
    }));

    await expectLater(
      repo.decodeVin('123'),
      throwsA(isA<ApiException>()
          .having((e) => e.type, 'type', ApiErrorType.invalidInput)),
    );
    expect(calls, 0);
  });

  test('marques : catalogue local en tête, sans doublon', () async {
    final repo = repoWith(MockClient((req) async {
      expect(req.url.path, contains('GetMakesForVehicleType/car'));
      return vpic([
        {'MakeId': 1, 'MakeName': 'TESLA'},
        {'MakeId': 2, 'MakeName': 'RENAULT'},
        {'MakeId': 3, 'MakeName': 'CITROEN'},
      ]);
    }));

    final makes = (await repo.getMakes()).map((m) => m.name).toList();

    expect(makes.first, 'Renault');
    expect(makes.where((n) => n.toLowerCase() == 'renault').length, 1);
    // « CITROEN » et « Citroën » sont la même marque.
    expect(makes.where((n) => n.toLowerCase().startsWith('citro')).length, 1);
    expect(makes, contains('Tesla'));
  });

  test('marques hors ligne : catalogue local', () async {
    final repo = repoWith(MockClient((_) async => http.Response('', 503)));
    final makes = await repo.getMakes();
    expect(makes.map((m) => m.name), containsAll(['Renault', 'Dacia']));
  });

  test('modèles : fusion locale + vPIC, mise en cache', () async {
    var calls = 0;
    final repo = repoWith(MockClient((req) async {
      calls++;
      expect(req.url.path, contains('GetModelsForMake/Dacia'));
      return vpic([
        {'Make_ID': 1, 'Make_Name': 'DACIA', 'Model_ID': 9, 'Model_Name': 'Spring'},
        {'Make_ID': 1, 'Make_Name': 'DACIA', 'Model_ID': 10, 'Model_Name': 'Logan'},
      ]);
    }));

    final models = (await repo.getModels('Dacia')).map((m) => m.name).toList();
    expect(models.first, 'Logan'); // catalogue local d'abord
    expect(models.where((n) => n == 'Logan').length, 1);
    expect(models, contains('Spring'));

    await repo.getModels('Dacia');
    expect(calls, 1, reason: 'le second appel doit venir du cache');
  });
}
