import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:caraudit/auth/auth_service.dart';
import 'package:caraudit/maintenance/maintenance_model.dart';
import 'package:caraudit/maintenance/plate_index.dart';
import 'package:caraudit/maintenance/vehicle_care.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Stockage du carnet d'entretien.
///
/// Firestore :
///   vehicles/{vin}/maintenance/{id}            entrée (publique une fois validée)
///   vehicles/{vin}/maintenance/{id}/files/invoice  photo de facture (privée)
abstract class MaintenanceRepository {
  /// Entrées validées du véhicule + celles de l'utilisateur (en attente).
  Future<List<MaintenanceEntry>> forVin(String vin, {String? uid});

  /// Toutes les entrées de l'utilisateur, tous véhicules confondus.
  Future<List<MaintenanceEntry>> mine(String uid);

  Future<MaintenanceEntry> add(MaintenanceEntry e, {File? invoice});

  Future<void> delete(MaintenanceEntry e);
}

class FirestoreMaintenanceRepository implements MaintenanceRepository {
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _col(String vin) =>
      _db.collection('vehicles').doc(vin).collection('maintenance');

  static List<MaintenanceEntry> _sorted(Iterable<MaintenanceEntry> e) =>
      e.toList()..sort((a, b) => b.date.compareTo(a.date));

  MaintenanceEntry _from(DocumentSnapshot<Map<String, dynamic>> d) =>
      MaintenanceEntry.fromMap(d.id, d.data() ?? const {});

  @override
  Future<List<MaintenanceEntry>> forVin(String vin, {String? uid}) async {
    final approved = await _col(vin)
        .where('status', isEqualTo: ModerationStatus.approved.code)
        .get();
    final byId = {for (final d in approved.docs) d.id: _from(d)};
    if (uid != null) {
      final own = await _col(vin).where('uid', isEqualTo: uid).get();
      for (final d in own.docs) {
        byId[d.id] = _from(d);
      }
    }
    return _sorted(byId.values);
  }

  @override
  Future<List<MaintenanceEntry>> mine(String uid) async {
    // Pas de requête « collection group » : elle exige un index créé à la
    // main dans la console. On passe par la liste des véhicules du garage
    // (users/{uid}/garage), mise à jour à chaque nouvelle intervention.
    final garage =
        await _db.collection('users').doc(uid).collection('garage').get();
    final byId = <String, MaintenanceEntry>{};
    await Future.wait(garage.docs.map((g) async {
      final own = await _col(g.id).where('uid', isEqualTo: uid).get();
      for (final d in own.docs) {
        byId[d.id] = _from(d);
      }
    }));
    return _sorted(byId.values);
  }

