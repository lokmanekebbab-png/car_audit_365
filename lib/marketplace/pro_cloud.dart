import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:caraudit/api/credits/credits_api.dart';
import 'package:caraudit/auth/auth_service.dart';
import 'package:caraudit/maintenance/media_service.dart' show MediaException;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import 'market_cloud.dart';
import 'market_models.dart';
import 'pro_models.dart';

/// Comptes professionnels, limites des particuliers, annonces de pièces et
/// commandes payées sur la plateforme.
abstract class ProCloud {
  Stream<ProAccount?> watchPro(String uid);
  Future<void> submitPro(ProAccount p);
  Future<String> uploadProDoc(String kind, Uint8List jpg);
  Future<Uint8List> downloadProDoc(String key);

  Stream<SellerQuota> watchQuota(String uid);

  Stream<List<PartAd>> publishedParts();
  Stream<List<PartAd>> myParts(String uid);

  /// Publie une pièce. Particulier : le compteur mensuel est mis à jour dans
  /// le même lot (vérifié par les règles Firestore).
  Future<PartAd> submitPart(PartAd ad,
      {required String contactName,
      required String contactPhone,
      String payout = '',
      required SellerQuota quota});
  Future<void> removePart(String id);
  Future<String> uploadListingPhoto(Uint8List jpg);
  Future<String> uploadListingVideo(Uint8List mp4);
  Future<Uint8List> listingPhoto(String key);
  Future<void> deleteListingMedia(String key);

  /// Remplace les photos/vidéos d'une annonce (pièce ou voiture).
  Future<void> updatePartMedia(
      String id, List<String> photos, List<String> videos);
  Future<void> updateCarMedia(
      String id, List<String> photos, List<String> videos);

  Stream<List<PartOrder>> myPurchases(String uid);
  Stream<List<PartOrder>> mySales(String uid);
  Future<void> markShipped(String orderId, String tracking);
  Future<void> markReceived(String orderId);

  // Avis et signalements
  Stream<List<SellerReview>> reviewsFor(String sellerUid);
  Future<void> submitReview(SellerReview r);
  Future<void> submitReport(SellerReport r);

  // Administration
  Stream<List<SellerReport>> reports();
  Future<void> closeReport(String id);
  Future<bool> isAdmin(String uid);
  Stream<List<ProAccount>> proApplications();
  Future<void> reviewPro(String uid, {required bool approve, String note = ''});
  Stream<List<PartOrder>> payoutsDue();
  Future<void> markPaidOut(String orderId);
}

class FirestoreProCloud implements ProCloud {
  final String baseUrl;
  final Future<String?> Function() token;
  final http.Client _http = http.Client();
  FirestoreProCloud({required this.baseUrl, required this.token});

  FirebaseFirestore get _db => FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _parts =>
      _db.collection('market_parts');
  CollectionReference<Map<String, dynamic>> get _orders =>
      _db.collection('market_orders');

  Future<Map<String, String>> _auth() async {
    final t = await token();
    if (t == null) throw const MediaException('login_required');
    return {'authorization': 'Bearer $t'};
  }

  Future<String> _put(
      String path, Map<String, String> q, Uint8List body, String type) async {
    final r = await _http.put(
        Uri.parse('$baseUrl$path')
            .replace(queryParameters: q.isEmpty ? null : q),
        headers: {...await _auth(), 'content-type': type},
        body: body);
    final d =
        jsonDecode(r.body.isEmpty ? '{}' : r.body) as Map<String, dynamic>;
    if (r.statusCode != 200) {
      throw MediaException(d['error']?.toString() ?? 'http_${r.statusCode}');
    }
    return d['key'] as String;
  }

  Future<Uint8List> _get(String path) async {
    final r =
        await _http.get(Uri.parse('$baseUrl$path'), headers: await _auth());
    if (r.statusCode != 200) throw MediaException('http_${r.statusCode}');
    return r.bodyBytes;
  }

  @override
  Stream<ProAccount?> watchPro(String uid) => _db
      .collection('market_pro')
      .doc(uid)
      .snapshots()
      .map((d) => d.exists ? ProAccount.fromMap(uid, d.data()!) : null);

