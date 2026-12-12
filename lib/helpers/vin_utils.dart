import 'package:flutter/services.dart';

import '../models/vehicle_catalog.dart';

/// Outils hors ligne pour les numéros VIN (norme ISO 3779).
///
/// Ils fonctionnent sans réseau : validation du format, chiffre de contrôle,
/// constructeur d'après le préfixe WMI et année probable.
class VinUtils {
  VinUtils._();

  static final RegExp _allowed = RegExp(r'^[A-HJ-NPR-Z0-9]{17}$');

  /// Met en forme une saisie : majuscules, sans espaces ni tirets.
  /// Les lettres I, O et Q n'existent pas dans un VIN : on les remplace
  /// par 1, 0 et 0, erreurs de frappe les plus courantes.
  static String normalize(String input) => input
      .toUpperCase()
      .replaceAll(RegExp(r'[\s\-.]'), '')
      .replaceAll('I', '1')
      .replaceAll('O', '0')
      .replaceAll('Q', '0');

  /// Message d'erreur pour un champ de formulaire, ou null si valide.
  static String? validate(String? input) {
    if (input == null || input.trim().isEmpty) {
      return 'Le numéro VIN est obligatoire';
    }
    final vin = normalize(input);
    if (vin.length != 17) {
      return 'Un VIN compte 17 caractères (${vin.length} saisis)';
    }
    if (!_allowed.hasMatch(vin)) {
      return 'Caractères autorisés : chiffres et lettres sauf I, O, Q';
    }
    return null;
  }

  static bool isValid(String input) => validate(input) == null;

  // ---------------------------------------------------------------------------
  // Chiffre de contrôle (9e caractère)
  // Obligatoire en Amérique du Nord, facultatif en Europe : un échec sur un
  // véhicule européen n'est donc qu'un avertissement, pas une erreur.
  // ---------------------------------------------------------------------------
  static const Map<String, int> _translit = {
    'A': 1,
    'B': 2,
    'C': 3,
    'D': 4,
    'E': 5,
    'F': 6,
    'G': 7,
    'H': 8,
    'J': 1,
    'K': 2,
    'L': 3,
    'M': 4,
    'N': 5,
    'P': 7,
    'R': 9,
    'S': 2,
    'T': 3,
    'U': 4,
    'V': 5,
    'W': 6,
    'X': 7,
    'Y': 8,
    'Z': 9,
  };
  static const List<int> _weights = [
    8,
    7,
    6,
    5,
    4,
    3,
    2,
    10,
    0,
    9,
    8,
    7,
    6,
    5,
    4,
    3,
    2
  ];

  static String? computeCheckDigit(String vin) {
    final v = normalize(vin);
    if (v.length != 17) return null;
    var sum = 0;
    for (var i = 0; i < 17; i++) {
      final c = v[i];
      final value = int.tryParse(c) ?? _translit[c];
      if (value == null) return null;
      sum += value * _weights[i];
    }
    final r = sum % 11;
    return r == 10 ? 'X' : '$r';
  }

  static bool hasValidCheckDigit(String vin) {
    final v = normalize(vin);
    return v.length == 17 && computeCheckDigit(v) == v[8];
  }

  // ---------------------------------------------------------------------------
  // Constructeur (WMI = 3 premiers caractères)
  // Sélection des marques courantes en Algérie et au Maghreb.
  // ---------------------------------------------------------------------------
  static const Map<String, String> wmiTable = {
    // France
    'VF1': 'Renault', 'VF3': 'Peugeot', 'VR3': 'Peugeot',
    'VF7': 'Citroën', 'VR7': 'Citroën', 'VR1': 'DS',
    'VNK': 'Toyota', // Toyota France (Valenciennes)
    // Roumanie, Espagne, Turquie
    'UU1': 'Dacia', 'VSS': 'SEAT', 'NM0': 'Ford',
    // Allemagne
    'WVW': 'Volkswagen', 'WV1': 'Volkswagen', 'WV2': 'Volkswagen',
    'WAU': 'Audi', 'WBA': 'BMW', 'WF0': 'Ford',
    'WDB': 'Mercedes-Benz', 'WDD': 'Mercedes-Benz', 'W1K': 'Mercedes-Benz',
    // Italie, Tchéquie, Royaume-Uni
    'ZFA': 'Fiat', 'TMB': 'Škoda', 'SJN': 'Nissan', 'SB1': 'Toyota',
    // Corée
    'KMH': 'Hyundai', 'KNA': 'Kia', 'KND': 'Kia',
    'KNM': 'Renault Samsung',
    // Japon, Inde
    'JN1': 'Nissan', 'JTD': 'Toyota', 'JMZ': 'Mazda', 'JHM': 'Honda',
    'MA3': 'Suzuki', 'MAL': 'Hyundai',
    // Amérique du Nord
    '1HG': 'Honda', '1FA': 'Ford', '1G1': 'Chevrolet',
  };

