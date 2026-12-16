import 'dart:io';

import 'package:caraudit/helpers/carte_grise_ocr.dart';
import 'package:caraudit/helpers/rear_camera.dart';
import 'package:caraudit/helpers/vin_ocr.dart';
import 'package:caraudit/helpers/web/web_bridge.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_tesseract_ocr/flutter_tesseract_ocr.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

/// Texte latin de la photo : ML Kit sur le téléphone (hors ligne),
/// Tesseract.js dans le navigateur (site web).
Future<String> _latinText(XFile photo) async {
  if (kIsWeb) return WebBridge.ocr(photo.path, 'eng');
  final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
  try {
    final text =
        await recognizer.processImage(InputImage.fromFilePath(photo.path));
    return text.text;
  } finally {
    recognizer.close();
  }
}

/// Prend une photo (carte grise, pare-brise, portière) et lit le VIN avec
/// la reconnaissance de texte ML Kit, sur le téléphone, sans Internet.
/// Renvoie le VIN choisi, ou null.
Future<String?> scanVinWithCamera(BuildContext context) async {
  final photo = await RearCamera.pick(
      source: ImageSource.camera, maxWidth: 2400, imageQuality: 92);
  if (photo == null || !context.mounted) return null;

  List<String> candidates;
  try {
    candidates = findVinCandidates(await _latinText(photo));
  } catch (_) {
    candidates = const [];
  }
  if (!context.mounted) return null;

  if (candidates.isEmpty) {
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        icon: const Icon(Icons.document_scanner_outlined, size: 40),
        title: Text(c.tr('Aucun VIN détecté')),
        content: Text(c.tr(
            'Rapproche-toi du numéro, évite les reflets et garde le texte bien droit, puis réessaie.')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('OK'))
        ],
      ),
    );
    return null;
  }
  if (candidates.length == 1) return candidates.first;

  return showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (c) => SafeArea(
      child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Text(c.tr('Quel numéro est le VIN ?'),
              style:
                  const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        ),
        for (final v in candidates)
          ListTile(
            leading: const Icon(Icons.qr_code_2),
            title: Text(v,
                style: const TextStyle(
                    letterSpacing: 1.2, fontWeight: FontWeight.w600)),
            onTap: () => Navigator.pop(c, v),
          ),
      ])),
    ),
  );
}

/// Photo de la carte grise algérienne → VIN, immatriculation, année de
/// 1re mise en circulation et énergie. Lecture ML Kit sur le téléphone, sans
/// Internet. Le nom, l'adresse, la date de naissance et la filiation ne sont
/// jamais extraits ; la photo prise est supprimée après la lecture.
Future<CarteGriseData?> scanCarteGrise(BuildContext context) async {
  final source = await showModalBottomSheet<ImageSource>(
    context: context,
    showDragHandle: true,
    builder: (c) => SafeArea(
      child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: Text(c.tr('Prendre la carte grise en photo')),
            onTap: () => Navigator.pop(c, ImageSource.camera)),
        ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: Text(c.tr('Choisir une photo')),
            onTap: () => Navigator.pop(c, ImageSource.gallery)),
      ])),
    ),
  );
  if (source == null || !context.mounted) return null;
  final photo =
      await RearCamera.pick(source: source, maxWidth: 2400, imageQuality: 92);
  if (photo == null || !context.mounted) return null;

  var data = const CarteGriseData();
  try {
    final text = await _latinText(photo);
    var arabic = '';
    try {
      // Marque et énergie ne sont écrites qu'en arabe (ex. نيسان, بنزين).
      arabic = kIsWeb
          ? await WebBridge.ocr(photo.path, 'ara')
          : await FlutterTesseractOcr.extractText(photo.path,
              language: 'ara', args: {'psm': '11'});
    } catch (_) {}
    data = parseCarteGrise(text, arabic: arabic);
    arabic = '';
  } catch (_) {
  } finally {
    // Copie temporaire (cache de l'app) : jamais gardée.
    if (!kIsWeb) {
      try {
        await File(photo.path).delete();
      } catch (_) {}
    }
  }
  if (!context.mounted) return null;

  if (data.isEmpty) {
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        icon: const Icon(Icons.document_scanner_outlined, size: 40),
        title: Text(c.tr('Carte grise illisible')),
        content: Text(c.tr(
            'Pose la carte bien à plat, sans reflet, avec tout le cadre du véhicule visible, puis réessaie.')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('OK'))
        ],
      ),
    );
    return null;
  }

  String two(int n) => n.toString().padLeft(2, '0');
  final reg = data.firstRegistration;
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) {
      Widget row(String label, String? v) => ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: Text(c.tr(label)),
            subtitle: Text(v ?? c.tr('Non trouvé'),
                style: TextStyle(
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                    color: v == null ? Theme.of(c).colorScheme.error : null)),
          );
      return AlertDialog(
        icon: const Icon(Icons.document_scanner_outlined, size: 40),
        title: Text(c.tr('Lu sur la carte grise')),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            row('Numéro VIN', data.vin),
            row('Immatriculation', data.plate),
            row(
                'Date de mise en circulation',
                reg == null
                    ? null
                    : '${two(reg.day)}-${two(reg.month)}-${reg.year}'),
            row('Marque', data.make),
            if (data.fuel != null) row('Carburant', c.tr(data.fuel!)),
            const SizedBox(height: 8),
            Text(
                c.tr(
                    'Seules les données du véhicule sont lues. Nom, prénom, date de naissance et adresse sont ignorés, et la photo est supprimée. Vérifie avant d’enregistrer.'),
                style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(c).colorScheme.onSurfaceVariant)),
          ]),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(c.tr('Annuler'))),
          FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(c.tr('Remplir la fiche'))),
        ],
      );
    },
  );
  return ok == true ? data : null;
}
