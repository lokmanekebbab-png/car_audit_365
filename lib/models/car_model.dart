import 'dart:math';

import 'package:caraudit/models/vehicle_catalog.dart';
import 'package:caraudit/static/cars_data.dart';

class Car {
  String name;
  String vinNumber;
  String image;
  String status;
  bool verified;

  String plateNumber;
  String fuelType;
  String transmissionType;
  String motor;
  String power;
  String dateOfProduction;
  String mileage;
  String paint;

  String engineName;
  String trim;
  String abs;
  String sunroof;
  int airbags;

  Car(
      {required this.name,
      required this.vinNumber,
      required this.image,
      required this.status,
      required this.verified,
      required this.plateNumber,
      required this.fuelType,
      required this.transmissionType,
      required this.motor,
      required this.power,
      required this.dateOfProduction,
      required this.mileage,
      required this.paint,
      this.engineName = "2.0 Liter TFSI",
      this.trim = "40 Premium Sedan",
      this.abs = "Yes",
      this.sunroof = "No",
      this.airbags = 10});

  /// Véhicule construit à partir d'un VIN décodé par les API externes.
  /// Il n'a pas encore d'historique dans CarAudit365 : statut « Not Verified »,
  /// kilométrage, plaque et couleur vides.
  factory Car.fromVinDecode(VinDecodeResult r) => Car(
        name: r.displayName.isNotEmpty ? r.displayName : 'Véhicule inconnu',
        vinNumber: r.vin,
        image: '',
        status: 'Not Verified',
        verified: false,
        plateNumber: '',
        fuelType: r.fuelType ?? '',
        transmissionType: r.transmission ?? '',
        motor: r.engineLabel ?? r.engineModel ?? '',
        power: r.horsepower != null ? '${r.horsepower} ch' : '',
        dateOfProduction: r.modelYear?.toString() ?? '',
        mileage: '',
        paint: '',
        engineName: r.engineModel ?? '',
        trim: r.trim ?? r.series ?? r.bodyClass ?? '',
        abs: '',
        sunroof: '',
        airbags: 0,
      );
}

List<Car> getCars(int number) {
  List<Car> cars = [];
  cars.add(sunnyCar);

  if (number > 1) {
    for (int i = 0; i < number - 1; i++) {
      cars.add(
        Car(
          name: generateRandomCarName(),
          vinNumber: generateRandomVin(),
          image: 'path/to/image$i.jpg',
          status: 'Verified',
          verified: i.isOdd,
          plateNumber: 'ABC123$i',
          transmissionType: 'Automatic',
          motor: 'V6',
          power: (Random().nextInt(300) + 100).toString(),
          // Random power between 100 and 399
          dateOfProduction: (DateTime(2000 + Random().nextInt(20),
                  Random().nextInt(12) + 1, Random().nextInt(28) + 1))
              .toString()
              .split(" ")
              .first,
          mileage: "${Random().nextInt(100000)} KM",
          paint: 'Red',
          fuelType: 'Ess',
        ),
      );
    }
  }

  return cars;
}

List<Car> getMyCars() {
  List<Car> cars = [];
  cars.add(sunnyCar);
  cars.add(partnerCar);
  cars.add(clio4Car);
  cars.add(loganCar);
  cars.add(atosCar);
  return cars;
}

String generateRandomCarName() {
  List<String> carBrands = [
    'BMW',
    'Toyota',
    'Ford',
    'Honda',
    'Chevrolet',
    'Mercedes',
    'Audi',
    'Nissan',
    'Volkswagen',
    'Tesla'
  ];
  List<String> carModels = [
    'Sedan',
    'SUV',
    'Coupe',
    'Hatchback',
    'Convertible',
    'Truck',
    'Van'
  ];

  String brand = carBrands[Random().nextInt(carBrands.length)];
  String model = carModels[Random().nextInt(carModels.length)];
  int year = 1990 + Random().nextInt(35); // Random year between 1990 and 2024

  return '$brand $model $year';
}

String generateRandomVin() {
  String characters = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ';
  String vin = '';

  for (int i = 0; i < 14; i++) {
    vin += characters[Random().nextInt(characters.length)];
  }

  return vin;
}
