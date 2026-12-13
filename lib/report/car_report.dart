import 'package:caraudit/helpers/hidden_vins.dart';
import '../models/vehicle_catalog.dart';
import '../models/vehicle_history.dart';

/// Niveau d'une section du rapport, affiché en pastille.
enum ReportLevel { ok, warning, unknown }

/// Rappel constructeur stockable.
class ReportRecall {
  final String campaign;
  final String component;
  final String summary;
  final String date;

  const ReportRecall(
      {required this.campaign,
      required this.component,
      required this.summary,
      required this.date});

  factory ReportRecall.fromRecord(RecallRecord r) => ReportRecall(
      campaign: r.campaign,
      component: r.component,
      summary: r.summary,
      date: r.date);

  factory ReportRecall.fromJson(Map<String, dynamic> j) => ReportRecall(
        campaign: '${j['campaign'] ?? ''}',
        component: '${j['component'] ?? ''}',
        summary: '${j['summary'] ?? ''}',
        date: '${j['date'] ?? ''}',
      );

  Map<String, dynamic> toJson() => {
        'campaign': campaign,
        'component': component,
        'summary': summary,
        'date': date,
      };
}

/// Événement de la chronologie (construit à partir des données réelles).
class TimelineEvent {
  final DateTime date;
  final String title;
  final String description;
  final bool warning;

  const TimelineEvent(
      {required this.date,
      required this.title,
      required this.description,
      this.warning = false});
}

/// Entretien enregistré dans un dossier de la base CarAudit365.
class ServiceRecord {
  final DateTime date;
  final int? mileage;
  final String work;
  final int? nextOilKm;

  const ServiceRecord(
      {required this.date, this.mileage, required this.work, this.nextOilKm});

  factory ServiceRecord.fromJson(Map<String, dynamic> j) => ServiceRecord(
        date: DateTime.parse(j['date'] as String),
        mileage: (j['mileage'] as num?)?.round(),
        work: '${j['work'] ?? ''}',
        nextOilKm: (j['nextOilKm'] as num?)?.round(),
      );

  Map<String, dynamic> toJson() => {
        'date': date.toIso8601String(),
        'mileage': mileage,
        'work': work,
        'nextOilKm': nextOilKm,
      };
}

/// Contrôle technique.
class InspectionRecord {
  final DateTime date;
  final DateTime? expiry;
  final String result;
  final String? defects;
  final int? mileage;

  const InspectionRecord(
      {required this.date,
      this.expiry,
      required this.result,
      this.defects,
      this.mileage});

  factory InspectionRecord.fromJson(Map<String, dynamic> j) => InspectionRecord(
        date: DateTime.parse(j['date'] as String),
        expiry: DateTime.tryParse('${j['expiry'] ?? ''}'),
        result: '${j['result'] ?? ''}',
        defects: j['defects'] as String?,
        mileage: (j['mileage'] as num?)?.round(),
      );

  Map<String, dynamic> toJson() => {
        'date': date.toIso8601String(),
        'expiry': expiry?.toIso8601String(),
        'result': result,
        'defects': defects,
        'mileage': mileage,
      };
}

/// Ligne d'information libre (vitesse max, assurance…).
class ReportFact {
  final String label;
  final String value;
  const ReportFact(this.label, this.value);

  factory ReportFact.fromJson(Map<String, dynamic> j) =>
      ReportFact('${j['label'] ?? ''}', '${j['value'] ?? ''}');

  Map<String, dynamic> toJson() => {'label': label, 'value': value};
}

/// Rapport complet d'un véhicule, figé au moment de l'achat.
///
/// Toutes les valeurs viennent des sources branchées (NHTSA vPIC, carapi.dev,
/// auto.dev, CarsXE, Cardog, vehicleapi.dev, SinoAuto360…). Un champ absent
/// signifie « aucune donnée trouvée », jamais une valeur inventée.
class CarReport {
  final String vin;
  final DateTime generatedAt;
  final VinDecodeResult decode;
  final List<String> photos;
  final bool photosExact;
  final List<String> photoSources;
  final List<MileageRecord> mileage;
  final List<AccidentRecord> accidents;
  final List<String> accidentSourcesChecked;

