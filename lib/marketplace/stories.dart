// Stories : photo, vidéo (30 s max.) ou texte, visible 24 h, pour tout le
// monde ou seulement pour les amis. « Vu par » visible par l'auteur.

import 'dart:async';
import 'dart:typed_data';

import 'package:caraudit/marketplace/market_cloud.dart';
import 'package:caraudit/marketplace/pro_cloud.dart';
import 'package:caraudit/marketplace/reels.dart';
import 'package:caraudit/marketplace/social.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const kStoryLifetime = Duration(hours: 24);
const kStoryVideoMax = 30; // secondes
const kStoryPhotoSeconds = 6;
const kStoryTextMax = 200;

/// Fonds des stories texte (et bandeau du texte sur photo).
const kStoryBackgrounds = [
  0xFF111111,
  0xFFFFD21E,
  0xFF1E88E5,
  0xFF2E7D32,
  0xFFD84315,
  0xFF6A1B9A,
];

class Story {
  final String id;
  final String ownerUid;
  final String ownerName;
  final String media; // clé serveur, '' pour une story texte
  final String type; // photo | video | text
  final int duration; // secondes d'affichage
  final String text;
  final int bg; // index dans kStoryBackgrounds
  final bool friendsOnly;
  final DateTime createdAt;
  final DateTime expiresAt;

  const Story({
    required this.id,
    required this.ownerUid,
    required this.ownerName,
    this.media = '',
    this.type = 'photo',
    this.duration = kStoryPhotoSeconds,
    this.text = '',
    this.bg = 0,
    this.friendsOnly = false,
    required this.createdAt,
    required this.expiresAt,
  });

  bool get alive => expiresAt.isAfter(DateTime.now());

  static DateTime _d(Object? v) => v is Timestamp
      ? v.toDate()
      : (v is DateTime ? v : DateTime.fromMillisecondsSinceEpoch(0));

  factory Story.fromMap(String id, Map<String, dynamic> m) {
    final viewers = (m['viewers'] as List?) ?? const ['*'];
    return Story(
      id: id,
      ownerUid: '${m['ownerUid'] ?? ''}',
      ownerName: '${m['ownerName'] ?? ''}',
      media: '${m['media'] ?? ''}',
      type: '${m['type'] ?? 'photo'}',
      duration: (m['duration'] as num?)?.toInt() ?? kStoryPhotoSeconds,
      text: '${m['text'] ?? ''}',
      bg: ((m['bg'] as num?)?.toInt() ?? 0)
          .clamp(0, kStoryBackgrounds.length - 1),
      friendsOnly: !viewers.contains('*'),
      createdAt: _d(m['createdAt']),
      expiresAt: _d(m['expiresAt']),
    );
  }
}

/// Stories d'un même auteur (une bulle dans la barre).
class StoryGroup {
  final String uid;
  final String name;
  final List<Story> stories; // du plus ancien au plus récent
  const StoryGroup(this.uid, this.name, this.stories);
}

/// Regroupe par auteur : moi d'abord, puis non vues, puis les plus récentes.
List<StoryGroup> groupStories(List<Story> all, String? me, Set<String> seen) {
  final by = <String, List<Story>>{};
  for (final s in all.where((s) => s.alive)) {
    by.putIfAbsent(s.ownerUid, () => []).add(s);
  }
  final groups = [
    for (final e in by.entries)
      StoryGroup(e.key, e.value.first.ownerName,
          e.value..sort((a, b) => a.createdAt.compareTo(b.createdAt)))
  ];
  bool unseen(StoryGroup g) => g.stories.any((s) => !seen.contains(s.id));
  groups.sort((a, b) {
    if ((a.uid == me) != (b.uid == me)) return a.uid == me ? -1 : 1;
    if (unseen(a) != unseen(b)) return unseen(a) ? -1 : 1;
    return b.stories.last.createdAt.compareTo(a.stories.last.createdAt);
  });
  return groups;
}

class StoryView {
  final String uid, name;
  final DateTime at;
  const StoryView(this.uid, this.name, this.at);
}

