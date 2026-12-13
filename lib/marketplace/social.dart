// Communauté CarAudit365 : type de compte (particulier / professionnel),
// identifiant d'invitation, parrainage et discussions directes.

import 'dart:async';
import 'dart:math';

import 'package:caraudit/api/credits/credits_api.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'market_cloud.dart';

/// Tout compte est personnel ; le professionnel s'y ajoute (option payante).
enum AccountType { private, pro }

/// Profil public minimal : prénom + identifiant (jamais e-mail ni téléphone).
class UserProfile {
  final String uid;
  final String name;
  final String code; // 6 caractères, ex. « K7Q2MX »
  final String bio; // présentation libre (160 caractères max.)
  final String wilaya;
  final DateTime? since; // date d'inscription
  final String city; // ville de résidence
  final String job; // métier
  final String role; // '' | buyer | seller | both
  final String seller; // '' | private | pro (si vendeur)
  final String activity; // activité professionnelle (si pro)
  final List<String> langs; // langues parlées (ar, fr, tz, en)
  final List<String> brands; // marques de prédilection / spécialité
  final String msgFrom; // all | friends : qui peut m'écrire
  final bool proVerified; // posé par l'administrateur (RC/NIF/NIS contrôlés)
  final String avatar; // photo de profil (clé serveur mp/{uid}/….jpg)
  final String cover; // photo de couverture
  const UserProfile(
      {required this.uid,
      required this.name,
      required this.code,
      this.bio = '',
      this.wilaya = '',
      this.since,
      this.city = '',
      this.job = '',
      this.role = '',
      this.seller = '',
      this.activity = '',
      this.langs = const [],
      this.brands = const [],
      this.msgFrom = 'all',
      this.proVerified = false,
      this.avatar = '',
      this.cover = ''});

  UserProfile withPhotos({String? avatar, String? cover}) => UserProfile(
      uid: uid,
      name: name,
      code: code,
      since: since,
      proVerified: proVerified,
      bio: bio,
      wilaya: wilaya,
      city: city,
      job: job,
      role: role,
      seller: seller,
      activity: activity,
      langs: langs,
      brands: brands,
      msgFrom: msgFrom,
      avatar: avatar ?? this.avatar,
      cover: cover ?? this.cover);

  bool get sells => role == 'seller' || role == 'both';
  bool get isPro => sells && seller == 'pro';
  bool get friendsOnly => msgFrom == 'friends';

  UserProfile withEdit(ProfileEdit e) {
    final m = e.clean();
    return UserProfile(
        uid: uid,
        name: name,
        code: code,
        since: since,
        proVerified: proVerified,
        avatar: avatar,
        cover: cover,
        bio: m.bio,
        wilaya: m.wilaya,
        city: m.city,
        job: m.job,
        role: m.role,
        seller: m.seller,
        activity: m.activity,
        langs: m.langs,
        brands: m.brands,
        msgFrom: m.msgFrom);
  }

  ProfileEdit get edit => ProfileEdit(
      bio: bio,
      wilaya: wilaya,
      city: city,
      job: job,
      role: role,
      seller: seller,
      activity: activity,
      langs: langs,
      brands: brands,
      msgFrom: msgFrom);

  /// Taux de remplissage du profil (0 à 1), pour inciter à le compléter.
  double get completeness {
    final checks = [
      avatar.isNotEmpty,
      bio.isNotEmpty,
      wilaya.isNotEmpty,
      city.isNotEmpty,
      job.isNotEmpty,
      role.isNotEmpty,
      langs.isNotEmpty,
      brands.isNotEmpty,
      !sells || seller.isNotEmpty,
      !isPro || activity.isNotEmpty,
    ];
    return checks.where((c) => c).length / checks.length;
  }
}

const kProfileRoles = ['buyer', 'seller', 'both'];
const kSellerKinds = ['private', 'pro'];
const kProfileLangs = ['ar', 'dz', 'tz', 'fr', 'en'];
const kProfileBrandsMax = 8;

/// Activités proposées aux vendeurs professionnels.
const kProActivities = [
  'Pièces détachées',
  'Garage / mécanique',
  'Concessionnaire / showroom',
  'Vente de véhicules d\'occasion',
  'Carrosserie / peinture',
  'Pneus et jantes',
  'Électricité automobile',
  'Accessoires auto',
  'Huiles et lubrifiants',
  'Dépannage / remorquage',
  'Lavage / esthétique auto',
  'Location de véhicules',
  'Auto-école',
];

