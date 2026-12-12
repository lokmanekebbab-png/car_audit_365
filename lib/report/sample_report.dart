import '../models/vehicle_catalog.dart';
import '../models/vehicle_history.dart';
import 'car_report.dart';

/// Rapport d'EXEMPLE (démonstration), repris du modèle PDF CarAudit365 :
/// véhicule fictif (Renault Symbol 2015). Il est toujours marqué « Exemple »
/// à l'écran. Aucune donnée ni photo d'une vraie voiture.
CarReport sampleReport() => CarReport(
      vin: 'VF1EXEMPLE0000000',
      generatedAt: DateTime(2023, 8, 5, 10, 30),
      isSample: true,
      decode: const VinDecodeResult(
        vin: 'VF1EXEMPLE0000000',
        make: 'Renault',
        model: 'Symbol',
        modelYear: 2015,
        manufacturer: 'Renault Algérie Production',
        bodyClass: 'Berline',
        fuelType: 'Essence sans plomb',
        displacementL: 1.4,
        cylinders: 4,
        horsepower: 75,
        engineModel: 'K7J',
        transmission: 'Manuelle 5 rapports',
        driveType: 'Traction',
        doors: 4,
        plantCountry: 'Algérie',
        sources: {DataSource.localWmi},
      ),
      // Pas de vraies photos : l'exemple ne montre la voiture de personne.
      photos: const [],
      photoSources: const ['Exemple'],
      mileage: [
        for (final (d, km) in [
          (DateTime(2021, 7, 10), 65108),
          (DateTime(2021, 11, 8), 72589),
          (DateTime(2021, 11, 24), 73233),
          (DateTime(2022, 3, 23), 79046),
          (DateTime(2022, 12, 6), 92257),
          (DateTime(2023, 1, 19), 94191),
          (DateTime(2023, 2, 9), 94984),
          (DateTime(2023, 3, 20), 96561),
          (DateTime(2023, 4, 23), 98311),
          (DateTime(2023, 6, 24), 89400),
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
