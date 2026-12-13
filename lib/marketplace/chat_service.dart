import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'chat_crypto.dart';
import 'market_cloud.dart';
import 'package:caraudit/notifications/push_service.dart';
import 'market_models.dart';

class ChatException implements Exception {
  final String code;
  const ChatException(this.code);
  @override
  String toString() => 'ChatException($code)';
}

/// Messagerie chiffrée de bout en bout : tout est chiffré sur le téléphone
/// avant l'envoi et déchiffré sur le téléphone du destinataire.
class ChatService {
  final MarketCloud cloud;
  final ChatCrypto crypto;

  /// Appelé après chaque envoi (notification push de l'autre personne).
  final void Function(String threadId)? onSent;
  ChatService(this.cloud, this.crypto, {this.onSent});

  final Map<String, String> _pubs = {};
  final Set<String> _published = {};

  /// Publie ma clé publique (une fois par session, ou si elle a changé).
  Future<String> ensureKey(String uid) async {
    final mine = await crypto.myPublicKey(uid);
    if (_published.add(uid)) {
      final online = await cloud.publicKey(uid);
      if (online != mine) await cloud.publishKey(uid, mine);
    }
    return mine;
  }

  Future<ChatThread> open(
      {CarListing? listing,
      ChatSubject? subject,
      required String me,
      required String myName}) async {
    final s = subject ?? listing!.chatSubject;
    if (s.ownerUid == null) throw const ChatException('demo_listing');
    if (s.ownerUid == me) throw const ChatException('own_listing');
    await ensureKey(me);
    return cloud.openThread(subject: s, buyerUid: me, buyerName: myName);
  }

  /// Discussion directe avec un contact (ami invité, parrain…).
  Future<ChatThread> openDirect(
      {required String me,
      required String myName,
      required String other,
      required String otherName}) async {
    if (other == me) throw const ChatException('own_listing');
    await ensureKey(me);
    return cloud.openDirect(
        me: me, myName: myName, other: other, otherName: otherName);
  }

  Future<String> _otherPub(ChatThread t, String me) async {
    final other = t.otherUid(me);
    final c = _pubs[other];
    if (c != null) return c;
    final p = await cloud.publicKey(other);
    if (p == null) throw const ChatException('peer_no_key');
    return _pubs[other] = p;
  }

  static String _aad(String thread, String from, String type) =>
      '$thread|$from|$type';

  Future<void> _send(ChatThread t, String me, String type,
      Map<String, dynamic> payload) async {
    final myPub = await ensureKey(me);
    final otherPub = await _otherPub(t, me);
    final c = await crypto.encrypt(
        uid: me,
        threadId: t.id,
        otherPub: otherPub,
        data: utf8.encode(jsonEncode(payload)),
        aad: _aad(t.id, me, type));
    await cloud.send(
        t,
        RawMessage(
            id: '',
            from: me,
            type: type,
            cipher: base64Encode(c),
            senderPub: myPub,
            recipientPub: otherPub,
            at: DateTime.now()));
    onSent?.call(t.id);
  }

  Future<void> sendText(ChatThread t, String me, String text) {
    final body = text.trim();
    if (body.isEmpty) return Future.value();
    if (body.length > kMaxMessageLength) {
      throw const ChatException('too_long');
    }
    return _send(t, me, MsgType.text, {'t': body});
  }

  Future<void> sendLocation(ChatThread t, String me,
          {required double lat, required double lng, double? accuracy}) =>
      _send(t, me, MsgType.location,
          {'lat': lat, 'lng': lng, if (accuracy != null) 'acc': accuracy});

