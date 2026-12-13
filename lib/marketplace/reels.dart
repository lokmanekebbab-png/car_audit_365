// Reels : courtes vidéos partagées par les utilisateurs (voitures, pièces,
// réparations, conseils, road trips). Vidéo et aperçu stockés via le
// serveur (R2, clés « mp/{uid}/… »), fiche dans Firestore market_reels.

import 'dart:async';
import 'dart:typed_data';

import 'package:caraudit/api/credits/credits_api.dart';
import 'package:caraudit/auth/auth_service.dart';
import 'package:caraudit/marketplace/market_cloud.dart';
import 'package:caraudit/marketplace/pro_cloud.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const kReelMaxSeconds = 90;
const kReelCaptionMax = 300;
const kReelCommentMax = 500;

/// Thèmes d'un Reel (filtre du fil).
const kReelTopics = {
  'car': 'Voiture',
  'part': 'Pièces',
  'repair': 'Réparation',
  'tips': 'Conseils',
  'trip': 'Road trip',
  'other': 'Autre',
};

class Reel {
  final String id;
  final String ownerUid;
  final String ownerName;
  final String caption;
  final String video; // clé serveur mp/…/….mp4
  final String thumb; // clé serveur mp/…/….jpg ou ''
  final int duration; // secondes
  final String topic;
  final String brand;
  final String wilaya;
  final int likes;
  final int comments;
  final String status; // published | removed | hidden
  final DateTime createdAt;
  final DateTime? boostUntil;

  const Reel({
    required this.id,
    required this.ownerUid,
    required this.ownerName,
    required this.caption,
    required this.video,
    this.thumb = '',
    required this.duration,
    this.topic = 'car',
    this.brand = '',
    this.wilaya = '',
    this.likes = 0,
    this.comments = 0,
    this.status = 'published',
    required this.createdAt,
    this.boostUntil,
  });

  bool get published => status == 'published';
  bool get boosted =>
      published && (boostUntil?.isAfter(DateTime.now()) ?? false);

  Reel copyWith({int? likes, int? comments, String? caption, String? status}) =>
      Reel(
          id: id,
          ownerUid: ownerUid,
          ownerName: ownerName,
          caption: caption ?? this.caption,
          video: video,
          thumb: thumb,
          duration: duration,
          topic: topic,
          brand: brand,
          wilaya: wilaya,
          likes: likes ?? this.likes,
          comments: comments ?? this.comments,
          status: status ?? this.status,
          createdAt: createdAt,
          boostUntil: boostUntil);

  static DateTime? _date(Object? v) {
    if (v is Timestamp) return v.toDate();
    if (v is DateTime) return v;
    return null;
  }

  factory Reel.fromMap(String id, Map<String, dynamic> m) => Reel(
        id: id,
        ownerUid: '${m['ownerUid'] ?? ''}',
        ownerName: '${m['ownerName'] ?? ''}',
        caption: '${m['caption'] ?? ''}',
        video: '${m['video'] ?? ''}',
        thumb: '${m['thumb'] ?? ''}',
        duration: (m['duration'] as num?)?.toInt() ?? 0,
        topic: '${m['topic'] ?? 'other'}',
        brand: '${m['brand'] ?? ''}',
        wilaya: '${m['wilaya'] ?? ''}',
        likes: (m['likes'] as num?)?.toInt() ?? 0,
        comments: (m['comments'] as num?)?.toInt() ?? 0,
        status: '${m['status'] ?? 'published'}',
        createdAt: _date(m['createdAt']) ?? DateTime.now(),
        boostUntil: _date(m['boostUntil']),
      );
}

class ReelComment {
  final String id, uid, name, text;
  final DateTime at;
  const ReelComment(
      {required this.id,
      required this.uid,
      required this.name,
      required this.text,
      required this.at});
}