/// Champs modifiables du profil public.
class ProfileEdit {
  final String bio, wilaya, city, job, role, seller, activity, msgFrom;
  final List<String> langs, brands;
  const ProfileEdit(
      {this.bio = '',
      this.wilaya = '',
      this.city = '',
      this.job = '',
      this.role = '',
      this.seller = '',
      this.activity = '',
      this.langs = const [],
      this.brands = const [],
      this.msgFrom = 'all'});

  static String _cut(String s, int n) {
    final t = s.trim();
    return t.length > n ? t.substring(0, n) : t;
  }

  /// Valeurs nettoyées et cohérentes : un acheteur n'a pas de type de
  /// vendeur, un particulier n'a pas d'activité professionnelle.
  ProfileEdit clean() {
    final r = kProfileRoles.contains(role) ? role : '';
    final sells = r == 'seller' || r == 'both';
    final k = sells && kSellerKinds.contains(seller) ? seller : '';
    return ProfileEdit(
      bio: _cut(bio, kProfileBioMax),
      wilaya: _cut(wilaya, 40),
      city: _cut(city, 40),
      job: _cut(job, 40),
      role: r,
      seller: k,
      activity: k == 'pro' ? _cut(activity, 60) : '',
      langs: [
        for (final l in kProfileLangs)
          if (langs.contains(l)) l
      ],
      brands: [
        for (final b in brands.map((b) => _cut(b, 30)).toSet())
          if (b.isNotEmpty) b
      ].take(kProfileBrandsMax).toList(),
      msgFrom: msgFrom == 'friends' ? 'friends' : 'all',
    );
  }

  Map<String, Object> toMap() {
    final c = clean();
    return {
      'bio': c.bio,
      'wilaya': c.wilaya,
      'city': c.city,
      'job': c.job,
      'role': c.role,
      'seller': c.seller,
      'activity': c.activity,
      'langs': c.langs,
      'brands': c.brands,
      'msgFrom': c.msgFrom,
    };
  }
}

const kProfileBioMax = 160;

class Contact {
  final UserProfile profile;
  final bool invitedMe; // il m'a invité (sinon : c'est moi qui l'ai invité)
  const Contact(this.profile, {required this.invitedMe});
}

enum FriendStatus { pending, accepted, declined }

/// Lien d'amitié : demande de [from] vers [to].
class FriendLink {
  final String id; // {from}_{to}
  final String from, to, fromName, toName;
  final FriendStatus status;
  final DateTime at;
  const FriendLink(
      {required this.id,
      required this.from,
      required this.to,
      this.fromName = '',
      this.toName = '',
      this.status = FriendStatus.pending,
      required this.at});

  String otherUid(String me) => me == from ? to : from;
  String otherName(String me) => me == from ? toName : fromName;
  bool incoming(String me) => to == me && status == FriendStatus.pending;
  bool outgoing(String me) => from == me && status == FriendStatus.pending;
  bool get accepted => status == FriendStatus.accepted;

  FriendLink copyWith({FriendStatus? status}) => FriendLink(
      id: id,
      from: from,
      to: to,
      fromName: fromName,
      toName: toName,
      status: status ?? this.status,
      at: DateTime.now());

  factory FriendLink.fromMap(String id, Map<String, dynamic> m) => FriendLink(
        id: id,
        from: '${m['from'] ?? ''}',
        to: '${m['to'] ?? ''}',
        fromName: '${m['fromName'] ?? ''}',
        toName: '${m['toName'] ?? ''}',
        status: FriendStatus.values
                .where((e) => e.name == m['status'])
                .firstOrNull ??
            FriendStatus.pending,
        at: (m['at'] as Timestamp?)?.toDate() ?? DateTime.now(),
      );
}

class SocialException implements Exception {
  final String code; // code_unknown | own_code | already_invited
  const SocialException(this.code);
}

const _alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'; // sans 0/O ni 1/I

String newInviteCode([Random? r]) {
  final rnd = r ?? Random.secure();
  return List.generate(6, (_) => _alphabet[rnd.nextInt(_alphabet.length)])
      .join();
}

String normalizeInviteCode(String s) =>
    s.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');

/// Lien d'invitation partagé (page publique du serveur CarAudit365).
String inviteLink(String code) => '$kCarauditApiUrl/i/$code';

abstract class SocialCloud {
  /// Crée (une fois) le profil public et l'identifiant d'invitation.
  Future<UserProfile> ensureProfile(String uid, String name);
  Future<UserProfile?> profileByCode(String code);
  Future<UserProfile?> profile(String uid);