  /// Photo, vidéo ou vocal : chiffré puis envoyé au serveur ; le message
  /// (chiffré lui aussi) contient l'emplacement du fichier.
  Future<void> sendMedia(ChatThread t, String me, String type, Uint8List bytes,
      {required String ext, int? durationMs, String? fileName}) async {
    if (bytes.length > kMaxChatMedia) throw const ChatException('too_large');
    await ensureKey(me);
    final otherPub = await _otherPub(t, me);
    final enc = await crypto.encrypt(
        uid: me,
        threadId: t.id,
        otherPub: otherPub,
        data: bytes,
        aad: _aad(t.id, me, 'media'));
    final key = await cloud.uploadMedia(t.id, enc);
    await _send(t, me, type, {
      'k': key,
      'x': ext,
      'n': bytes.length,
      if (durationMs != null) 'ms': durationMs,
      if (fileName != null)
        'fn': fileName.length > 120 ? fileName.substring(0, 120) : fileName,
    });
  }

  Future<ChatMessage> decrypt(String threadId, String me, RawMessage m) async {
    final otherPub = m.from == me ? m.recipientPub : m.senderPub;
    Map<String, dynamic>? data;
    try {
      final clear = await crypto.decrypt(
          uid: me,
          threadId: threadId,
          otherPub: otherPub,
          data: base64Decode(m.cipher),
          aad: _aad(threadId, m.from, m.type));
      if (clear != null) {
        data = jsonDecode(utf8.decode(clear)) as Map<String, dynamic>;
      }
    } catch (_) {
      data = null;
    }
    return ChatMessage(
        id: m.id,
        from: m.from,
        type: m.type,
        at: m.at,
        data: data,
        otherPub: otherPub);
  }

  /// Télécharge et déchiffre le fichier d'un message.
  Future<Uint8List> mediaBytes(
      String threadId, String me, ChatMessage m) async {
    final key = m.mediaKey;
    if (key == null) throw const ChatException('no_media');
    final enc = await cloud.downloadMedia(key);
    final clear = await crypto.decrypt(
        uid: me,
        threadId: threadId,
        otherPub: m.otherPub,
        data: enc,
        aad: _aad(threadId, m.from, 'media'));
    if (clear == null) throw const ChatException('unreadable');
    return clear;
  }

  /// Code de sécurité de la conversation (à comparer entre les 2 téléphones).
  Future<String?> safetyCode(ChatThread t, String me) async {
    try {
      return ChatCrypto.safetyCode(
          await crypto.myPublicKey(me), await _otherPub(t, me));
    } on ChatException {
      return null;
    }
  }
}

final keyVaultProvider = Provider<KeyVault>((ref) => PrefsKeyVault());

final chatServiceProvider = Provider<ChatService>((ref) => ChatService(
    ref.watch(marketCloudProvider), ChatCrypto(ref.watch(keyVaultProvider)),
    onSent: (tid) =>
        ref.read(pushServiceProvider).notify(PushKind.message, tid)));

/// Messages déchiffrés d'une conversation.
final chatMessagesProvider = StreamProvider.autoDispose
    .family<List<ChatMessage>, ({String threadId, String me})>((ref, a) {
  final svc = ref.watch(chatServiceProvider);
  final cache = <String, ChatMessage>{};
  return ref
      .watch(marketCloudProvider)
      .messages(a.threadId)
      .asyncMap((raw) async {
    final out = <ChatMessage>[];
    for (final m in raw) {
      final k = '${m.id}|${m.cipher.hashCode}';
      out.add(cache[k] ??= await svc.decrypt(a.threadId, a.me, m));
    }
    return out;
  });
});

/// Aperçu déchiffré du dernier message d'une conversation.
final threadPreviewProvider = FutureProvider.autoDispose
    .family<ChatMessage?, ({ChatThread thread, String me})>((ref, a) async {
  final last = a.thread.last;
  if (last == null) return null;
  return ref.watch(chatServiceProvider).decrypt(a.thread.id, a.me, last);
});

/// Fichier déchiffré d'un message (photo, vidéo, vocal), gardé en mémoire
/// le temps de l'écran.
final chatMediaProvider = FutureProvider.autoDispose
    .family<Uint8List, ({String threadId, String me, ChatMessage msg})>(
        (ref, a) =>
            ref.watch(chatServiceProvider).mediaBytes(a.threadId, a.me, a.msg));
