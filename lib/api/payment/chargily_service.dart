import 'dart:convert';

import 'package:caraudit/api/payment/chargily_config.dart';
import 'package:http/http.dart' as http;

/// Moyens de paiement acceptés par Chargily Pay V2.
enum ChargilyPaymentMethod {
  edahabia('edahabia'),
  cib('cib');

  final String apiValue;
  const ChargilyPaymentMethod(this.apiValue);
}

/// État d'un paiement Chargily.
enum ChargilyStatus { pending, processing, paid, failed, canceled, unknown }

ChargilyStatus _parseStatus(Object? raw) {
  switch (raw) {
    case 'pending':
      return ChargilyStatus.pending;
    case 'processing':
      return ChargilyStatus.processing;
    case 'paid':
      return ChargilyStatus.paid;
    case 'failed':
      return ChargilyStatus.failed;
    case 'canceled':
      return ChargilyStatus.canceled;
    default:
      return ChargilyStatus.unknown;
  }
}

/// Un « checkout » Chargily : la page de paiement à ouvrir et son état.
class ChargilyCheckout {
  final String id;
  final String checkoutUrl;
  final int amount;
  final ChargilyStatus status;
  final bool livemode;

  const ChargilyCheckout({
    required this.id,
    required this.checkoutUrl,
    required this.amount,
    required this.status,
    required this.livemode,
  });

  factory ChargilyCheckout.fromJson(Map<String, dynamic> json) =>
      ChargilyCheckout(
        id: json['id']?.toString() ?? '',
        checkoutUrl: json['checkout_url']?.toString() ?? '',
        amount: (json['amount'] as num?)?.toInt() ?? 0,
        status: _parseStatus(json['status']),
        livemode: json['livemode'] == true,
      );
}

class ChargilyException implements Exception {
  final String message;
  final int? statusCode;
  const ChargilyException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

/// Client de l'API Chargily Pay V2.
class ChargilyService {
  final http.Client _client;
  final String _secretKey;
  final String _baseUrl;

  ChargilyService({http.Client? client, String? secretKey, String? baseUrl})
      : _client = client ?? http.Client(),
        _secretKey = secretKey ?? ChargilyConfig.secretKey,
        _baseUrl = baseUrl ?? ChargilyConfig.baseUrl;

  bool get isConfigured => _secretKey.isNotEmpty;

  Map<String, String> get _headers => {
        'Authorization': 'Bearer $_secretKey',
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      };

  /// Crée une page de paiement pour [amount] dinars (DZD).
  Future<ChargilyCheckout> createCheckout({
    required int amount,
    required ChargilyPaymentMethod method,
    String locale = 'fr',
    String? description,
    Map<String, String>? metadata,
  }) async {
    if (!isConfigured) {
      throw const ChargilyException(
          'Paiement indisponible : clé Chargily non configurée.');
    }
    if (amount < 50) {
      throw const ChargilyException('Le montant minimum est de 50 DA.');
    }
    final body = <String, dynamic>{
      'amount': amount,
      'currency': 'dzd',
      'payment_method': method.apiValue,
      'success_url': ChargilyConfig.successUrl,
      'failure_url': ChargilyConfig.failureUrl,
      'locale': locale,
      if (description != null) 'description': description,
      if (ChargilyConfig.webhookUrl.isNotEmpty)
        'webhook_endpoint': ChargilyConfig.webhookUrl,
      if (metadata != null) 'metadata': metadata,
    };
    final response = await _send(() => _client.post(
          Uri.parse('$_baseUrl/checkouts'),
          headers: _headers,
          body: jsonEncode(body),
        ));
    final checkout = ChargilyCheckout.fromJson(response);
    if (checkout.checkoutUrl.isEmpty) {
      throw const ChargilyException('Réponse Chargily sans lien de paiement.');
    }
    return checkout;
  }

  /// Relit l'état d'un paiement (à appeler au retour de la page de paiement).
  Future<ChargilyCheckout> getCheckout(String id) async {
    final response = await _send(() => _client.get(
          Uri.parse('$_baseUrl/checkouts/$id'),
          headers: _headers,
        ));
    return ChargilyCheckout.fromJson(response);
  }

  Future<Map<String, dynamic>> _send(
      Future<http.Response> Function() request) async {
    final http.Response response;
    try {
      response = await request().timeout(const Duration(seconds: 30));
    } catch (_) {
      throw const ChargilyException(
          'Impossible de joindre Chargily. Vérifiez votre connexion.');
    }
    Object? decoded;
    try {
      decoded = jsonDecode(utf8.decode(response.bodyBytes));
    } catch (_) {
      decoded = null;
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      String message = 'Erreur Chargily (${response.statusCode}).';
      if (response.statusCode == 401) {
        message = 'Clé Chargily refusée (401). Vérifiez CHARGILY_SECRET_KEY.';
      } else if (decoded is Map && decoded['message'] != null) {
        message = 'Chargily : ${decoded['message']}';
      }
      throw ChargilyException(message, statusCode: response.statusCode);
    }
    if (decoded is! Map<String, dynamic>) {
      throw const ChargilyException('Réponse Chargily illisible.');
    }
    return decoded;
  }
}
