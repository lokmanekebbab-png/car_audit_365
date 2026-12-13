import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:caraudit/auth/auth_service.dart';
import 'package:caraudit/api/credits/credits_api.dart';
import 'package:caraudit/maintenance/media_service.dart' show MediaException;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'market_models.dart';
import 'market_repository.dart';

/// Objet d'une conversation : annonce de voiture ou de pièce.
class ChatSubject {
  final String kind; // 'car' | 'part'
  final String id;
  final String title;
  final int price;
  final String? ownerUid;
  final String sellerName;
  const ChatSubject(
      {required this.kind,
      required this.id,
      required this.title,
      required this.price,
      required this.ownerUid,
      required this.sellerName});
}

extension CarListingChat on CarListing {
  ChatSubject get chatSubject => ChatSubject(
      kind: 'car',
      id: id,
      title: '$title $year',
      price: price,
      ownerUid: ownerUid,
      sellerName: sellerName);
}

/// Conversation acheteur ↔ vendeur à propos d'une annonce.
class ChatThread {
  final String id; // « {annonce}_{acheteur} »
  final String kind; // 'car' | 'part'
  final String listingId;
  final String listingTitle;
  final int price;
  final String sellerUid;
  final String buyerUid;
  final Map<String, String> names;
  final String lastFrom;
  final String lastType; // '' = aucun message
  final RawMessage? last; // aperçu chiffré du dernier message
  final DateTime lastAt;
  final Map<String, DateTime> readAt;

  const ChatThread({
    required this.id,
    this.kind = 'car',
    required this.listingId,
    required this.listingTitle,
    required this.price,
    required this.sellerUid,
    required this.buyerUid,
    this.names = const {},
    this.lastFrom = '',
    this.lastType = '',
    this.last,
    required this.lastAt,
    this.readAt = const {},
  });

  @override
  bool operator ==(Object o) =>
      o is ChatThread &&
      o.id == id &&
      o.lastAt == lastAt &&
      o.last?.cipher == last?.cipher &&
      o.readAt.length == readAt.length;

  @override
  int get hashCode => Object.hash(id, lastAt, last?.cipher);

  static String idFor(String listingId, String buyerUid) =>
      '${listingId}_$buyerUid';

  String otherUid(String me) => me == sellerUid ? buyerUid : sellerUid;
  String otherName(String me) => names[otherUid(me)] ?? '';
  bool iAmSeller(String me) => me == sellerUid;
  bool get isDirect => kind == 'direct';

  bool unreadFor(String me) {
    if (lastType.isEmpty || lastFrom == me) return false;
    final r = readAt[me];
    return r == null || r.isBefore(lastAt);
  }

  Map<String, dynamic> toMap() => {
        'kind': kind,
        'listingId': listingId,
        'listingTitle': listingTitle,
        'price': price,
        'sellerUid': sellerUid,
        'buyerUid': buyerUid,
        'participants': [buyerUid, sellerUid],
        'names': names,
        'lastFrom': '',
        'lastType': '',
      };

  factory ChatThread.fromMap(String id, Map<String, dynamic> m) {
    DateTime d(Object? v) => v is Timestamp
        ? v.toDate()
        : (v is DateTime ? v : DateTime.fromMillisecondsSinceEpoch(0));
    return ChatThread(
      id: id,
      kind: '${m['kind'] ?? 'car'}',
      listingId: '${m['listingId'] ?? ''}',
      listingTitle: '${m['listingTitle'] ?? ''}',
      price: (m['price'] as num?)?.toInt() ?? 0,
      sellerUid: '${m['sellerUid'] ?? ''}',
      buyerUid: '${m['buyerUid'] ?? ''}',
      names: {
        for (final e in ((m['names'] as Map?) ?? const {}).entries)
          '${e.key}': '${e.value}'
      },
      lastFrom: '${m['lastFrom'] ?? ''}',
      lastType: '${m['lastType'] ?? ''}',
      last: m['lastC'] is String
          ? RawMessage(
              id: 'last',
              from: '${m['lastFrom'] ?? ''}',
              type: '${m['lastType'] ?? ''}',
              cipher: m['lastC'] as String,
              senderPub: '${m['lastSp'] ?? ''}',
              recipientPub: '${m['lastRp'] ?? ''}',
              at: d(m['lastAt']))
          : null,
      lastAt: d(m['lastAt']),
      readAt: {
        for (final e in ((m['readAt'] as Map?) ?? const {}).entries)
          '${e.key}': d(e.value)
      },
    );
  }

