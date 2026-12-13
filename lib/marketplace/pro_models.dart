// Comptes professionnels Marketplace et limites des particuliers.
//
// - Professionnel (magasin de pièces/accessoires, showroom) : demande avec
//   registre du commerce, NIF et NIS + scans, validée par un administrateur,
//   puis abonnement payant de 5000 DA par mois (30 jours).
// - Particulier : 1 voiture tous les 3 mois (90 jours) et 10 articles de
//   pièces/accessoires par mois. Au-delà, il doit passer professionnel.
// Les mêmes limites sont vérifiées par les règles Firestore (serveur).

import 'market_models.dart';

const kProMonthlyPrice = 5000; // DA
const kProDays = 30;
const kPrivateCarEveryDays = 90;
const kPrivatePartsPerMonth = 10;

enum ProActivity {
  parts('Pièces de rechange et accessoires'),
  showroom('Showroom automobile'),
  both('Pièces et showroom');

  final String label;
  const ProActivity(this.label);

  bool get sellsParts => this != showroom;
  bool get sellsCars => this != parts;
}

enum ProStatus {
  none('Aucun compte professionnel'),
  pending('Documents en cours de vérification'),
  approved('Validé'),
  rejected('Refusé');

  final String label;
  const ProStatus(this.label);
}

/// Documents fiscaux exigés (clé de stockage → libellé).
const kProDocs = [
  ('rc', 'Registre du commerce'),
  ('nif', 'NIF (numéro d\'identification fiscale)'),
  ('nis', 'NIS (numéro d\'identification statistique)'),
];

String _digits(String s) => s.replaceAll(RegExp(r'\s'), '');

/// NIF algérien : 15 chiffres (jusqu'à 20 selon le format).
bool validNif(String s) => RegExp(r'^[0-9]{15,20}$').hasMatch(_digits(s));

/// NIS : 15 chiffres en général (12 à 20 acceptés).
bool validNis(String s) => RegExp(r'^[0-9]{12,20}$').hasMatch(_digits(s));

/// Registre du commerce, ex. « 24B0074622-00/25 » ou « 16/00-1234567B19 ».
bool validRc(String s) {
  final t = s.trim().toUpperCase();
  return t.length >= 6 &&
      t.length <= 40 &&
      RegExp(r'^[0-9A-Z/\- ]+$').hasMatch(t) &&
      RegExp(r'[0-9]{4,}').hasMatch(t) &&
      RegExp(r'[A-Z]').hasMatch(t);
}

String cleanNumber(String s) => _digits(s);

class ProAccount {
  final String uid;
  final String businessName;
  final ProActivity activity;
  final String rc;
  final String nif;
  final String nis;
  final String wilaya;
  final String address;
  final String phone;
  final Map<String, String> docs; // rc/nif/nis → clé du scan (privé)
  final ProStatus status;
  final String reviewNote;
  final DateTime? submittedAt;
  final DateTime? paidUntil;
  final String displayName; // nom du demandeur (visible par l'admin)

  const ProAccount({
    required this.uid,
    required this.businessName,
    required this.activity,
    required this.rc,
    required this.nif,
    required this.nis,
    required this.wilaya,
    this.address = '',
    this.phone = '',
    this.docs = const {},
    this.status = ProStatus.pending,
    this.reviewNote = '',
    this.submittedAt,
    this.paidUntil,
    this.displayName = '',
  });

  bool get approved => status == ProStatus.approved;
  bool paid([DateTime? now]) =>
      paidUntil != null && paidUntil!.isAfter(now ?? DateTime.now());

  /// Documents envoyés (vérification en cours) ou validés, ET abonnement
  /// payé : avantages pro tout de suite. Un refus suspend le compte.
  bool get canPay => status == ProStatus.pending || approved;
  bool active([DateTime? now]) => canPay && paid(now);

  int daysLeft([DateTime? now]) => paidUntil == null
      ? 0
      : paidUntil!.difference(now ?? DateTime.now()).inDays.clamp(0, 9999);

  /// Champs écrits par le commerçant (le statut repasse « pending »).
  Map<String, dynamic> toApplicationMap() => {
        'businessName': businessName.trim(),
        'activity': activity.name,
        'rc': rc.trim().toUpperCase(),
        'nif': cleanNumber(nif),
        'nis': cleanNumber(nis),
        'wilaya': wilaya,
        'address': address.trim(),
        'phone': phone.trim(),
        'docs': docs,
        'status': ProStatus.pending.name,
        'displayName': displayName,
      };