  @override
  Future<void> submitPro(ProAccount p) =>
      _db.collection('market_pro').doc(p.uid).set({
        ...p.toApplicationMap(),
        'submittedAt': FieldValue.serverTimestamp()
      }, SetOptions(merge: true));

  @override
  Future<String> uploadProDoc(String kind, Uint8List jpg) =>
      _put('/pro/doc', {'kind': kind, 'ext': 'jpg'}, jpg, 'image/jpeg');

  @override
  Future<Uint8List> downloadProDoc(String key) =>
      _get('/pro/doc/${Uri.encodeComponent(key)}');

  @override
  Stream<SellerQuota> watchQuota(String uid) => _db
      .collection('market_quota')
      .doc(uid)
      .snapshots()
      .map((d) => SellerQuota.fromMap(d.data()));

  @override
  Stream<List<PartAd>> publishedParts() =>
      _parts.where('status', isEqualTo: 'published').snapshots().map((s) => [
            for (final d in s.docs) PartAd.fromMap(d.id, d.data())
          ]..sort((a, b) => b.createdAt.compareTo(a.createdAt)));

  @override
  Stream<List<PartAd>> myParts(String uid) =>
      _parts.where('ownerUid', isEqualTo: uid).snapshots().map((s) => [
            for (final d in s.docs) PartAd.fromMap(d.id, d.data())
          ]..sort((a, b) => b.createdAt.compareTo(a.createdAt)));

  @override
  Future<PartAd> submitPart(PartAd ad,
      {required String contactName,
      required String contactPhone,
      String payout = '',
      required SellerQuota quota}) async {
    final doc = _parts.doc();
    final batch = _db.batch()
      ..set(doc, {...ad.toMap(), 'createdAt': FieldValue.serverTimestamp()})
      ..set(doc.collection('private').doc('contact'),
          {'name': contactName, 'phone': contactPhone, 'payout': payout});
    if (ad.sellerType == SellerType.individual) {
      final now = DateTime.now();
      batch.set(
          _db.collection('market_quota').doc(ad.ownerUid),
          {
            'partsPeriod': SellerQuota.periodOf(now),
            'partsCount': quota.partsUsed(now) + 1,
            'lastPartId': doc.id,
          },
          SetOptions(merge: true));
    }
    await batch.commit();
    return ad.copyWith(id: doc.id, createdAt: DateTime.now());
  }

  @override
  Future<void> removePart(String id) =>
      _parts.doc(id).update({'status': 'removed'});

  @override
  Future<String> uploadListingPhoto(Uint8List jpg) =>
      _put('/mp/photo', const {}, jpg, 'image/jpeg');

  @override
  Future<String> uploadListingVideo(Uint8List mp4) =>
      _put('/mp/video', const {}, mp4, 'video/mp4');

  @override
  Future<Uint8List> listingPhoto(String key) => _get('/$key');

  @override
  Future<void> deleteListingMedia(String key) async {
    try {
      await _http.delete(Uri.parse('$baseUrl/$key'), headers: await _auth());
    } catch (_) {}
  }

  @override
  Future<void> updatePartMedia(
          String id, List<String> photos, List<String> videos) =>
      _parts.doc(id).update({'photos': photos, 'videos': videos});

  @override
  Future<void> updateCarMedia(
          String id, List<String> photos, List<String> videos) =>
      _db.collection('market_listings').doc(id).update({
        'photos': photos,
        'videos': videos,
        'photoCount': photos.length,
        'videoCount': videos.length,
      });