  @override
  Future<MaintenanceEntry> add(MaintenanceEntry e, {File? invoice}) async {
    // L'identifiant peut être réservé avant l'envoi des photos/vidéos.
    final ref = e.id.isEmpty ? _col(e.vin).doc() : _col(e.vin).doc(e.id);
    final data = {
      ...FirestoreGarageRepository._ts(e.toMap()),
      'hasInvoice': invoice != null,
      'status': ModerationStatus.pending.code,
      'createdAt': FieldValue.serverTimestamp(),
    };
    final batch = _db.batch()
      ..set(ref, data)
      // Le véhicule apparaît dans « mon garage », même sans fiche remplie.
      ..set(_db.collection('users').doc(e.uid).collection('garage').doc(e.vin),
          {'vin': e.vin}, SetOptions(merge: true));
    if (invoice != null) {
      // Pas de Firebase Storage sans forfait Blaze : la facture, compressée
      // dans l'app, est gardée dans un document privé (moins de 700 Ko).
      batch.set(ref.collection('files').doc('invoice'), {
        'uid': e.uid,
        'mime': 'image/jpeg',
        'data': base64Encode(await invoice.readAsBytes()),
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
    return MaintenanceEntry.fromMap(ref.id, {
      ...e.toMap(),
      'hasInvoice': invoice != null,
      'status': ModerationStatus.pending.code,
    });
  }

  @override
  Future<void> delete(MaintenanceEntry e) async {
    final ref = _col(e.vin).doc(e.id);
    if (e.hasInvoice) await ref.collection('files').doc('invoice').delete();
    await ref.delete();
  }
}

final maintenanceRepositoryProvider =
    Provider<MaintenanceRepository>((ref) => FirestoreMaintenanceRepository());

/// Carnet visible pour un VIN (validé + mes entrées).
final vinMaintenanceProvider = FutureProvider.autoDispose
    .family<List<MaintenanceEntry>, String>((ref, vin) async {
  final auth = ref.watch(authServiceProvider);
  if (!auth.available) return const [];
  return ref
      .watch(maintenanceRepositoryProvider)
      .forVin(vin, uid: auth.currentUser?.uid);
});

/// Mes entrées (tous véhicules).
final myMaintenanceProvider =
    FutureProvider.autoDispose<List<MaintenanceEntry>>((ref) async {
  final user = ref.watch(authUserProvider).valueOrNull ??
      ref.watch(authServiceProvider).currentUser;
  if (user == null) return const [];
  return ref.watch(maintenanceRepositoryProvider).mine(user.uid);
});

/// Stockage en mémoire (tests, captures, mode hors ligne). Même logique de
/// visibilité que Firestore : validé, ou entrée de l'auteur.
class MemoryMaintenanceRepository implements MaintenanceRepository {
  MemoryMaintenanceRepository([Iterable<MaintenanceEntry> seed = const []])
      : _items = [...seed];
  final List<MaintenanceEntry> _items;
  var _next = 0;

  @override
  Future<List<MaintenanceEntry>> forVin(String vin, {String? uid}) async =>
      FirestoreMaintenanceRepository._sorted(_items.where((e) =>
          e.vin == vin &&
          (e.status == ModerationStatus.approved ||
              (uid != null && e.uid == uid))));

  @override
  Future<List<MaintenanceEntry>> mine(String uid) async =>
      FirestoreMaintenanceRepository._sorted(_items.where((e) => e.uid == uid));

  @override
  Future<MaintenanceEntry> add(MaintenanceEntry e, {File? invoice}) async {
    final saved =
        MaintenanceEntry.fromMap(e.id.isEmpty ? 'm${_next++}' : e.id, {
      ...e.toMap(),
      'hasInvoice': invoice != null || e.hasInvoice,
      'status': ModerationStatus.pending.code,
    });
    _items.add(saved);
    return saved;
  }

  @override
  Future<void> delete(MaintenanceEntry e) async =>
      _items.removeWhere((x) => x.id == e.id && x.vin == e.vin);
}

// ------------------------------------------------- Fiches et dépenses (privées)

/// Carnet : mois d'essai gratuit (2 véhicules), puis abonnement de 500 DA
/// par an pour 2 véhicules au plus. Au-delà, un autre abonnement. Le suivi
/// des pleins reste gratuit ; sans abonnement, rien n'est supprimé.
const kGarageFreeVehicles = 2;
const kGarageVehiclesPerSub = 2;
const kGaragePriceDa = 500;
const kGarageTrialDays = 30;

/// Plus de droit pour ce véhicule (essai fini ou 3e véhicule) : il faut payer.
class GarageLimitReached implements Exception {
  final String vin;
  const GarageLimitReached(this.vin);
  @override
  String toString() => 'GarageLimitReached($vin)';
}

/// Droits du carnet : VIN de l'essai + véhicules payés (échéance serveur).
class GarageQuota {
  /// Véhicules inscrits pendant l'essai (2 au plus).
  final List<String> free;
  final Map<String, DateTime> paidUntil;

  /// Début de l'essai (heure du serveur), null s'il n'a pas commencé.
  final DateTime? trialStart;
  const GarageQuota(
      {this.free = const [], this.paidUntil = const {}, this.trialStart});

  DateTime? get trialEnd =>
      trialStart?.add(const Duration(days: kGarageTrialDays));
  bool trialActive([DateTime? now]) =>
      trialEnd != null && trialEnd!.isAfter(now ?? DateTime.now());

  /// Jours d'essai restants (0 si fini ou pas commencé).
  int trialDaysLeft([DateTime? now]) {
    if (!trialActive(now)) return 0;
    return (trialEnd!.difference(now ?? DateTime.now()).inHours / 24).ceil();
  }

  bool get trialUsed => trialStart != null;
  bool isFree(String vin, [DateTime? now]) =>
      free.contains(vin) && trialActive(now);
  DateTime? paidUntilFor(String vin) => paidUntil[vin];
  bool isPaid(String vin, [DateTime? now]) =>
      (paidUntil[vin]?.isAfter(now ?? DateTime.now())) ?? false;
  bool allows(String vin, [DateTime? now]) =>
      isFree(vin, now) || isPaid(vin, now);

  /// Une place d'essai est libre (essai pas commencé, ou en cours avec
  /// moins de 2 véhicules).
  bool hasFreeSlot([DateTime? now]) =>
      !trialUsed || (trialActive(now) && free.length < kGarageFreeVehicles);

  GarageQuota copyWith(
          {List<String>? free,
          Map<String, DateTime>? paidUntil,
          DateTime? trialStart}) =>
      GarageQuota(
          free: free ?? this.free,
          paidUntil: paidUntil ?? this.paidUntil,
          trialStart: trialStart ?? this.trialStart);
}

/// Espace privé de l'utilisateur : fiches véhicules (avec plaque) et dépenses.
///   users/{uid}/garage/{vin}
///   users/{uid}/expenses/{id}
abstract class GarageRepository {
  Future<List<VehicleCard>> vehicles(String uid);
  Future<VehicleCard?> vehicle(String uid, String vin);
  Future<void> saveVehicle(String uid, VehicleCard v);
  Future<List<Expense>> expenses(String uid, String vin);
  Future<void> addExpense(String uid, Expense e);
  Future<void> deleteExpense(String uid, Expense e);

  /// Places gratuites et véhicules payés.
  Future<GarageQuota> quota(String uid);

  /// Réserve une place pour [vin] (gratuite s'il en reste), sinon lève
  /// [GarageLimitReached]. À appeler avant d'écrire dans le carnet.
  Future<void> claimSlot(String uid, String vin);

  /// Supprime la fiche du véhicule, ses dépenses, et libère sa place
  /// gratuite. Les interventions déjà publiées restent dans l'historique du
  /// VIN ; un abonnement payé reste valable jusqu'à son échéance.
  Future<void> deleteVehicle(String uid, String vin);

  /// Identifiant pour une nouvelle intervention (avant l'envoi des médias).
  String newEntryId(String vin);

  /// Contrôles mensuels du propriétaire (users/{uid}/private/care_{vin}),
  /// du plus récent au plus ancien.
  Future<List<CareCheck>> careChecks(String uid, String vin);
  Future<void> addCareCheck(String uid, String vin, CareCheck c);
}

/// Nombre de contrôles gardés par véhicule.
const kCareChecksKept = 24;

class FirestoreGarageRepository implements GarageRepository {
  FirebaseFirestore get _db => FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> _garage(String uid) =>
      _db.collection('users').doc(uid).collection('garage');
  CollectionReference<Map<String, dynamic>> _exp(String uid) =>
      _db.collection('users').doc(uid).collection('expenses');

  static Map<String, dynamic> _ts(Map<String, Object?> m) => {
        for (final e in m.entries)
          e.key: e.value is DateTime
              ? Timestamp.fromDate(e.value as DateTime)
              : _deep(e.value)
      };
  static Object? _deep(Object? v) => v is List
      ? [for (final x in v) x is Map<String, Object?> ? _ts(x) : x]
      : v;

  @override
  Future<List<VehicleCard>> vehicles(String uid) async =>
      (await _garage(uid).get())
          .docs
          .map((d) => VehicleCard.fromMap(d.data()))
          .toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

  @override
  Future<VehicleCard?> vehicle(String uid, String vin) async {
    final d = await _garage(uid).doc(vin).get();
    return d.exists ? VehicleCard.fromMap(d.data()!) : null;
  }

  @override
  Future<void> saveVehicle(String uid, VehicleCard v) async {
    await claimSlot(uid, v.vin);
    await _garage(uid).doc(v.vin).set(_ts(v.toMap()));
  }

  DocumentReference<Map<String, dynamic>> _meta(String uid) =>
      _db.collection('users').doc(uid).collection('meta').doc('garage');

  @override
  Future<GarageQuota> quota(String uid) async {
    final m = await _meta(uid).get();
    final subs =
        await _db.collection('users').doc(uid).collection('vehicleSubs').get();
    DateTime? ts(Object? v) => v is Timestamp
        ? v.toDate()
        : v is String
            ? DateTime.tryParse(v)
            : null;
    return GarageQuota(
      free: [for (final x in (m.data()?['free'] as List? ?? const [])) '$x'],
      trialStart: ts(m.data()?['trialStart']),
      paidUntil: {
        for (final d in subs.docs)
          if (ts(d.data()['expiresAt']) != null)
            d.id: ts(d.data()['expiresAt'])!
      },
    );
  }

  @override
  Future<void> claimSlot(String uid, String vin) async {
    final q = await quota(uid);
    if (q.allows(vin)) return;
    if (!q.hasFreeSlot()) throw GarageLimitReached(vin);
    // L'essai commence au 1er véhicule (heure du serveur, une seule fois).
    // trialStart n'est écrit qu'une fois (règles) : fusion sinon.
    await _meta(uid).set({
      'free': {...q.free, vin}.take(kGarageFreeVehicles).toList(),
      if (q.trialStart == null) 'trialStart': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  @override
  Future<void> deleteVehicle(String uid, String vin) async {
    // Voiture retirée : elle n'est plus trouvable par sa plaque.
    try {
      final card = await vehicle(uid, vin);
      if (card?.plateSearchable == true && (card?.plate ?? '').isNotEmpty) {
        await FirestorePlateIndex(_db).remove(uid, card!.plate!);
      }
    } catch (_) {}
    final exp = await _exp(uid).where('vin', isEqualTo: vin).get();
    final q = await quota(uid);
    final batch = _db.batch()
      ..delete(_garage(uid).doc(vin))
      ..delete(_care(uid, vin));
    for (final d in exp.docs) {
      batch.delete(d.reference);
    }
    if (q.free.contains(vin)) {
      batch.set(_meta(uid), {'free': q.free.where((v) => v != vin).toList()},
          SetOptions(merge: true));
    }
    await batch.commit();
  }

  @override
  Future<List<Expense>> expenses(String uid, String vin) async =>
      (await _exp(uid).where('vin', isEqualTo: vin).get())
          .docs
          .map((d) => Expense.fromMap(d.id, d.data()))
          .toList()
        ..sort((a, b) => b.date.compareTo(a.date));

  @override
  Future<void> addExpense(String uid, Expense e) =>
      _exp(uid).add(_ts(e.toMap()));

  @override
  Future<void> deleteExpense(String uid, Expense e) =>
      _exp(uid).doc(e.id).delete();

  @override
  String newEntryId(String vin) =>
      _db.collection('vehicles').doc(vin).collection('maintenance').doc().id;

  DocumentReference<Map<String, dynamic>> _care(String uid, String vin) =>
      _db.collection('users').doc(uid).collection('private').doc('care_$vin');

  @override
  Future<List<CareCheck>> careChecks(String uid, String vin) async {
    final d = await _care(uid, vin).get();
    return [
      for (final x in (d.data()?['checks'] as List? ?? const []))
        if (x is Map) CareCheck.fromMap(Map<String, dynamic>.from(x))
    ]..sort((a, b) => b.date.compareTo(a.date));
  }

  @override
  Future<void> addCareCheck(String uid, String vin, CareCheck c) async {
    final all = [c, ...await careChecks(uid, vin)].take(kCareChecksKept);
    await _care(uid, vin).set({
      'vin': vin,
      'checks': [for (final x in all) x.toMap()]
    });
  }
}

class MemoryGarageRepository implements GarageRepository {
  MemoryGarageRepository(
      {Iterable<VehicleCard> vehicles = const [],
      Iterable<Expense> expenses = const []})
      : _v = {for (final v in vehicles) v.vin: v},
        _e = [...expenses];
  final Map<String, VehicleCard> _v;
  final List<Expense> _e;
  var _n = 0;

  @override
  Future<List<VehicleCard>> vehicles(String uid) async => _v.values.toList();
  @override
  Future<VehicleCard?> vehicle(String uid, String vin) async => _v[vin];
  GarageQuota memQuota = const GarageQuota();
  @override
  Future<void> saveVehicle(String uid, VehicleCard v) async {
    await claimSlot(uid, v.vin);
    _v[v.vin] = v;
  }

  @override
  Future<GarageQuota> quota(String uid) async {
    // Véhicules d'exemple déjà présents : essai en cours.
    if (memQuota.free.isEmpty && !memQuota.trialUsed && _v.isNotEmpty) {
      memQuota = memQuota.copyWith(
          free: _v.keys.take(kGarageFreeVehicles).toList(),
          trialStart: DateTime.now().subtract(const Duration(days: 18)));
    }
    return memQuota;
  }

  @override
  Future<void> claimSlot(String uid, String vin) async {
    final q = await quota(uid);
    if (q.allows(vin)) return;
    if (!q.hasFreeSlot()) throw GarageLimitReached(vin);
    memQuota = q.copyWith(
        free: {...q.free, vin}.toList(),
        trialStart: q.trialStart ?? DateTime.now());
  }

  @override
  Future<void> deleteVehicle(String uid, String vin) async {
    _v.remove(vin);
    _e.removeWhere((e) => e.vin == vin);
    care.remove(vin);
    memQuota =
        memQuota.copyWith(free: memQuota.free.where((v) => v != vin).toList());
  }

  @override
  Future<List<Expense>> expenses(String uid, String vin) async =>
      _e.where((e) => e.vin == vin).toList()
        ..sort((a, b) => b.date.compareTo(a.date));
  @override
  Future<void> addExpense(String uid, Expense e) async =>
      _e.add(e.withId('x${_n++}'));
  @override
  Future<void> deleteExpense(String uid, Expense e) async =>
      _e.removeWhere((x) => x.id == e.id);
  @override
  String newEntryId(String vin) =>
      'e${DateTime.now().microsecondsSinceEpoch}${_n++}';

  final Map<String, List<CareCheck>> care = {};
  @override
  Future<List<CareCheck>> careChecks(String uid, String vin) async =>
      [...?care[vin]]..sort((a, b) => b.date.compareTo(a.date));
  @override
  Future<void> addCareCheck(String uid, String vin, CareCheck c) async =>
      (care[vin] ??= []).insert(0, c);
}

final garageRepositoryProvider =
    Provider<GarageRepository>((ref) => FirestoreGarageRepository());

String? _uid(Ref ref) => (ref.watch(authUserProvider).valueOrNull ??
        ref.watch(authServiceProvider).currentUser)
    ?.uid;

final myVehiclesProvider =
    FutureProvider.autoDispose<List<VehicleCard>>((ref) async {
  final uid = _uid(ref);
  if (uid == null) return const [];
  return ref.watch(garageRepositoryProvider).vehicles(uid);
});

final vehicleCardProvider =
    FutureProvider.autoDispose.family<VehicleCard?, String>((ref, vin) async {
  final uid = _uid(ref);
  if (uid == null) return null;
  return ref.watch(garageRepositoryProvider).vehicle(uid, vin);
});

final vehicleExpensesProvider =
    FutureProvider.autoDispose.family<List<Expense>, String>((ref, vin) async {
  final uid = _uid(ref);
  if (uid == null) return const [];
  return ref.watch(garageRepositoryProvider).expenses(uid, vin);
});

final garageQuotaProvider =
    FutureProvider.autoDispose<GarageQuota>((ref) async {
  final uid = _uid(ref);
  if (uid == null) return const GarageQuota();
  return ref.watch(garageRepositoryProvider).quota(uid);
});

final vehicleCareChecksProvider = FutureProvider.autoDispose
    .family<List<CareCheck>, String>((ref, vin) async {
  final uid = _uid(ref);
  if (uid == null) return const [];
  return ref.watch(garageRepositoryProvider).careChecks(uid, vin);
});
