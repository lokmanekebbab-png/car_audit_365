import 'dart:convert';

import 'package:caraudit/api/credits/api_endpoint.dart';
export 'package:caraudit/api/credits/api_endpoint.dart' show ApiEndpoint;
import 'package:caraudit/auth/auth_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

/// Adresse du serveur CarAudit365 (Cloudflare Worker). Elle n'est pas
/// secrète. On peut la remplacer au build :
///   --dart-define=CARAUDIT_API_URL=https://…
/// Une valeur vide repasse à l'ancien mode (crédits sur le téléphone).
///
/// Si l'adresse principale ne répond pas (par exemple bloquée par un
/// opérateur), l'application bascule au démarrage sur une adresse de
/// secours : voir [ApiEndpoint].
String get kCarauditApiUrl => ApiEndpoint.current;

class CreditsApiException implements Exception {
  /// Code renvoyé par le serveur : login_required, no_credits, bad_offer…
  final String code;
  final int status;
  const CreditsApiException(this.code, this.status);
  @override
  String toString() => 'CreditsApiException($status, $code)';
}

class ServerCheckout {
  final String id;
  final String url;
  final int amount;
  const ServerCheckout(this.id, this.url, this.amount);
}

class ServerPayment {
  final String status;
  final int reports;
  final int amount;
  final String? method;
  final int credits;
  final String kind; // reports | garage | pro | order
  final DateTime? expiresAt; // carnet / abonnement pro : nouvelle échéance
  final String? order; // achat de pièce : état de la commande
  const ServerPayment(
      this.status, this.reports, this.amount, this.method, this.credits,
      {this.kind = 'reports', this.expiresAt, this.order});
  bool get paid => status == 'paid';
}

class ServerUnlock {
  final bool ok;
  final bool already;
  final int credits;
  const ServerUnlock(this.ok, this.already, this.credits);
}

/// Crédits gérés par le serveur : prix, paiement Chargily et déblocage des
/// rapports sont décidés côté serveur, l'application ne fait qu'afficher.
class CreditsApi {
  final String baseUrl;
  final Future<String?> Function() token;
  final http.Client _http;

  CreditsApi({required this.baseUrl, required this.token, http.Client? client})
      : _http = client ?? http.Client();

  Future<Map<String, dynamic>> _call(String path,
      {Map<String, Object?>? body}) async {
    final t = await token();
    if (t == null) throw const CreditsApiException('login_required', 401);
    final uri = Uri.parse('${baseUrl.replaceAll(RegExp(r'/+$'), '')}$path');
    final headers = {
      'authorization': 'Bearer $t',
      'content-type': 'application/json',
    };
    final res = body == null
        ? await _http.get(uri, headers: headers)
        : await _http.post(uri, headers: headers, body: jsonEncode(body));
    Map<String, dynamic> data;
    try {
      data = Map<String, dynamic>.from(jsonDecode(res.body) as Map);
    } catch (_) {
      data = {};
    }
    if (res.statusCode >= 400) {
      throw CreditsApiException(
          data['error']?.toString() ?? 'server_error', res.statusCode);
    }
    return data;
  }

  Future<({int credits, List<String> unlocked})> me() async {
    final d = await _call('/me');
    return (
      credits: (d['credits'] as num?)?.toInt() ?? 0,
      unlocked: [for (final v in (d['unlocked'] as List? ?? [])) '$v'],
    );
  }

  Future<ServerCheckout> checkout(
      {required int reports,
      required String method,
      required String locale}) async {
    final d = await _call('/checkout',
        body: {'reports': reports, 'method': method, 'locale': locale});
    return ServerCheckout(d['id'] as String, d['checkout_url'] as String,
        (d['amount'] as num).toInt());
  }

  Future<ServerPayment> verify(String id) async {
    final d = await _call('/verify', body: {'id': id});
    return ServerPayment(
      d['status']?.toString() ?? 'unknown',
      (d['reports'] as num?)?.toInt() ?? 0,
      (d['amount'] as num?)?.toInt() ?? 0,
      d['method']?.toString(),
      (d['credits'] as num?)?.toInt() ?? 0,
      kind: d['kind']?.toString() ?? 'reports',
      expiresAt: DateTime.tryParse(d['expiresAt']?.toString() ?? ''),
      order: d['order']?.toString(),
    );
  }

