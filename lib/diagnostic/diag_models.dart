/// Diagnostic de panne par IA : données échangées avec le serveur
/// CarAudit365 (le serveur appelle Claude, Gemini ou ChatGPT ; aucune clé
/// d'IA dans l'application).
library;

/// Symptômes proposés (codes connus du serveur) et leur libellé français.
const Map<String, String> kDiagSymptoms = {
  'stall': 'Le moteur coupe',
  'no_start': 'Ne démarre pas',
  'warning': 'Voyant allumé',
  'noise': 'Bruit anormal',
  'smoke': 'Fumée',
  'overheat': 'Surchauffe',
  'vibration': 'Vibrations',
  'power_loss': 'Perte de puissance',
  'brakes': 'Freins',
  'electric': 'Électricité / batterie',
  'leak': 'Fuite',
  'smell': 'Odeur anormale',
  'gearbox': 'Boîte / embrayage',
  'ac': 'Climatisation',
  'steering': 'Direction',
};

/// Véhicule concerné (sans plaque ni propriétaire). Le VIN sert seulement
/// au serveur pour vérifier le carnet : il n'est jamais transmis aux IA.
class DiagCar {
  final String? vin;
  final String? make;
  final String? model;
  final int? year;
  final String? engine;
  final String? fuel;
  final String? gearbox;
  final int? km;
  const DiagCar(
      {this.vin,
      this.make,
      this.model,
      this.year,
      this.engine,
      this.fuel,
      this.gearbox,
      this.km});

  String get title => [make, model, if (year != null) '$year']
      .where((e) => e != null && e.toString().trim().isNotEmpty)
      .join(' ');

  Map<String, Object?> toJson() => {
        'make': make,
        'model': model,
        'year': year,
        'engine': engine,
        'fuel': fuel,
        'gearbox': gearbox,
        'km': km,
      };

  factory DiagCar.fromJson(Map<String, dynamic> m) => DiagCar(
        vin: m['vin'] as String?,
        make: m['make'] as String?,
        model: m['model'] as String?,
        year: (m['year'] as num?)?.toInt(),
        engine: m['engine'] as String?,
        fuel: m['fuel'] as String?,
        gearbox: m['gearbox'] as String?,
        km: (m['km'] as num?)?.toInt(),
      );

  Map<String, Object?> toStore() => {'vin': vin, ...toJson()};
}

class DiagQuestion {
  final String q;
  final List<String> options;
  const DiagQuestion(this.q, this.options);
  factory DiagQuestion.fromJson(Map<String, dynamic> m) => DiagQuestion(
      '${m['q'] ?? ''}',
      [for (final o in (m['options'] as List? ?? const [])) '$o']);
}

class DiagAnswer {
  final String q;
  final String a;
  const DiagAnswer(this.q, this.a);
  Map<String, String> toJson() => {'q': q, 'a': a};
  factory DiagAnswer.fromJson(Map<String, dynamic> m) =>
      DiagAnswer('${m['q'] ?? ''}', '${m['a'] ?? ''}');
}

enum DiagUrgency { green, orange, red }

class DiagCause {
  final String title;
  final String likelihood; // high | medium | low
  final String why;
  final String check;
  const DiagCause(this.title, this.likelihood, this.why, this.check);
  factory DiagCause.fromJson(Map<String, dynamic> m) => DiagCause(
      '${m['title'] ?? ''}',
      '${m['likelihood'] ?? 'medium'}',
      '${m['why'] ?? ''}',
      '${m['check'] ?? ''}');
  Map<String, String> toJson() =>
      {'title': title, 'likelihood': likelihood, 'why': why, 'check': check};
}

class DiagPart {
  final String name;
  final int minDa;
  final int maxDa;
  const DiagPart(this.name, this.minDa, this.maxDa);
  factory DiagPart.fromJson(Map<String, dynamic> m) => DiagPart(
      '${m['name'] ?? ''}',
      (m['minDa'] as num?)?.toInt() ?? 0,
      (m['maxDa'] as num?)?.toInt() ?? 0);
  Map<String, Object> toJson() => {'name': name, 'minDa': minDa, 'maxDa': maxDa};
}

class DiagResult {
  final DiagUrgency urgency;
  final String urgencyText;
  final String summary;
  final List<DiagCause> causes;
  final List<String> selfChecks;
  final List<String> avoid;
  final List<DiagPart> parts;
  final String mechanicNotes;
  final String photoNotes;
  final String soundNotes;
  const DiagResult({
    required this.urgency,
    this.urgencyText = '',
    this.summary = '',
    this.causes = const [],
    this.selfChecks = const [],
    this.avoid = const [],
    this.parts = const [],
    this.mechanicNotes = '',
    this.photoNotes = '',
    this.soundNotes = '',
  });

