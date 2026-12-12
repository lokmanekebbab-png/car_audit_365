import 'dart:convert';
import 'dart:io';

import 'package:caraudit/api/credits/credits_api.dart';
import 'package:caraudit/auth/auth_service.dart';
import 'package:caraudit/safety/safety_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Contact d'urgence choisi par l'utilisateur, avec ses consentements
/// (loi 18-07 : consentement explicite, finalité limitée à l'alerte).
class EmergencyContact {
  final String name;

  /// Numéro au format international (+213…).
  final String phone;

  /// Le SMS part tout seul à la fin du compte à rebours.
  final bool autoSms;

  /// Photo caméra avant + arrière au moment de l'alerte (lien privé 7 jours).
  final bool photos;

  /// Surveillance aussi quand l'application est fermée (service Android
  /// avec notification permanente).
  final bool background;

  /// Date du consentement (preuve).
  final DateTime consentAt;

  const EmergencyContact({
    required this.name,
    required this.phone,
    this.autoSms = true,
    this.photos = true,
    this.background = true,
    required this.consentAt,
  });

  factory EmergencyContact.fromJson(Map<String, dynamic> j) => EmergencyContact(
        name: j['name'] as String,
        phone: j['phone'] as String,
        autoSms: j['autoSms'] as bool? ?? true,
        photos: j['photos'] as bool? ?? true,
        background: j['background'] as bool? ?? true,
        consentAt: DateTime.parse(j['consentAt'] as String),
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'phone': phone,
        'autoSms': autoSms,
        'photos': photos,
        'background': background,
        'consentAt': consentAt.toIso8601String(),
      };
}

/// Normalise un numéro de téléphone. Les numéros algériens (05, 06, 07,
/// fixes 0xx) passent en +213. Renvoie null si le numéro est invalide.
String? normalizePhone(String raw) {
  var s = raw.replaceAll(RegExp(r'[\s.\-()]'), '');
  if (s.startsWith('00')) s = '+${s.substring(2)}';
  if (RegExp(r'^0[1-9]\d{7,8}$').hasMatch(s)) s = '+213${s.substring(1)}';
  if (RegExp(r'^213\d{8,9}$').hasMatch(s)) s = '+$s';
  if (!RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(s)) return null;
  if (s.startsWith('+213') && !RegExp(r'^\+213[1-9]\d{7,8}$').hasMatch(s)) {
    return null;
  }
  return s;
}

/// Contact d'urgence gardé sur le téléphone et sauvegardé sur le compte.
class EmergencyContactNotifier extends StateNotifier<EmergencyContact?> {
  static const _k = 'sos_contact';

  EmergencyContactNotifier({bool autoLoad = true}) : super(null) {
    if (autoLoad) _loading = load();
  }

  Future<void>? _loading;

  /// Attend la lecture du contact gardé sur le téléphone.
  Future<void> ensureLoaded() => _loading ??= load();

  /// Contact récupéré depuis le compte (nouveau téléphone). Les
  /// permissions SMS / caméra seront redemandées à l'ouverture de l'écran.
  Future<void> restore(EmergencyContact c) => save(c);

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_k);
    if (raw == null) return;
    try {
      state = EmergencyContact.fromJson(
          Map<String, dynamic>.from(jsonDecode(raw) as Map));
    } catch (_) {
      state = null;
    }
  }

  Future<void> save(EmergencyContact c) async {
    state = c;
    final p = await SharedPreferences.getInstance();
    await p.setString(_k, jsonEncode(c.toJson()));
  }

  /// Retire le contact et les consentements.
  Future<void> clear() async {
    state = null;
    final p = await SharedPreferences.getInstance();
    await p.remove(_k);
  }
}

final emergencyContactProvider =
    StateNotifierProvider<EmergencyContactNotifier, EmergencyContact?>(
        (ref) => EmergencyContactNotifier());

String _two(int v) => v.toString().padLeft(2, '0');

/// SMS d'alerte (alphabet SMS de base, sans accents, pour rester en SMS
/// classique). Deux SMS au plus avec le lien des photos.
String buildSosSms({
  GeoFix? fix,
  String? photosUrl,
  DateTime? now,
  bool test = false,
}) {
  final t = now ?? DateTime.now();
  final hm = '${_two(t.hour)}:${_two(t.minute)}';
  final b = StringBuffer(test
      ? '${kSosTestPrefix}Simulation de choc a $hm. '
          "Voici ce que tu recevrais en cas d'accident."
      : 'SOS CarAudit365 : choc violent ou chute detecte sur mon telephone a '
          '$hm, sans reponse de ma part. '
          'Appelle-moi. Si je ne reponds pas, appelle le 14 ou le 17.');
  if (fix != null) {
    b.write(' Position : https://maps.google.com/?q='
        '${fix.lat.toStringAsFixed(5)},${fix.lng.toStringAsFixed(5)}'
        ' (+/- ${fix.accuracy.round()} m)');
  } else {
    b.write(' Position indisponible.');
  }
  if (photosUrl != null) b.write(' Photos : $photosUrl');
  return b.toString();
}

