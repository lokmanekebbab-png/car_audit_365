import 'brand_aliases.dart';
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
  final String? plate; // « 00123-108-25 »
  final int? firstYear;
  final String? fuel; // Essence / Diesel / GPL / Électrique / Hybride
  final String? make; // nom du catalogue (ex. « Nissan » pour « نيسان »)

  const CarteGriseData(
      {this.vin, this.plate, this.firstYear, this.fuel, this.make});

  bool get isEmpty =>
      vin == null &&
      plate == null &&
      firstYear == null &&
      fuel == null &&
      make == null;

  /// 1er janvier de l'année de première mise en circulation (01-01-AAAA).
  DateTime? get firstRegistration =>
      firstYear == null ? null : DateTime(firstYear!, 1, 1);
}

final _vinChars = RegExp(r'^[A-HJ-NPR-Z0-9]+$');
final _plateRe =
    RegExp(r'(?<!\d)(\d{3,6})\s*[-–.\s]\s*(\d{3})\s*[-–.\s]\s*(\d{2})(?!\d)');
final _dateRe = RegExp(r'\d{1,2}\s*[/.-]\s*\d{1,2}\s*[/.-]\s*\d{4}');

/// Arabe sans voyelles ni tatouil, alif/ya/ta marbouta unifiés.
String normalizeArabic(String s) => s
    .replaceAll(RegExp('[\u064B-\u065F\u0670\u0640]'), '')
    .replaceAll(RegExp('[أإآٱ]'), 'ا')
    .replaceAll('ى', 'ي')
    .replaceAll('ة', 'ه')
    .replaceAll('ڤ', 'ف')
    .replaceAll('پ', 'ب')
    .replaceAll('ـ', '');

String _key(String s) => normalizeArabic(s)
    .toUpperCase()
    .replaceAll('Š', 'S')
    .replaceAll('Ë', 'E')
    .replaceAll(RegExp(r'[^A-Z0-9\u0621-\u064A]'), '');

/// Marque du catalogue trouvée dans le texte (arabe ou latin), ou null.
/// Correspondance sur des mots entiers (ou 2–3 mots collés) pour ne pas
/// confondre une marque avec un morceau d'un autre mot.
String? findMake(String text) {
  final words = text
      .split(RegExp(r'[\s/:;,.()\[\]«»"-]+'))
      .map(_key)
      .where((w) => w.isNotEmpty)
      .toList();
  final grams = <String>{};
  for (var i = 0; i < words.length; i++) {
    grams.add(words[i]);
    if (i + 1 < words.length) grams.add(words[i] + words[i + 1]);
    if (i + 2 < words.length) grams.add(words[i] + words[i + 1] + words[i + 2]);
  }
  String? best;
  var bestLen = 0;
  kMakeAliases.forEach((make, aliases) {
    for (final a in [make, ...aliases]) {
      final k = _key(a);
      // Les alias latins très courts (« MG », « MAN », « RAM ») ne comptent
      // que s'ils sont seuls sur leur mot ; « GAZ »/« غاز » = énergie, pas
      // la marque russe.
      if (k.length < 2 || k == 'GAZ' || k == 'غاز') continue;
      if (grams.contains(k) && k.length > bestLen) {
        best = make;
        bestLen = k.length;
      }
    }
  });
  return best;
}

/// Énergie lue en français ou en arabe (بنزين, ديزل, غاز…).
String? findFuel(String text) {
  final up = text.toUpperCase();
  final ar = normalizeArabic(text);
  final gpl = up.contains('GPL') ||
      up.contains('SIRGHAZ') ||
      ar.contains('سيرغاز') ||
      ar.contains('غ.ب.م') ||
      ar.contains('غبم') ||
      ar.contains('غاز البترول') ||
      RegExp(r'(^|[\s/])غاز($|[\s/])').hasMatch(ar);
  if (gpl) return 'GPL';
  if (up.contains('HYBRID') || ar.contains('هجين')) return 'Hybride';
  if (up.contains('ELECTRI') || ar.contains('كهرب')) return 'Électrique';
  if (up.contains('DIESEL') ||
      up.contains('GASOIL') ||
      up.contains('GAZOIL') ||
      ar.contains('ديزل') ||
      ar.contains('ديازال') ||
      ar.contains('مازوت') ||
      ar.contains('غازوال') ||
      ar.contains('غازويل')) {
    return 'Diesel';
  }
  if (up.contains('ESSENCE') || ar.contains('بنزين') || ar.contains('بنزبن')) {
    return 'Essence';
  }
  return null;
}

/// Analyse le texte OCR (lignes dans n'importe quel ordre). [arabic] : texte
/// lu par l'OCR arabe (marque et énergie ne sont écrites qu'en arabe sur la
/// carte grise algérienne).
CarteGriseData parseCarteGrise(String text,
    {String arabic = '', DateTime? now}) {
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

  // ------------------------------------------------------- Marque, énergie
  final fuel = findFuel('$text\n$arabic');
  var make = findMake('$arabic\n$text');
  if (make == null && vin != null) {
    // Repli : constructeur d'après le préfixe du VIN (WMI), s'il existe
    // tel quel dans le catalogue.
    final w = VinUtils.manufacturerFromWmi(vin);
    if (w != null) make = findMake(w);
  }

  return CarteGriseData(
      vin: vin, plate: plate, firstYear: firstYear, fuel: fuel, make: make);
}