  factory DiagResult.fromJson(Map<String, dynamic> m) {
    List<String> strs(Object? v) => [for (final x in (v as List? ?? const [])) '$x'];
    List<Map<String, dynamic>> maps(Object? v) => [
          for (final x in (v as List? ?? const []))
            if (x is Map) Map<String, dynamic>.from(x)
        ];
    return DiagResult(
      urgency: DiagUrgency.values.firstWhere((u) => u.name == m['urgency'],
          orElse: () => DiagUrgency.orange),
      urgencyText: '${m['urgencyText'] ?? ''}',
      summary: '${m['summary'] ?? ''}',
      causes: maps(m['causes']).map(DiagCause.fromJson).toList(),
      selfChecks: strs(m['selfChecks']),
      avoid: strs(m['avoid']),
      parts: maps(m['parts']).map(DiagPart.fromJson).toList(),
      mechanicNotes: '${m['mechanicNotes'] ?? ''}',
      photoNotes: '${m['photoNotes'] ?? ''}',
      soundNotes: '${m['soundNotes'] ?? ''}',
    );
  }

  Map<String, Object> toJson() => {
        'urgency': urgency.name,
        'urgencyText': urgencyText,
        'summary': summary,
        'causes': causes.map((c) => c.toJson()).toList(),
        'selfChecks': selfChecks,
        'avoid': avoid,
        'parts': parts.map((p) => p.toJson()).toList(),
        'mechanicNotes': mechanicNotes,
        'photoNotes': photoNotes,
        'soundNotes': soundNotes,
      };
}

/// Réponse du serveur : des questions, ou le résultat.
class DiagReply {
  final List<DiagQuestion> questions;
  final DiagResult? result;
  final String audioNotes;
  final String? by; // claude | gemini | openai
  /// Identifiant du diagnostic en cours : les questions suivantes sont
  /// comprises dans le même crédit.
  final String? session;
  /// Crédits diagnostic restants (null si inchangé).
  final int? diagCredits;
  const DiagReply(
      {this.questions = const [],
      this.result,
      this.audioNotes = '',
      this.by,
      this.session,
      this.diagCredits});

  bool get isResult => result != null;

  factory DiagReply.fromJson(Map<String, dynamic> m) => DiagReply(
        questions: m['kind'] == 'questions'
            ? [
                for (final q in (m['questions'] as List? ?? const []))
                  if (q is Map) DiagQuestion.fromJson(Map<String, dynamic>.from(q))
              ]
            : const [],
        result: m['kind'] == 'result' && m['result'] is Map
            ? DiagResult.fromJson(Map<String, dynamic>.from(m['result']))
            : null,
        audioNotes: '${m['audioNotes'] ?? ''}',
        by: m['by'] as String?,
        session: m['session'] as String?,
        diagCredits: (m['diagCredits'] as num?)?.toInt(),
      );
}

/// Un diagnostic terminé, gardé sur le téléphone (historique, fiche garagiste).
class DiagRecord {
  final String id;
  final DateTime at;
  final DiagCar car;
  final List<String> symptoms;
  final String text;
  final List<DiagAnswer> answers;
  final DiagResult result;
  final List<String> photos; // chemins locaux
  final String? audioPath;
  final String audioNotes;
  const DiagRecord({
    required this.id,
    required this.at,
    required this.car,
    required this.symptoms,
    required this.text,
    required this.answers,
    required this.result,
    this.photos = const [],
    this.audioPath,
    this.audioNotes = '',
  });

  Map<String, Object?> toJson() => {
        'id': id,
        'at': at.toIso8601String(),
        'car': car.toStore(),
        'symptoms': symptoms,
        'text': text,
        'answers': answers.map((a) => a.toJson()).toList(),
        'result': result.toJson(),
        'photos': photos,
        'audioPath': audioPath,
        'audioNotes': audioNotes,
      };

  factory DiagRecord.fromJson(Map<String, dynamic> m) => DiagRecord(
        id: '${m['id']}',
        at: DateTime.tryParse('${m['at']}') ?? DateTime.now(),
        car: DiagCar.fromJson(Map<String, dynamic>.from(m['car'] as Map? ?? {})),
        symptoms: [for (final s in (m['symptoms'] as List? ?? const [])) '$s'],
        text: '${m['text'] ?? ''}',
        answers: [
          for (final a in (m['answers'] as List? ?? const []))
            if (a is Map) DiagAnswer.fromJson(Map<String, dynamic>.from(a))
        ],
        result: DiagResult.fromJson(
            Map<String, dynamic>.from(m['result'] as Map? ?? {})),
        photos: [for (final p in (m['photos'] as List? ?? const [])) '$p'],
        audioPath: m['audioPath'] as String?,
        audioNotes: '${m['audioNotes'] ?? ''}',
      );
}