  /// Met à jour la présentation et la wilaya affichées sur le profil public.
  Future<void> updateProfile(String uid, ProfileEdit e);

  /// Change la photo de profil et/ou de couverture ('' = retirer).
  Future<void> updatePhotos(String uid, {String? avatar, String? cover});

  /// Enregistre le parrain (une seule fois) et renvoie son profil.
  Future<UserProfile> acceptInvite(String me, String code);
  Stream<List<Contact>> contacts(String me);

  /// Amis : demandes reçues, envoyées et amitiés acceptées.
  Stream<List<FriendLink>> friends(String me);

  /// Envoie une demande d'ami (ou accepte celle que l'autre m'a déjà envoyée).
  /// Renvoie true si nous sommes désormais amis.
  Future<bool> requestFriend(String me, String myName, UserProfile other);
  Future<void> respondFriend(FriendLink l, bool accept);
  Future<void> removeFriend(FriendLink l);
}

class FirestoreSocialCloud implements SocialCloud {
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  @override
  Future<UserProfile> ensureProfile(String uid, String name) async {
    final ref = _db.collection('market_profiles').doc(uid);
    final cur = await ref.get();
    final clean = name.trim().isEmpty
        ? 'Utilisateur'
        : name.trim().split(RegExp(r'\s+')).first;
    final short = clean.length > 40 ? clean.substring(0, 40) : clean;
    if (cur.exists) {
      final code = '${cur.data()!['code']}';
      if (cur.data()!['name'] != short) {
        await ref.set({
          'name': short,
          'code': code,
          'updatedAt': FieldValue.serverTimestamp()
        }, SetOptions(merge: true));
      }
      return _p(uid, {...cur.data()!, 'name': short});
    }
    for (var i = 0; i < 5; i++) {
      final code = newInviteCode();
      try {
        await (_db.batch()
              ..set(_db.collection('invite_codes').doc(code), {'uid': uid})
              ..set(ref, {
                'name': short,
                'code': code,
                'updatedAt': FieldValue.serverTimestamp(),
                'since': FieldValue.serverTimestamp()
              }))
            .commit();
        return UserProfile(uid: uid, name: short, code: code);
      } on FirebaseException catch (e) {
        if (e.code != 'permission-denied')
          rethrow; // code déjà pris : on réessaie
      }
    }
    throw const SocialException('code_unavailable');
  }

  UserProfile _p(String uid, Map<String, dynamic> m) => UserProfile(
      uid: uid,
      name: '${m['name'] ?? ''}',
      code: '${m['code'] ?? ''}',
      bio: '${m['bio'] ?? ''}',
      wilaya: '${m['wilaya'] ?? ''}',
      since:
          m['since'] is Timestamp ? (m['since'] as Timestamp).toDate() : null,
      city: '${m['city'] ?? ''}',
      job: '${m['job'] ?? ''}',
      role: '${m['role'] ?? ''}',
      seller: '${m['seller'] ?? ''}',
      activity: '${m['activity'] ?? ''}',
      langs: [for (final x in (m['langs'] as List?) ?? const []) '$x'],
      brands: [for (final x in (m['brands'] as List?) ?? const []) '$x'],
      msgFrom: m['msgFrom'] == 'friends' ? 'friends' : 'all',
      proVerified: m['proVerified'] == true,
      avatar: '${m['avatar'] ?? ''}',
      cover: '${m['cover'] ?? ''}');

