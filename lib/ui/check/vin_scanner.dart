import 'package:caraudit/helpers/vin_ocr.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

/// Prend une photo (carte grise, pare-brise, portière) et lit le VIN avec
/// la reconnaissance de texte ML Kit, sur le téléphone, sans Internet.
/// Renvoie le VIN choisi, ou null.
Future<String?> scanVinWithCamera(BuildContext context) async {
  final photo = await ImagePicker()
      .pickImage(source: ImageSource.camera, maxWidth: 2400, imageQuality: 92);
  if (photo == null || !context.mounted) return null;

  final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
  List<String> candidates;
  try {
    final text =
        await recognizer.processImage(InputImage.fromFilePath(photo.path));
    candidates = findVinCandidates(text.text);
  } catch (_) {
    candidates = const [];
  } finally {
    recognizer.close();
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
      ]),
    ),
  );
}
