import 'dart:convert';

import 'package:caraudit/api/credits/credits_api.dart' show kCarauditApiUrl;
import 'package:caraudit/auth/auth_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import 'diag_models.dart';

/// Erreur du serveur : login_required, carnet_required, no_diag_credits,
/// too_many, session_expired, diag_not_configured, diag_failed, network…
class DiagException implements Exception {
  final String code;

  /// Raison détaillée par IA (ex. {gemini: http_429…}), affichée pour diag_failed.
  final String detail;
  const DiagException(this.code, [this.detail = '']);
  @override
  String toString() => 'DiagException($code)';
}

/// Envoie une étape du diagnostic au serveur CarAudit365 (POST /diag).
class DiagApi {
  final String baseUrl;
  final Future<String?> Function() token;
  final http.Client _http;
  DiagApi({required this.baseUrl, required this.token, http.Client? client})
      : _http = client ?? http.Client();

  Future<DiagReply> ask({
    required String lang,
    required DiagCar car,
    String? session,
    List<String> history = const [],
    List<String> symptoms = const [],
    String text = '',
    List<DiagAnswer> answers = const [],
    List<List<int>> photos = const [],
    List<int>? audio,
    String audioNotes = '',
    int round = 0,
    bool finalAnswer = false,
  }) async {
    final t = await token();
    if (t == null) throw const DiagException('login_required');
    final body = jsonEncode({
      'vin': car.vin,
      if (session != null) 'session': session,
      'lang': lang,
      'car': car.toJson(),
      'history': history,
      'symptoms': symptoms,
      'text': text,
      'answers': answers.map((a) => a.toJson()).toList(),
      'photos': photos.map(base64Encode).toList(),
      if (audio != null) 'audio': base64Encode(audio),
      'audioNotes': audioNotes,
      'round': round,
      'final': finalAnswer,
    });
    http.Response res;
    try {
      res = await _http
          .post(
              Uri.parse(
                  '${baseUrl.replaceAll(RegExp(r'/+$'), '')}/diag'),
              headers: {
                'authorization': 'Bearer $t',
                'content-type': 'application/json',
              },
              body: body)
          .timeout(const Duration(seconds: 150));
    } catch (_) {
      throw const DiagException('network');
    }
    Map<String, dynamic> data;
    try {
      data = Map<String, dynamic>.from(jsonDecode(res.body) as Map);
    } catch (_) {
      throw DiagException('http_${res.statusCode}');
    }
    if (res.statusCode != 200) {
      final d = data['detail'];
      final detail = d is Map
          ? d.entries.map((e) => '${e.key} : ${e.value}').join('\n')
          : '';
      throw DiagException(
          '${data['error'] ?? 'http_${res.statusCode}'}', detail);
    }
    return DiagReply.fromJson(data);
  }
}

final diagApiProvider = Provider<DiagApi>((ref) {
  final auth = ref.watch(authServiceProvider);
  return DiagApi(baseUrl: kCarauditApiUrl, token: auth.idToken);
});
