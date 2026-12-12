import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../helpers/vin_utils.dart';
import 'api_exception.dart';

/// Pays pris en charge par RegCheck pour la recherche par immatriculation.
/// (L'Algérie et le Maroc ne sont pas couverts par RegCheck.)
class PlateCountry {
  final String code;
  final String name;
  final String operation;
  const PlateCountry(this.code, this.name, this.operation);
}

const List<PlateCountry> kPlateCountries = [
  PlateCountry('FR', 'France', 'CheckFrance'),
  PlateCountry('ES', 'Espagne', 'CheckSpain'),
  PlateCountry('IT', 'Italie', 'CheckItaly'),
  PlateCountry('PT', 'Portugal', 'CheckPortugal'),
  PlateCountry('DE', 'Allemagne', 'CheckGermany'),
  PlateCountry('TN', 'Tunisie', 'CheckTunisia'),
  PlateCountry('GB', 'Royaume-Uni', 'Check'),
  PlateCountry('IE', 'Irlande', 'CheckIreland'),
];

class PlateLookup {
  final String? make;
  final String? model;
  final String? year;
  final String? description;

  /// VIN trouvé dans la réponse (pas toujours fourni selon le pays).
  final String? vin;

  const PlateLookup(
      {this.make, this.model, this.year, this.description, this.vin});

  String get title =>
      [make, model, year].whereType<String>().where((s) => s.isNotEmpty).join(' ');
}

/// Recherche par immatriculation avec RegCheck (regcheck.org.uk).
///
/// L'identifiant RegCheck est injecté au build :
///   --dart-define=REGCHECK_USERNAME=monidentifiant
/// Sans identifiant, la recherche par immatriculation est désactivée.
class RegCheckService {
  static const String username =
      String.fromEnvironment('REGCHECK_USERNAME', defaultValue: '');
  static const String _base = 'https://www.regcheck.org.uk/api/reg.asmx';

  final http.Client _http;
  final String _username;

  RegCheckService({http.Client? client, String? user})
      : _http = client ?? http.Client(),
        _username = user ?? username;

  bool get isConfigured => _username.isNotEmpty;

  Future<PlateLookup> lookup(String plate, PlateCountry country) async {
    if (!isConfigured) {
      throw const ApiException(
          ApiErrorType.unauthorized, 'Recherche par immatriculation non configurée');
    }
    final reg = plate.toUpperCase().replaceAll(RegExp(r'[\s\-]'), '');
    final uri = Uri.parse('$_base/${country.operation}').replace(
        queryParameters: {'RegistrationNumber': reg, 'username': _username});
    final http.Response res;
    try {
      res = await _http.get(uri).timeout(const Duration(seconds: 20));
    } on TimeoutException {
      throw const ApiException(ApiErrorType.timeout, 'Délai dépassé');
    } catch (e) {
      throw ApiException(ApiErrorType.noConnection, '$e');
    }
    final body = utf8.decode(res.bodyBytes);
    if (res.statusCode != 200) {
      // RegCheck répond 500 quand la plaque est inconnue ou sans crédit.
      throw ApiException(
          res.statusCode == 404 || body.contains('No vehicle')
              ? ApiErrorType.notFound
              : ApiErrorType.server,
          'Immatriculation introuvable');
    }
    return parse(body);
  }

  /// Lit la réponse XML (élément vehicleJson) de RegCheck.
  static PlateLookup parse(String xml) {
    final m = RegExp(r'<vehicleJson>([\s\S]*?)</vehicleJson>').firstMatch(xml);
    if (m == null) {
      throw const ApiException(ApiErrorType.notFound, 'Immatriculation introuvable');
    }
    final raw = m[1]!
        .replaceAll('&quot;', '"')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&apos;', "'")
        .replaceAll('&amp;', '&');
    Map<String, dynamic> j;
    try {
      j = Map<String, dynamic>.from(jsonDecode(raw) as Map);
    } catch (_) {
      throw const ApiException(ApiErrorType.parsing, 'Réponse illisible');
    }
    String? text(Object? v) {
      if (v == null) return null;
      if (v is Map) return text(v['CurrentTextValue'] ?? v['CurrentValue']);
      final s = '$v'.trim();
      return s.isEmpty ? null : s;
    }

    // Le VIN peut se trouver sous plusieurs noms selon le pays : on prend le
    // premier texte de 17 caractères valide, en priorité les champs connus.
    String? vin;
    for (final k in [
      'VechileIdentificationNumber',
      'VehicleIdentificationNumber',
      'Vin',
      'VIN',
    ]) {
      final v = text(j[k]);
      if (v != null && VinUtils.isValid(v)) {
        vin = VinUtils.normalize(v);
        break;
      }
    }
    if (vin == null) {
      final all = RegExp(r'\b[A-HJ-NPR-Z0-9]{17}\b').allMatches(raw);
      for (final a in all) {
        if (VinUtils.isValid(a[0]!)) {
          vin = a[0];
          break;
        }
      }
    }
    return PlateLookup(
      make: text(j['CarMake'] ?? j['MakeDescription']),
      model: text(j['CarModel'] ?? j['ModelDescription']),
      year: text(j['RegistrationYear']),
      description: text(j['Description']),
      vin: vin,
    );
  }
}
