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
    await expectLater(
        s.acceptInvite('a', a.code), throwsA(isA<SocialException>()));
    await s.acceptInvite('b', a.code);
    await expectLater(
        s.acceptInvite('b', a.code), throwsA(isA<SocialException>()));
    final ca = await s.contacts('a').first;
    final cb = await s.contacts('b').first;
    expect(ca.single.profile.uid, 'b');
    expect(cb.single.invitedMe, isTrue);
  });

  test('friend requests: send, mutual accept, duplicates', () async {
    final s = MemorySocialCloud();
    final a = await s.ensureProfile('a', 'Amine');
    final b = await s.ensureProfile('b', 'Luka');
    expect(await s.requestFriend('a', 'Amine', b), isFalse);
    await expectLater(
        s.requestFriend('a', 'Amine', b), throwsA(isA<SocialException>()));
    // B ajoute A alors que A l'a déjà demandé : amis directement.
    expect(await s.requestFriend('b', 'Luka', a), isTrue);
    final l = (await s.friends('a').first).single;
    expect(l.accepted, isTrue);
    await s.removeFriend(l);
    expect(await s.friends('b').first, isEmpty);
  });
  test('profil public : présentation et wilaya', () async {
    final c = MemorySocialCloud();
    await c.ensureProfile('a', 'Luka K');
    await c.updateProfile('a', bio: 'Pièces VW', wilaya: '25 Constantine');
    final p = await c.profile('a');
    expect(p!.bio, 'Pièces VW');
    expect(p.wilaya, '25 Constantine');
    expect(p.name, 'Luka');
  });
}
