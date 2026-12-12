import 'dart:convert';
import 'dart:typed_data';

import 'package:caraudit/marketplace/chat_crypto.dart';
import 'package:caraudit/marketplace/chat_service.dart';
import 'package:caraudit/marketplace/market_cloud.dart';
import 'package:caraudit/marketplace/market_models.dart';
import 'package:flutter_test/flutter_test.dart';

CarListing _listing() => CarListing.fromMap('L1', {
      'make': 'Renault',
      'model': 'Clio 4',
      'year': 2017,
      'price': 2350000,
      'ownerUid': 'seller',
      'sellerName': 'Samir',
      'status': 'published',
    });

void main() {
  test('chiffrement de bout en bout : aller-retour et confidentialité',
      () async {
    final cloud = MemoryMarketCloud();
    // Deux téléphones : chacun sa propre clé privée.
    final seller = ChatService(cloud, ChatCrypto(MemoryKeyVault()));
    final buyer = ChatService(cloud, ChatCrypto(MemoryKeyVault()));
    final spy = ChatService(cloud, ChatCrypto(MemoryKeyVault()));
    await seller.ensureKey('seller');
    final t =
        await buyer.open(listing: _listing(), me: 'buyer', myName: 'Luka');

    await buyer.sendText(t, 'buyer', 'Bonjour, la Clio est dispo ?');
    await seller.sendLocation(t, 'seller', lat: 36.365, lng: 6.6147);
    final photo = Uint8List.fromList(List.generate(5000, (i) => i % 251));
    await buyer.sendMedia(t, 'buyer', MsgType.photo, photo, ext: 'jpg');

    final raw = await cloud.messages(t.id).first;
    expect(raw, hasLength(3));
    // Rien de lisible en ligne.
    expect(utf8.decode(base64Decode(raw[0].cipher), allowMalformed: true),
        isNot(contains('Clio')));
    expect(cloud.media.values.single, isNot(equals(photo)));

    final s0 = await seller.decrypt(t.id, 'seller', raw[0]);
    expect(s0.text, 'Bonjour, la Clio est dispo ?');
    final b1 = await buyer.decrypt(t.id, 'buyer', raw[1]);
    expect(b1.lat, 36.365);
    final b0 = await buyer.decrypt(t.id, 'buyer', raw[0]); // son propre message
    expect(b0.text, startsWith('Bonjour'));
    final s2 = await seller.decrypt(t.id, 'seller', raw[2]);
    expect(await seller.mediaBytes(t.id, 'seller', s2), photo);

    // Un tiers (autre clé) ne peut rien lire.
    final x = await spy.decrypt(t.id, 'seller', raw[0]);
    expect(x.data, isNull);

    // Message déplacé dans une autre conversation : refusé.
    final moved = await seller.decrypt('L2_buyer', 'seller', raw[0]);
    expect(moved.data, isNull);

    // Même code de sécurité des deux côtés.
    expect(await buyer.safetyCode(t, 'buyer'),
        await seller.safetyCode(t, 'seller'));
  });

  test('annonce de démonstration : pas de messagerie', () async {
    final svc = ChatService(MemoryMarketCloud(), ChatCrypto(MemoryKeyVault()));
    final demo =
        CarListing.fromMap('d', {'make': 'Kia', 'status': 'published'});
    expect(() => svc.open(listing: demo, me: 'u', myName: 'x'),
        throwsA(isA<ChatException>()));
  });
}