  static DateTime? _date(Object? v) {
    if (v == null) return null;
    if (v is DateTime) return v;
    if (v is int) return DateTime.fromMillisecondsSinceEpoch(v);
    if (v is String) return DateTime.tryParse(v);
    try {
      return (v as dynamic).toDate() as DateTime?;
    } catch (_) {
      return null;
    }
  }

  factory ProAccount.fromMap(String uid, Map<String, dynamic> m) => ProAccount(
        uid: uid,
        businessName: '${m['businessName'] ?? ''}',
        activity: ProActivity.values
                .where((e) => e.name == m['activity'])
                .firstOrNull ??
            ProActivity.parts,
        rc: '${m['rc'] ?? ''}',
        nif: '${m['nif'] ?? ''}',
        nis: '${m['nis'] ?? ''}',
        wilaya: '${m['wilaya'] ?? ''}',
        address: '${m['address'] ?? ''}',
        phone: '${m['phone'] ?? ''}',
        docs: {
          for (final e in ((m['docs'] as Map?) ?? const {}).entries)
            '${e.key}': '${e.value}'
        },
        status:
            ProStatus.values.where((e) => e.name == m['status']).firstOrNull ??
                ProStatus.pending,
        reviewNote: '${m['reviewNote'] ?? ''}',
        submittedAt: _date(m['submittedAt']),
        paidUntil: _date(m['paidUntil']),
        displayName: '${m['displayName'] ?? ''}',
      );

  ProAccount copyWith(
          {ProStatus? status,
          DateTime? paidUntil,
          String? reviewNote,
          String? address}) =>
      ProAccount(
        uid: uid,
        businessName: businessName,
        activity: activity,
        rc: rc,
        nif: nif,
        nis: nis,
        wilaya: wilaya,
        address: address ?? this.address,
        phone: phone,
        docs: docs,
        status: status ?? this.status,
        reviewNote: reviewNote ?? this.reviewNote,
        submittedAt: submittedAt,
        paidUntil: paidUntil ?? this.paidUntil,
        displayName: displayName,
      );
}

/// Compteur d'un particulier (market_quota/{uid}).
class SellerQuota {
  final DateTime? lastCarAt;
  final int partsPeriod; // aaaamm (UTC)
  final int partsCount;
  const SellerQuota(
      {this.lastCarAt, this.partsPeriod = 0, this.partsCount = 0});

  static int periodOf(DateTime t) {
    final u = t.toUtc();
    return u.year * 100 + u.month;
  }

  /// Date à partir de laquelle une nouvelle voiture peut être déposée.
  DateTime? nextCarAt() =>
      lastCarAt?.add(const Duration(days: kPrivateCarEveryDays));

  bool canSellCar([DateTime? now]) {
    final n = nextCarAt();
    return n == null || !n.isAfter(now ?? DateTime.now());
  }

  int partsUsed([DateTime? now]) =>
      partsPeriod == periodOf(now ?? DateTime.now()) ? partsCount : 0;

  int partsLeft([DateTime? now]) =>
      (kPrivatePartsPerMonth - partsUsed(now)).clamp(0, kPrivatePartsPerMonth);

  factory SellerQuota.fromMap(Map<String, dynamic>? m) => m == null
      ? const SellerQuota()
      : SellerQuota(
          lastCarAt: ProAccount._date(m['lastCarAt']),
          partsPeriod: (m['partsPeriod'] as num?)?.toInt() ?? 0,
          partsCount: (m['partsCount'] as num?)?.toInt() ?? 0,
        );
}

/// Annonce de pièce ou d'accessoire (particulier ou professionnel).
class PartAd {
  final String id;
  final String ownerUid;
  final SellerType sellerType;
  final String title;
  final PartCategory category;
  final ItemCondition condition;
  final int price;
  final String wilaya;
  final String compatibility; // ex. « Renault Clio 4 2013-2019 »
  final String description;
  final List<String> photos; // clés des photos (serveur)
  final List<String> videos;
  final int? homeFee; // livraison à domicile (DA), null = non proposée
  final int? stopDeskFee; // livraison en stop desk (DA), null = non proposée
  final String status; // published | sold | removed
  final DateTime createdAt;

