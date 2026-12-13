import 'dart:convert';

import 'package:caraudit/helpers/vin_utils.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Base CarAudit365 « plaque algérienne → VIN ».
///
/// Alimentée uniquement par les propriétaires qui cochent « Rendre ma voiture
/// trouvable par sa plaque » dans le Carnet (choix de Luka, 2026-12-13).
/// Document dz_plates/{empreinte} = { vin, uid, at } : la plaque n'est jamais
/// stockée en clair et aucun nom n'y figure. Lecture document par document
/// seulement (pas de liste).
abstract class PlateIndex {
  /// Empreinte SHA-256 de la plaque (chiffres seuls).
  static String key(String plate) {
    final digits = plate.replaceAll(RegExp(r'\D'), '');
    return sha256.convert(utf8.encode('caraudit-dz:$digits')).toString();
  }

  Future<String?> find(String plate);
  Future<void> publish(String uid, String plate, String vin);
  Future<void> remove(String uid, String plate);
}

class FirestorePlateIndex implements PlateIndex {
  final FirebaseFirestore _db;
  FirestorePlateIndex([FirebaseFirestore? db])
      : _db = db ?? FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _doc(String plate) =>
      _db.collection('dz_plates').doc(PlateIndex.key(plate));

  @override
  Future<String?> find(String plate) async {
    final d = await _doc(plate).get();
    final vin = d.data()?['vin'];
    return vin is String && VinUtils.isValid(vin) ? vin : null;
  }

  @override
  Future<void> publish(String uid, String plate, String vin) => _doc(plate)
      .set({'vin': vin, 'uid': uid, 'at': FieldValue.serverTimestamp()});

  @override
  Future<void> remove(String uid, String plate) async {
    final ref = _doc(plate);
    final d = await ref.get();
    if (d.exists && d.data()?['uid'] == uid) await ref.delete();
  }
}

class MemoryPlateIndex implements PlateIndex {
  final Map<String, Map<String, String>> docs = {};

  @override
  Future<String?> find(String plate) async =>
      docs[PlateIndex.key(plate)]?['vin'];

  @override
  Future<void> publish(String uid, String plate, String vin) async =>
      docs[PlateIndex.key(plate)] = {'vin': vin, 'uid': uid};

  @override
  Future<void> remove(String uid, String plate) async {
    final k = PlateIndex.key(plate);
    if (docs[k]?['uid'] == uid) docs.remove(k);
  }
}

final plateIndexProvider = Provider<PlateIndex>((ref) => FirestorePlateIndex());