/// Ordre du fil : boostés d'abord (les plus récents boostés en tête), puis
/// un score « récence + popularité ».
List<Reel> rankReels(List<Reel> l, {DateTime? now}) {
  final t = now ?? DateTime.now();
  double score(Reel r) {
    final hours = t.difference(r.createdAt).inMinutes / 60;
    return (r.likes + 2 * r.comments + 1) / ((hours + 2) * (hours + 2));
  }

  return [...l.where((r) => r.published)]..sort((a, b) {
      if (a.boosted != b.boosted) return a.boosted ? -1 : 1;
      return score(b).compareTo(score(a));
    });
}

class ReelException implements Exception {
  final String code;
  const ReelException(this.code);
  @override
  String toString() => 'ReelException($code)';
}

abstract class ReelsCloud {
  Stream<List<Reel>> feed();

  /// Reels d'un utilisateur ([mine] : les miens, y compris retirés).
  Stream<List<Reel>> byOwner(String uid, {bool mine = false});
  Future<Reel> publish(
      {required String uid,
      required String name,
      required Uint8List video,
      Uint8List? thumb,
      required int duration,
      required String caption,
      required String topic,
      String brand = '',
      String wilaya = ''});
  Future<void> remove(Reel r);
  Future<void> hide(Reel r); // admin
  Stream<bool> liked(String reelId, String uid);
  Future<void> setLike(Reel r, String uid, bool like);
  Stream<List<ReelComment>> comments(String reelId);
  Future<void> addComment(Reel r, String uid, String name, String text);
  Future<void> deleteComment(String reelId, String commentId);

  /// URL et en-têtes pour lire la vidéo en continu.
  Future<({Uri uri, Map<String, String> headers})> videoSource(String key);
}

class FirestoreReelsCloud implements ReelsCloud {
  final ProCloud media;
  final String baseUrl;
  final Future<String?> Function() token;
  FirestoreReelsCloud(
      {required this.media, required this.baseUrl, required this.token});

  FirebaseFirestore get _db => FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _reels =>
      _db.collection('market_reels');

  List<Reel> _map(QuerySnapshot<Map<String, dynamic>> s) =>
      [for (final d in s.docs) Reel.fromMap(d.id, d.data())];

  /// Les 120 plus récents. Si l'index composite (status + createdAt)
  /// n'est pas encore créé dans Firebase, repli sur une requête simple.
  @override
  Stream<List<Reel>> feed() {
    final q = _reels.where('status', isEqualTo: 'published');
    final ctrl = StreamController<List<Reel>>();
    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? sub;
    void listen(Query<Map<String, dynamic>> query, {bool fallback = true}) {
      sub = query.snapshots().listen((s) => ctrl.add(_map(s)),
          onError: (Object e) {
        if (fallback) {
          sub?.cancel();
          listen(q.limit(200), fallback: false);
        } else {
          ctrl.addError(e);
        }
      });
    }

    listen(q.orderBy('createdAt', descending: true).limit(120));
    ctrl.onCancel = () => sub?.cancel();
    return ctrl.stream;
  }

  @override
  Stream<List<Reel>> byOwner(String uid, {bool mine = false}) {
    var q = _reels.where('ownerUid', isEqualTo: uid);
    if (!mine) q = q.where('status', isEqualTo: 'published');
    return q.snapshots().map(
        (s) => _map(s)..sort((a, b) => b.createdAt.compareTo(a.createdAt)));
  }

  @override
  Future<Reel> publish(
      {required String uid,
      required String name,
      required Uint8List video,
      Uint8List? thumb,
      required int duration,
      required String caption,
      required String topic,
      String brand = '',
      String wilaya = ''}) async {
    final vKey = await media.uploadListingVideo(video);
    var tKey = '';
    if (thumb != null) {
      try {
        tKey = await media.uploadListingPhoto(thumb);
      } catch (_) {}
    }
    final doc = _reels.doc();
    final data = {
      'ownerUid': uid,
      'ownerName': _cut(name, 40),
      'caption': _cut(caption.trim(), kReelCaptionMax),
      'video': vKey,
      'thumb': tKey,
      'duration': duration.clamp(1, kReelMaxSeconds),
      'topic': kReelTopics.containsKey(topic) ? topic : 'other',
      'brand': _cut(brand.trim(), 30),
      'wilaya': _cut(wilaya, 40),
      'likes': 0,
      'comments': 0,
      'status': 'published',
    };
    await doc.set({...data, 'createdAt': FieldValue.serverTimestamp()});
    return Reel.fromMap(doc.id, {...data, 'createdAt': DateTime.now()});
  }

