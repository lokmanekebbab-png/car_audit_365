/// Modèles de données du catalogue véhicules (sources externes).
///
/// Ils sont indépendants de CarModel (historique d'une voiture dans
/// CarAudit365) : ils décrivent un TYPE de véhicule, pas une voiture précise.

/// Marque automobile.
class VehicleMake {
  final String name;
  final int? id; // MakeId vPIC, si connu

  const VehicleMake({required this.name, this.id});

  factory VehicleMake.fromVpic(Map<String, dynamic> j) => VehicleMake(
        name: _title((j['MakeName'] ?? j['Make_Name'] ?? '').toString()) ?? '',
        id: _asInt(j['MakeId'] ?? j['Make_ID']),
      );

  Map<String, dynamic> toJson() => {'name': name, 'id': id};
  factory VehicleMake.fromJson(Map<String, dynamic> j) =>
      VehicleMake(name: j['name'] as String, id: j['id'] as int?);

  @override
  bool operator ==(Object other) =>
      other is VehicleMake && other.name.toLowerCase() == name.toLowerCase();
  @override
  int get hashCode => name.toLowerCase().hashCode;
  @override
  String toString() => name;
}

/// Modèle d'une marque.
class VehicleModelName {
  final String make;
  final String name;
  final int? id;

  const VehicleModelName({required this.make, required this.name, this.id});

  factory VehicleModelName.fromVpic(Map<String, dynamic> j) => VehicleModelName(
        make: _title((j['Make_Name'] ?? '').toString()) ?? '',
        name: (j['Model_Name'] ?? '').toString().trim(),
        id: _asInt(j['Model_ID']),
      );

  Map<String, dynamic> toJson() => {'make': make, 'name': name, 'id': id};
  factory VehicleModelName.fromJson(Map<String, dynamic> j) => VehicleModelName(
      make: j['make'] as String,
      name: j['name'] as String,
      id: j['id'] as int?);

  @override
  bool operator ==(Object other) =>
      other is VehicleModelName &&
      other.make.toLowerCase() == make.toLowerCase() &&
      other.name.toLowerCase() == name.toLowerCase();
  @override
  int get hashCode => Object.hash(make.toLowerCase(), name.toLowerCase());
  @override
  String toString() => name;
}

/// Origine d'une information décodée.
enum DataSource {
  nhtsaVpic,
  apiNinjas,
  localWmi,
  carApiDev,
  autoDev,
  carsXe,
  sinoAuto,
  cardog,

  /// Base de véhicules CarAudit365 (dossiers vérifiés intégrés à l'appli).
  caraudit365
}

/// Résultat du décodage d'un numéro VIN.
class VinDecodeResult {
  final String vin;
  final String? make;
  final String? model;
  final int? modelYear;
  final String? manufacturer;
  final String? bodyClass;
  final String? vehicleType;
  final String? fuelType;
  final double? displacementL;
  final int? cylinders;
  final int? horsepower;
  final String? engineModel;
  final String? transmission;
  final String? driveType;
  final int? doors;
  final String? trim;
  final String? series;
  final String? plantCountry;
  final String? plantCity;

  /// Message d'avertissement du décodeur (VIN partiel, chiffre de contrôle…).
  final String? warning;

  /// Sources ayant contribué au résultat.
  final Set<DataSource> sources;

  const VinDecodeResult({
    required this.vin,
    this.make,
    this.model,
    this.modelYear,
    this.manufacturer,
    this.bodyClass,
    this.vehicleType,
    this.fuelType,
    this.displacementL,
    this.cylinders,
    this.horsepower,
    this.engineModel,
    this.transmission,
    this.driveType,
    this.doors,
    this.trim,
    this.series,
    this.plantCountry,
    this.plantCity,
    this.warning,
    this.sources = const {},
  });

  /// Construit le résultat depuis /DecodeVinValues (format « flat » de vPIC).
  factory VinDecodeResult.fromVpic(Map<String, dynamic> r) {
    final errorCode = _str(r['ErrorCode']);
    final errorText = _str(r['ErrorText']);
    // ErrorCode "0" = décodage propre ; sinon on garde le texte comme avertissement.
    final warning =
        (errorCode == null || errorCode == '0') ? null : errorText ?? errorCode;
    return VinDecodeResult(
      vin: _str(r['VIN']) ?? '',
      make: _title(_str(r['Make'])),
      model: _str(r['Model']),
      modelYear: _asInt(r['ModelYear']),
      manufacturer: _str(r['Manufacturer']),
      bodyClass: _str(r['BodyClass']),
      vehicleType: _str(r['VehicleType']),
      fuelType: _str(r['FuelTypePrimary']),
      displacementL: _asDouble(r['DisplacementL']),
      cylinders: _asInt(r['EngineCylinders']),
      horsepower: _asDouble(r['EngineHP'])?.round(),
      engineModel: _str(r['EngineModel']),
      transmission: _str(r['TransmissionStyle']),
      driveType: _str(r['DriveType']),
      doors: _asInt(r['Doors']),
      trim: _str(r['Trim']),
      series: _str(r['Series']),
      plantCountry: _str(r['PlantCountry']),
      plantCity: _str(r['PlantCity']),
      warning: warning,
      sources: {DataSource.nhtsaVpic},
    );
  }

