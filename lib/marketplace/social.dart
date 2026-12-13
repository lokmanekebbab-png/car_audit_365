// Communauté CarAudit365 : type de compte (particulier / professionnel),
// identifiant d'invitation, parrainage et discussions directes.

import 'dart:async';
import 'dart:math';

import 'package:caraudit/api/credits/credits_api.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'market_cloud.dart';

enum AccountType { private, pro }

/// Profil public minimal : prénom + identifiant (jamais e-mail ni téléphone).
class UserProfile {
  final String uid;
  final String name;
  final String code; // 6 caractères, ex. « K7Q2MX »
  const UserProfile(
      {required this.uid, required this.name, required this.code});
}

class Contact {
  final UserProfile profile;
  final bool invitedMe; // il m'a invité (sinon : c'est moi qui l'ai invité)
  const Contact(this.profile, {required this.invitedMe});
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
  Future<AccountType?> accountType(String uid);
  Future<void> setAccountType(String uid, AccountType t);

  /// Crée (une fois) le profil public et l'identifiant d'invitation.
  Future<UserProfile> ensureProfile(String uid, String name);
  Future<UserProfile?> profileByCode(String code);
  Future<UserProfile?> profile(String uid);

  /// Enregistre le parrain (une seule fois) et renvoie son profil.
  Future<UserProfile> acceptInvite(String me, String code);
  Stream<List<Contact>> contacts(String me);
}

class FirestoreSocialCloud implements SocialCloud {
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  @override
  Future<AccountType?> accountType(String uid) async {
    final d = await _db.collection('users').doc(uid).get();
    final t = d.data()?['accountType'];
    return AccountType.values.where((e) => e.name == t).firstOrNull;
  }

  @override
  Future<void> setAccountType(String uid, AccountType t) => _db
      .collection('users')
      .doc(uid)
      .set({'accountType': t.name}, SetOptions(merge: true));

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
        });
      }
      return UserProfile(uid: uid, name: short, code: code);
    }
    for (var i = 0; i < 5; i++) {
      final code = newInviteCode();
      try {
        await (_db.batch()
              ..set(_db.collection('invite_codes').doc(code), {'uid': uid})
              ..set(ref, {
                'name': short,
                'code': code,
                'updatedAt': FieldValue.serverTimestamp()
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
      uid: uid, name: '${m['name'] ?? ''}', code: '${m['code'] ?? ''}');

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
}

/// Version en mémoire (captures d'écran, tests).
class MemorySocialCloud implements SocialCloud {
  final Map<String, AccountType> types = {};
  final Map<String, UserProfile> profiles = {};
  final Map<String, String> invitedBy = {}; // invité → parrain

  @override
  Future<AccountType?> accountType(String uid) async => types[uid];

  @override
  Future<void> setAccountType(String uid, AccountType t) async =>
      types[uid] = t;

  @override
  Future<UserProfile> ensureProfile(String uid, String name) async =>
      profiles[uid] ??= UserProfile(
          uid: uid,
          name: name.split(' ').first,
          code: newInviteCode(Random(uid.hashCode)));

  @override
  Future<UserProfile?> profile(String uid) async => profiles[uid];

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

final contactsProvider = StreamProvider<List<Contact>>((ref) {
  final u = ref.watch(currentMarketUserProvider);
  if (u == null) return Stream.value(const []);
  return ref.watch(socialCloudProvider).contacts(u.uid);
});

/// Type de compte choisi (null = pas encore choisi). Mémorisé aussi sur le
/// téléphone pour ne pas redemander à chaque ouverture.
final accountTypeProvider = FutureProvider<AccountType?>((ref) async {
  final u = ref.watch(currentMarketUserProvider);
  if (u == null) return null;
  final prefs = await SharedPreferences.getInstance();
  final local = prefs.getString('acct_type_${u.uid}');
  final l = AccountType.values.where((e) => e.name == local).firstOrNull;
  if (l != null) return l;
  try {
    final t = await ref.watch(socialCloudProvider).accountType(u.uid);
    if (t != null) await prefs.setString('acct_type_${u.uid}', t.name);
    return t;
  } catch (_) {
    return null;
  }
});

Future<void> saveAccountType(
    SocialCloud cloud, String uid, AccountType t) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString('acct_type_$uid', t.name);
  try {
    await cloud.setAccountType(uid, t);
  } catch (_) {}
}

/// Identifiant d'une discussion directe : dm_{plus petit uid}_{l'autre}.
String directThreadId(String a, String b) =>
    a.compareTo(b) < 0 ? 'dm_${a}_$b' : 'dm_${b}_$a';
