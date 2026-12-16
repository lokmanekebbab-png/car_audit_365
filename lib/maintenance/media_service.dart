import 'dart:convert';
import 'dart:typed_data';

import 'package:caraudit/api/credits/credits_api.dart';
import 'package:caraudit/auth/auth_service.dart';
import 'package:caraudit/maintenance/maintenance_model.dart';
import 'package:crypto/crypto.dart' as crypto;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart' show XFile;

class MediaException implements Exception {
  final String code;
  const MediaException(this.code);
  @override
  String toString() => 'MediaException($code)';
}

/// Fichier choisi dans l'application, avant envoi.
class PendingMedia {
  final XFile file;
  final bool video;
  final bool live;
  final MediaPhase phase;
  String category;
  String? note;
  final DateTime capturedAt;
  final double? lat;
  final double? lng;

  PendingMedia({
    required this.file,
    required this.video,
    required this.live,
    required this.phase,
    required this.category,
    required this.capturedAt,
    this.note,
    this.lat,
    this.lng,
  });

  String get ext {
    // Site web : le chemin est une adresse « blob: », l'extension est
    // dans le nom du fichier.
    final p = (file.name.contains('.') ? file.name : file.path).toLowerCase();
    final i = p.lastIndexOf('.');
    final e = i < 0 ? '' : p.substring(i + 1);
    return e.isEmpty ? (video ? 'mp4' : 'jpg') : e;
  }
}

/// Envoi et lecture des photos/vidéos du carnet (Cloudflare R2 via le
/// serveur CarAudit365). Les fichiers sont privés : le jeton Firebase de
/// l'utilisateur est exigé pour les lire.
abstract class MediaService {
  static const maxPhoto = 10 * 1024 * 1024;
  static const maxVideo = 60 * 1024 * 1024;

  Future<MediaItem> upload(PendingMedia m,
      {required String vin, required String entryId, int? mileage});
  Future<Uint8List> download(String key);
  Future<void> delete(String key);

  /// Photo (déjà floutée) pour la base partagée, classée par marque/modèle.
  /// Retourne la clé R2 « c/marque/modele/... ».
  Future<String> uploadCatalog(Uint8List jpeg,
      {required String make, required String model});
}

String sha256Of(List<int> bytes) => crypto.sha256.convert(bytes).toString();

class HttpMediaService implements MediaService {
  final String baseUrl;
  final Future<String?> Function() token;
  final http.Client _http;
  HttpMediaService(
      {required this.baseUrl, required this.token, http.Client? client})
      : _http = client ?? http.Client();

  Future<Map<String, String>> _auth() async {
    final t = await token();
    if (t == null) throw const MediaException('login_required');
    return {'authorization': 'Bearer $t'};
  }

  @override
  Future<MediaItem> upload(PendingMedia m,
      {required String vin, required String entryId, int? mileage}) async {
    final bytes = await m.file.readAsBytes();
    if (bytes.length >
        (m.video ? MediaService.maxVideo : MediaService.maxPhoto)) {
      throw const MediaException('too_large');
    }
    final local = sha256Of(bytes);
    final uri = Uri.parse('$baseUrl/media').replace(queryParameters: {
      'vin': vin,
      'entry': entryId,
      'ext': m.ext,
      'source': m.live ? 'live' : 'import',
      'phase': m.phase.code,
    });
    final r = await _http.put(uri,
        headers: {...await _auth(), 'content-type': 'application/octet-stream'},
        body: bytes);
    final d =
        jsonDecode(r.body.isEmpty ? '{}' : r.body) as Map<String, dynamic>;
    if (r.statusCode != 200)
      throw MediaException(d['error']?.toString() ?? 'http_${r.statusCode}');
    // L'empreinte calculée par le serveur doit être identique à la nôtre.
    if (d['sha256'] != local) throw const MediaException('hash_mismatch');
    return MediaItem(
      key: d['key'] as String,
      video: m.video,
      phase: m.phase,
      category: m.category,
      capturedAt: m.capturedAt,
      mileage: mileage,
      live: m.live,
      sha256: local,
      size: bytes.length,
      lat: m.lat,
      lng: m.lng,
      note: m.note,
    );
  }

  @override
  Future<String> uploadCatalog(Uint8List jpeg,
      {required String make, required String model}) async {
    if (jpeg.length > MediaService.maxPhoto)
      throw const MediaException('too_large');
    final uri = Uri.parse('$baseUrl/catalog')
        .replace(queryParameters: {'make': make, 'model': model, 'ext': 'jpg'});
    final r = await _http.put(uri,
        headers: {...await _auth(), 'content-type': 'application/octet-stream'},
        body: jpeg);
    final d =
        jsonDecode(r.body.isEmpty ? '{}' : r.body) as Map<String, dynamic>;
    if (r.statusCode != 200)
      throw MediaException(d['error']?.toString() ?? 'http_${r.statusCode}');
    if (d['sha256'] != sha256Of(jpeg))
      throw const MediaException('hash_mismatch');
    return d['key'] as String;
  }

  @override
  Future<Uint8List> download(String key) async {
    final r = await _http.get(
        Uri.parse('$baseUrl/media/${Uri.encodeComponent(key)}'),
        headers: await _auth());
    if (r.statusCode != 200) throw MediaException('http_${r.statusCode}');
    return r.bodyBytes;
  }

  @override
  Future<void> delete(String key) async {
    await _http.delete(Uri.parse('$baseUrl/media/${Uri.encodeComponent(key)}'),
        headers: await _auth());
  }
}

/// En mémoire (tests et captures).
class MemoryMediaService implements MediaService {
  final files = <String, Uint8List>{};
  var _n = 0;

  @override
  Future<MediaItem> upload(PendingMedia m,
      {required String vin, required String entryId, int? mileage}) async {
    final bytes = await m.file.readAsBytes();
    final h = sha256Of(bytes);
    final key =
        'm/u/$vin/$entryId/${h.substring(0, 16)}-${(_n++).toString().padLeft(6, '0')}.${m.ext}';
    files[key] = bytes;
    return MediaItem(
        key: key,
        video: m.video,
        phase: m.phase,
        category: m.category,
        capturedAt: m.capturedAt,
        mileage: mileage,
        live: m.live,
        sha256: h,
        size: bytes.length,
        lat: m.lat,
        lng: m.lng,
        note: m.note);
  }

  @override
  Future<String> uploadCatalog(Uint8List jpeg,
      {required String make, required String model}) async {
    final key =
        'c/$make/$model/${sha256Of(jpeg).substring(0, 16)}-${(_n++).toString().padLeft(6, '0')}.jpg';
    files[key] = jpeg;
    return key;
  }

  @override
  Future<Uint8List> download(String key) async =>
      files[key] ?? (throw const MediaException('not_found'));

  @override
  Future<void> delete(String key) async => files.remove(key);
}

final mediaServiceProvider = Provider<MediaService>((ref) => HttpMediaService(
    baseUrl: kCarauditApiUrl,
    token: () => ref.read(authServiceProvider).idToken()));

/// Octets d'un média (miniatures), mis en cache le temps de l'écran.
final mediaBytesProvider = FutureProvider.autoDispose.family<Uint8List, String>(
    (ref, key) => ref.watch(mediaServiceProvider).download(key));