/// Début du SMS de simulation (bouton « Tester l'alerte »).
const kSosTestPrefix = 'TEST CarAudit365, rien de grave. ';

/// SMS envoyé quand l'utilisateur annonce qu'il va bien après une alerte.
String buildSosCancelSms({bool photosDeleted = false, DateTime? now}) {
  final t = now ?? DateTime.now();
  return 'CarAudit365 : fausse alerte, je vais bien '
      '(${_two(t.hour)}:${_two(t.minute)}).'
      '${photosDeleted ? ' Les photos ont ete supprimees.' : ''}';
}

/// Lien des photos créé par le serveur.
class SosUpload {
  final String id;
  final String url;
  const SosUpload(this.id, this.url);
}

/// Photos de l'alerte : envoyées au serveur (Cloudflare R2), visibles par
/// lien privé, supprimées automatiquement après 7 jours.
class SosApi {
  final String baseUrl;
  final Future<String?> Function() token;
  final http.Client _http;

  SosApi({required this.baseUrl, required this.token, http.Client? client})
      : _http = client ?? http.Client();

  String get _base => baseUrl.replaceAll(RegExp(r'/+$'), '');

  Future<SosUpload?> upload({
    required List<String> photos,
    GeoFix? fix,
    required DateTime at,
  }) async {
    final t = await token();
    if (t == null) return null;
    final req = http.MultipartRequest('POST', Uri.parse('$_base/sos'))
      ..headers['authorization'] = 'Bearer $t'
      ..fields['at'] = at.toUtc().toIso8601String();
    if (fix != null) {
      req.fields['lat'] = fix.lat.toStringAsFixed(6);
      req.fields['lng'] = fix.lng.toStringAsFixed(6);
      req.fields['accuracy'] = fix.accuracy.round().toString();
    }
    var i = 0;
    for (final p in photos) {
      final f = File(p);
      if (!await f.exists()) continue;
      req.files.add(http.MultipartFile.fromBytes(
          i == 0 ? 'front' : 'back', await f.readAsBytes(),
          filename: '${i == 0 ? 'front' : 'back'}.jpg'));
      if (++i == 2) break;
    }
    final res = await http.Response.fromStream(await _http.send(req));
    if (res.statusCode != 200) return null;
    final d = Map<String, dynamic>.from(jsonDecode(res.body) as Map);
    return SosUpload(d['id'] as String, d['url'] as String);
  }

  /// Clé d'alerte pour l'envoi des photos quand l'application est fermée
  /// (le téléphone n'a alors pas de jeton Google).
  Future<String?> createKey() async {
    final t = await token();
    if (t == null) return null;
    final r = await _http.post(Uri.parse('$_base/sos/key'),
        headers: {'authorization': 'Bearer $t'});
    if (r.statusCode != 200) return null;
    return (jsonDecode(r.body) as Map)['key'] as String?;
  }

  Future<void> revokeKey() async {
    final t = await token();
    if (t == null) return;
    await _http.delete(Uri.parse('$_base/sos/key'),
        headers: {'authorization': 'Bearer $t'});
  }

  Future<void> delete(String id) async {
    final t = await token();
    if (t == null) return;
    await _http.delete(Uri.parse('$_base/sos/${Uri.encodeComponent(id)}'),
        headers: {'authorization': 'Bearer $t'});
  }
}

final sosApiProvider = Provider<SosApi?>((ref) {
  if (kCarauditApiUrl.isEmpty) return null;
  final auth = ref.watch(authServiceProvider);
  return SosApi(baseUrl: kCarauditApiUrl, token: auth.idToken);
});

/// Comment le SMS est parti.
enum SosDelivery {
  /// Envoyé automatiquement par le téléphone.
  sent,

  /// Application SMS ouverte avec le message : il faut appuyer sur Envoyer.
  prefilled,

  /// Échec complet.
  failed,
}

class SosResult {
  final SosDelivery delivery;
  final GeoFix? fix;
  final SosUpload? upload;
  final int photos;
  const SosResult(this.delivery, {this.fix, this.upload, this.photos = 0});
}

/// Fonctions natives de l'alerte (canal caraudit/safety).
class SosNative {
  static const _ch = MethodChannel('caraudit/safety');
  const SosNative();

