import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:caraudit/auth/auth_service.dart';
import 'package:caraudit/maintenance/maintenance_model.dart';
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

  /// Identifiant pour une nouvelle intervention (avant l'envoi des médias).
  String newEntryId(String vin);
}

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
  Future<void> saveVehicle(String uid, VehicleCard v) =>
      _garage(uid).doc(v.vin).set(_ts(v.toMap()));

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
  @override
  Future<void> saveVehicle(String uid, VehicleCard v) async => _v[v.vin] = v;
  @override
  Future<List<Expense>> expenses(String uid, String vin) async =>
      _e.where((e) => e.vin == vin).toList()
        ..sort((a, b) => b.date.compareTo(a.date));
  @override
  Future<void> addExpense(String uid, Expense e) async => _e.add(Expense(
      id: 'x${_n++}',
      vin: e.vin,
      kind: e.kind,
      date: e.date,
      amount: e.amount,
      note: e.note));
  @override
  Future<void> deleteExpense(String uid, Expense e) async =>
      _e.removeWhere((x) => x.id == e.id);
  @override
  String newEntryId(String vin) =>
      'e${DateTime.now().microsecondsSinceEpoch}${_n++}';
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
