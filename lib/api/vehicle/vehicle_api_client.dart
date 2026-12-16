import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:caraudit/api/credits/api_endpoint.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;

import 'vehicle_api_config.dart';
import 'api_exception.dart';

/// Client HTTP commun : délai d'attente, décodage JSON et conversion
/// de toutes les erreurs en [ApiException].
///
/// Le [http.Client] est injectable pour les tests (package:http/testing.dart).
class VehicleApiClient {
  final http.Client _http;

  VehicleApiClient({http.Client? httpClient})
      : _http = httpClient ?? http.Client();

  Future<dynamic> getJson(
    Uri uri, {
    Map<String, String> headers = const {},
    Duration? timeout,
  }) async {
    // Site web : le navigateur ne peut pas appeler ces sources directement
    // (CORS) et le site ne contient aucune clé : on passe par le serveur
    // CarAudit365, qui ajoute la clé (GET /vp?u=…).
    if (kIsWeb) uri = webProxyUri(uri);
    final http.Response response;
    try {
      response = await _http.get(uri, headers: {
        'Accept': 'application/json',
        ...headers
      }).timeout(timeout ?? VehicleApiConfig.requestTimeout);
    } on TimeoutException {
      throw const ApiException(ApiErrorType.timeout, 'Délai dépassé');
    } on SocketException catch (e) {
      throw ApiException(ApiErrorType.noConnection, e.message);
    } on http.ClientException catch (e) {
      throw ApiException(ApiErrorType.noConnection, e.message);
    }

    _throwOnHttpError(response);

    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException catch (e) {
      throw ApiException(ApiErrorType.parsing, e.message);
    }
  }

  /// Adresse de l'appel via le serveur CarAudit365 (site web).
  static Uri webProxyUri(Uri uri) => Uri.parse('${ApiEndpoint.current}/vp')
      .replace(queryParameters: {'u': uri.toString()});

  void _throwOnHttpError(http.Response r) {
    final code = r.statusCode;
    if (code >= 200 && code < 300) return;
    final body = r.body.length > 200 ? r.body.substring(0, 200) : r.body;
    if (code == 400) {
      throw ApiException(ApiErrorType.invalidInput, 'Requête invalide',
          statusCode: code);
    }
    if (code == 401 || code == 403) {
      throw ApiException(ApiErrorType.unauthorized, body, statusCode: code);
    }
    if (code == 404) {
      throw ApiException(ApiErrorType.notFound, body, statusCode: code);
    }
    if (code == 429) {
      throw ApiException(ApiErrorType.rateLimited, body, statusCode: code);
    }
    if (code >= 500) {
      throw ApiException(ApiErrorType.server, body, statusCode: code);
    }
    throw ApiException(ApiErrorType.unknown, body, statusCode: code);
  }

  void close() => _http.close();
}
