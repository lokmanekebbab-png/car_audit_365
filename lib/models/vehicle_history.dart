/// Relevé kilométrique réel provenant d'une base en ligne.
class MileageRecord {
  final int mileage;
  final DateTime date;

  /// Base qui a fourni le relevé.
  final String? source;

  const MileageRecord({required this.mileage, required this.date, this.source});

  factory MileageRecord.fromJson(Map<String, dynamic> j) => MileageRecord(
        mileage: (j['mileage'] as num).round(),
        date: DateTime.parse(j['date'] as String),
        source: j['source'] as String?,
      );

  Map<String, dynamic> toJson() =>
      {'mileage': mileage, 'date': date.toIso8601String(), 'source': source};
}

/// Résultat du contrôle de vol (registres de police européens).
class StolenCheck {
  final bool stolen;

  /// Pays consultés → signalé volé dans ce pays.
  final Map<String, bool> countries;

  const StolenCheck({required this.stolen, this.countries = const {}});

  factory StolenCheck.fromJson(Map<String, dynamic> j) => StolenCheck(
        stolen: j['stolen'] == true,
        countries: Map<String, bool>.from(j['countries'] as Map? ?? const {}),
      );

  Map<String, dynamic> toJson() => {'stolen': stolen, 'countries': countries};
}

/// Rappel constructeur (campagne de sécurité).
class RecallRecord {
  final String campaign;
  final String component;
  final String summary;
  final String date;

  const RecallRecord({
    required this.campaign,
    required this.component,
    required this.summary,
    required this.date,
  });
}

/// Photos trouvées, avec les sources qui les ont fournies.
class PhotoSet {
  final List<String> urls;
  final List<String> sources;

  /// false : photos du modèle (indicatives), pas du véhicule précis.
  final bool exactVehicle;

  const PhotoSet(
      {this.urls = const [],
      this.sources = const [],
      this.exactVehicle = true});

  bool get isEmpty => urls.isEmpty;
}

/// Accident déclaré dans une base en ligne.
class AccidentRecord {
  final DateTime? date;
  final String description;
  final String? severity;
  final String? location;
  final String source;

  /// Photos du sinistre (assets ou URL), plaques floutées.
  final List<String> photos;

  const AccidentRecord({
    this.date,
    required this.description,
    this.severity,
    this.location,
    required this.source,
    this.photos = const [],
  });

  factory AccidentRecord.fromJson(Map<String, dynamic> j) => AccidentRecord(
        date: DateTime.tryParse('${j['date'] ?? ''}'),
        description: j['description'] as String,
        severity: j['severity'] as String?,
        location: j['location'] as String?,
        source: j['source'] as String,
        photos: List<String>.from(j['photos'] as List? ?? const []),
      );

  Map<String, dynamic> toJson() => {
        'date': date?.toIso8601String(),
        'description': description,
        'severity': severity,
        'location': location,
        'source': source,
        if (photos.isNotEmpty) 'photos': photos,
      };
}

/// Rapport d'historique (accidents + kilométrage) d'une source.
class VehicleHistoryReport {
  final List<AccidentRecord> accidents;
  final List<MileageRecord> mileage;

  const VehicleHistoryReport(
      {this.accidents = const [], this.mileage = const []});

  bool get isEmpty => accidents.isEmpty && mileage.isEmpty;

  factory VehicleHistoryReport.fromJson(Map<String, dynamic> j) =>
      VehicleHistoryReport(
        accidents: ((j['accidents'] as List?) ?? const [])
            .map((e) => AccidentRecord.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        mileage: ((j['mileage'] as List?) ?? const [])
            .map((e) => MileageRecord.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'accidents': accidents.map((a) => a.toJson()).toList(),
        'mileage': mileage.map((m) => m.toJson()).toList(),
      };
}

/// Annonces ou ventes réelles retrouvées par VIN (vehicleapi.dev).
class ListingReport {
  final List<String> photos;
  final List<MileageRecord> mileage;
  final List<String> places;

  const ListingReport(
      {this.photos = const [],
      this.mileage = const [],
      this.places = const []});
}

/// Accidents trouvés, avec les bases effectivement consultées.
class AccidentsResult {
  final List<AccidentRecord> records;
  final List<String> checked;

  const AccidentsResult({this.records = const [], this.checked = const []});
}
