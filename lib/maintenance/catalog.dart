// Base CarAudit365 de photos de voitures, alimentée par les utilisateurs.
//
// Les photos sont classées automatiquement par marque et modèle (données du
// VIN et de la fiche véhicule), sans API externe. Avant l'envoi, les plaques
// sont floutées sur le téléphone. Aucune donnée d'identité, de plaque ni de
// VIN n'est stockée dans la base partagée (loi n° 18-07). Chaque photo est
// relue par un administrateur avant d'être visible.

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image_picker/image_picker.dart' show XFile;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image/image.dart' as img;

/// « Renault », « RENAULT » → « renault » ; « Clio 4 » → « clio-4 ».
String catalogSlug(String? s) {
  const accents = {
    'à': 'a',
    'â': 'a',
    'ä': 'a',
    'é': 'e',
    'è': 'e',
    'ê': 'e',
    'ë': 'e',
    'î': 'i',
    'ï': 'i',
    'ô': 'o',
    'ö': 'o',
    'ù': 'u',
    'û': 'u',
    'ü': 'u',
    'ç': 'c',
  };
  final low =
      (s ?? '').toLowerCase().split('').map((c) => accents[c] ?? c).join();
  return low
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
}

/// Clé de classement : la marque et le premier mot du modèle
/// (« Clio 4 Limited » et « Clio IV » rejoignent la famille « clio »).
(String, String) catalogFamily(String? make, String? model) {
  final m = catalogSlug(model).split('-').where((x) => x.isNotEmpty).toList();
  return (catalogSlug(make), m.isEmpty ? '' : m.first);
}

enum CatalogStatus { pending, approved, rejected }

class CatalogPhoto {
  final String id;
  final String make; // slug
  final String model; // famille (slug)
  final String? makeLabel;
  final String? modelLabel;
  final int? year;
  final String? color;
  final String? view; // Face avant, Arrière, Profil
  final String key; // clé R2 (c/...)
  final String uid;
  final int platesBlurred;
  final CatalogStatus status;
  final DateTime createdAt;

  const CatalogPhoto({
    required this.id,
    required this.make,
    required this.model,
    this.makeLabel,
    this.modelLabel,
    this.year,
    this.color,
    this.view,
    required this.key,
    required this.uid,
    this.platesBlurred = 0,
    this.status = CatalogStatus.pending,
    required this.createdAt,
  });

  Map<String, Object?> toMap() => {
        'make': make,
        'model': model,
        if (makeLabel != null) 'makeLabel': makeLabel,
        if (modelLabel != null) 'modelLabel': modelLabel,
        if (year != null) 'year': year,
        if (color != null) 'color': color,
        if (view != null) 'view': view,
        'key': key,
        'uid': uid,
        'platesBlurred': platesBlurred,
        'status': status.name,
        'createdAt': createdAt,
      };

  factory CatalogPhoto.fromMap(String id, Map<String, dynamic> m) =>
      CatalogPhoto(
        id: id,
        make: m['make'] as String? ?? '',
        model: m['model'] as String? ?? '',
        makeLabel: m['makeLabel'] as String?,
        modelLabel: m['modelLabel'] as String?,
        year: (m['year'] as num?)?.toInt(),
        color: m['color'] as String?,
        view: m['view'] as String?,
        key: m['key'] as String? ?? '',
        uid: m['uid'] as String? ?? '',
        platesBlurred: (m['platesBlurred'] as num?)?.toInt() ?? 0,
        status: CatalogStatus.values.firstWhere((s) => s.name == m['status'],
            orElse: () => CatalogStatus.pending),
        createdAt: switch (m['createdAt']) {
          Timestamp t => t.toDate(),
          DateTime d => d,
          _ => DateTime.fromMillisecondsSinceEpoch(0),
        },
      );
}

abstract class CatalogRepository {
  Future<void> add(CatalogPhoto p);

  /// Photos validées d'une famille (marque + modèle).
  Future<List<CatalogPhoto>> approved(String make, String model,
      {int limit = 12});
}

class FirestoreCatalogRepository implements CatalogRepository {
  CollectionReference<Map<String, dynamic>> get _col =>
      FirebaseFirestore.instance.collection('catalog');

  @override
  Future<void> add(CatalogPhoto p) => _col.add({
        ...p.toMap(),
        'status': CatalogStatus.pending.name,
        'createdAt': FieldValue.serverTimestamp(),
      });

  @override
  Future<List<CatalogPhoto>> approved(String make, String model,
      {int limit = 12}) async {
    final q = await _col
        .where('make', isEqualTo: make)
        .where('model', isEqualTo: model)
        .where('status', isEqualTo: CatalogStatus.approved.name)
        .limit(limit)
        .get();
    return q.docs.map((d) => CatalogPhoto.fromMap(d.id, d.data())).toList();
  }
}

