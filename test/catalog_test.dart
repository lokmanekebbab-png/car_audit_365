import 'dart:typed_data';

import 'package:caraudit/maintenance/catalog.dart';
import 'package:caraudit/maintenance/media_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() {
  test('classement automatique par marque et modèle', () {
    expect(catalogSlug('Citroën C4 Picasso'), 'citroen-c4-picasso');
    expect(catalogFamily('RENAULT', 'Clio 4 Limited'), ('renault', 'clio'));
    expect(catalogFamily('Renault', 'clio IV'), ('renault', 'clio'));
    expect(catalogFamily('Volkswagen', 'Golf 8 R-Line'), ('volkswagen', 'golf'));
    expect(catalogFamily(null, 'Clio'), ('', 'clio'));
  });

  test('détection des plaques', () {
    expect(isPlateLike('00327 119 25'), isTrue);
    expect(isPlateLike('AB-123-CD'), isTrue);
    expect(isPlateLike('RENAULT'), isFalse);
    expect(isPlateLike('CLIO'), isFalse);
  });

  test('floutage : la zone de la plaque change, la photo est réduite', () {
    final src = img.Image(width: 2000, height: 1000);
    img.fill(src, color: img.ColorRgb8(255, 255, 255));
    // « plaque » : rayures noires et blanches
    for (var x = 800; x < 1200; x += 20) {
      img.fillRect(src, x1: x, y1: 600, x2: x + 9, y2: 680, color: img.ColorRgb8(0, 0, 0));
    }
    final bytes = Uint8List.fromList(img.encodeJpg(src));
    final out = img.decodeJpg(
        blurRegions(bytes, [const Rect(800, 600, 400, 80)]))!;
    expect(out.width, 1280);
    // Après floutage, plus de contraste net entre deux rayures voisines.
    final s = 1280 / 2000;
    final a = out.getPixel((805 * s).round(), (640 * s).round()).r;
    final b = out.getPixel((815 * s).round(), (640 * s).round()).r;
    expect((a - b).abs(), lessThan(60));
  });

  test('base partagée en mémoire : seules les photos validées sont visibles', () async {
    final repo = MemoryCatalogRepository();
    final media = MemoryMediaService();
    final key = await media.uploadCatalog(Uint8List.fromList([1, 2, 3]),
        make: 'renault', model: 'clio');
    expect(key, startsWith('c/renault/clio/'));
    await repo.add(CatalogPhoto(
        id: '1', make: 'renault', model: 'clio', key: key, uid: 'u1', createdAt: DateTime(2026)));
    expect(await repo.approved('renault', 'clio'), isEmpty);
    repo.photos.add(CatalogPhoto(
        id: '2', make: 'renault', model: 'clio', key: key, uid: 'u1',
        status: CatalogStatus.approved, createdAt: DateTime(2026)));
    expect((await repo.approved('renault', 'clio')).single.id, '2');
  });
}