  List<PartOrder> _sorted(QuerySnapshot<Map<String, dynamic>> s) => [
        for (final d in s.docs) PartOrder.fromMap(d.id, d.data())
      ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  @override
  Stream<List<PartOrder>> myPurchases(String uid) =>
      _orders.where('buyerUid', isEqualTo: uid).snapshots().map(_sorted);

  @override
  Stream<List<PartOrder>> mySales(String uid) => _orders
      .where('sellerUid', isEqualTo: uid)
      .where('status', whereIn: ['paid', 'shipped', 'received', 'refundDue'])
      .snapshots()
      .map(_sorted);

  @override
  Future<void> markShipped(String orderId, String tracking) =>
      _orders.doc(orderId).update({
        'status': 'shipped',
        'shippedAt': FieldValue.serverTimestamp(),
        'tracking': tracking.trim(),
      });

  @override
  Future<void> markReceived(String orderId) => _orders.doc(orderId).update(
      {'status': 'received', 'receivedAt': FieldValue.serverTimestamp()});

  @override
  Stream<List<SellerReview>> reviewsFor(String sellerUid) => _db
      .collection('market_reviews')
      .where('sellerUid', isEqualTo: sellerUid)
      .snapshots()
      .map((s) => [for (final d in s.docs) SellerReview.fromMap(d.id, d.data())]
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt)));

  @override
  Future<void> submitReview(SellerReview r) => _db
      .collection('market_reviews')
      .doc(r.id)
      .set({...r.toMap(), 'createdAt': FieldValue.serverTimestamp()});

  @override
  Future<void> submitReport(SellerReport r) => _db
      .collection('market_reports')
      .add({...r.toMap(), 'createdAt': FieldValue.serverTimestamp()});

  @override
  Stream<List<SellerReport>> reports() =>
      _db.collection('market_reports').snapshots().map((s) => [
            for (final d in s.docs) SellerReport.fromMap(d.id, d.data())
          ]..sort((a, b) => b.createdAt.compareTo(a.createdAt)));

  @override
  Future<void> closeReport(String id) =>
      _db.collection('market_reports').doc(id).update({'status': 'closed'});

  @override
  Future<bool> isAdmin(String uid) async {
    try {
      return (await _db.collection('admins').doc(uid).get()).exists;
    } catch (_) {
      return false;
    }
  }

  @override
  Stream<List<ProAccount>> proApplications() =>
      _db.collection('market_pro').snapshots().map((s) => [
            for (final d in s.docs) ProAccount.fromMap(d.id, d.data())
          ]..sort((a, b) => (b.submittedAt ?? DateTime(2000))
              .compareTo(a.submittedAt ?? DateTime(2000))));

  @override
  Future<void> reviewPro(String uid,
          {required bool approve, String note = ''}) =>
      _db.collection('market_pro').doc(uid).update({
        'status': approve ? 'approved' : 'rejected',
        'reviewNote': note.trim(),
        'reviewedAt': FieldValue.serverTimestamp(),
      }).then((_) async {
        // Badge « Professionnel vérifié » sur le profil public.
        try {
          await _db
              .collection('market_profiles')
              .doc(uid)
              .update({'proVerified': approve});
        } catch (_) {}
      });

  @override
  Stream<List<PartOrder>> payoutsDue() =>
      _orders.where('payout', isEqualTo: 'due').snapshots().map(_sorted);

  @override
  Future<void> markPaidOut(String orderId) => _orders
      .doc(orderId)
      .update({'payout': 'done', 'paidOutAt': FieldValue.serverTimestamp()});
}

/// Version en mémoire (captures d'écran, tests).
class MemoryProCloud implements ProCloud {
  final Map<String, ProAccount> pros = {};
  final Map<String, SellerQuota> quotas = {};
  final List<PartAd> parts = [];
  final List<PartOrder> orders = [];
  final Map<String, Uint8List> files = {};
  final Set<String> admins = {};
  final Set<String> paidOut = {};
  final _tick = StreamController<void>.broadcast();

  Stream<T> _watch<T>(T Function() read) async* {
    yield read();
    yield* _tick.stream.map((_) => read());
  }

  void changed() => _tick.add(null);

  @override
  Stream<ProAccount?> watchPro(String uid) => _watch(() => pros[uid]);

  @override
  Future<void> submitPro(ProAccount p) async {
    pros[p.uid] = ProAccount.fromMap(p.uid, {
      ...p.toApplicationMap(),
      'submittedAt': DateTime.now(),
      'paidUntil': pros[p.uid]?.paidUntil,
    });
    changed();
  }

  @override
  Future<String> uploadProDoc(String kind, Uint8List jpg) async {
    final k = 'pro/me/$kind-${files.length}.jpg';
    files[k] = jpg;
    return k;
  }

