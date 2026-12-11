/// Relevé kilométrique réel provenant d'une base en ligne.
class MileageRecord {
  final int mileage;
  final DateTime date;

  const MileageRecord({required this.mileage, required this.date});

  factory MileageRecord.fromJson(Map<String, dynamic> j) => MileageRecord(
        mileage: (j['mileage'] as num).round(),
        date: DateTime.parse(j['date'] as String),
      );

  Map<String, dynamic> toJson() =>
      {'mileage': mileage, 'date': date.toIso8601String()};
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