  /// null : contrôle de vol indisponible (aucune source configurée).
  final StolenCheck? stolen;
  final List<ReportRecall> recalls;

  /// Dossier de la base CarAudit365 : entretiens, contrôles techniques,
  /// informations complémentaires.
  final List<ServiceRecord> services;
  final List<InspectionRecord> inspections;
  final List<ReportFact> facts;

  /// Exemple de démonstration (photos en assets, données d'illustration).
  final bool isSample;

  const CarReport({
    required this.vin,
    required this.generatedAt,
    required this.decode,
    this.photos = const [],
    this.photosExact = true,
    this.photoSources = const [],
    this.mileage = const [],
    this.accidents = const [],
    this.accidentSourcesChecked = const [],
    this.stolen,
    this.recalls = const [],
    this.services = const [],
    this.inspections = const [],
    this.facts = const [],
    this.isSample = false,
  });

  String get title {
    final t = [decode.make, decode.model].whereType<String>().join(' ');
    return t.isEmpty ? 'Véhicule ${HiddenVins.show(vin)}' : t;
  }

  String get maskedVin =>
      vin.length > 8 ? '${vin.substring(0, 8)}${'*' * (vin.length - 8)}' : vin;

  /// Relevés du plus ancien au plus récent.
  List<MileageRecord> get mileageChrono =>
      [...mileage]..sort((a, b) => a.date.compareTo(b.date));

  /// Relevés où le compteur a reculé par rapport au relevé précédent.
  List<MileageRecord> get mileageRollbacks {
    final list = mileageChrono;
    final out = <MileageRecord>[];
    for (var i = 1; i < list.length; i++) {
      if (list[i].mileage < list[i - 1].mileage) out.add(list[i]);
    }
    return out;
  }

  int? get lastMileage =>
      mileageChrono.isEmpty ? null : mileageChrono.last.mileage;

  ReportLevel get mileageLevel => mileage.isEmpty
      ? ReportLevel.unknown
      : (mileageRollbacks.isEmpty ? ReportLevel.ok : ReportLevel.warning);

  ReportLevel get damageLevel => accidents.isNotEmpty
      ? ReportLevel.warning
      : (accidentSourcesChecked.isEmpty ? ReportLevel.unknown : ReportLevel.ok);

  ReportLevel get theftLevel => stolen == null
      ? ReportLevel.unknown
      : (stolen!.stolen ? ReportLevel.warning : ReportLevel.ok);

  ReportLevel get recallsLevel =>
      recalls.isEmpty ? ReportLevel.ok : ReportLevel.warning;

  /// Chronologie : relevés kilométriques, accidents et rappels, du plus
  /// récent au plus ancien.
  List<TimelineEvent> get timeline {
    final events = <TimelineEvent>[];
    final rollbacks = mileageRollbacks.toSet();
    for (final m in mileage) {
      events.add(TimelineEvent(
        date: m.date,
        title:
            rollbacks.contains(m) ? 'Recul du compteur' : 'Relevé kilométrique',
        description: m.source == null
            ? formatKm(m.mileage)
            : '${formatKm(m.mileage)} · ${m.source}',
        warning: rollbacks.contains(m),
      ));
    }
    for (final a in accidents) {
      if (a.date == null) continue;
      events.add(TimelineEvent(
        date: a.date!,
        title: 'Dommage signalé',
        description: a.description,
        warning: true,
      ));
    }
    for (final sv in services) {
      events.add(TimelineEvent(
        date: sv.date,
        title: 'Entretien',
        description: sv.mileage == null
            ? sv.work
            : '${formatKm(sv.mileage!)} · ${sv.work}',
      ));
    }
    for (final c in inspections) {
      events.add(TimelineEvent(
        date: c.date,
        title: 'Contrôle technique',
        description: c.result,
      ));
    }
    for (final r in recalls) {
      final d = parseLooseDate(r.date);
      if (d == null) continue;
      events.add(TimelineEvent(
        date: d,
        title: 'Rappel constructeur',
        description: r.component.isEmpty ? r.summary : r.component,
        warning: true,
      ));
    }
    events.sort((a, b) => b.date.compareTo(a.date));
    return events;
  }