class MemoryCatalogRepository implements CatalogRepository {
  final List<CatalogPhoto> photos;
  MemoryCatalogRepository([List<CatalogPhoto>? p]) : photos = [...?p];

  @override
  Future<void> add(CatalogPhoto p) async => photos.add(p);

  @override
  Future<List<CatalogPhoto>> approved(String make, String model,
          {int limit = 12}) async =>
      photos
          .where((p) =>
              p.make == make &&
              p.model == model &&
              p.status == CatalogStatus.approved)
          .take(limit)
          .toList();
}

final catalogRepositoryProvider =
    Provider<CatalogRepository>((ref) => FirestoreCatalogRepository());

/// Photos validées d'un modèle, à partir de la marque et du modèle bruts.
final catalogPhotosProvider = FutureProvider.autoDispose
    .family<List<CatalogPhoto>, (String?, String?)>((ref, mm) async {
  final (make, model) = catalogFamily(mm.$1, mm.$2);
  if (make.isEmpty || model.isEmpty) return const [];
  try {
    return await ref.watch(catalogRepositoryProvider).approved(make, model);
  } catch (_) {
    return const [];
  }
});

// ---------------------------------------------------------------------------
// Floutage des plaques, sur le téléphone (ML Kit hors ligne).
// ---------------------------------------------------------------------------

/// Texte qui ressemble à une plaque (algérienne « 00327 119 25 » ou étrangère).
bool isPlateLike(String text) {
  final t = text.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
  final digits = t.replaceAll(RegExp(r'[^0-9]'), '').length;
  if (RegExp(r'^\d{8,11}$').hasMatch(t)) return true; // Algérie
  if (RegExp(r'^[A-Z]{2}\d{3}[A-Z]{2}$').hasMatch(t)) return true; // France
  return t.length >= 5 && t.length <= 12 && digits >= 4;
}

class BlurResult {
  final Uint8List jpeg;
  final int plates;
  const BlurResult(this.jpeg, this.plates);
}

abstract class PlateBlurrer {
  Future<BlurResult> blur(XFile photo);
}

/// Floute les zones de texte qui ressemblent à une plaque, et réduit la photo
/// (1280 px max). Les métadonnées (GPS, appareil) sont retirées.
class MlKitPlateBlurrer implements PlateBlurrer {
  @override
  Future<BlurResult> blur(XFile photo) async {
    // Site web : pas de lecture de plaque dans le navigateur, donc pas de
    // partage dans la base commune (la photo resterait non floutée).
    if (kIsWeb) throw UnsupportedError('plate blur on web');
    final rec = TextRecognizer(script: TextRecognitionScript.latin);
    final List<Rect> boxes;
    try {
      final r = await rec.processImage(InputImage.fromFilePath(photo.path));
      boxes = [
        for (final b in r.blocks)
          for (final l in b.lines)
            if (isPlateLike(l.text))
              Rect(l.boundingBox.left, l.boundingBox.top, l.boundingBox.width,
                  l.boundingBox.height),
      ];
    } finally {
      await rec.close();
    }
    return BlurResult(
        blurRegions(await photo.readAsBytes(), boxes), boxes.length);
  }
}

/// Floute (pixellise fortement) chaque zone, avec une marge, puis réencode en
/// JPEG sans métadonnées.
Uint8List blurRegions(Uint8List bytes, List<Rect> boxes, {int maxSide = 1280}) {
  var im = img.decodeImage(bytes);
  if (im == null) throw const FormatException('image');
  im = img.bakeOrientation(im);
  final scale = math.max(im.width, im.height) > maxSide
      ? maxSide / math.max(im.width, im.height)
      : 1.0;
  for (final r in boxes) {
    final mx = r.width * .25, my = r.height * .6;
    final x = (r.left - mx).clamp(0, im.width - 1).toInt();
    final y = (r.top - my).clamp(0, im.height - 1).toInt();
    final w = (r.width + 2 * mx).clamp(1, im.width - x).toInt();
    final h = (r.height + 2 * my).clamp(1, im.height - y).toInt();
    final part = img.copyCrop(im, x: x, y: y, width: w, height: h);
    final px = img.pixelate(img.gaussianBlur(part, radius: 12),
        size: math.max(8, h ~/ 3));
    img.compositeImage(im, px, dstX: x, dstY: y);
  }
  if (scale < 1) {
    im = img.copyResize(im,
        width: (im.width * scale).round(), height: (im.height * scale).round());
  }
  im.exif = img.ExifData();
  return Uint8List.fromList(img.encodeJpg(im, quality: 82));
}

/// Rectangle simple (évite d'importer dart:ui dans les tests purs).
typedef Rect = math.Rectangle<num>;

final plateBlurrerProvider =
    Provider<PlateBlurrer>((ref) => MlKitPlateBlurrer());