  static String _cut(String s, int n) => s.length > n ? s.substring(0, n) : s;

  @override
  Future<void> remove(Reel r) => _reels.doc(r.id).update({'status': 'removed'});

  @override
  Future<void> hide(Reel r) => _reels.doc(r.id).update({'status': 'hidden'});

  @override
  Stream<bool> liked(String reelId, String uid) => _reels
      .doc(reelId)
      .collection('likes')
      .doc(uid)
      .snapshots()
      .map((d) => d.exists);

  @override
  Future<void> setLike(Reel r, String uid, bool like) async {
    final ref = _reels.doc(r.id);
    await _db.runTransaction((tx) async {
      final cur = await tx.get(ref);
      final likeRef = ref.collection('likes').doc(uid);
      final mine = await tx.get(likeRef);
      if (mine.exists == like) return;
      final n = (cur.data()?['likes'] as num?)?.toInt() ?? 0;
      if (like) {
        tx.set(likeRef, {'at': FieldValue.serverTimestamp()});
        tx.update(ref, {'likes': n + 1});
      } else {
        tx.delete(likeRef);
        tx.update(ref, {'likes': n - 1});
      }
    });
  }

  @override
  Stream<List<ReelComment>> comments(String reelId) => _reels
      .doc(reelId)
      .collection('comments')
      .orderBy('at', descending: true)
      .limit(200)
      .snapshots()
      .map((s) => [
            for (final d in s.docs)
              ReelComment(
                  id: d.id,
                  uid: '${d.data()['uid'] ?? ''}',
                  name: '${d.data()['name'] ?? ''}',
                  text: '${d.data()['text'] ?? ''}',
                  at: (d.data()['at'] as Timestamp?)?.toDate() ??
                      DateTime.now())
          ]);

  @override
  Future<void> addComment(Reel r, String uid, String name, String text) async {
    final t = text.trim();
    if (t.isEmpty) return;
    final ref = _reels.doc(r.id);
    await _db.runTransaction((tx) async {
      final cur = await tx.get(ref);
      final n = (cur.data()?['comments'] as num?)?.toInt() ?? 0;
      tx.set(ref.collection('comments').doc(), {
        'uid': uid,
        'name': _cut(name, 40),
        'text': _cut(t, kReelCommentMax),
        'at': FieldValue.serverTimestamp(),
      });
      tx.update(ref, {'comments': n + 1});
    });
  }

  @override
  Future<void> deleteComment(String reelId, String commentId) =>
      _reels.doc(reelId).collection('comments').doc(commentId).delete();

  @override
  Future<({Uri uri, Map<String, String> headers})> videoSource(
      String key) async {
    final t = await token();
    if (t == null) throw const ReelException('login_required');
    return (
      uri: Uri.parse('$baseUrl/$key'),
      headers: {'authorization': 'Bearer $t'}
    );
  }
}

/// Version en mémoire (captures d'écran, tests).
class MemoryReelsCloud implements ReelsCloud {
  final List<Reel> reels = [];
  final Map<String, Set<String>> likes = {};
  final Map<String, List<ReelComment>> notes = {};
  final _tick = StreamController<void>.broadcast();
  int _n = 0;

  Stream<T> _watch<T>(T Function() read) async* {
    yield read();
    yield* _tick.stream.map((_) => read());
  }

  void _changed() => _tick.add(null);

  void _put(Reel r) {
    final i = reels.indexWhere((x) => x.id == r.id);
    if (i >= 0) reels[i] = r;
  }

  @override
  Stream<List<Reel>> feed() =>
      _watch(() => reels.where((r) => r.published).toList());