  ChatThread copyWith(
          {RawMessage? last,
          DateTime? lastAt,
          Map<String, DateTime>? readAt}) =>
      ChatThread(
        id: id,
        kind: kind,
        listingId: listingId,
        listingTitle: listingTitle,
        price: price,
        sellerUid: sellerUid,
        buyerUid: buyerUid,
        names: names,
        lastFrom: last?.from ?? lastFrom,
        lastType: last?.type ?? lastType,
        last: last ?? this.last,
        lastAt: lastAt ?? this.lastAt,
        readAt: readAt ?? this.readAt,
      );
}

/// Types de messages.
abstract final class MsgType {
  static const text = 'text';
  static const voice = 'voice';
  static const photo = 'photo';
  static const video = 'video';
  static const location = 'location';
  static const file = 'file'; // document PDF
  static const all = [text, voice, photo, video, location, file];
}

/// Message tel qu'il est stocké : contenu chiffré (illisible en ligne).
class RawMessage {
  final String id;
  final String from;
  final String type;
  final String cipher; // base64 (nonce + texte chiffré + MAC)
  final String senderPub;
  final String recipientPub;
  final DateTime at;
  const RawMessage(
      {required this.id,
      required this.from,
      required this.type,
      required this.cipher,
      required this.senderPub,
      required this.recipientPub,
      required this.at});

  Map<String, dynamic> toMap() => {
        'from': from,
        'type': type,
        'c': cipher,
        'sp': senderPub,
        'rp': recipientPub,
      };

  factory RawMessage.fromMap(String id, Map<String, dynamic> m) => RawMessage(
        id: id,
        from: '${m['from'] ?? ''}',
        type: '${m['type'] ?? ''}',
        cipher: '${m['c'] ?? ''}',
        senderPub: '${m['sp'] ?? ''}',
        recipientPub: '${m['rp'] ?? ''}',
        at: (m['at'] as Timestamp?)?.toDate() ?? DateTime.now(),
      );
}

/// Message déchiffré sur le téléphone.
class ChatMessage {
  final String id;
  final String from;
  final String type;
  final DateTime at;

  /// Contenu déchiffré ; null si illisible sur cet appareil.
  final Map<String, dynamic>? data;

  /// Clé publique du correspondant utilisée pour ce message.
  final String otherPub;
  const ChatMessage(
      {required this.id,
      required this.from,
      required this.type,
      required this.at,
      this.data,
      this.otherPub = ''});

  String get text => '${data?['t'] ?? ''}';
  String? get mediaKey => data?['k'] as String?;
  int get durationMs => (data?['ms'] as num?)?.toInt() ?? 0;
  double? get lat => (data?['lat'] as num?)?.toDouble();
  double? get lng => (data?['lng'] as num?)?.toDouble();
  String get ext => '${data?['x'] ?? 'bin'}';
  String get fileName => '${data?['fn'] ?? 'document.pdf'}';
  int get size => (data?['n'] as num?)?.toInt() ?? 0;
}

/// Longueur maximale d'un message texte.
const int kMaxMessageLength = 2000;

/// Envoi groupé depuis la galerie.
const int kMaxChatPhotos = 10;
const int kMaxChatVideos = 5;

/// Taille maximale d'un média (vidéo comprise), avant chiffrement.
const int kMaxChatMedia = 25 * 1024 * 1024;

/// Annonces et messagerie en ligne du Marketplace.
abstract class MarketCloud {
  /// Annonces publiées (validées par CarAudit365).
  Stream<List<CarListing>> publishedListings();

  /// Annonces de l'utilisateur, quel que soit leur statut.
  Stream<List<CarListing>> myListings(String uid);

  /// Dépose une annonce : statut « En attente de vérification ». Le VIN
  /// complet est enregistré à part, lisible seulement par le vendeur et
  /// l'administrateur.
  Future<CarListing> submitListing(CarListing l, String fullVin);

  Stream<List<ChatThread>> threads(String uid);
  Stream<List<RawMessage>> messages(String threadId);

  /// Clé publique de chiffrement d'un compte (null si jamais publiée).
  Future<String?> publicKey(String uid);
  Future<void> publishKey(String uid, String pub);

  /// Médias chiffrés (serveur CarAudit365, réservés aux 2 participants).
  Future<String> uploadMedia(String threadId, Uint8List encrypted);
  Future<Uint8List> downloadMedia(String key);