  /// Boost payé : en tête de liste (« Sponsorisé ») jusqu'à cette date.
  final DateTime? boostUntil;

  const PartAd({
    required this.id,
    required this.ownerUid,
    required this.sellerType,
    required this.title,
    required this.category,
    required this.condition,
    required this.price,
    required this.wilaya,
    this.compatibility = '',
    this.description = '',
    this.photos = const [],
    this.videos = const [],
    this.homeFee,
    this.stopDeskFee,
    this.status = 'published',
    required this.createdAt,
    this.boostUntil,
  });

  bool get published => status == 'published';
  bool get boosted =>
      published && (boostUntil?.isAfter(DateTime.now()) ?? false);

  Map<String, dynamic> toMap() => {
        'ownerUid': ownerUid,
        'sellerType': sellerType.name,
        'title': title.trim(),
        'category': category.name,
        'condition': condition.name,
        'price': price,
        'wilaya': wilaya,
        'compatibility': compatibility.trim(),
        'description': description.trim(),
        'photos': photos,
        'videos': videos,
        'homeFee': homeFee,
        'stopDeskFee': stopDeskFee,
        'status': status,
      };

  factory PartAd.fromMap(String id, Map<String, dynamic> m) => PartAd(
        id: id,
        ownerUid: '${m['ownerUid'] ?? ''}',
        sellerType:
            m['sellerType'] == 'pro' ? SellerType.pro : SellerType.individual,
        title: '${m['title'] ?? ''}',
        category: PartCategory.values
                .where((e) => e.name == m['category'])
                .firstOrNull ??
            PartCategory.spareParts,
        condition: ItemCondition.values
                .where((e) => e.name == m['condition'])
                .firstOrNull ??
            ItemCondition.used,
        price: (m['price'] as num?)?.toInt() ?? 0,
        wilaya: '${m['wilaya'] ?? ''}',
        compatibility: '${m['compatibility'] ?? ''}',
        description: '${m['description'] ?? ''}',
        photos: [for (final p in (m['photos'] as List? ?? const [])) '$p'],
        videos: [for (final p in (m['videos'] as List? ?? const [])) '$p'],
        homeFee: (m['homeFee'] as num?)?.toInt(),
        stopDeskFee: (m['stopDeskFee'] as num?)?.toInt(),
        status: '${m['status'] ?? 'published'}',
        createdAt: ProAccount._date(m['createdAt']) ?? DateTime(2000),
        boostUntil: ProAccount._date(m['boostUntil']),
      );

  PartAd copyWith(
          {String? id,
          String? status,
          DateTime? createdAt,
          List<String>? photos,
          List<String>? videos}) =>
      PartAd(
        id: id ?? this.id,
        ownerUid: ownerUid,
        sellerType: sellerType,
        title: title,
        category: category,
        condition: condition,
        price: price,
        wilaya: wilaya,
        compatibility: compatibility,
        description: description,
        photos: photos ?? this.photos,
        videos: videos ?? this.videos,
        homeFee: homeFee,
        stopDeskFee: stopDeskFee,
        status: status ?? this.status,
        createdAt: createdAt ?? this.createdAt,
        boostUntil: boostUntil,
      );
}

/// Pièces en ligne : les annonces boostées d'abord, puis les plus récentes.
List<PartAd> sortPartsBoostedFirst(List<PartAd> l) => [...l]..sort((a, b) {
    if (a.boosted != b.boosted) return a.boosted ? -1 : 1;
    return b.createdAt.compareTo(a.createdAt);
  });

// ───────────────────────── Achat de pièces sur la plateforme ─────────────

/// Commission CarAudit365 par catégorie (%), prélevée sur le prix de
/// l'article (pas sur la livraison). Identique au serveur.
const Map<PartCategory, int> kCommissionRates = {
  PartCategory.spareParts: 5,
  PartCategory.oils: 5,
  PartCategory.consumables: 3,
  PartCategory.accessories: 3,
  PartCategory.tyres: 3,
  PartCategory.tools: 3,
};

int commissionFor(PartCategory c, int price) =>
    (price * (kCommissionRates[c] ?? 0) / 100).round();