  @override
  Stream<List<Reel>> byOwner(String uid, {bool mine = false}) => _watch(() =>
      reels.where((r) => r.ownerUid == uid && (mine || r.published)).toList());

  @override
  Future<Reel> publish(
      {required String uid,
      required String name,
      required Uint8List video,
      Uint8List? thumb,
      required int duration,
      required String caption,
      required String topic,
      String brand = '',
      String wilaya = ''}) async {
    final r = Reel(
        id: 'reel${++_n}',
        ownerUid: uid,
        ownerName: name,
        caption: caption,
        video: 'mp/$uid/v$_n.mp4',
        duration: duration,
        topic: topic,
        brand: brand,
        wilaya: wilaya,
        createdAt: DateTime.now());
    reels.insert(0, r);
    _changed();
    return r;
  }

  @override
  Future<void> remove(Reel r) async {
    _put(r.copyWith(status: 'removed'));
    _changed();
  }

  @override
  Future<void> hide(Reel r) async {
    _put(r.copyWith(status: 'hidden'));
    _changed();
  }

  @override
  Stream<bool> liked(String reelId, String uid) =>
      _watch(() => likes[reelId]?.contains(uid) ?? false);

  @override
  Future<void> setLike(Reel r, String uid, bool like) async {
    final s = likes.putIfAbsent(r.id, () => {});
    final cur = reels.firstWhere((x) => x.id == r.id);
    if (like ? s.add(uid) : s.remove(uid)) {
      _put(cur.copyWith(likes: cur.likes + (like ? 1 : -1)));
      _changed();
    }
  }

  @override
  Stream<List<ReelComment>> comments(String reelId) =>
      _watch(() => [...?notes[reelId]]);

  @override
  Future<void> addComment(Reel r, String uid, String name, String text) async {
    notes.putIfAbsent(r.id, () => []).insert(
        0,
        ReelComment(
            id: 'c${++_n}',
            uid: uid,
            name: name,
            text: text.trim(),
            at: DateTime.now()));
    final cur = reels.firstWhere((x) => x.id == r.id);
    _put(cur.copyWith(comments: cur.comments + 1));
    _changed();
  }

  @override
  Future<void> deleteComment(String reelId, String commentId) async {
    notes[reelId]?.removeWhere((c) => c.id == commentId);
    _changed();
  }

  @override
  Future<({Uri uri, Map<String, String> headers})> videoSource(
          String key) async =>
      throw const ReelException('offline');
}

final reelsCloudProvider = Provider<ReelsCloud>((ref) => FirestoreReelsCloud(
    media: ref.watch(proCloudProvider),
    baseUrl: kCarauditApiUrl,
    token: () => ref.read(authServiceProvider).idToken()));

/// Fil des Reels, déjà classé (boostés d'abord).
final reelsFeedProvider = StreamProvider<List<Reel>>((ref) => ref
    .watch(reelsCloudProvider)
    .feed()
    .map(rankReels)
    .handleError((Object _) {}));

/// Reels publiés d'un utilisateur (profil public).
final reelsByOwnerProvider = StreamProvider.family<List<Reel>, String>(
    (ref, uid) =>
        ref.watch(reelsCloudProvider).byOwner(uid).handleError((Object _) {}));

/// Mes Reels (y compris retirés).
final myReelsProvider = StreamProvider<List<Reel>>((ref) {
  final u = ref.watch(currentMarketUserProvider);
  if (u == null) return Stream.value(const []);
  return ref
      .watch(reelsCloudProvider)
      .byOwner(u.uid, mine: true)
      .handleError((Object _) {});
});

final reelLikedProvider =
    StreamProvider.family<bool, ({String reel, String uid})>((ref, k) => ref
        .watch(reelsCloudProvider)
        .liked(k.reel, k.uid)
        .handleError((Object _) {}));

final reelCommentsProvider = StreamProvider.family<List<ReelComment>, String>(
    (ref, id) =>
        ref.watch(reelsCloudProvider).comments(id).handleError((Object _) {}));
