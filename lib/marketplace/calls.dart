// Appels audio / vidéo entre utilisateurs (WebRTC).
//
// Chiffrement de bout en bout :
//  * le son et l'image circulent en SRTP, chiffrés par une clé négociée en
//    DTLS directement entre les deux téléphones ;
//  * l'offre et la réponse (qui contiennent les empreintes DTLS) ainsi que
//    les candidats réseau sont eux-mêmes chiffrés avec les clés X25519 de la
//    messagerie : ni Firebase, ni le serveur, ni le relais TURN ne peuvent les
//    lire ni les remplacer pour s'interposer.

import 'dart:async';
import 'dart:convert';

import 'package:caraudit/api/credits/credits_api.dart';
import 'package:caraudit/auth/auth_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import 'chat_crypto.dart';
import 'chat_service.dart';
import 'market_cloud.dart';

enum CallStatus { ringing, accepted, declined, ended, missed }

/// Durée maximale de sonnerie.
const kCallRingTimeout = Duration(seconds: 45);

class CallInfo {
  final String id;
  final String caller, callee, callerName;
  final bool video;
  final CallStatus status;
  final String offer, answer; // chiffrés (base64)
  final String sp, rp; // clés publiques utilisées (appelant, appelé)
  final DateTime createdAt;
  const CallInfo(
      {required this.id,
      required this.caller,
      required this.callee,
      this.callerName = '',
      this.video = false,
      this.status = CallStatus.ringing,
      this.offer = '',
      this.answer = '',
      this.sp = '',
      this.rp = '',
      required this.createdAt});

  String otherUid(String me) => me == caller ? callee : caller;

  Map<String, dynamic> toCreateMap() => {
        'caller': caller,
        'callee': callee,
        'callerName': callerName,
        'video': video,
        'status': CallStatus.ringing.name,
        'offer': offer,
        'sp': sp,
        'rp': rp,
      };