  /// Ouvre (ou crée) la conversation de l'acheteur pour cette annonce.
  Future<ChatThread> openThread(
      {required ChatSubject subject,
      required String buyerUid,
      required String buyerName});

  /// Ouvre (ou crée) une discussion directe entre deux utilisateurs.
  Future<ChatThread> openDirect(
      {required String me,
      required String myName,
      required String other,
      required String otherName});

  Future<void> send(ChatThread t, RawMessage m);
  Future<void> markRead(ChatThread t, String uid);
}

class FirestoreMarketCloud implements MarketCloud {
  final String baseUrl;
  final Future<String?> Function() token;
  final http.Client _http = http.Client();
  FirestoreMarketCloud({required this.baseUrl, required this.token});

  FirebaseFirestore get _db => FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _listings =>
      _db.collection('market_listings');
  CollectionReference<Map<String, dynamic>> get _threads =>
      _db.collection('market_threads');

  @override
  Stream<List<CarListing>> publishedListings() => _listings
      .where('status', isEqualTo: ListingStatus.published.name)
      .snapshots()
      .map((s) => [for (final d in s.docs) CarListing.fromMap(d.id, d.data())]);

  @override
  Stream<List<CarListing>> myListings(String uid) =>
      _listings.where('ownerUid', isEqualTo: uid).snapshots().map((s) => [
            for (final d in s.docs) CarListing.fromMap(d.id, d.data())
          ]..sort((a, b) => b.createdAt.compareTo(a.createdAt)));

  @override
  Future<CarListing> submitListing(CarListing l, String fullVin) async {
    final doc = _listings.doc();
    final batch = _db.batch()
      ..set(doc, {
        ...l.toPublicMap(),
        'status': ListingStatus.awaitingVerification.name,
        'createdAt': FieldValue.serverTimestamp(),
      })
      ..set(doc.collection('private').doc('vin'), {
        'vin': fullVin,
        'vinHash': vinFingerprint(fullVin),
        'ownerUid': l.ownerUid,
      });
    // Particulier : 1 voiture tous les 90 jours (compteur vérifié par les
    // règles Firestore, écrit dans le même lot que l'annonce).
    if (l.sellerType == SellerType.individual) {
      batch.set(
          _db.collection('market_quota').doc(l.ownerUid),
          {'lastCarAt': FieldValue.serverTimestamp(), 'lastCarId': doc.id},
          SetOptions(merge: true));
    }
    await batch.commit();
    return CarListing.fromMap(doc.id, {
      ...l.toPublicMap(),
      'status': ListingStatus.awaitingVerification.name,
    });
  }

  @override
  Stream<List<ChatThread>> threads(String uid) => _threads
      // Pas d'orderBy : il exigerait un index composite créé à la main.
      .where('participants', arrayContains: uid)
      .snapshots()
      .map((s) => [for (final d in s.docs) ChatThread.fromMap(d.id, d.data())]
        ..sort((a, b) => b.lastAt.compareTo(a.lastAt)));

  @override
  Stream<List<RawMessage>> messages(String threadId) => _threads
      .doc(threadId)
      .collection('messages')
      .orderBy('at')
      .limitToLast(300)
      .snapshots()
      .map((s) => [for (final d in s.docs) RawMessage.fromMap(d.id, d.data())]);

  @override
  Future<String?> publicKey(String uid) async {
    final d = await _db.collection('market_keys').doc(uid).get();
    return d.data()?['pub'] as String?;
  }

  @override
  Future<void> publishKey(String uid, String pub) => _db
      .collection('market_keys')
      .doc(uid)
      .set({'pub': pub, 'updatedAt': FieldValue.serverTimestamp()});

  Future<Map<String, String>> _auth() async {
    final t = await token();
    if (t == null) throw const MediaException('login_required');
    return {'authorization': 'Bearer $t'};
  }

  @override
  Future<String> uploadMedia(String threadId, Uint8List encrypted) async {
    final r = await _http.put(
        Uri.parse('$baseUrl/chat')
            .replace(queryParameters: {'thread': threadId}),
        headers: {...await _auth(), 'content-type': 'application/octet-stream'},
        body: encrypted);
    final d =
        jsonDecode(r.body.isEmpty ? '{}' : r.body) as Map<String, dynamic>;
    if (r.statusCode != 200) {
      throw MediaException(d['error']?.toString() ?? 'http_${r.statusCode}');
    }
    return d['key'] as String;
  }

