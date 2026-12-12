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

  String get title => [make, model, year]
      .whereType<String>()
      .where((s) => s.isNotEmpty)
      .join(' ');
}

/// Recherche par immatriculation avec l'API REST de RegCheck :
///   GET https://www.regcheck.org.uk/api/json.aspx/{Méthode}/{Plaque}
/// avec une authentification Basic (identifiant RegCheck + clé API).
/// Doc : https://www.regcheck.org.uk/data/api-docs.aspx/rest-api
///
/// Identifiants injectés au build :
///   --dart-define=REGCHECK_USERNAME=monidentifiant
///   --dart-define=REGCHECK_API_KEY=macle
/// Sans identifiant, la recherche par immatriculation est désactivée.
class RegCheckService {
  static const String username =
      String.fromEnvironment('REGCHECK_USERNAME', defaultValue: '');
  static const String apiKey =
      String.fromEnvironment('REGCHECK_API_KEY', defaultValue: '');
  static const String _base = 'https://www.regcheck.org.uk/api/json.aspx';

  final http.Client _http;
  final String _username;
  final String _apiKey;

  RegCheckService({http.Client? client, String? user, String? key})
      : _http = client ?? http.Client(),
        _username = user ?? username,
        _apiKey = key ?? apiKey;

  bool get isConfigured => _username.isNotEmpty && _apiKey.isNotEmpty;

  /// Segments de chemin de la plaque. L'Allemagne attend
  /// « préfixe/suffixe » (ex. B/AB1234).
  static List<String> plateSegments(String plate, PlateCountry country) {
    final p = plate.trim().toUpperCase();
    if (country.code == 'DE') {
      final parts =
          p.split(RegExp(r'[/\s\-]+')).where((e) => e.isNotEmpty).toList();
      if (parts.length >= 2) return [parts.first, parts.skip(1).join()];
    }
    return [p.replaceAll(RegExp(r'[\s\-]'), '')];
  }

  Uri buildUri(String plate, PlateCountry country) =>
      Uri.parse(_base).replace(pathSegments: [
        ...Uri.parse(_base).pathSegments,
        country.operation,
        ...plateSegments(plate, country),
      ]);

  Future<PlateLookup> lookup(String plate, PlateCountry country) async {
    if (!isConfigured) {
      throw const ApiException(ApiErrorType.unauthorized,
          'Recherche par immatriculation non configurée');
    }
    final auth = base64Encode(utf8.encode('$_username:$_apiKey'));
    final http.Response res;
    try {
      res = await _http.get(buildUri(plate, country), headers: {
        'Authorization': 'Basic $auth',
        'Accept': 'application/json',
      }).timeout(const Duration(seconds: 20));
    } on TimeoutException {
      throw const ApiException(ApiErrorType.timeout, 'Délai dépassé');
    } catch (e) {
      throw ApiException(ApiErrorType.noConnection, '$e');
    }
    final body = utf8.decode(res.bodyBytes);
    if (res.statusCode == 401) {
      throw const ApiException(
          ApiErrorType.unauthorized, 'Identifiants RegCheck refusés');
    }
    if (res.statusCode != 200) {
      // 500 : texte brut (plaque inconnue, crédits épuisés, méthode inconnue).
      final lower = body.toLowerCase();
      throw ApiException(
          lower.contains('credit')
              ? ApiErrorType.rateLimited
              : ApiErrorType.notFound,
          body.isEmpty ? 'Immatriculation introuvable' : body);
    }
    return parse(body);
  }

  /// Lit la réponse JSON (API REST) ou XML (élément vehicleJson).
  static PlateLookup parse(String body) {
    final trimmed = body.trimLeft();
    final m = RegExp(r'<vehicleJson>([\s\S]*?)</vehicleJson>').firstMatch(body);
    if (!trimmed.startsWith('{') && m == null) {
      throw const ApiException(
          ApiErrorType.notFound, 'Immatriculation introuvable');
    }
    final raw = (trimmed.startsWith('{') ? trimmed : m![1]!)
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