  factory CallInfo.fromMap(String id, Map<String, dynamic> m) => CallInfo(
        id: id,
        caller: '${m['caller'] ?? ''}',
        callee: '${m['callee'] ?? ''}',
        callerName: '${m['callerName'] ?? ''}',
        video: m['video'] == true,
        status:
            CallStatus.values.where((e) => e.name == m['status']).firstOrNull ??
                CallStatus.ended,
        offer: '${m['offer'] ?? ''}',
        answer: '${m['answer'] ?? ''}',
        sp: '${m['sp'] ?? ''}',
        rp: '${m['rp'] ?? ''}',
        createdAt: (m['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      );

  CallInfo copyWith({CallStatus? status, String? answer}) => CallInfo(
      id: id,
      caller: caller,
      callee: callee,
      callerName: callerName,
      video: video,
      status: status ?? this.status,
      offer: offer,
      answer: answer ?? this.answer,
      sp: sp,
      rp: rp,
      createdAt: createdAt);
}

class IceMsg {
  final String id, from, cipher;
  const IceMsg(this.id, this.from, this.cipher);
}

class CallException implements Exception {
  final String code; // peer_no_key | unreadable | busy | permission
  const CallException(this.code);
}

/// Signalisation : où se croisent offre, réponse et candidats (chiffrés).
abstract class CallSignaling {
  String newId();
  Future<void> create(CallInfo c);
  Stream<CallInfo?> watch(String id);
  Stream<List<CallInfo>> ringing(String me);
  Future<void> accept(String id, String answer);
  Future<void> decline(String id);
  Future<void> end(String id, {bool missed = false});
  Future<void> addIce(String id, String from, String cipher);
  Stream<List<IceMsg>> ice(String id);

  /// Serveurs STUN / TURN (identifiants temporaires du relais).
  Future<List<Map<String, dynamic>>> iceServers();
}

const kDefaultIce = [
  {
    'urls': ['stun:stun.cloudflare.com:3478', 'stun:stun.l.google.com:19302']
  }
];

class FirestoreCallSignaling implements CallSignaling {
  final String baseUrl;
  final Future<String?> Function() token;
  FirestoreCallSignaling({required this.baseUrl, required this.token});

  FirebaseFirestore get _db => FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _calls =>
      _db.collection('calls');

  @override
  String newId() => _calls.doc().id;

  @override
  Future<void> create(CallInfo c) => _calls
      .doc(c.id)
      .set({...c.toCreateMap(), 'createdAt': FieldValue.serverTimestamp()});

  @override
  Stream<CallInfo?> watch(String id) => _calls
      .doc(id)
      .snapshots()
      .map((d) => d.exists ? CallInfo.fromMap(d.id, d.data()!) : null);

  @override
  Stream<List<CallInfo>> ringing(String me) => _calls
      .where('callee', isEqualTo: me)
      .where('status', isEqualTo: CallStatus.ringing.name)
      .snapshots()
      .map((s) => [for (final d in s.docs) CallInfo.fromMap(d.id, d.data())]);

  @override
  Future<void> accept(String id, String answer) => _calls
      .doc(id)
      .update({'status': CallStatus.accepted.name, 'answer': answer});

  @override
  Future<void> decline(String id) =>
      _calls.doc(id).update({'status': CallStatus.declined.name});

  @override
  Future<void> end(String id, {bool missed = false}) => _calls.doc(id).update({
        'status': (missed ? CallStatus.missed : CallStatus.ended).name,
        'endedAt': FieldValue.serverTimestamp(),
      });

  @override
  Future<void> addIce(String id, String from, String cipher) => _calls
      .doc(id)
      .collection('ice')
      .add({'from': from, 'c': cipher, 'at': FieldValue.serverTimestamp()});

  @override
  Stream<List<IceMsg>> ice(String id) =>
      _calls.doc(id).collection('ice').snapshots().map((s) => [
            for (final d in s.docs)
              IceMsg(d.id, '${d.data()['from']}', '${d.data()['c']}')
          ]);

  @override
  Future<List<Map<String, dynamic>>> iceServers() async {
    try {
      final t = await token();
      final r = await http.get(Uri.parse('$baseUrl/turn'), headers: {
        if (t != null) 'authorization': 'Bearer $t'
      }).timeout(const Duration(seconds: 8));
      if (r.statusCode != 200) return kDefaultIce;
      final l = (jsonDecode(r.body)['iceServers'] as List?) ?? const [];
      final out = [
        for (final s in l)
          if (s is Map) Map<String, dynamic>.from(s)
      ];
      return out.isEmpty ? kDefaultIce : out;
    } catch (_) {
      return kDefaultIce;
    }
  }
}

/// Version en mémoire (tests, captures).
class MemoryCallSignaling implements CallSignaling {
  final Map<String, CallInfo> calls = {};
  final Map<String, List<IceMsg>> ices = {};
  final _tick = StreamController<void>.broadcast();
  int _n = 0;

  Stream<T> _w<T>(T Function() read) async* {
    yield read();
    yield* _tick.stream.map((_) => read());
  }

  void _changed() => _tick.add(null);

  @override
  String newId() => 'call${++_n}';

  @override
  Future<void> create(CallInfo c) async {
    calls[c.id] = c;
    _changed();
  }

  @override
  Stream<CallInfo?> watch(String id) => _w(() => calls[id]);

  @override
  Stream<List<CallInfo>> ringing(String me) => _w(() => calls.values
      .where((c) => c.callee == me && c.status == CallStatus.ringing)
      .toList());

  @override
  Future<void> accept(String id, String answer) async {
    calls[id] =
        calls[id]!.copyWith(status: CallStatus.accepted, answer: answer);
    _changed();
  }

  @override
  Future<void> decline(String id) async {
    calls[id] = calls[id]!.copyWith(status: CallStatus.declined);
    _changed();
  }

  @override
  Future<void> end(String id, {bool missed = false}) async {
    calls[id] = calls[id]!
        .copyWith(status: missed ? CallStatus.missed : CallStatus.ended);
    _changed();
  }

  @override
  Future<void> addIce(String id, String from, String cipher) async {
    final l = ices[id] ??= [];
    l.add(IceMsg('i${l.length}', from, cipher));
    _changed();
  }

  @override
  Stream<List<IceMsg>> ice(String id) =>
      _w(() => List.of(ices[id] ?? const <IceMsg>[]));

  @override
  Future<List<Map<String, dynamic>>> iceServers() async => kDefaultIce;
}

/// Chiffrement de la signalisation avec les clés de la messagerie.
class CallCrypto {
  final ChatService chat;
  final ChatCrypto crypto;
  CallCrypto(this.chat, this.crypto);

  static String _aad(String callId, String from, String kind) =>
      'call|$callId|$from|$kind';

  /// Clés (moi, l'autre) pour un nouvel appel sortant.
  Future<({String mine, String other})> keysFor(String me, String other) async {
    final mine = await chat.ensureKey(me);
    final o = await chat.cloud.publicKey(other);
    if (o == null) throw const CallException('peer_no_key');
    return (mine: mine, other: o);
  }

  /// Clé publique de l'autre participant telle qu'enregistrée dans l'appel.
  static String peerPub(CallInfo c, String me) => me == c.caller ? c.rp : c.sp;

  Future<String> seal(
      CallInfo c, String me, String kind, Map<String, dynamic> payload) async {
    final b = await crypto.encrypt(
        uid: me,
        threadId: c.id,
        otherPub: me == c.caller ? c.rp : c.sp,
        data: utf8.encode(jsonEncode(payload)),
        aad: _aad(c.id, me, kind));
    return base64Encode(b);
  }

  Future<Map<String, dynamic>> open(
      CallInfo c, String me, String from, String kind, String cipher) async {
    final clear = await crypto.decrypt(
        uid: me,
        threadId: c.id,
        otherPub: me == c.caller ? c.rp : c.sp,
        data: base64Decode(cipher),
        aad: _aad(c.id, from, kind));
    if (clear == null) throw const CallException('unreadable');
    return Map<String, dynamic>.from(jsonDecode(utf8.decode(clear)) as Map);
  }

  /// Code de sécurité de l'appel (le même que celui de la messagerie).
  static String safetyCode(CallInfo c) => ChatCrypto.safetyCode(c.sp, c.rp);
}

final callSignalingProvider = Provider<CallSignaling>((ref) =>
    FirestoreCallSignaling(
        baseUrl: kCarauditApiUrl,
        token: () => ref.read(authServiceProvider).idToken()));

final callCryptoProvider = Provider<CallCrypto>((ref) => CallCrypto(
    ref.watch(chatServiceProvider), ChatCrypto(ref.watch(keyVaultProvider))));

/// Appels entrants qui sonnent (récents seulement).
final incomingCallsProvider = StreamProvider<List<CallInfo>>((ref) {
  final me = ref.watch(currentMarketUserProvider);
  if (me == null) return Stream.value(const []);
  return ref.watch(callSignalingProvider).ringing(me.uid).map((l) => l
      .where((c) =>
          DateTime.now().difference(c.createdAt) <
          kCallRingTimeout + const Duration(seconds: 5))
      .toList());
});