  @override
  Future<Uint8List> downloadMedia(String key) async {
    final r = await _http.get(
        Uri.parse('$baseUrl/chat/${Uri.encodeComponent(key)}'),
        headers: await _auth());
    if (r.statusCode != 200) throw MediaException('http_${r.statusCode}');
    return r.bodyBytes;
  }

  @override
  Future<ChatThread> openThread(
      {required ChatSubject subject,
      required String buyerUid,
      required String buyerName}) async {
    final id = ChatThread.idFor(subject.id, buyerUid);
    final ref = _threads.doc(id);
    try {
      final snap = await ref.get();
      if (snap.exists) return ChatThread.fromMap(id, snap.data()!);
    } on FirebaseException catch (e) {
      // Document absent : la règle de lecture refuse (pas encore participant).
      if (e.code != 'permission-denied') rethrow;
    }
    final t = _newThread(subject, buyerUid, buyerName);
    await ref.set({...t.toMap(), 'lastAt': FieldValue.serverTimestamp()});
    return t;
  }

  @override
  Future<ChatThread> openDirect(
      {required String me,
      required String myName,
      required String other,
      required String otherName}) async {
    final t = _newDirect(me, myName, other, otherName);
    final ref = _threads.doc(t.id);
    try {
      final snap = await ref.get();
      if (snap.exists) return ChatThread.fromMap(t.id, snap.data()!);
    } on FirebaseException catch (e) {
      if (e.code != 'permission-denied') rethrow;
    }
    await ref.set({...t.toMap(), 'lastAt': FieldValue.serverTimestamp()});
    return t;
  }

  @override
  Future<void> send(ChatThread t, RawMessage m) async {
    final ref = _threads.doc(t.id);
    final batch = _db.batch()
      ..set(ref.collection('messages').doc(),
          {...m.toMap(), 'at': FieldValue.serverTimestamp()})
      ..update(ref, {
        'lastFrom': m.from,
        'lastType': m.type,
        'lastC': m.cipher,
        'lastSp': m.senderPub,
        'lastRp': m.recipientPub,
        'lastAt': FieldValue.serverTimestamp(),
        'readAt.${m.from}': FieldValue.serverTimestamp(),
      });
    await batch.commit();
  }

  @override
  Future<void> markRead(ChatThread t, String uid) =>
      _threads.doc(t.id).update({'readAt.$uid': FieldValue.serverTimestamp()});
}

ChatThread _newThread(ChatSubject s, String buyerUid, String buyerName) =>
    ChatThread(
      id: ChatThread.idFor(s.id, buyerUid),
      kind: s.kind,
      listingId: s.id,
      listingTitle: s.title,
      price: s.price,
      sellerUid: s.ownerUid!,
      buyerUid: buyerUid,
      names: {buyerUid: buyerName, s.ownerUid!: s.sellerName},
      lastAt: DateTime.now(),
    );

ChatThread _newDirect(
        String me, String myName, String other, String otherName) =>
    ChatThread(
      id: me.compareTo(other) < 0 ? 'dm_${me}_$other' : 'dm_${other}_$me',
      kind: 'direct',
      listingId: '',
      listingTitle: '',
      price: 0,
      sellerUid: other,
      buyerUid: me,
      names: {me: myName, other: otherName},
      lastAt: DateTime.now(),
    );

/// Version en mémoire (captures d'écran, tests, Firebase indisponible).
class MemoryMarketCloud implements MarketCloud {
  final List<CarListing> listings = [];
  final Map<String, ChatThread> _threads = {};
  final Map<String, List<RawMessage>> _messages = {};
  final Map<String, String> keys = {};
  final Map<String, Uint8List> media = {};
  final _tick = StreamController<void>.broadcast();

  Stream<T> _watch<T>(T Function() read) async* {
    yield read();
    yield* _tick.stream.map((_) => read());
  }

  void _changed() => _tick.add(null);

  @override
  Stream<List<CarListing>> publishedListings() => _watch(() =>
      listings.where((l) => l.status == ListingStatus.published).toList());

  @override
  Stream<List<CarListing>> myListings(String uid) =>
      _watch(() => listings.where((l) => l.ownerUid == uid).toList());

  @override
  Future<CarListing> submitListing(CarListing l, String fullVin) async {
    final saved = CarListing.fromMap('m${listings.length + 1}', {
      ...l.toPublicMap(),
      'status': ListingStatus.awaitingVerification.name,
    });
    listings.add(saved);
    _changed();
    return saved;
  }

