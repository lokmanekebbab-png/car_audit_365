import 'dart:math';

import 'package:caraudit/marketplace/social.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('invite code format', () {
    final c = newInviteCode(Random(1));
    expect(RegExp(r'^[A-Z0-9]{6}$').hasMatch(c), isTrue);
    expect(normalizeInviteCode(' k7q-2mx '), 'K7Q2MX');
  });

  test('direct thread id is symmetric', () {
    expect(directThreadId('b', 'a'), 'dm_a_b');
    expect(directThreadId('a', 'b'), 'dm_a_b');
  });

  test('accept invite once, contacts both ways', () async {
    final s = MemorySocialCloud();
    final a = await s.ensureProfile('a', 'Amine Benali');
    await s.ensureProfile('b', 'Luka');
    expect(a.name, 'Amine');
    await expectLater(s.acceptInvite('a', a.code),
        throwsA(isA<SocialException>()));
    await s.acceptInvite('b', a.code);
    await expectLater(s.acceptInvite('b', a.code),
        throwsA(isA<SocialException>()));
    final ca = await s.contacts('a').first;
    final cb = await s.contacts('b').first;
    expect(ca.single.profile.uid, 'b');
    expect(cb.single.invitedMe, isTrue);
  });
}
