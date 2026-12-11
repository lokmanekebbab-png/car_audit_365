import 'dart:convert';

import 'package:caraudit/api/vehicle/api_exception.dart';
import 'package:caraudit/api/vehicle/auto_dev_service.dart';
import 'package:caraudit/api/vehicle/carapi_dev_service.dart';
import 'package:caraudit/api/vehicle/carsxe_service.dart';
import 'package:caraudit/api/vehicle/sinoauto_service.dart';
import 'package:caraudit/api/vehicle/vehicleapi_dev_service.dart';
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
    expect(photos.urls, hasLength(2));
    expect(photos.sources, ['carapi.dev']);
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
    final repo =
        repoWith(MockClient((req) async => json({'error': 'not found'}, 404)));
    expect(await repo.getMileageHistory(vin), isEmpty);
    expect((await repo.getPhotos(vin)).isEmpty, isTrue);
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

  test('photos : carapi.dev + auto.dev réunies, sans doublon', () async {
    final client = VehicleApiClient(httpClient: MockClient((req) async {
      if (req.url.host == 'api.auto.dev') {
        expect(req.headers['Authorization'], 'Bearer ad');
        return json({
          'data': {
            'retail': ['https://img.example/1.jpg', 'https://ad.example/a.jpg']
          }
        });
      }
      return json({
        'vin': vin,
        'photos': ['https://img.example/1.jpg'],
      });
    }));
    final repo = VehicleHistoryRepository(
      api: CarApiDevService(client, apiKey: 'test'),
      autoDev: AutoDevService(client, apiKey: 'ad'),
    );
    final set = await repo.getPhotos(vin);
    expect(set.urls, ['https://img.example/1.jpg', 'https://ad.example/a.jpg']);
    expect(set.sources, ['carapi.dev', 'auto.dev']);
  });

  test('photos du modèle : CarsXE en priorité', () async {
    final client = VehicleApiClient(httpClient: MockClient((req) async {
      expect(req.url.host, 'api.carsxe.com');
      expect(req.url.queryParameters['make'], 'Peugeot');
      return json({
        'success': true,
        'images': [
          {'link': 'https://cx.example/308.jpg'}
        ]
      });
    }));
    final repo = VehicleHistoryRepository(
      api: CarApiDevService(client, apiKey: ''),
      carsXe: CarsXeService(client, apiKey: 'cx'),
    );
    final set = await repo.getModelPhotos('Peugeot', '308', year: 2019);
    expect(set.urls, ['https://cx.example/308.jpg']);
    expect(set.exactVehicle, isFalse);
    expect(set.sources, ['CarsXE']);
  });

  test('VIN chinois : accidents et kilométrage SinoAuto360 + vehicleapi.dev',
      () async {
    const cn = 'LGXCE6CB0P0123456';
    var sinoCalls = 0;
    final client = VehicleApiClient(httpClient: MockClient((req) async {
      if (req.url.host == 'api.sinoauto360.com') {
        sinoCalls++;
        expect(req.url.path, '/v1/vehicle/history/$cn');
        expect(req.headers['Authorization'], 'Bearer sk');
        return json({
          'success': true,
          'data': {
            'accidents': [
              {
                'date': '2024-03-02',
                'description': 'Choc avant',
                'severity': 'moyen',
                'location': 'Shenzhen'
              }
            ],
            'mileage': [
              {'date': '2024-01-10', 'mileage': 18000},
            ],
          }
        });
      }
      expect(req.url.host, 'vehicleapi.dev');
      expect(req.headers['x-api-key'], 'vk');
      return json({
        'data': {
          'year': 2023,
          'lots': [
            {
              'odometer': {'km': 25500},
              'updated_at': '2025-06-01T00:00:00Z',
              'images': {
                'normal': ['https://va.example/1.jpg']
              },
            }
          ]
        }
      });
    }));
    final repo = VehicleHistoryRepository(
      api: CarApiDevService(client, apiKey: ''),
      sino: SinoAutoService(client, apiKey: 'sk'),
      vehicleApi: VehicleApiDevService(client, apiKey: 'vk'),
    );

    final acc = await repo.getAccidents(cn);
    expect(acc.records.single.description, 'Choc avant');
    expect(acc.checked, ['SinoAuto360']);

    final km = await repo.getMileageHistory(cn);
    expect(km.map((r) => r.mileage), [25500, 18000]);
    expect(km.map((r) => r.source), ['vehicleapi.dev', 'SinoAuto360']);
    expect(sinoCalls, 1, reason: 'un seul rapport SinoAuto360 par VIN');

    final photos = await repo.getPhotos(cn);
    expect(photos.urls, ['https://va.example/1.jpg']);
  });

  test('VIN non chinois : aucune base d\'accidents consultée', () async {
    final repo = repoWith(MockClient((req) async => json({})));
    final acc = await repo.getAccidents(vin);
    expect(acc.checked, isEmpty);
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
        repo.getMileageHistory(vin), throwsA(isA<ApiException>()));
    expect((await repo.getPhotos(vin)).isEmpty, isTrue);
    expect(calls, 0);
  });
}