  @override
  Stream<List<ChatThread>> threads(String uid) => _watch(() => _threads.values
      .where((t) => t.buyerUid == uid || t.sellerUid == uid)
      .toList()
    ..sort((a, b) => b.lastAt.compareTo(a.lastAt)));

  @override
  Stream<List<RawMessage>> messages(String threadId) =>
      _watch(() => List.of(_messages[threadId] ?? const <RawMessage>[]));

  @override
  Future<String?> publicKey(String uid) async => keys[uid];

  @override
  Future<void> publishKey(String uid, String pub) async => keys[uid] = pub;

  @override
  Future<String> uploadMedia(String threadId, Uint8List encrypted) async {
    final k = 'x/$threadId/${media.length}.bin';
    media[k] = encrypted;
    return k;
  }

  @override
  Future<Uint8List> downloadMedia(String key) async =>
      media[key] ?? (throw const MediaException('not_found'));

  @override
  Future<ChatThread> openThread(
      {required ChatSubject subject,
      required String buyerUid,
      required String buyerName}) async {
    final id = ChatThread.idFor(subject.id, buyerUid);
    return _threads[id] ??= _newThread(subject, buyerUid, buyerName);
  }

  @override
  Future<ChatThread> openDirect(
      {required String me,
      required String myName,
      required String other,
      required String otherName}) async {
    final t = _newDirect(me, myName, other, otherName);
    return _threads[t.id] ??= t;
  }

  @override
  Future<void> send(ChatThread t, RawMessage m) async {
    final list = _messages[t.id] ??= [];
    final at = m.at;
    list.add(RawMessage(
        id: 'm${list.length}',
        from: m.from,
        type: m.type,
        cipher: m.cipher,
        senderPub: m.senderPub,
        recipientPub: m.recipientPub,
        at: at));
    final cur = _threads[t.id] ?? t;
    _threads[t.id] =
        cur.copyWith(last: m, lastAt: at, readAt: {...cur.readAt, m.from: at});
    _changed();
  }

  @override
  Future<void> markRead(ChatThread t, String uid) async {
    final cur = _threads[t.id];
    if (cur == null) return;
    _threads[t.id] = cur.copyWith(readAt: {...cur.readAt, uid: DateTime.now()});
    _changed();
  }
}

/// Remplacé par [MemoryMarketCloud] dans les captures d'écran.
final marketCloudProvider = Provider<MarketCloud>((ref) => FirestoreMarketCloud(
    baseUrl: kCarauditApiUrl,
    token: () => ref.read(authServiceProvider).idToken()));

AppUser? _me(Ref ref) =>
    ref.watch(authUserProvider).valueOrNull ??
    ref.watch(authServiceProvider).currentUser;

final currentMarketUserProvider = Provider<AppUser?>(_me);

/// Annonces publiées en ligne (vide si Firebase est indisponible).
final cloudListingsProvider = StreamProvider<List<CarListing>>((ref) {
  return ref
      .watch(marketCloudProvider)
      .publishedListings()
      .handleError((Object _) {});
});

/// Toutes les annonces connues : démonstration + en ligne + les miennes.
final allListingsProvider = Provider<List<CarListing>>((ref) {
  final demo = ref.watch(marketRepositoryProvider).allListings;
  final cloud = ref.watch(cloudListingsProvider).valueOrNull ?? const [];
  final mine = ref.watch(myCloudListingsProvider).valueOrNull ?? const [];
  final byId = {
    for (final l in [...demo, ...cloud, ...mine]) l.id: l
  };
  return byId.values.toList();
});

final myCloudListingsProvider = StreamProvider<List<CarListing>>((ref) {
  final u = ref.watch(currentMarketUserProvider);
  if (u == null) return Stream.value(const []);
  return ref
      .watch(marketCloudProvider)
      .myListings(u.uid)
      .handleError((Object _) {});
});

final chatThreadsProvider = StreamProvider<List<ChatThread>>((ref) {
  final u = ref.watch(currentMarketUserProvider);
  if (u == null) return Stream.value(const []);
  return ref.watch(marketCloudProvider).threads(u.uid);
});

final unreadThreadsProvider = Provider<int>((ref) {
  final u = ref.watch(currentMarketUserProvider);
  if (u == null) return 0;
  final t = ref.watch(chatThreadsProvider).valueOrNull ?? const [];
  return t.where((x) => x.unreadFor(u.uid)).length;
});

final rawMessagesProvider =
    StreamProvider.family<List<RawMessage>, String>((ref, id) {
  return ref.watch(marketCloudProvider).messages(id);
});
