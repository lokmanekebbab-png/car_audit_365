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
    final q = await _db
        .collectionGroup('maintenance')
        .where('uid', isEqualTo: uid)
        .get();
    return _sorted(q.docs.map(_from));
  }

  @override
  Future<MaintenanceEntry> add(MaintenanceEntry e, {File? invoice}) async {
    final ref = _col(e.vin).doc();
    final data = {
      ...e.toMap(),
      'date': Timestamp.fromDate(e.date),
      'hasInvoice': invoice != null,
      'status': ModerationStatus.pending.code,
      'createdAt': FieldValue.serverTimestamp(),
    };
    final batch = _db.batch()..set(ref, data);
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
          (e.status == ModerationStatus.approved || (uid != null && e.uid == uid))));

  @override
  Future<List<MaintenanceEntry>> mine(String uid) async =>
      FirestoreMaintenanceRepository._sorted(_items.where((e) => e.uid == uid));

  @override
  Future<MaintenanceEntry> add(MaintenanceEntry e, {File? invoice}) async {
    final saved = MaintenanceEntry(
      id: 'm${_next++}',
      vin: e.vin,
      uid: e.uid,
      type: e.type,
      date: e.date,
      mileage: e.mileage,
      garage: e.garage,
      cost: e.cost,
      notes: e.notes,
      hasInvoice: invoice != null,
    );
    _items.add(saved);
    return saved;
  }

  @override
  Future<void> delete(MaintenanceEntry e) async =>
      _items.removeWhere((x) => x.id == e.id && x.vin == e.vin);
}