  static const Map<String, String> _regionByFirstChar = {
    'A': 'Afrique',
    'B': 'Afrique',
    'C': 'Afrique',
    'D': 'Afrique',
    'E': 'Afrique',
    'F': 'Afrique',
    'G': 'Afrique',
    'H': 'Afrique',
    'J': 'Asie',
    'K': 'Asie',
    'L': 'Asie',
    'M': 'Asie',
    'N': 'Asie',
    'P': 'Asie',
    'R': 'Asie',
    'S': 'Europe',
    'T': 'Europe',
    'U': 'Europe',
    'V': 'Europe',
    'W': 'Europe',
    'X': 'Europe',
    'Y': 'Europe',
    'Z': 'Europe',
    '1': 'Amérique du Nord',
    '2': 'Amérique du Nord',
    '3': 'Amérique du Nord',
    '4': 'Amérique du Nord',
    '5': 'Amérique du Nord',
    '6': 'Océanie',
    '7': 'Océanie',
    '8': 'Amérique du Sud',
    '9': 'Amérique du Sud',
  };

  static String? manufacturerFromWmi(String vin) {
    final v = normalize(vin);
    if (v.length < 3) return null;
    return wmiTable[v.substring(0, 3)];
  }

  static String? regionOf(String vin) {
    final v = normalize(vin);
    return v.isEmpty ? null : _regionByFirstChar[v[0]];
  }

  static bool isNorthAmerican(String vin) {
    final v = normalize(vin);
    return v.isNotEmpty && '12345'.contains(v[0]);
  }

  // ---------------------------------------------------------------------------
  // Année modèle (10e caractère)
  // Le code revient tous les 30 ans (A = 1980 ou 2010). Beaucoup de
  // constructeurs européens n'utilisent pas cette position : résultat indicatif.
  // ---------------------------------------------------------------------------
  static const String _yearCodes = 'ABCDEFGHJKLMNPRSTVWXY123456789';

  /// Années possibles, de la plus récente à la plus ancienne, sans dépasser
  /// l'an prochain (millésimes vendus en avance).
  static List<int> possibleModelYears(String vin, {DateTime? now}) {
    final v = normalize(vin);
    if (v.length != 17) return const [];
    final idx = _yearCodes.indexOf(v[9]);
    if (idx < 0) return const [];
    final maxYear = (now ?? DateTime.now()).year + 1;
    final years = <int>[];
    for (var y = 1980 + idx; y <= maxYear; y += 30) {
      years.add(y);
    }
    return years.reversed.toList();
  }

  /// Année la plus probable. Pour un VIN nord-américain, la 7e position
  /// tranche : chiffre → 1980-2009, lettre → 2010-2039.
  static int? probableModelYear(String vin, {DateTime? now}) {
    final years = possibleModelYears(vin, now: now);
    if (years.isEmpty) return null;
    final v = normalize(vin);
    if (isNorthAmerican(v)) {
      final pos7IsDigit = int.tryParse(v[6]) != null;
      for (final y in years) {
        if (pos7IsDigit && y < 2010) return y;
        if (!pos7IsDigit && y >= 2010) return y;
      }
    }
    return years.first;
  }

  /// Décodage entièrement local, utilisé quand le réseau est indisponible
  /// et pour compléter les VIN européens mal couverts par vPIC.
  static VinDecodeResult decodeOffline(String vin) {
    final v = normalize(vin);
    final make = manufacturerFromWmi(v);
    String? warning;
    if (isNorthAmerican(v) && !hasValidCheckDigit(v)) {
      warning = 'Chiffre de contrôle incorrect : VIN probablement mal saisi';
    }
    return VinDecodeResult(
      vin: v,
      make: make,
      // L'année n'est fiable que pour les VIN nord-américains.
      modelYear: isNorthAmerican(v) ? probableModelYear(v) : null,
      plantCountry: regionOf(v),
      warning: warning,
      sources: {DataSource.localWmi},
    );
  }
}

/// Saisie d'un VIN au format international (ISO 3779) : majuscules,
/// lettres et chiffres sauf I, O et Q, 17 caractères au maximum.
/// Les espaces, tirets et caractères interdits sont ignorés à la frappe.
class VinInputFormatter extends TextInputFormatter {
  static final _bad = RegExp(r'[^A-HJ-NPR-Z0-9]');

  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    var t = newValue.text.toUpperCase().replaceAll(_bad, '');
    if (t.length > 17) t = t.substring(0, 17);
    return TextEditingValue(
        text: t, selection: TextSelection.collapsed(offset: t.length));
  }
}