  @override
  Future<void> updatePhotos(String uid, {String? avatar, String? cover}) =>
      _db.collection('market_profiles').doc(uid).set({
        if (avatar != null) 'avatar': avatar,
        if (cover != null) 'cover': cover,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

  @override
  Future<void> updateProfile(String uid, ProfileEdit e) =>
      _db.collection('market_profiles').doc(uid).set({
        ...e.toMap(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

  @override
  Future<UserProfile?> profile(String uid) async {
    final d = await _db.collection('market_profiles').doc(uid).get();
    return d.exists ? _p(uid, d.data()!) : null;
  }

  @override
  Future<UserProfile?> profileByCode(String code) async {
    final c = normalizeInviteCode(code);
    if (c.length != 6) return null;
    final d = await _db.collection('invite_codes').doc(c).get();
    if (!d.exists) return null;
    return profile('${d.data()!['uid']}');
  }

  @override
  Future<UserProfile> acceptInvite(String me, String code) async {
    final p = await profileByCode(code);
    if (p == null) throw const SocialException('code_unknown');
    if (p.uid == me) throw const SocialException('own_code');
    final ref = _db.collection('invites').doc(me);
    try {
      await ref.set({
        'inviterUid': p.uid,
        'code': normalizeInviteCode(code),
        'at': FieldValue.serverTimestamp()
      });
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        throw const SocialException('already_invited');
      }
      rethrow;
    }
    return p;
  }

  @override
  Stream<List<Contact>> contacts(String me) {
    final ctrl = StreamController<List<Contact>>();
    Future<void> load(List<String> invitees) async {
      final out = <Contact>[];
      try {
        final mine = await _db.collection('invites').doc(me).get();
        final inviter = mine.data()?['inviterUid'] as String?;
        if (inviter != null) {
          final p = await profile(inviter);
          if (p != null) out.add(Contact(p, invitedMe: true));
        }
      } catch (_) {}
      for (final u in invitees) {
        final p = await profile(u);
        if (p != null) out.add(Contact(p, invitedMe: false));
      }
      if (!ctrl.isClosed) ctrl.add(out);
    }

    final sub = _db
        .collection('invites')
        .where('inviterUid', isEqualTo: me)
        .snapshots()
        .listen((s) => load([for (final d in s.docs) d.id]),
            onError: (_) => load(const []));
    ctrl.onCancel = sub.cancel;
    return ctrl.stream;
  }

  CollectionReference<Map<String, dynamic>> get _friends =>
      _db.collection('friends');

  @override
  Stream<List<FriendLink>> friends(String me) => _friends
      .where('users', arrayContains: me)
      .snapshots()
      .map((s) => [for (final d in s.docs) FriendLink.fromMap(d.id, d.data())]
          .where((l) => l.status != FriendStatus.declined || l.from == me)
          .toList());

  @override
  Future<bool> requestFriend(
      String me, String myName, UserProfile other) async {
    if (other.uid == me) throw const SocialException('own_code');
    final rev = await _friends.doc('${other.uid}_$me').get();
    if (rev.exists) {
      final l = FriendLink.fromMap(rev.id, rev.data()!);
      if (l.accepted) throw const SocialException('already_friends');
      if (l.status == FriendStatus.pending) {
        await respondFriend(l, true);
        return true;
      }
      // Il avait refusé ma demande inverse ? On ne relance pas.
    }
    final ref = _friends.doc('${me}_${other.uid}');
    final cur = await ref.get();
    if (cur.exists) {
      final l = FriendLink.fromMap(cur.id, cur.data()!);
      if (l.accepted) throw const SocialException('already_friends');
      if (l.status == FriendStatus.pending) {
        throw const SocialException('already_requested');
      }
      await ref.delete(); // refusée auparavant : nouvelle demande
    }
    await ref.set({
      'from': me,
      'to': other.uid,
      'users': [me, other.uid],
      'fromName': _short(myName),
      'toName': _short(other.name),
      'status': FriendStatus.pending.name,
      'at': FieldValue.serverTimestamp(),
    });
    return false;
  }

  static String _short(String s) => s.length > 40 ? s.substring(0, 40) : s;

  @override
  Future<void> respondFriend(FriendLink l, bool accept) =>
      _friends.doc(l.id).update({
        'status': (accept ? FriendStatus.accepted : FriendStatus.declined).name,
        'at': FieldValue.serverTimestamp(),
      });

  @override
  Future<void> removeFriend(FriendLink l) => _friends.doc(l.id).delete();
}

/// Version en mémoire (captures d'écran, tests).
class MemorySocialCloud implements SocialCloud {
  final Map<String, UserProfile> profiles = {};
  final Map<String, String> invitedBy = {}; // invité → parrain

  @override
  Future<UserProfile> ensureProfile(String uid, String name) async =>
      profiles[uid] ??= UserProfile(
          uid: uid,
          name: name.split(' ').first,
          code: newInviteCode(Random(uid.hashCode)));

  @override
  Future<UserProfile?> profile(String uid) async => profiles[uid];

  @override
  Future<void> updatePhotos(String uid, {String? avatar, String? cover}) async {
    final p = profiles[uid];
    if (p != null) profiles[uid] = p.withPhotos(avatar: avatar, cover: cover);
  }

  @override
  Future<void> updateProfile(String uid, ProfileEdit e) async {
    final p = profiles[uid];
    if (p != null) profiles[uid] = p.withEdit(e);
  }

  @override
  Future<UserProfile?> profileByCode(String code) async => profiles.values
      .where((p) => p.code == normalizeInviteCode(code))
      .firstOrNull;

  @override
  Future<UserProfile> acceptInvite(String me, String code) async {
    final p = await profileByCode(code);
    if (p == null) throw const SocialException('code_unknown');
    if (p.uid == me) throw const SocialException('own_code');
    if (invitedBy.containsKey(me))
      throw const SocialException('already_invited');
    invitedBy[me] = p.uid;
    return p;
  }

  @override
  Stream<List<Contact>> contacts(String me) => Stream.value([
        if (invitedBy[me] != null && profiles[invitedBy[me]] != null)
          Contact(profiles[invitedBy[me]]!, invitedMe: true),
        for (final e in invitedBy.entries)
          if (e.value == me && profiles[e.key] != null)
            Contact(profiles[e.key]!, invitedMe: false),
      ]);

  final Map<String, FriendLink> links = {};
  final _tick = StreamController<void>.broadcast();

  @override
  Stream<List<FriendLink>> friends(String me) async* {
    List<FriendLink> read() => links.values
        .where((l) =>
            (l.from == me || l.to == me) &&
            (l.status != FriendStatus.declined || l.from == me))
        .toList();
    yield read();
    yield* _tick.stream.map((_) => read());
  }

  @override
  Future<bool> requestFriend(
      String me, String myName, UserProfile other) async {
    if (other.uid == me) throw const SocialException('own_code');
    final rev = links['${other.uid}_$me'];
    if (rev != null && rev.accepted) {
      throw const SocialException('already_friends');
    }
    if (rev != null && rev.status == FriendStatus.pending) {
      await respondFriend(rev, true);
      return true;
    }
    final cur = links['${me}_${other.uid}'];
    if (cur != null && cur.accepted) {
      throw const SocialException('already_friends');
    }
    if (cur != null && cur.status == FriendStatus.pending) {
      throw const SocialException('already_requested');
    }
    links['${me}_${other.uid}'] = FriendLink(
        id: '${me}_${other.uid}',
        from: me,
        to: other.uid,
        fromName: myName,
        toName: other.name,
        at: DateTime.now());
    _tick.add(null);
    return false;
  }

  @override
  Future<void> respondFriend(FriendLink l, bool accept) async {
    links[l.id] = l.copyWith(
        status: accept ? FriendStatus.accepted : FriendStatus.declined);
    _tick.add(null);
  }

  @override
  Future<void> removeFriend(FriendLink l) async {
    links.remove(l.id);
    _tick.add(null);
  }
}

final socialCloudProvider =
    Provider<SocialCloud>((ref) => FirestoreSocialCloud());

/// Mon profil public (créé automatiquement à la première ouverture).
final myProfileProvider = FutureProvider<UserProfile?>((ref) async {
  final u = ref.watch(currentMarketUserProvider);
  if (u == null) return null;
  try {
    return await ref
        .watch(socialCloudProvider)
        .ensureProfile(u.uid, u.displayName.contains('@') ? '' : u.displayName);
  } catch (_) {
    return null;
  }
});

/// Profil public d'un utilisateur (lu à la demande).
final publicProfileProvider =
    FutureProvider.autoDispose.family<UserProfile?, String>((ref, uid) async {
  try {
    return await ref.watch(socialCloudProvider).profile(uid);
  } catch (_) {
    return null;
  }
});

final contactsProvider = StreamProvider<List<Contact>>((ref) {
  final u = ref.watch(currentMarketUserProvider);
  if (u == null) return Stream.value(const []);
  return ref.watch(socialCloudProvider).contacts(u.uid);
});

final friendLinksProvider = StreamProvider<List<FriendLink>>((ref) {
  final u = ref.watch(currentMarketUserProvider);
  if (u == null) return Stream.value(const []);
  return ref.watch(socialCloudProvider).friends(u.uid);
});

/// Nombre de demandes d'ami reçues en attente.
final pendingFriendRequestsProvider = Provider<int>((ref) {
  final me = ref.watch(currentMarketUserProvider)?.uid;
  final l = ref.watch(friendLinksProvider).valueOrNull ?? const [];
  return me == null ? 0 : l.where((x) => x.incoming(me)).length;
});

/// Identifiant d'une discussion directe : dm_{plus petit uid}_{l'autre}.
String directThreadId(String a, String b) =>
    a.compareTo(b) < 0 ? 'dm_${a}_$b' : 'dm_${b}_$a';
