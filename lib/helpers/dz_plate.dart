/// Plaque d'immatriculation algérienne : NNNNN-CAA-WW
///
///  - NNNNN : numéro d'ordre
///  - C     : catégorie du véhicule (1 chiffre)
///  - AA    : année de première mise en circulation (2 chiffres)
///  - WW    : code de la wilaya
///
/// Exemple : 01750-108-25 → n° 01750, catégorie 1, année 2008, Constantine.
class DzPlate {
  final String serial;
  final int category;
  final int year;
  final int wilayaCode;

  const DzPlate({
    required this.serial,
    required this.category,
    required this.year,
    required this.wilayaCode,
  });

  /// Code wilaya le plus élevé accepté. Les wilayas 49 à 58 datent de 2019 ;
  /// la marge jusqu'à 69 laisse la place à un futur découpage.
  static const int maxWilayaCode = 69;

  static final RegExp _pattern =
      RegExp(r'^(\d{3,6})\s*[-\s]\s*(\d)(\d{2})\s*[-\s]\s*(\d{2})$');

  /// Analyse une plaque saisie d'un bloc (« 01750-108-25 », « 01750 108 25 »).
  static DzPlate? tryParse(String input, {DateTime? now}) {
    final m = _pattern.firstMatch(input.trim());
    if (m == null) return null;
    return fromParts(
      serial: m.group(1)!,
      categoryAndYear: '${m.group(2)}${m.group(3)}',
      wilaya: m.group(4)!,
      now: now,
    );
  }

  /// Construit la plaque depuis les trois champs du formulaire de recherche.
  static DzPlate? fromParts({
    required String serial,
    required String categoryAndYear,
    required String wilaya,
    DateTime? now,
  }) {
    final s = serial.trim();
    final cy = categoryAndYear.trim();
    final w = int.tryParse(wilaya.trim());
    if (!RegExp(r'^\d{3,6}$').hasMatch(s)) return null;
    if (!RegExp(r'^\d{3}$').hasMatch(cy)) return null;
    if (w == null || w < 1 || w > maxWilayaCode) return null;

    final yy = int.parse(cy.substring(1));
    final currentYear = (now ?? DateTime.now()).year;
    // « 08 » → 2008 ; « 98 » → 1998 (une année future n'est pas possible).
    final year = (2000 + yy) <= currentYear ? 2000 + yy : 1900 + yy;

    return DzPlate(
      serial: s,
      category: int.parse(cy[0]),
      year: year,
      wilayaCode: w,
    );
  }

  /// Messages d'erreur pour les trois champs du formulaire.
  static String? validateSerial(String? v) =>
      (v == null || !RegExp(r'^\d{3,6}$').hasMatch(v.trim()))
          ? 'Numéro de 3 à 6 chiffres'
          : null;

  static String? validateCategoryYear(String? v) =>
      (v == null || !RegExp(r'^\d{3}$').hasMatch(v.trim()))
          ? '3 chiffres (catégorie + année)'
          : null;

  static String? validateWilaya(String? v) {
    final w = int.tryParse(v?.trim() ?? '');
    return (w == null || w < 1 || w > maxWilayaCode) ? 'Wilaya invalide' : null;
  }

  String get yearCode => (year % 100).toString().padLeft(2, '0');
  String get wilayaLabel => wilayaCode.toString().padLeft(2, '0');

  /// Format utilisé dans les données de l'application : « 01750-108-25 ».
  String get formatted => '$serial-$category$yearCode-$wilayaLabel';

  String? get wilayaName => wilayas[wilayaCode];

  @override
  String toString() => formatted;

  static const Map<int, String> wilayas = {
    1: 'Adrar',
    2: 'Chlef',
    3: 'Laghouat',
    4: 'Oum El Bouaghi',
    5: 'Batna',
    6: 'Béjaïa',
    7: 'Biskra',
    8: 'Béchar',
    9: 'Blida',
    10: 'Bouira',
    11: 'Tamanrasset',
    12: 'Tébessa',
    13: 'Tlemcen',
    14: 'Tiaret',
    15: 'Tizi Ouzou',
    16: 'Alger',
    17: 'Djelfa',
    18: 'Jijel',
    19: 'Sétif',
    20: 'Saïda',
    21: 'Skikda',
    22: 'Sidi Bel Abbès',
    23: 'Annaba',
    24: 'Guelma',
    25: 'Constantine',
    26: 'Médéa',
    27: 'Mostaganem',
    28: "M'Sila",
    29: 'Mascara',
    30: 'Ouargla',
    31: 'Oran',
    32: 'El Bayadh',
    33: 'Illizi',
    34: 'Bordj Bou Arréridj',
    35: 'Boumerdès',
    36: 'El Tarf',
    37: 'Tindouf',
    38: 'Tissemsilt',
    39: 'El Oued',
    40: 'Khenchela',
    41: 'Souk Ahras',
    42: 'Tipaza',
    43: 'Mila',
    44: 'Aïn Defla',
    45: 'Naâma',
    46: 'Aïn Témouchent',
    47: 'Ghardaïa',
    48: 'Relizane',
    49: 'Timimoun',
    50: 'Bordj Badji Mokhtar',
    51: 'Ouled Djellal',
    52: 'Béni Abbès',
    53: 'In Salah',
    54: 'In Guezzam',
    55: 'Touggourt',
    56: 'Djanet',
    57: "El M'Ghair",
    58: 'El Meniaa',
  };
}
