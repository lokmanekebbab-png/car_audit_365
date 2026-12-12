import 'vin_utils.dart';

/// Extrait les numéros VIN possibles d'un texte lu par la caméra (OCR).
///
/// Le texte est nettoyé (majuscules, I/O/Q corrigés), puis chaque suite de
/// 17 caractères valides est retenue. Les VIN dont le chiffre de contrôle
/// est correct passent en premier.
List<String> findVinCandidates(String text) {
  final found = <String>[];
  void scan(String chunk) {
    final clean = VinUtils.normalize(chunk).replaceAll(RegExp('[^A-Z0-9]'), '');
    if (clean.length < 17) return;
    for (var i = 0; i + 17 <= clean.length; i++) {
      final c = clean.substring(i, i + 17);
      if (VinUtils.isValid(c) && !found.contains(c)) found.add(c);
    }
  }

  final lines = text.split(RegExp(r'[\r\n]+'));
  for (final line in lines) {
    // Un VIN imprimé peut être coupé par des espaces : on teste chaque mot
    // et la ligne entière recollée.
    for (final word in line.split(RegExp(r'\s+'))) {
      if (word.length >= 17) scan(word);
    }
    scan(line);
  }
  // Les suites trop longues donnent beaucoup de faux positifs : on garde
  // d'abord celles qui ont un chiffre de contrôle valide ou un mot exact.
  final exactWords = text
      .split(RegExp(r'\s+'))
      .map((w) => VinUtils.normalize(w).replaceAll(RegExp('[^A-Z0-9]'), ''))
      .where((w) => w.length == 17)
      .toSet();
  int score(String v) =>
      (VinUtils.hasValidCheckDigit(v) ? 2 : 0) +
      (exactWords.contains(v) ? 1 : 0);
  found.sort((a, b) => score(b).compareTo(score(a)));
  return found.where((v) => score(v) > 0).take(5).toList();
}
