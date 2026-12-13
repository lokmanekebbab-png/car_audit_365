import 'package:caraudit/marketplace/stories.dart';
import 'package:flutter_test/flutter_test.dart';

Story _s(String id, String uid, {int ageH = 1, bool expired = false}) {
  final now = DateTime.now();
  final created = now.subtract(Duration(hours: ageH));
  return Story(
      id: id,
      ownerUid: uid,
      ownerName: uid,
      type: 'text',
      text: id,
      createdAt: created,
      expiresAt: expired
          ? now.subtract(const Duration(minutes: 1))
          : created.add(const Duration(hours: 24)));
}

void main() {
  test('me first, then unseen, then seen; expired hidden', () {
    final g = groupStories(
        [
          _s('a1', 'a', ageH: 1),
          _s('b1', 'b', ageH: 5),
          _s('me1', 'me', ageH: 3),
          _s('c1', 'c', ageH: 2),
          _s('x1', 'x', expired: true),
        ],
        'me',
        {'a1'});
    expect(g.map((e) => e.uid).toList(), ['me', 'c', 'b', 'a']);
  });

  test('stories of one user grouped oldest first', () {
    final g = groupStories(
        [_s('a2', 'a', ageH: 1), _s('a1', 'a', ageH: 4)], null, {});
    expect(g.single.stories.map((e) => e.id).toList(), ['a1', 'a2']);
  });
}
