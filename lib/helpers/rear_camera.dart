import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

/// Photo ou vidéo : l'appareil photo s'ouvre TOUJOURS sur la caméra arrière.
///
/// image_picker ne sait que « préférer » la caméra avant ; sur Android on
/// passe donc par une intention native qui force la caméra arrière
/// (MainActivity.captureRear). Galerie et autres plateformes : image_picker.
class RearCamera {
  static const _ch = MethodChannel('caraudit/safety');

  static Future<XFile?> pick({
    required ImageSource source,
    bool video = false,
    double? maxWidth,
    int imageQuality = 85,
    Duration maxDuration = const Duration(seconds: 60),
  }) async {
    if (source == ImageSource.camera && !kIsWeb && Platform.isAndroid) {
      try {
        final path = await _ch.invokeMethod<String>('captureRear',
            {'video': video, 'maxSeconds': maxDuration.inSeconds});
        if (path == null) return null;
        if (!video && maxWidth != null) {
          await compute(_shrink, (path, maxWidth.round(), imageQuality));
        }
        return XFile(path);
      } on PlatformException catch (e) {
        if (e.code == 'denied') return null;
      } on MissingPluginException {
        // Repli sur image_picker ci-dessous.
      }
    }
    final picker = ImagePicker();
    return video
        ? picker.pickVideo(
            source: source,
            preferredCameraDevice: CameraDevice.rear,
            maxDuration: maxDuration)
        : picker.pickImage(
            source: source,
            preferredCameraDevice: CameraDevice.rear,
            maxWidth: maxWidth,
            imageQuality: imageQuality);
  }
}

/// Réduit la photo (largeur max, JPEG) et applique l'orientation EXIF.
Future<void> _shrink((String, int, int) a) async {
  final (path, maxWidth, quality) = a;
  final f = File(path);
  final decoded = img.decodeImage(await f.readAsBytes());
  if (decoded == null) return;
  var im = img.bakeOrientation(decoded);
  if (im.width > maxWidth) im = img.copyResize(im, width: maxWidth);
  await f.writeAsBytes(img.encodeJpg(im, quality: quality), flush: true);
}