  /// Demande les permissions SMS, caméra et position.
  Future<Map<String, bool>> requestPermissions(
      {required bool sms, required bool camera}) async {
    try {
      final m = await _ch.invokeMapMethod<String, dynamic>(
          'sosPermissions', {'sms': sms, 'camera': camera});
      return {for (final e in (m ?? {}).entries) e.key: e.value == true};
    } on MissingPluginException {
      return {};
    } on PlatformException {
      return {};
    }
  }

  /// Envoie le SMS sans ouvrir d'application. 'sent', 'no_permission' ou
  /// 'error'.
  Future<String> sendSms(String number, String body) async {
    try {
      return await _ch.invokeMethod<String>(
              'sendSms', {'number': number, 'body': body}) ??
          'error';
    } on MissingPluginException {
      return 'error';
    } on PlatformException {
      return 'error';
    }
  }

  /// Réglages du service Android (alerte quand l'application est fermée).
  /// Renvoie true si la surveillance en arrière-plan tourne.
  Future<bool> configure(EmergencyContact? c,
      {String? key, String? apiUrl}) async {
    try {
      return await _ch.invokeMethod<bool>('sosConfigure', {
            'background': c?.background ?? false,
            'name': c?.name,
            'phone': c?.phone,
            'autoSms': c?.autoSms ?? true,
            'photos': c?.photos ?? true,
            'key': key,
            'api': apiUrl,
          }) ??
          false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  /// true si Android peut arrêter l'application pour économiser la batterie.
  Future<bool> batteryOptimized() async {
    try {
      return await _ch.invokeMethod<bool>('batteryOptimized') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<void> openBatterySettings() async {
    try {
      await _ch.invokeMethod('batterySettings');
    } on MissingPluginException {
      // ignoré
    } on PlatformException {
      // ignoré
    }
  }

  /// Simulation appli fermée : le service Android déclenche l'alerte de
  /// test après [delaySeconds] (le temps de fermer l'application).
  Future<bool> testBackground({int delaySeconds = 10}) async {
    try {
      return await _ch.invokeMethod<bool>(
              'sosTestBackground', {'delay': delaySeconds}) ??
          false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  /// Photo caméra avant puis arrière, sans aperçu. Chemins des JPEG.
  Future<List<String>> capturePhotos() async {
    try {
      final l = await _ch.invokeListMethod<String>('capturePhotos');
      return l ?? const [];
    } on MissingPluginException {
      return const [];
    } on PlatformException {
      return const [];
    }
  }
}

/// Déroulé de l'alerte : position, photos, lien privé, SMS.
class SosService {
  final SosNative native;
  final SafetyService safety;
  final SosApi? api;

  const SosService(
      {this.native = const SosNative(),
      this.safety = const SafetyService(),
      this.api});

  Future<SosResult> trigger(EmergencyContact c,
      {DateTime? now, bool test = false}) async {
    final at = now ?? DateTime.now();
    final geo = await safety.location();
    final fix = geo.fix;
    var photos = const <String>[];
    SosUpload? upload;
    if (c.photos) {
      photos = await native.capturePhotos();
      if (photos.isNotEmpty && api != null) {
        try {
          upload = await api!
              .upload(photos: photos, fix: fix, at: at)
              .timeout(const Duration(seconds: 25));
        } catch (_) {
          upload = null;
        }
      }
      for (final p in photos) {
        try {
          await File(p).delete();
        } catch (_) {}
      }
    }
    final body =
        buildSosSms(fix: fix, photosUrl: upload?.url, now: at, test: test);
    var delivery = SosDelivery.failed;
    if (c.autoSms && await native.sendSms(c.phone, body) == 'sent') {
      delivery = SosDelivery.sent;
    } else if (await safety.sms(body, number: c.phone)) {
      delivery = SosDelivery.prefilled;
    }
    return SosResult(delivery, fix: fix, upload: upload, photos: photos.length);
  }

  /// « Je vais bien » après l'envoi : prévient le contact, supprime les
  /// photos du serveur.
  Future<SosDelivery> cancel(EmergencyContact c, SosResult r) async {
    if (r.upload != null) {
      try {
        await api?.delete(r.upload!.id);
      } catch (_) {}
    }
    final body = buildSosCancelSms(photosDeleted: r.upload != null);
    if (c.autoSms && await native.sendSms(c.phone, body) == 'sent') {
      return SosDelivery.sent;
    }
    return await safety.sms(body, number: c.phone)
        ? SosDelivery.prefilled
        : SosDelivery.failed;
  }
}

final sosServiceProvider =
    Provider<SosService>((ref) => SosService(api: ref.watch(sosApiProvider)));
