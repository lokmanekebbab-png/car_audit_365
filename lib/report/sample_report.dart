import '../models/vehicle_catalog.dart';
import '../models/vehicle_history.dart';
import 'car_report.dart';

/// Rapport d'EXEMPLE (démonstration), repris du modèle PDF CarAudit365 :
/// Nissan Sunny 2007. Il est toujours marqué « Exemple » à l'écran.
CarReport sampleReport() => CarReport(
      vin: 'JN1BAAB10Z0012345',
      generatedAt: DateTime(2023, 8, 5, 10, 30),
      isSample: true,
      decode: const VinDecodeResult(
        vin: 'JN1BAAB10Z0012345',
        make: 'Nissan',
        model: 'Sunny Almera B10',
        modelYear: 2007,
        manufacturer: 'Nissan Motor Co.',
        bodyClass: 'Berline',
        fuelType: 'Essence sans plomb',
        displacementL: 1.6,
        cylinders: 4,
        horsepower: 110,
        engineModel: 'QG16DE',
        transmission: 'Manuelle 5 rapports',
        driveType: 'Traction',
        doors: 4,
        plantCountry: 'Japon',
        sources: {DataSource.localWmi},
      ),
      photos: const [
        'assets/nissan_samples/3.jpeg',
        'assets/nissan_samples/2.jpeg',
        'assets/nissan_samples/1.jpeg',
        'assets/nissan_samples/4.jpeg',
        'assets/nissan_accidents/n1.jpg',
        'assets/nissan_accidents/n2.jpg',
        'assets/nissan_accidents/n3.jpg',
        'assets/nissan_accidents/n4.jpg',
      ],
      photoSources: const ['Exemple'],
      mileage: [
        for (final (d, km) in [
          (DateTime(2021, 7, 10), 265108),
          (DateTime(2021, 11, 8), 272589),
          (DateTime(2021, 11, 24), 273233),
          (DateTime(2022, 3, 23), 279046),
          (DateTime(2022, 12, 6), 292257),
          (DateTime(2023, 1, 19), 294191),
          (DateTime(2023, 2, 9), 294984),
          (DateTime(2023, 3, 20), 296561),
          (DateTime(2023, 4, 23), 298311),
          (DateTime(2023, 6, 24), 289400),
        ])
          MileageRecord(mileage: km, date: d, source: 'Contrôle technique'),
      ],
      accidents: [
        AccidentRecord(
          date: DateTime(2020, 1, 16),
          description:
              'Phare avant droit cassé, pare-choc avant droit dégradé, anti-brouillard cassé.',
          severity: 'Modéré',
          location: 'Alger',
          source: 'Exemple',
        ),
        AccidentRecord(
          date: DateTime(2020, 7, 7),
          description:
              'Pare-choc avant, anti-brouillard avant droit cassé, traverse, petite déchirure du support moteur.',
          severity: 'Important',
          location: 'Blida',
          source: 'Exemple',
        ),
      ],
      accidentSourcesChecked: const ['Exemple'],
      stolen: const StolenCheck(stolen: false, countries: {
        'Roumanie': false,
        'Tchéquie': false,
        'Slovénie': false,
        'Slovaquie': false,
        'Hongrie': false,
        'Italie': false,
        'Canada': false,
      }),
      recalls: const [],
    );