abstract class StoriesCloud {
  Stream<List<Story>> visibleTo(String uid);
  Future<Story> publish(
      {required String uid,
      required String name,
      required String type,
      Uint8List? media,
      int duration = kStoryPhotoSeconds,
      String text = '',
      int bg = 0,
      List<String>? friends}); // null = tout le monde
  Future<void> delete(Story s);
  Future<void> markViewed(Story s, String uid, String name);
  Stream<List<StoryView>> views(String storyId);
  Future<({Uri uri, Map<String, String> headers})> videoSource(String key);
}

class FirestoreStoriesCloud implements StoriesCloud {
  final ProCloud media;
  final Future<({Uri uri, Map<String, String> headers})> Function(String)
      source;
  FirestoreStoriesCloud({required this.media, required this.source});

  FirebaseFirestore get _db => FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('market_stories');

  /// Stories en cours visibles par [uid]. Sans l'index composite
  /// (viewers + expiresAt), repli : filtrage de l'expiration sur le téléphone.
  @override
  Stream<List<Story>> visibleTo(String uid) {
    final base = _col.where('viewers', arrayContainsAny: ['*', uid]);
    final ctrl = StreamController<List<Story>>();
    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? sub;
    void listen(Query<Map<String, dynamic>> q, {bool fallback = true}) {
      sub = q.snapshots().listen(
          (s) => ctrl.add([
                for (final d in s.docs) Story.fromMap(d.id, d.data())
              ].where((x) => x.alive).toList()), onError: (Object e) {
        if (fallback) {
          sub?.cancel();
          listen(base.limit(300), fallback: false);
        } else {
          ctrl.addError(e);
        }
      });
    }

    listen(base.where('expiresAt',
        isGreaterThan: Timestamp.fromDate(DateTime.now())));
    ctrl.onCancel = () => sub?.cancel();
    return ctrl.stream;
  }

  @override
  Future<Story> publish(
      {required String uid,
      required String name,
      required String type,
      Uint8List? media,
      int duration = kStoryPhotoSeconds,
      String text = '',
      int bg = 0,
      List<String>? friends}) async {
    var key = '';
    if (type == 'photo' && media != null) {
      key = await this.media.uploadListingPhoto(media);
    } else if (type == 'video' && media != null) {
      key = await this.media.uploadListingVideo(media);
    }
    final now = DateTime.now();
    final viewers =
        friends == null ? ['*'] : {uid, ...friends}.take(500).toList();
    final data = {
      'ownerUid': uid,
      'ownerName': name.length > 40 ? name.substring(0, 40) : name,
      'media': key,
      'type': type,
      'duration': duration.clamp(1, kStoryVideoMax),
      'text':
          text.length > kStoryTextMax ? text.substring(0, kStoryTextMax) : text,
      'bg': bg.clamp(0, kStoryBackgrounds.length - 1),
      'viewers': viewers,
      'expiresAt': Timestamp.fromDate(now.add(kStoryLifetime)),
    };
    final doc = _col.doc();
    await doc.set({...data, 'createdAt': FieldValue.serverTimestamp()});
    return Story.fromMap(doc.id,
        {...data, 'createdAt': now, 'expiresAt': now.add(kStoryLifetime)});
  }

  @override
  Future<void> delete(Story s) async {
    await _col.doc(s.id).delete();
    if (s.media.isNotEmpty) await media.deleteListingMedia(s.media);
  }

  @override
  Future<void> markViewed(Story s, String uid, String name) async {
    if (s.ownerUid == uid) return;
    try {
      await _col.doc(s.id).collection('views').doc(uid).set({
        'name': name.length > 40 ? name.substring(0, 40) : name,
        'at': FieldValue.serverTimestamp(),
      });
    } catch (_) {} // déjà vue
  }

  @override
  Stream<List<StoryView>> views(String storyId) =>
      _col.doc(storyId).collection('views').snapshots().map((s) => [
            for (final d in s.docs)
              StoryView(d.id, '${d.data()['name'] ?? ''}',
                  (d.data()['at'] as Timestamp?)?.toDate() ?? DateTime.now())
          ]..sort((a, b) => b.at.compareTo(a.at)));

