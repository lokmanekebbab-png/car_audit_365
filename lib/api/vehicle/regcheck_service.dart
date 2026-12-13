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

  /// Deuxième information demandée par certains pays : 'state' (USA,
  /// Australie) ou 'province' (Canada). null = la plaque suffit.
  final String? extra;
  const PlateCountry(this.code, this.name, this.operation, {this.extra});
}

const List<PlateCountry> kPlateCountries = [
  // Europe
  PlateCountry('FR', 'France', 'CheckFrance'),
  PlateCountry('ES', 'Espagne', 'CheckSpain'),
  PlateCountry('IT', 'Italie', 'CheckItaly'),
  PlateCountry('PT', 'Portugal', 'CheckPortugal'),
  PlateCountry('DE', 'Allemagne', 'CheckGermany'),
  PlateCountry('GB', 'Royaume-Uni', 'Check'),
  PlateCountry('IE', 'Irlande', 'CheckIreland'),
  PlateCountry('NL', 'Pays-Bas', 'CheckNetherlands'),
  PlateCountry('CH', 'Suisse', 'CheckSwitzerland'),
  PlateCountry('SE', 'Suède', 'CheckSweden'),
  PlateCountry('NO', 'Norvège', 'CheckNorway'),
  PlateCountry('DK', 'Danemark', 'CheckDenmark'),
  PlateCountry('FI', 'Finlande', 'CheckFinland'),
  PlateCountry('PL', 'Pologne', 'CheckPoland'),
  PlateCountry('GR', 'Grèce', 'CheckGreece'),
  // Afrique et Moyen-Orient
  PlateCountry('TN', 'Tunisie', 'CheckTunisia'),
  PlateCountry('ZA', 'Afrique du Sud', 'CheckSouthAfrica'),
  // Amérique
  PlateCountry('US', 'États-Unis', 'CheckUSA', extra: 'state'),
  PlateCountry('CA', 'Canada', 'CheckCanada', extra: 'province'),
  PlateCountry('MX', 'Mexique', 'CheckMexico'),
  PlateCountry('BR', 'Brésil', 'CheckBrazil'),
  // Asie et Océanie
  PlateCountry('IN', 'Inde', 'CheckIndia'),
  PlateCountry('MY', 'Malaisie', 'CheckMalaysia'),
  PlateCountry('SG', 'Singapour', 'CheckSingapore'),
  PlateCountry('AU', 'Australie', 'CheckAustralia', extra: 'state'),
  PlateCountry('NZ', 'Nouvelle-Zélande', 'CheckNewZealand'),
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
/// Sans identifiant dans l'APK, la recherche passe par le serveur
/// CarAudit365 (GET /plate/...), qui garde les identifiants RegCheck.
class RegCheckService {
  static const String username =
      String.fromEnvironment('REGCHECK_USERNAME', defaultValue: '');
  static const String apiKey =
      String.fromEnvironment('REGCHECK_API_KEY', defaultValue: '');
  static const String _base = 'https://www.regcheck.org.uk/api/json.aspx';

  final http.Client _http;
  final String _username;
  final String _apiKey;

  /// Serveur CarAudit365 et jeton de connexion (mode sans identifiant local).
  final String server;
  final Future<String?> Function()? token;

  RegCheckService(
      {http.Client? client,
      String? user,
      String? key,
      this.server = '',
      this.token})
      : _http = client ?? http.Client(),
        _username = user ?? username,
        _apiKey = key ?? apiKey;

  bool get _local => _username.isNotEmpty && _apiKey.isNotEmpty;
  bool get _viaServer => server.isNotEmpty && token != null;
  bool get isConfigured => _local || _viaServer;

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

  /// État (USA, Australie) ou province (Canada), en majuscules sans espace.
  static String cleanExtra(String? extra) =>
      (extra ?? '').toUpperCase().replaceAll(RegExp('[^A-Z]'), '');

  static List<String> _segments(
          String plate, PlateCountry country, String? extra) =>
      [
        country.operation,
        ...plateSegments(plate, country),
        if (country.extra != null) cleanExtra(extra),
      ];

  Uri buildUri(String plate, PlateCountry country, {String? extra}) =>
      Uri.parse(_base).replace(pathSegments: [
        ...Uri.parse(_base).pathSegments,
        ..._segments(plate, country, extra),
      ]);

  Uri serverUri(String plate, PlateCountry country, {String? extra}) {
    final b = Uri.parse(server.replaceAll(RegExp(r'/+$'), ''));
    return b.replace(pathSegments: [
      ...b.pathSegments.where((e) => e.isNotEmpty),
      'plate',
      ..._segments(plate, country, extra),
    ]);
  }

  Future<PlateLookup> lookup(String plate, PlateCountry country,
      {String? extra}) async {
    if (!isConfigured) {
      throw const ApiException(ApiErrorType.unauthorized,
          'Recherche par immatriculation non configurée');
    }
    final Uri uri;
    final Map<String, String> headers;
    if (_local) {
      uri = buildUri(plate, country, extra: extra);
      headers = {
        'Authorization':
            'Basic ${base64Encode(utf8.encode('$_username:$_apiKey'))}',
        'Accept': 'application/json',
      };
    } else {
      final t = await token!();
      if (t == null) {
        throw const ApiException(ApiErrorType.unauthorized, 'login_required');
      }
      uri = serverUri(plate, country, extra: extra);
      headers = {'authorization': 'Bearer $t'};
    }
    final http.Response res;
    try {
      res = await _http
          .get(uri, headers: headers)
          .timeout(const Duration(seconds: 20));
    } on TimeoutException {
      throw const ApiException(ApiErrorType.timeout, 'Délai dépassé');
    } catch (e) {
      throw ApiException(ApiErrorType.noConnection, '$e');
    }
    final body = utf8.decode(res.bodyBytes);
    if (res.statusCode == 401 || res.statusCode == 503) {
      throw ApiException(ApiErrorType.unauthorized,
          body.contains('plate_not_configured') ? 'not_configured' : body);
    }
    if (res.statusCode == 429) {
      throw const ApiException(ApiErrorType.rateLimited, 'too_many');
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
