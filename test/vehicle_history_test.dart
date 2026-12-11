import 'dart:convert';

import 'package:caraudit/api/vehicle/api_exception.dart';
import 'package:caraudit/api/vehicle/carapi_dev_service.dart';
import 'package:caraudit/api/vehicle/vehicle_api_client.dart';
import 'package:caraudit/repositories/vehicle_history_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Tests sans réseau : réponses carapi.dev simulées avec MockClient.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  const vin = 'WBAKU210X00R62021';

  VehicleHistoryRepository repoWith(MockClient mock, {String key = 'test'}) =>
      VehicleHistoryRepository(
        api: CarApiDevService(VehicleApiClient(httpClient: mock), apiKey: key),
      );

  http.Response json(Object body, [int code = 200]) => http.Response(
        jsonEncode(body),
        code,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );

  test('photos : URL réelles, clé passée en paramètre token', () async {
    late Uri called;
    final repo = repoWith(MockClient((req) async {
      called = req.url;
      return json({
        'vin': vin,
        'photos': ['https://img.example/1.jpg', 'https://img.example/2.jpg'],
      });
    }));
    final photos = await repo.getPhotos(vin);
    expect(photos, hasLength(2));
    expect(called.path, '/v1/photos/$vin');
    expect(called.queryParameters['token'], 'test');
  });

  test('kilométrage : trié du plus récent au plus ancien, mis en cache',
      () async {
    var calls = 0;
    final repo = repoWith(MockClient((req) async {
      calls++;
      return json({
        'vin': vin,
        'totalRecords': 2,
        'mileageHistory': [
          {'mileage': 120000, 'createdAt': '2023-01-10T10:00:00Z'},
          {'mileage': 150500, 'createdAt': '2025-09-05T10:00:00Z'},
        ],
      });
    }));
    final records = await repo.getMileageHistory(vin);
    expect(records.first.mileage, 150500);
    expect(records.last.mileage, 120000);
    await repo.getMileageHistory(vin);
    expect(calls, 1, reason: 'le second appel doit venir du cache');
  });

  test('404 : aucune donnée, liste vide (rien d\'inventé)', () async {
    final repo = repoWith(
        MockClient((req) async => json({'error': 'not found'}, 404)));
    expect(await repo.getMileageHistory(vin), isEmpty);
    expect(await repo.getPhotos(vin), isEmpty);
  });

  test('photos vides : pas mises en cache, nouvelle recherche ensuite',
      () async {
    var calls = 0;
    final repo = repoWith(MockClient((req) async {
      calls++;
      return json({'vin': vin, 'photos': []});
    }));
    await repo.getPhotos(vin);
    await repo.getPhotos(vin);
    expect(calls, 2);
  });

  test('contrôle de vol', () async {
    final repo = repoWith(MockClient((req) async => json({
          'vin': vin,
          'stolen': false,
          'countries': {'SK': false, 'CZ': false},
        })));
    final check = await repo.getStolenCheck(vin);
    expect(check.stolen, isFalse);
    expect(check.countries.keys, containsAll(['SK', 'CZ']));
  });

  test('sans clé : erreur explicite, aucun appel réseau', () async {
    var calls = 0;
    final repo = repoWith(MockClient((req) async {
      calls++;
      return json({});
    }), key: '');
    expect(repo.isConfigured, isFalse);
    await expectLater(
        repo.getPhotos(vin), throwsA(isA<ApiException>()));
    expect(calls, 0);
  });
}