  @override
  Future<Uint8List> downloadProDoc(String key) async =>
      files[key] ?? (throw const MediaException('not_found'));

  @override
  Stream<SellerQuota> watchQuota(String uid) =>
      _watch(() => quotas[uid] ?? const SellerQuota());

  @override
  Stream<List<PartAd>> publishedParts() =>
      _watch(() => parts.where((p) => p.published).toList());

  @override
  Stream<List<PartAd>> myParts(String uid) =>
      _watch(() => parts.where((p) => p.ownerUid == uid).toList());

  @override
  Future<PartAd> submitPart(PartAd ad,
      {required String contactName,
      required String contactPhone,
      String payout = '',
      required SellerQuota quota}) async {
    final now = DateTime.now();
    if (ad.sellerType == SellerType.individual) {
      if (quota.partsLeft(now) <= 0) throw StateError('quota');
      quotas[ad.ownerUid] = SellerQuota(
          lastCarAt: quota.lastCarAt,
          partsPeriod: SellerQuota.periodOf(now),
          partsCount: quota.partsUsed(now) + 1);
    }
    final saved = ad.copyWith(id: 'p${parts.length + 1}', createdAt: now);
    parts.insert(0, saved);
    changed();
    return saved;
  }

  @override
  Future<void> removePart(String id) async {
    final i = parts.indexWhere((p) => p.id == id);
    if (i >= 0) parts[i] = parts[i].copyWith(status: 'removed');
    changed();
  }

  @override
  Future<String> uploadListingPhoto(Uint8List jpg) async {
    final k = 'mp/me/${files.length}.jpg';
    files[k] = jpg;
    return k;
  }

  @override
  Future<String> uploadListingVideo(Uint8List mp4) async {
    final k = 'mp/me/${files.length}.mp4';
    files[k] = mp4;
    return k;
  }

  @override
  Future<Uint8List> listingPhoto(String key) async =>
      files[key] ?? (throw const MediaException('not_found'));

  @override
  Future<void> deleteListingMedia(String key) async => files.remove(key);

  /// Annonces de voitures modifiées (captures d'écran / tests).
  final Map<String, (List<String>, List<String>)> carMedia = {};

  @override
  Future<void> updatePartMedia(
      String id, List<String> photos, List<String> videos) async {
    final i = parts.indexWhere((p) => p.id == id);
    if (i >= 0) parts[i] = parts[i].copyWith(photos: photos, videos: videos);
    changed();
  }

  @override
  Future<void> updateCarMedia(
      String id, List<String> photos, List<String> videos) async {
    carMedia[id] = (photos, videos);
    changed();
  }

  @override
  Stream<List<PartOrder>> myPurchases(String uid) =>
      _watch(() => orders.where((o) => o.buyerUid == uid).toList());

  @override
  Stream<List<PartOrder>> mySales(String uid) => _watch(() => orders
      .where(
          (o) => o.sellerUid == uid && o.status != OrderStatus.awaitingPayment)
      .toList());

  void _set(String id, OrderStatus s, [String? tracking]) {
    final i = orders.indexWhere((o) => o.id == id);
    if (i >= 0) orders[i] = orders[i].copyWith(status: s, tracking: tracking);
    changed();
  }

  @override
  Future<void> markShipped(String orderId, String tracking) async =>
      _set(orderId, OrderStatus.shipped, tracking);

  @override
  Future<void> markReceived(String orderId) async =>
      _set(orderId, OrderStatus.received);

  final List<SellerReview> reviews = [];
  final List<SellerReport> reportList = [];

  @override
  Stream<List<SellerReview>> reviewsFor(String sellerUid) =>
      _watch(() => reviews.where((r) => r.sellerUid == sellerUid).toList());

  @override
  Future<void> submitReview(SellerReview r) async {
    reviews.removeWhere((x) => x.id == r.id);
    reviews.insert(0, r);
    changed();
  }

  @override
  Future<void> submitReport(SellerReport r) async {
    reportList.insert(0, r);
    changed();
  }

  @override
  Stream<List<SellerReport>> reports() => _watch(() => List.of(reportList));

