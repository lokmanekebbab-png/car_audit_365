import 'package:caraudit/marketplace/calls.dart';
import 'package:caraudit/marketplace/chat_crypto.dart';
import 'package:caraudit/marketplace/chat_service.dart';
import 'package:caraudit/marketplace/market_cloud.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('signalisation d\'appel chiffrée de bout en bout', () async {
    final cloud = MemoryMarketCloud();
    final vault = MemoryKeyVault();
    final cc =
        CallCrypto(ChatService(cloud, ChatCrypto(vault)), ChatCrypto(vault));
    final sig = MemoryCallSignaling();
    await ChatService(cloud, ChatCrypto(vault)).ensureKey('b');
    final k = await cc.keysFor('a', 'b');
    var call = CallInfo(
        id: sig.newId(),
        caller: 'a',
        callee: 'b',
        video: true,
        sp: k.mine,
        rp: k.other,
        createdAt: DateTime.now());
    final offer = await cc
        .seal(call, 'a', 'offer', {'sdp': 'v=0 fingerprint', 'type': 'offer'});
    expect(offer.contains('fingerprint'), isFalse);
    call = CallInfo(
        id: call.id,
        caller: 'a',
        callee: 'b',
        video: true,
        offer: offer,
        sp: k.mine,
        rp: k.other,
        createdAt: call.createdAt);
    await sig.create(call);
    expect((await sig.ringing('b').first).single.id, call.id);
    // L'appelé lit l'offre ; une offre déplacée (autre type) est refusée.
    final o = await cc.open(call, 'b', 'a', 'offer', offer);
    expect(o['sdp'], 'v=0 fingerprint');
    await expectLater(cc.open(call, 'b', 'a', 'answer', offer),
        throwsA(isA<CallException>()));
    final ans =
        await cc.seal(call, 'b', 'answer', {'sdp': 'ans', 'type': 'answer'});
    await sig.accept(call.id, ans);
    final c2 = (await sig.watch(call.id).first)!;
    expect(c2.status, CallStatus.accepted);
    expect((await cc.open(call, 'a', 'b', 'answer', c2.answer))['sdp'], 'ans');
    expect(CallCrypto.safetyCode(call), ChatCrypto.safetyCode(k.other, k.mine));
    await expectLater(cc.keysFor('a', 'nobody'), throwsA(isA<CallException>()));
  });

  test('un message envoyé déclenche la notification de l\'autre', () async {
    final cloud = MemoryMarketCloud();
    final vault = MemoryKeyVault();
    final sent = <String>[];
    final a = ChatService(cloud, ChatCrypto(vault), onSent: sent.add);
    await ChatService(cloud, ChatCrypto(vault)).ensureKey('b');
    final t = await a.openDirect(
        me: 'a', myName: 'A', other: 'b', otherName: 'B');
    await a.sendText(t, 'a', 'salut');
    expect(sent, [t.id]);
  });
}