enum DeliveryMode {
  home('Livraison à domicile'),
  stopdesk('Stop desk (point relais)');

  final String label;
  const DeliveryMode(this.label);
}

enum OrderStatus {
  awaitingPayment('En attente de paiement'),
  paid('Payée · à expédier'),
  shipped('Expédiée'),
  received('Reçue'),
  refundDue('Remboursement en cours');

  final String label;
  const OrderStatus(this.label);
}

class Shipping {
  final String name;
  final String phone;
  final String wilaya;
  final String commune;
  final String address;
  final String stopdesk;
  const Shipping(
      {required this.name,
      required this.phone,
      required this.wilaya,
      this.commune = '',
      this.address = '',
      this.stopdesk = ''});

  Map<String, dynamic> toMap() => {
        'name': name.trim(),
        'phone': phone.trim(),
        'wilaya': wilaya,
        'commune': commune.trim(),
        'address': address.trim(),
        'stopdesk': stopdesk.trim(),
      };

  factory Shipping.fromMap(Map<String, dynamic>? m) => Shipping(
        name: '${m?['name'] ?? ''}',
        phone: '${m?['phone'] ?? ''}',
        wilaya: '${m?['wilaya'] ?? ''}',
        commune: '${m?['commune'] ?? ''}',
        address: '${m?['address'] ?? ''}',
        stopdesk: '${m?['stopdesk'] ?? ''}',
      );
}

/// Mobile algérien : 05, 06 ou 07 + 8 chiffres.
bool validDzMobile(String s) => RegExp(r'^0[5-7][0-9]{8}$').hasMatch(
    s.replaceAll(RegExp(r'[\s.-]'), '').replaceFirst(RegExp(r'^\+213'), '0'));

class PartOrder {
  final String id;
  final String partId;
  final String partTitle;
  final PartCategory category;
  final String photo;
  final int price;
  final DeliveryMode delivery;
  final int deliveryFee;
  final int amount;
  final int commissionRate;
  final int commission;
  final int sellerNet;
  final String buyerUid;
  final String sellerUid;
  final Shipping shipping;
  final OrderStatus status;
  final String sellerName;
  final String sellerPhone;
  final String tracking;
  final DateTime createdAt;

  const PartOrder({
    required this.id,
    required this.partId,
    required this.partTitle,
    required this.category,
    this.photo = '',
    required this.price,
    required this.delivery,
    required this.deliveryFee,
    required this.amount,
    required this.commissionRate,
    required this.commission,
    required this.sellerNet,
    required this.buyerUid,
    required this.sellerUid,
    required this.shipping,
    required this.status,
    this.sellerName = '',
    this.sellerPhone = '',
    this.tracking = '',
    required this.createdAt,
  });

  factory PartOrder.fromMap(String id, Map<String, dynamic> m) {
    final c = (m['sellerContact'] as Map?) ?? const {};
    return PartOrder(
      id: id,
      partId: '${m['partId'] ?? ''}',
      partTitle: '${m['partTitle'] ?? ''}',
      category: PartCategory.values
              .where((e) => e.name == m['category'])
              .firstOrNull ??
          PartCategory.spareParts,
      photo: '${m['photo'] ?? ''}',
      price: (m['price'] as num?)?.toInt() ?? 0,
      delivery: m['delivery'] == 'stopdesk'
          ? DeliveryMode.stopdesk
          : DeliveryMode.home,
      deliveryFee: (m['deliveryFee'] as num?)?.toInt() ?? 0,
      amount: (m['amount'] as num?)?.toInt() ?? 0,
      commissionRate: (m['commissionRate'] as num?)?.toInt() ?? 0,
      commission: (m['commission'] as num?)?.toInt() ?? 0,
      sellerNet: (m['sellerNet'] as num?)?.toInt() ?? 0,
      buyerUid: '${m['buyerUid'] ?? ''}',
      sellerUid: '${m['sellerUid'] ?? ''}',
      shipping:
          Shipping.fromMap((m['shipping'] as Map?)?.cast<String, dynamic>()),
      status:
          OrderStatus.values.where((e) => e.name == m['status']).firstOrNull ??
              OrderStatus.awaitingPayment,
      sellerName: '${c['name'] ?? ''}',
      sellerPhone: '${c['phone'] ?? ''}',
      tracking: '${m['tracking'] ?? ''}',
      createdAt: ProAccount._date(m['createdAt']) ?? DateTime(2000),
    );
  }