  @override
  Future<void> closeReport(String id) async {}

  @override
  Future<bool> isAdmin(String uid) async => admins.contains(uid);

  @override
  Stream<List<ProAccount>> proApplications() =>
      _watch(() => pros.values.toList());

  @override
  Future<void> reviewPro(String uid,
      {required bool approve, String note = ''}) async {
    final p = pros[uid];
    if (p == null) return;
    pros[uid] = p.copyWith(
        status: approve ? ProStatus.approved : ProStatus.rejected,
        reviewNote: note);
    changed();
  }

  @override
  Stream<List<PartOrder>> payoutsDue() => _watch(() => orders
      .where((o) =>
          o.status != OrderStatus.awaitingPayment &&
          o.status != OrderStatus.refundDue &&
          !paidOut.contains(o.id))
      .toList());

  @override
  Future<void> markPaidOut(String orderId) async {
    paidOut.add(orderId);
    changed();
  }
}

final proCloudProvider = Provider<ProCloud>((ref) => FirestoreProCloud(
    baseUrl: kCarauditApiUrl,
    token: () => ref.read(authServiceProvider).idToken()));

final myProProvider = StreamProvider<ProAccount?>((ref) {
  final u = ref.watch(currentMarketUserProvider);
  if (u == null) return Stream.value(null);
  return ref.watch(proCloudProvider).watchPro(u.uid).handleError((Object _) {});
});

/// Vrai si le compte pro est validé ET l'abonnement en cours.
final proActiveProvider = Provider<bool>(
    (ref) => ref.watch(myProProvider).valueOrNull?.active() ?? false);

final myQuotaProvider = StreamProvider<SellerQuota>((ref) {
  final u = ref.watch(currentMarketUserProvider);
  if (u == null) return Stream.value(const SellerQuota());
  return ref
      .watch(proCloudProvider)
      .watchQuota(u.uid)
      .handleError((Object _) {});
});

final publishedPartAdsProvider = StreamProvider<List<PartAd>>((ref) =>
    ref.watch(proCloudProvider).publishedParts().handleError((Object _) {}));

final myPartAdsProvider = StreamProvider<List<PartAd>>((ref) {
  final u = ref.watch(currentMarketUserProvider);
  if (u == null) return Stream.value(const []);
  return ref.watch(proCloudProvider).myParts(u.uid).handleError((Object _) {});
});

/// Toutes les annonces de pièces connues (publiées + les miennes).
final allPartAdsProvider = Provider<List<PartAd>>((ref) {
  final pub = ref.watch(publishedPartAdsProvider).valueOrNull ?? const [];
  final mine = ref.watch(myPartAdsProvider).valueOrNull ?? const [];
  return sortPartsBoostedFirst({
    for (final p in [...pub, ...mine]) p.id: p
  }.values.toList());
});

final myPurchasesProvider = StreamProvider<List<PartOrder>>((ref) {
  final u = ref.watch(currentMarketUserProvider);
  if (u == null) return Stream.value(const []);
  return ref.watch(proCloudProvider).myPurchases(u.uid);
});

final mySalesProvider = StreamProvider<List<PartOrder>>((ref) {
  final u = ref.watch(currentMarketUserProvider);
  if (u == null) return Stream.value(const []);
  return ref.watch(proCloudProvider).mySales(u.uid);
});

final isMarketAdminProvider = FutureProvider<bool>((ref) async {
  final u = ref.watch(currentMarketUserProvider);
  if (u == null) return false;
  return ref.watch(proCloudProvider).isAdmin(u.uid);
});

final listingPhotoProvider =
    FutureProvider.family<Uint8List, String>((ref, key) {
  return ref.watch(proCloudProvider).listingPhoto(key);
});

final sellerReviewsProvider = StreamProvider.family<List<SellerReview>, String>(
    (ref, uid) =>
        ref.watch(proCloudProvider).reviewsFor(uid).handleError((Object _) {}));

final sellerRatingProvider = Provider.family<SellerRating, String>((ref, uid) =>
    SellerRating.of(
        ref.watch(sellerReviewsProvider(uid)).valueOrNull ?? const []));