  @override
  Future<({Uri uri, Map<String, String> headers})> videoSource(String key) =>
      source(key);
}

class MemoryStoriesCloud implements StoriesCloud {
  final List<Story> stories = [];
  final Map<String, List<StoryView>> seenBy = {};
  final _tick = StreamController<void>.broadcast();
  int _n = 0;

  Stream<T> _watch<T>(T Function() read) async* {
    yield read();
    yield* _tick.stream.map((_) => read());
  }

  @override
  Stream<List<Story>> visibleTo(String uid) =>
      _watch(() => stories.where((s) => s.alive).toList());

  @override
  Future<Story> publish(
      {required String uid,
      required String name,
      required String type,
      Uint8List? media,
      int duration = kStoryPhotoSeconds,
      String text = '',
      int bg = 0,
      List<String>? friends}) async {
    final now = DateTime.now();
    final s = Story(
        id: 'st${++_n}',
        ownerUid: uid,
        ownerName: name,
        type: type,
        media: type == 'text' ? '' : 'mp/$uid/s$_n.jpg',
        duration: duration,
        text: text,
        bg: bg,
        friendsOnly: friends != null,
        createdAt: now,
        expiresAt: now.add(kStoryLifetime));
    stories.add(s);
    _tick.add(null);
    return s;
  }

  @override
  Future<void> delete(Story s) async {
    stories.removeWhere((x) => x.id == s.id);
    _tick.add(null);
  }

  @override
  Future<void> markViewed(Story s, String uid, String name) async {
    if (s.ownerUid == uid) return;
    final l = seenBy.putIfAbsent(s.id, () => []);
    if (l.every((v) => v.uid != uid))
      l.add(StoryView(uid, name, DateTime.now()));
    _tick.add(null);
  }

  @override
  Stream<List<StoryView>> views(String storyId) =>
      _watch(() => [...?seenBy[storyId]]);

  @override
  Future<({Uri uri, Map<String, String> headers})> videoSource(
          String key) async =>
      throw StateError('offline');
}

final storiesCloudProvider = Provider<StoriesCloud>((ref) =>
    FirestoreStoriesCloud(
        media: ref.watch(proCloudProvider),
        source: (k) => ref.read(reelsCloudProvider).videoSource(k)));

final storiesProvider = StreamProvider<List<Story>>((ref) {
  final u = ref.watch(currentMarketUserProvider);
  if (u == null) return Stream.value(const []);
  return ref
      .watch(storiesCloudProvider)
      .visibleTo(u.uid)
      .handleError((Object _) {});
});

/// Stories déjà vues sur ce téléphone (anneau gris).
class SeenStories extends Notifier<Set<String>> {
  static const _k = 'stories_seen';
  @override
  Set<String> build() {
    _load();
    return {};
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    state = {...state, ...?p.getStringList(_k)};
  }

  Future<void> add(String id) async {
    if (state.contains(id)) return;
    state = {...state, id};
    final p = await SharedPreferences.getInstance();
    final l = state.toList();
    await p.setStringList(_k, l.length > 500 ? l.sublist(l.length - 500) : l);
  }
}

final seenStoriesProvider =
    NotifierProvider<SeenStories, Set<String>>(SeenStories.new);

final storyGroupsProvider = Provider<List<StoryGroup>>((ref) {
  final me = ref.watch(currentMarketUserProvider)?.uid;
  return groupStories(ref.watch(storiesProvider).valueOrNull ?? const [], me,
      ref.watch(seenStoriesProvider));
});

final storyViewsProvider = StreamProvider.family<List<StoryView>, String>(
    (ref, id) =>
        ref.watch(storiesCloudProvider).views(id).handleError((Object _) {}));

/// Uids de mes amis (audience « Amis uniquement »).
final myFriendUidsProvider = Provider<List<String>>((ref) {
  final me = ref.watch(currentMarketUserProvider)?.uid;
  if (me == null) return const [];
  final links = ref.watch(friendLinksProvider).valueOrNull ?? const [];
  return [
    for (final l in links)
      if (l.accepted) l.otherUid(me)
  ];
});