  PartOrder copyWith({OrderStatus? status, String? tracking}) => PartOrder(
        id: id,
        partId: partId,
        partTitle: partTitle,
        category: category,
        photo: photo,
        price: price,
        delivery: delivery,
        deliveryFee: deliveryFee,
        amount: amount,
        commissionRate: commissionRate,
        commission: commission,
        sellerNet: sellerNet,
        buyerUid: buyerUid,
        sellerUid: sellerUid,
        shipping: shipping,
        status: status ?? this.status,
        sellerName: sellerName,
        sellerPhone: sellerPhone,
        tracking: tracking ?? this.tracking,
        createdAt: createdAt,
      );
}

// ───────────────────────── Avis et signalements ─────────────────────────

class SellerReview {
  final String id; // commande (pièce) ou conversation (voiture)
  final String kind; // order | car
  final String sellerUid;
  final String buyerUid;
  final String buyerName;
  final int rating; // 1 à 5
  final String comment;
  final String subjectTitle;
  final DateTime createdAt;
  const SellerReview({
    required this.id,
    required this.kind,
    required this.sellerUid,
    required this.buyerUid,
    required this.buyerName,
    required this.rating,
    this.comment = '',
    this.subjectTitle = '',
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'kind': kind,
        'sellerUid': sellerUid,
        'buyerUid': buyerUid,
        'buyerName': buyerName,
        'rating': rating,
        'comment': comment.trim(),
        'subjectTitle': subjectTitle,
      };

  factory SellerReview.fromMap(String id, Map<String, dynamic> m) =>
      SellerReview(
        id: id,
        kind: '${m['kind'] ?? 'order'}',
        sellerUid: '${m['sellerUid'] ?? ''}',
        buyerUid: '${m['buyerUid'] ?? ''}',
        buyerName: '${m['buyerName'] ?? ''}',
        rating: ((m['rating'] as num?)?.toInt() ?? 0).clamp(1, 5),
        comment: '${m['comment'] ?? ''}',
        subjectTitle: '${m['subjectTitle'] ?? ''}',
        createdAt: ProAccount._date(m['createdAt']) ?? DateTime(2000),
      );
}

/// Moyenne et nombre d'avis d'un vendeur.
class SellerRating {
  final double average;
  final int count;
  const SellerRating(this.average, this.count);
  factory SellerRating.of(List<SellerReview> l) => l.isEmpty
      ? const SellerRating(0, 0)
      : SellerRating(
          l.fold<int>(0, (s, r) => s + r.rating) / l.length, l.length);
}

/// Motifs de signalement d'un vendeur après un problème.
const List<String> kSellerReportReasons = [
  'Article non reçu',
  'Article non conforme à l\'annonce',
  'Article défectueux ou contrefait',
  'Comportement abusif ou menaces',
  'Tentative d\'arnaque ou paiement hors plateforme',
  'Autre problème',
];

class SellerReport {
  final String id;
  final String reporterUid;
  final String sellerUid;
  final String subjectId;
  final String subjectTitle;
  final String reason;
  final String details;
  final String status; // open | closed
  final DateTime createdAt;
  const SellerReport({
    this.id = '',
    required this.reporterUid,
    required this.sellerUid,
    required this.subjectId,
    required this.subjectTitle,
    required this.reason,
    this.details = '',
    this.status = 'open',
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'reporterUid': reporterUid,
        'sellerUid': sellerUid,
        'subjectId': subjectId,
        'subjectTitle': subjectTitle,
        'reason': reason,
        'details': details.trim(),
        'status': status,
      };

  factory SellerReport.fromMap(String id, Map<String, dynamic> m) =>
      SellerReport(
        id: id,
        reporterUid: '${m['reporterUid'] ?? ''}',
        sellerUid: '${m['sellerUid'] ?? ''}',
        subjectId: '${m['subjectId'] ?? ''}',
        subjectTitle: '${m['subjectTitle'] ?? ''}',
        reason: '${m['reason'] ?? ''}',
        details: '${m['details'] ?? ''}',
        status: '${m['status'] ?? 'open'}',
        createdAt: ProAccount._date(m['createdAt']) ?? DateTime(2000),
      );
}
