import 'dz_plate.dart';
import 'vin_utils.dart';

/// Données VÉHICULE lues sur une carte grise algérienne.
///
/// Loi 18-07 : seuls le VIN, l'immatriculation, l'année de première mise en
/// circulation et l'énergie sont extraits. Nom, prénom, filiation, date de
/// naissance, profession et adresse ne sont jamais lus ni gardés : le texte
/// OCR complet est jeté dès l'analyse terminée.
class CarteGriseData {
  final String? vin;
  final String? plate; // « 01750-108-25 »
  final int? firstYear;
  final String? fuel; // Essence / Diesel / GPL

  const CarteGriseData({this.vin, this.plate, this.firstYear, this.fuel});

  bool get isEmpty =>
      vin == null && plate == null && firstYear == null && fuel == null;

  /// 1er janvier de l'année de première mise en circulation (01-01-AAAA).
  DateTime? get firstRegistration =>
      firstYear == null ? null : DateTime(firstYear!, 1, 1);
}

final _vinChars = RegExp(r'^[A-HJ-NPR-Z0-9]+$');
final _plateRe =
    RegExp(r'(?<!\d)(\d{3,6})\s*[-–.\s]\s*(\d{3})\s*[-–.\s]\s*(\d{2})(?!\d)');
final _dateRe = RegExp(r'\d{1,2}\s*[/.-]\s*\d{1,2}\s*[/.-]\s*\d{4}');

/// Analyse le texte OCR (lignes dans n'importe quel ordre).
CarteGriseData parseCarteGrise(String text, {DateTime? now}) {
  final year = (now ?? DateTime.now()).year;
  final lines = text
      .split(RegExp(r'[\r\n]+'))
      .map((l) => l.trim())
      .where((l) => l.isNotEmpty)
      .toList();

  // ------------------------------------------------------- Immatriculation
  final plates = <String, int>{};
  final plateYears = <String, int>{};
  for (final l in lines) {
    for (final m in _plateRe.allMatches(l)) {
      final p = DzPlate.fromParts(
          serial: m.group(1)!,
          categoryAndYear: m.group(2)!,
          wilaya: m.group(3)!,
          now: now);
      if (p == null) continue;
      final s = '${m.group(1)}-${m.group(2)}-${m.group(3)}';
      plates[s] = (plates[s] ?? 0) + 1;
      plateYears[s] = p.year;
    }
  }
  String? plate;
  if (plates.isNotEmpty) {
    plate =
        (plates.entries.toList()..sort((a, b) => b.value - a.value)).first.key;
  }

  // ------------------------------------------------------------------ VIN
  String? vin;
  // Mots candidats (avec leur n° de ligne) : un VIN contient toujours des
  // chiffres, les mots sans chiffres (« IMMATRICULATION »…) sont écartés,
  // sinon la correction I→1 / O→0 les ferait passer pour des VIN. Les
  // plaques et les dates sont retirées avant.
  final tokens = <(int, String)>[];
  for (var li = 0; li < lines.length; li++) {
    final l = lines[li].replaceAll(_plateRe, ' ').replaceAll(_dateRe, ' ');
    for (final w in l.split(RegExp(r'\s+'))) {
      if (RegExp(r'\d').allMatches(w).length < 2) continue;
      final t = VinUtils.normalize(w).replaceAll(RegExp(r'[^A-Z0-9]'), '');
      if (t.isNotEmpty) tokens.add((li, t));
    }
  }
  int score(String v) =>
      (VinUtils.hasValidCheckDigit(v) ? 4 : 0) +
      (VinUtils.manufacturerFromWmi(v) != null ? 2 : 0) +
      (RegExp(r'\d{4}$').hasMatch(v) ? 1 : 0);
  final cands = <String, int>{};
  void add(String c, int bonus) {
    final sc = score(c) + bonus;
    if (sc > (cands[c] ?? -1)) cands[c] = sc;
  }

  for (final (_, t) in tokens) {
    if (t.length >= 17) {
      for (var i = 0; i + 17 <= t.length; i++) {
        final c = t.substring(i, i + 17);
        if (_vinChars.hasMatch(c)) add(c, 3);
      }
    }
  }
  // VIN coupé sur 2 lignes (ex. « XXXXXXXXXXXXXX » puis « 123ANS LA SERIE »).
  if (cands.isEmpty) {
    for (final (la, a) in tokens) {
      if (a.length < 10 || a.length > 16 || !_vinChars.hasMatch(a)) continue;
      if (!RegExp(r'[A-Z]').hasMatch(a)) continue;
      final need = 17 - a.length;
      for (final (lb, b) in tokens) {
        if (lb == la || b.length < need) continue;
        final tail = b.substring(0, need);
        if (!_vinChars.hasMatch(tail)) continue;
        // Bonus : la suite est juste sous la 1re partie.
        add('$a$tail', (lb == la + 1 ? 3 : 0) + (lb > la ? 1 : 0));
      }
    }
  }
  if (cands.isNotEmpty) {
    final best = cands.entries.toList()..sort((a, b) => b.value - a.value);
    if (best.first.value > 0) vin = best.first.key;
  }

  // ------------------------------------------- Année de 1re mise en circulation
  // Une année seule (pas dans une date jj/mm/aaaa, pour ignorer la date de
  // naissance et la date de délivrance). On préfère celle qui correspond à
  // l'année codée dans la plaque.
  final standalone = <int>[];
  for (final l in lines) {
    final noDates = l.replaceAll(_dateRe, ' ');
    for (final m
        in RegExp(r'(?<!\d)(19[5-9]\d|20\d\d)(?!\d)').allMatches(noDates)) {
      final y = int.parse(m.group(1)!);
      if (y <= year && !_plateRe.hasMatch(l)) standalone.add(y);
    }
  }
  final py = plate == null ? null : plateYears[plate];
  int? firstYear;
  if (py != null && standalone.contains(py)) {
    firstYear = py;
  } else if (standalone.isNotEmpty) {
    firstYear = standalone.first;
  } else {
    firstYear = py;
  }

  // ---------------------------------------------------------------- Énergie
  final up = text.toUpperCase();
  String? fuel;
  if (up.contains('GPL') || text.contains('سيرغاز')) {
    fuel = 'GPL';
  } else if (up.contains('DIESEL') ||
      up.contains('GASOIL') ||
      text.contains('مازوت')) {
    fuel = 'Diesel';
  } else if (up.contains('ESSENCE') || text.contains('بنزين')) {
    fuel = 'Essence';
  }

  return CarteGriseData(
      vin: vin, plate: plate, firstYear: firstYear, fuel: fuel);
}
