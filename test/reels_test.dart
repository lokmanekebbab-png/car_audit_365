import 'dart:typed_data';

import 'package:caraudit/marketplace/reels.dart';
import 'package:caraudit/ui/marketplace/boost_screens.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('boost : prix et remise pro identiques au serveur', () {
    expect([for (final p in kBoostPlans) p.price], [200, 500, 1000, 3000]);
    expect([for (final p in kBoostPlans) p.priceFor(pro: true)],
        [160, 400, 800, 2400]);
  });

  test('fil : boostés d\'abord, puis récence + popularité', () {
    final now = DateTime(2026, 12, 13, 12);
    Reel r(String id, {int h = 1, int likes = 0, bool boost = false}) => Reel(
        id: id,
        ownerUid: 'u',
        ownerName: 'U',
        caption: '',
        video: 'v',
        duration: 10,
        likes: likes,
        createdAt: now.subtract(Duration(hours: h)),
        boostUntil: boost ? DateTime.now().add(const Duration(days: 1)) : null);
    final out = rankReels([
      r('old', h: 72, likes: 50),
      r('new', h: 1),
      r('boost', h: 100, boost: true),
      r('gone', h: 1).copyWith(status: 'removed'),
    ], now: now);
    expect(out.map((x) => x.id), ['boost', 'new', 'old']);
  });

  test('j\'aime et commentaires (mémoire)', () async {
    final c = MemoryReelsCloud();
    final r = await c.publish(
        uid: 'a',
        name: 'Luka',
        video: Uint8List(4),
        duration: 20,
        caption: 'Ma Clio',
        topic: 'car');
    await c.setLike(r, 'b', true);
    await c.setLike(r, 'b', true);
    expect(c.reels.first.likes, 1);
    await c.setLike(r, 'b', false);
    expect(c.reels.first.likes, 0);
    await c.addComment(r, 'b', 'Karim', 'Belle voiture');
    expect(c.reels.first.comments, 1);
  });
}