  /// Abonnement professionnel Marketplace (5000 DA, 30 jours).
  Future<ServerCheckout> proCheckout(
      {required String method, required String locale}) async {
    final d = await _call('/pro/checkout',
        body: {'method': method, 'locale': locale});
    return ServerCheckout(d['id'] as String, d['checkout_url'] as String,
        (d['amount'] as num).toInt());
  }

  /// Achat d'une pièce : prix + livraison, payé sur la plateforme.
  Future<ServerCheckout> orderCheckout(
      {required String partId,
      required String delivery,
      required Map<String, dynamic> shipping,
      required String method,
      required String locale}) async {
    final d = await _call('/order/checkout', body: {
      'partId': partId,
      'delivery': delivery,
      'shipping': shipping,
      'method': method,
      'locale': locale,
    });
    return ServerCheckout(d['id'] as String, d['checkout_url'] as String,
        (d['amount'] as num).toInt());
  }

  /// Boost d'une publication (reel | car | part) pour [days] jours.
  Future<ServerCheckout> boostCheckout(
      {required String target,
      required String id,
      required int days,
      required String method,
      required String locale}) async {
    final d = await _call('/boost/checkout', body: {
      'target': target,
      'id': id,
      'days': days,
      'method': method,
      'locale': locale,
    });
    return ServerCheckout(d['id'] as String, d['checkout_url'] as String,
        (d['amount'] as num).toInt());
  }

  /// Carnet : paiement d'un véhicule supplémentaire (500 DA, 1 an).
  /// Abonnement carnet : 500 DA/an pour 1 ou 2 véhicules.
  Future<ServerCheckout> garageCheckout(
      {required List<String> vins,
      required String method,
      required String locale}) async {
    final d = await _call('/garage/checkout', body: {
      'vin': vins.first,
      'vins': vins.take(2).toList(),
      'method': method,
      'locale': locale
    });
    return ServerCheckout(d['id'] as String, d['checkout_url'] as String,
        (d['amount'] as num).toInt());
  }

  /// Crédits diagnostic IA (1 = 150 DA, 5 = 600 DA).
  Future<ServerCheckout> diagCheckout(
      {required int diags,
      required String method,
      required String locale}) async {
    final d = await _call('/diag/checkout',
        body: {'diags': diags, 'method': method, 'locale': locale});
    return ServerCheckout(d['id'] as String, d['checkout_url'] as String,
        (d['amount'] as num).toInt());
  }

  /// Crédits diagnostic restants.
  Future<int> diagCredits() async => (await diagStatus()).credits;

  /// Diagnostic IA : crédits, diagnostic offert encore disponible, mode
  /// gratuit (essais) activé sur le serveur.
  Future<({int credits, bool welcome, bool free})> diagStatus() async {
    final d = await _call('/me');
    return (
      credits: (d['diagCredits'] as num?)?.toInt() ?? 0,
      welcome: d['diagWelcome'] == true,
      free: d['diagFree'] == true,
    );
  }

  Future<ServerUnlock> unlock(String vin) async {
    try {
      final d = await _call('/unlock', body: {'vin': vin});
      return ServerUnlock(d['ok'] == true, d['already'] == true,
          (d['credits'] as num?)?.toInt() ?? 0);
    } on CreditsApiException catch (e) {
      if (e.code == 'no_credits') return const ServerUnlock(false, false, 0);
      rethrow;
    }
  }
}

/// null quand le serveur n'est pas configuré dans ce build.
final creditsApiProvider = Provider<CreditsApi?>((ref) {
  if (kCarauditApiUrl.isEmpty) return null;
  final auth = ref.watch(authServiceProvider);
  return CreditsApi(baseUrl: kCarauditApiUrl, token: auth.idToken);
});