  /// Copie sans année ni avertissement : utilisé pour les VIN non
  /// nord-américains, que vPIC décode mal (année sur le mauvais cycle de
  /// 30 ans, messages d'erreur propres aux normes américaines).
  VinDecodeResult withoutYearAndWarning() => VinDecodeResult(
        vin: vin,
        make: make,
        model: model,
        manufacturer: manufacturer,
        bodyClass: bodyClass,
        vehicleType: vehicleType,
        fuelType: fuelType,
        displacementL: displacementL,
        cylinders: cylinders,
        horsepower: horsepower,
        engineModel: engineModel,
        transmission: transmission,
        driveType: driveType,
        doors: doors,
        trim: trim,
        series: series,
        plantCountry: plantCountry,
        plantCity: plantCity,
        sources: sources,
      );

  /// true si l'on connaît au moins la marque.
  bool get isIdentified => make != null && make!.isNotEmpty;

  /// Libellé court : « Renault Clio 2018 ».
  String get displayName => [make, model, modelYear?.toString()]
      .whereType<String>()
      .where((s) => s.isNotEmpty)
      .join(' ');

  /// Libellé moteur : « 1.5 L · 4 cyl. · 90 ch ».
  String? get engineLabel {
    final parts = <String>[
      if (displacementL != null) '${displacementL!.toStringAsFixed(1)} L',
      if (cylinders != null) '$cylinders cyl.',
      if (horsepower != null) '$horsepower ch',
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  /// Complète les champs vides avec ceux de [other] (autre source).
  VinDecodeResult mergeWith(VinDecodeResult other) => VinDecodeResult(
        vin: vin,
        make: make ?? other.make,
        model: model ?? other.model,
        modelYear: modelYear ?? other.modelYear,
        manufacturer: manufacturer ?? other.manufacturer,
        bodyClass: bodyClass ?? other.bodyClass,
        vehicleType: vehicleType ?? other.vehicleType,
        fuelType: fuelType ?? other.fuelType,
        displacementL: displacementL ?? other.displacementL,
        cylinders: cylinders ?? other.cylinders,
        horsepower: horsepower ?? other.horsepower,
        engineModel: engineModel ?? other.engineModel,
        transmission: transmission ?? other.transmission,
        driveType: driveType ?? other.driveType,
        doors: doors ?? other.doors,
        trim: trim ?? other.trim,
        series: series ?? other.series,
        plantCountry: plantCountry ?? other.plantCountry,
        plantCity: plantCity ?? other.plantCity,
        warning: warning ?? other.warning,
        sources: {...sources, ...other.sources},
      );

  Map<String, dynamic> toJson() => {
        'vin': vin,
        'make': make,
        'model': model,
        'modelYear': modelYear,
        'manufacturer': manufacturer,
        'bodyClass': bodyClass,
        'vehicleType': vehicleType,
        'fuelType': fuelType,
        'displacementL': displacementL,
        'cylinders': cylinders,
        'horsepower': horsepower,
        'engineModel': engineModel,
        'transmission': transmission,
        'driveType': driveType,
        'doors': doors,
        'trim': trim,
        'series': series,
        'plantCountry': plantCountry,
        'plantCity': plantCity,
        'warning': warning,
        'sources': sources.map((s) => s.name).toList(),
      };

  factory VinDecodeResult.fromJson(Map<String, dynamic> j) => VinDecodeResult(
        vin: j['vin'] as String,
        make: j['make'] as String?,
        model: j['model'] as String?,
        modelYear: j['modelYear'] as int?,
        manufacturer: j['manufacturer'] as String?,
        bodyClass: j['bodyClass'] as String?,
        vehicleType: j['vehicleType'] as String?,
        fuelType: j['fuelType'] as String?,
        displacementL: (j['displacementL'] as num?)?.toDouble(),
        cylinders: j['cylinders'] as int?,
        horsepower: j['horsepower'] as int?,
        engineModel: j['engineModel'] as String?,
        transmission: j['transmission'] as String?,
        driveType: j['driveType'] as String?,
        doors: j['doors'] as int?,
        trim: j['trim'] as String?,
        series: j['series'] as String?,
        plantCountry: j['plantCountry'] as String?,
        plantCity: j['plantCity'] as String?,
        warning: j['warning'] as String?,
        sources: ((j['sources'] as List?) ?? const [])
            .map((n) => DataSource.values.firstWhere((s) => s.name == n,
                orElse: () => DataSource.nhtsaVpic))
            .toSet(),
      );
}

/// Fiche technique détaillée (API Ninjas /v2/cars, offre premium).
class CarSpecification {
  final String id;
  final String make;
  final String model;
  final String? name;
  final String? generation;
  final int? yearBegin;
  final int? yearEnd;
  final String? body;
  final int? doors;
  final String? engine;
  final String? engineCode;
  final double? displacementL;
  final int? cylinders;
  final int? powerHp;
  final int? powerKw;
  final String? fuel;
  final String? transmission;
  final int? gears;
  final String? drive;
  final String? market;

  /// Toutes les caractéristiques brutes : { "Longueur": "4050 mm", ... }.
  final Map<String, String> specs;

  const CarSpecification({
    required this.id,
    required this.make,
    required this.model,
    this.name,
    this.generation,
    this.yearBegin,
    this.yearEnd,
    this.body,
    this.doors,
    this.engine,
    this.engineCode,
    this.displacementL,
    this.cylinders,
    this.powerHp,
    this.powerKw,
    this.fuel,
    this.transmission,
    this.gears,
    this.drive,
    this.market,
    this.specs = const {},
  });

  factory CarSpecification.fromApiNinjas(Map<String, dynamic> j) {
    final rawSpecs = j['specs'];
    final specs = <String, String>{};
    if (rawSpecs is Map) {
      rawSpecs.forEach((key, v) {
        if (v is Map) {
          final value = v['value'];
          final unit = v['unit'];
          if (value != null) {
            specs[key.toString()] =
                unit == null ? '$value' : '$value ${unit.toString()}';
          }
        } else if (v != null) {
          specs[key.toString()] = v.toString();
        }
      });
    }
    return CarSpecification(
      id: (j['id'] ?? '').toString(),
      make: (j['make'] ?? '').toString(),
      model: (j['model'] ?? '').toString(),
      name: _str(j['name']),
      generation: _str(j['generation']),
      yearBegin: _asInt(j['year_begin']),
      yearEnd: _asInt(j['year_end']),
      body: _str(j['body_name'] ?? j['body']),
      doors: _asInt(j['doors']),
      engine: _str(j['engine']),
      engineCode: _str(j['engine_code']),
      displacementL: _asDouble(j['displacement_l']),
      cylinders: _asInt(j['cylinders']),
      powerHp: _asInt(j['power_hp']),
      powerKw: _asInt(j['power_kw']),
      fuel: _str(j['fuel']),
      transmission: _str(j['transmission'] ?? j['gearbox']),
      gears: _asInt(j['gears']),
      drive: _str(j['drive']),
      market: _str(j['market']),
      specs: specs,
    );
  }

  String get yearsLabel {
    if (yearBegin == null) return '';
    return '$yearBegin – ${yearEnd?.toString() ?? "auj."}';
  }
}

/// Valeur de facette API Ninjas (/v2/carfacets, gratuit) : { value, count }.
class FacetValue {
  final String value;
  final int count;
  const FacetValue(this.value, this.count);

  factory FacetValue.fromJson(Map<String, dynamic> j) =>
      FacetValue((j['value'] ?? '').toString(), _asInt(j['count']) ?? 0);
}

// -----------------------------------------------------------------------------
// Utilitaires de conversion tolérants (les API renvoient "" pour « inconnu »).
// -----------------------------------------------------------------------------
String? _str(dynamic v) {
  if (v == null) return null;
  final s = v.toString().trim();
  if (s.isEmpty || s == 'Not Applicable' || s == 'null') return null;
  return s;
}

int? _asInt(dynamic v) {
  if (v == null) return null;
  if (v is int) return v;
  if (v is num) return v.round();
  return int.tryParse(v.toString().trim()) ??
      double.tryParse(v.toString().trim())?.round();
}

double? _asDouble(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString().trim());
}

/// "RENAULT" → "Renault", "MERCEDES-BENZ" → "Mercedes-Benz".
String? _title(String? s) {
  if (s == null || s.isEmpty) return null;
  return s
      .toLowerCase()
      .split(RegExp(r'(?<=[\s-])'))
      .map((w) => w.isEmpty ? w : w[0].toUpperCase() + w.substring(1))
      .join();
}