  factory CarReport.fromJson(Map<String, dynamic> j) => CarReport(
        vin: j['vin'] as String,
        generatedAt: DateTime.parse(j['generatedAt'] as String),
        decode: VinDecodeResult.fromJson(
            Map<String, dynamic>.from(j['decode'] as Map)),
        photos: List<String>.from(j['photos'] as List? ?? const []),
        photosExact: j['photosExact'] != false,
        photoSources: List<String>.from(j['photoSources'] as List? ?? const []),
        mileage: ((j['mileage'] as List?) ?? const [])
            .map((e) => MileageRecord.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        accidents: ((j['accidents'] as List?) ?? const [])
            .map((e) => AccidentRecord.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        accidentSourcesChecked:
            List<String>.from(j['accidentChecked'] as List? ?? const []),
        stolen: j['stolen'] == null
            ? null
            : StolenCheck.fromJson(Map<String, dynamic>.from(j['stolen'])),
        recalls: ((j['recalls'] as List?) ?? const [])
            .map((e) => ReportRecall.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        services: ((j['services'] as List?) ?? const [])
            .map((e) => ServiceRecord.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        inspections: ((j['inspections'] as List?) ?? const [])
            .map((e) => InspectionRecord.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        facts: ((j['facts'] as List?) ?? const [])
            .map((e) => ReportFact.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        isSample: j['isSample'] == true,
      );

  Map<String, dynamic> toJson() => {
        'vin': vin,
        'generatedAt': generatedAt.toIso8601String(),
        'decode': decode.toJson(),
        'photos': photos,
        'photosExact': photosExact,
        'photoSources': photoSources,
        'mileage': mileage.map((m) => m.toJson()).toList(),
        'accidents': accidents.map((a) => a.toJson()).toList(),
        'accidentChecked': accidentSourcesChecked,
        'stolen': stolen?.toJson(),
        'recalls': recalls.map((r) => r.toJson()).toList(),
        if (services.isNotEmpty)
          'services': services.map((e) => e.toJson()).toList(),
        if (inspections.isNotEmpty)
          'inspections': inspections.map((e) => e.toJson()).toList(),
        if (facts.isNotEmpty) 'facts': facts.map((e) => e.toJson()).toList(),
        'isSample': isSample,
      };
}

String formatKm(int km) {
  final s = km.toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('\u00A0');
    b.write(s[i]);
  }
  // Isolé de gauche à droite : reste lisible dans un texte en arabe.
  return '\u2066$b\u00A0km\u2069';
}

String two(int n) => n.toString().padLeft(2, '0');

String formatDate(DateTime d) => '${two(d.day)}/${two(d.month)}/${d.year}';

String formatMonth(DateTime d) => '${two(d.month)}/${d.year}';

String formatDateTime(DateTime d) =>
    '${formatDate(d)} ${two(d.hour)}:${two(d.minute)}';

/// Lit « 2020-03-15 », « 15/03/2020 » ou « 20200315 ».
DateTime? parseLooseDate(String raw) {
  final s = raw.trim();
  final iso = DateTime.tryParse(s);
  if (iso != null) return iso;
  final dmy = RegExp(r'^(\d{1,2})[/.-](\d{1,2})[/.-](\d{4})').firstMatch(s);
  if (dmy != null) {
    return DateTime(int.parse(dmy[3]!), int.parse(dmy[2]!), int.parse(dmy[1]!));
  }
  final compact = RegExp(r'^(\d{4})(\d{2})(\d{2})').firstMatch(s);
  if (compact != null) {
    return DateTime(
        int.parse(compact[1]!), int.parse(compact[2]!), int.parse(compact[3]!));
  }
  return null;
}
