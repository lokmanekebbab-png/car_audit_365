import 'dart:convert';

import 'package:caraudit/auth/auth_service.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/maintenance/deadlines.dart';
import 'package:caraudit/maintenance/maintenance_repository.dart';
import 'package:caraudit/report/account_store.dart';
import 'package:caraudit/report/car_report.dart';
import 'package:caraudit/safety/sos.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Réglages de l'appli sauvegardés sur le compte.
class CloudSettings {
  final ThemeMode themeMode;
  final AppLang? lang;
  final bool fallDetection;
  final bool startupSound;
  final bool searchSound;

  const CloudSettings({
    this.themeMode = ThemeMode.system,
    this.lang,
    this.fallDetection = true,
    this.startupSound = true,
    this.searchSound = true,
  });

  factory CloudSettings.of(AccountState s) => CloudSettings(
        themeMode: s.themeMode,
        lang: s.lang,
        fallDetection: s.fallDetection,
        startupSound: s.startupSound,
        searchSound: s.searchSound,
      );

  factory CloudSettings.fromJson(Map<String, dynamic> j) => CloudSettings(
        themeMode: ThemeMode.values.firstWhere((m) => m.name == j['theme'],
            orElse: () => ThemeMode.system),
        lang: AppLang.values.where((l) => l.name == j['lang']).firstOrNull,
        fallDetection: j['fallDetection'] as bool? ?? true,
        startupSound: j['startupSound'] as bool? ?? true,
        searchSound: j['searchSound'] as bool? ?? true,
      );

  Map<String, dynamic> toJson() => {
        'theme': themeMode.name,
        'lang': lang?.name,
        'fallDetection': fallDetection,
        'startupSound': startupSound,
        'searchSound': searchSound,
      };

  @override
  bool operator ==(Object other) =>
      other is CloudSettings &&
      jsonEncode(other.toJson()) == jsonEncode(toJson());
  @override
  int get hashCode => jsonEncode(toJson()).hashCode;
}

/// Ce que le compte contient dans Firestore.
class CloudSnapshot {
  final CloudSettings? settings;
  final List<CarReport> reports;
  final List<Invoice> invoices;
  final EmergencyContact? emergency;

  const CloudSnapshot({
    this.settings,
    this.reports = const [],
    this.invoices = const [],
    this.emergency,
  });
}

/// Sauvegarde du compte (privée, lisible seulement par son propriétaire) :
/// - users/{uid}.settings : réglages ;
/// - users/{uid}/reports/{vin} : rapports achetés ;
/// - users/{uid}/invoices/{id} : factures (affichage) ;
/// - users/{uid}/private/emergency : contact d'urgence.
/// Les crédits restent gérés par le serveur, le carnet est déjà dans
/// users/{uid}/garage et users/{uid}/expenses.
abstract class CloudBackupStore {
  Future<CloudSnapshot> load(String uid);
  Future<void> saveSettings(String uid, CloudSettings s);
  Future<void> saveReport(String uid, CarReport r);
  Future<void> saveInvoice(String uid, Invoice i);

  /// null : supprime le contact sauvegardé.
  Future<void> saveEmergency(String uid, EmergencyContact? c);
}

/// Taille max. d'un document Firestore : 1 Mo. On garde de la marge.
const kMaxReportBytes = 900000;

class FirestoreBackupStore implements CloudBackupStore {
  FirebaseFirestore get _db => FirebaseFirestore.instance;
  DocumentReference<Map<String, dynamic>> _user(String uid) =>
      _db.collection('users').doc(uid);

  @override
  Future<CloudSnapshot> load(String uid) async {
    final results = await Future.wait([
      _user(uid).get(),
      _user(uid).collection('reports').get(),
      _user(uid).collection('invoices').get(),
      _user(uid).collection('private').doc('emergency').get(),
    ]);
    final user = results[0] as DocumentSnapshot<Map<String, dynamic>>;
    final reports = results[1] as QuerySnapshot<Map<String, dynamic>>;
    final invoices = results[2] as QuerySnapshot<Map<String, dynamic>>;
    final sos = results[3] as DocumentSnapshot<Map<String, dynamic>>;
    final settings = user.data()?['settings'];
    return CloudSnapshot(
      settings: settings is Map
          ? CloudSettings.fromJson(Map<String, dynamic>.from(settings))
          : null,
      reports: [
        for (final d in reports.docs)
          if (_report(d.data()) case final r?) r,
      ],
      invoices: [
        for (final d in invoices.docs)
          if (_invoice(d.data()) case final i?) i,
      ],
      emergency: sos.exists ? _contact(sos.data()!) : null,
    );
  }

  static CarReport? _report(Map<String, dynamic> d) {
    try {
      return CarReport.fromJson(
          Map<String, dynamic>.from(jsonDecode(d['json'] as String) as Map));
    } catch (_) {
      return null;
    }
  }

  static Invoice? _invoice(Map<String, dynamic> d) {
    try {
      return Invoice.fromJson(d);
    } catch (_) {
      return null;
    }
  }

  static EmergencyContact? _contact(Map<String, dynamic> d) {
    try {
      return EmergencyContact.fromJson(d);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> saveSettings(String uid, CloudSettings s) => _user(uid).set({
        'settings': s.toJson(),
      }, SetOptions(merge: true));

  @override
  Future<void> saveReport(String uid, CarReport r) async {
    final json = jsonEncode(r.toJson());
    if (utf8.encode(json).length > kMaxReportBytes) return;
    await _user(uid).collection('reports').doc(_docId(r.vin)).set({
      'vin': r.vin,
      'json': json,
      'savedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> saveInvoice(String uid, Invoice i) =>
      _user(uid).collection('invoices').doc(_docId(i.id)).set(i.toJson());

  @override
  Future<void> saveEmergency(String uid, EmergencyContact? c) {
    final doc = _user(uid).collection('private').doc('emergency');
    return c == null ? doc.delete() : doc.set(c.toJson());
  }

  static String _docId(String s) {
    final id = s.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    return id.isEmpty ? '_' : id;
  }
}

/// null quand Firebase n'est pas disponible (tests, captures).
final cloudBackupStoreProvider = Provider<CloudBackupStore?>((ref) =>
    ref.watch(authServiceProvider).available ? FirestoreBackupStore() : null);

/// Synchronise les données du téléphone avec le compte connecté (Google ou
/// e-mail) :
/// 1. à la connexion, récupère la sauvegarde (nouveau téléphone,
///    réinstallation) et la fusionne avec ce qui est sur le téléphone ;
/// 2. envoie ce qui manque sur le compte ;
/// 3. ensuite, chaque changement (réglage, rapport, facture, contact
///    d'urgence) est sauvegardé tout de suite.
class CloudBackup {
  CloudBackup(this.store, this.account, this.contact);
  final CloudBackupStore store;
  final AccountNotifier account;
  final EmergencyContactNotifier contact;

  String? _uid;
  bool get ready => _uid != null;

  /// Restaure puis complète la sauvegarde du compte [uid].
  Future<void> restore(String uid,
      {required AccountState local, EmergencyContact? localContact}) async {
    _uid = null;
    final snap = await store.load(uid);

    await account.restoreFromCloud(
      settings: snap.settings,
      reports: snap.reports,
      invoices: snap.invoices,
    );
    if (localContact == null && snap.emergency != null) {
      await contact.restore(snap.emergency!);
    }
    _uid = uid;

    // Ce que le téléphone a et que le compte n'a pas encore.
    final cloudVins = {for (final r in snap.reports) r.vin};
    final cloudInvoices = {for (final i in snap.invoices) i.id};
    await Future.wait([
      if (snap.settings == null)
        store.saveSettings(uid, CloudSettings.of(local)),
      for (final r in local.reports)
        if (!r.isSample && !cloudVins.contains(r.vin)) store.saveReport(uid, r),
      for (final i in local.invoices)
        if (!cloudInvoices.contains(i.id)) store.saveInvoice(uid, i),
      if (localContact != null &&
          jsonEncode(localContact.toJson()) !=
              jsonEncode(snap.emergency?.toJson()))
        store.saveEmergency(uid, localContact),
    ]);
  }

  void signedOut() => _uid = null;

  /// Appelé à chaque changement de l'état du compte.
  Future<void> accountChanged(AccountState? prev, AccountState next) async {
    final uid = _uid;
    if (uid == null || prev == null || !next.loaded) return;
    final jobs = <Future<void>>[];
    final s = CloudSettings.of(next);
    if (s != CloudSettings.of(prev)) jobs.add(store.saveSettings(uid, s));
    final before = {for (final r in prev.reports) r.vin: r};
    for (final r in next.reports) {
      if (!r.isSample && !identical(before[r.vin], r)) {
        jobs.add(store.saveReport(uid, r));
      }
    }
    final known = {for (final i in prev.invoices) i.id};
    for (final i in next.invoices) {
      if (!known.contains(i.id)) jobs.add(store.saveInvoice(uid, i));
    }
    await Future.wait(jobs);
  }

  Future<void> contactChanged(EmergencyContact? c) async {
    final uid = _uid;
    if (uid == null) return;
    await store.saveEmergency(uid, c);
  }
}

/// Lance la synchronisation pour toute l'application (sous MainScreen).
class CloudBackupSync extends ConsumerStatefulWidget {
  final Widget child;
  const CloudBackupSync({super.key, required this.child});

  @override
  ConsumerState<CloudBackupSync> createState() => _CloudBackupSyncState();
}

class _CloudBackupSyncState extends ConsumerState<CloudBackupSync> {
  CloudBackup? _backup;
  String? _restoring;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final u = ref.read(authServiceProvider).currentUser;
      if (u != null) _start(u.uid);
    });
  }

  Future<void> _start(String uid) async {
    final store = ref.read(cloudBackupStoreProvider);
    if (store == null || _restoring == uid || _backup?.ready == true) return;
    _restoring = uid;
    final b = _backup = CloudBackup(store, ref.read(accountProvider.notifier),
        ref.read(emergencyContactProvider.notifier));
    try {
      // Attendre la lecture locale avant de fusionner.
      await ref.read(accountProvider.notifier).ensureLoaded();
      await ref.read(emergencyContactProvider.notifier).ensureLoaded();
      await b.restore(uid,
          local: ref.read(accountProvider),
          localContact: ref.read(emergencyContactProvider));
      await _rescheduleDeadlines(uid);
    } catch (e) {
      debugPrint('Sauvegarde du compte : $e');
    } finally {
      if (_restoring == uid) _restoring = null;
    }
  }

  /// Nouveau téléphone ou réinstallation : les rappels CT / assurance /
  /// vignette sont reprogrammés à partir des fiches du carnet.
  Future<void> _rescheduleDeadlines(String uid) async {
    final cards = await ref.read(garageRepositoryProvider).vehicles(uid);
    if (!mounted) return;
    final lang = context.lang;
    String tr(String fr, [Map<String, Object>? a]) => trIn(lang, fr, a);
    for (final c in cards) {
      await DeadlineReminders.sync(c, tr);
    }
  }

  void _run(Future<void> Function() job) {
    job().catchError((Object e) => debugPrint('Sauvegarde du compte : $e'));
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authUserProvider, (prev, next) {
      final u = next.valueOrNull;
      if (u == null) {
        _backup?.signedOut();
        _backup = null;
      } else if (prev?.valueOrNull?.uid != u.uid) {
        _backup = null;
        _start(u.uid);
      }
    });
    ref.listen(accountProvider, (prev, next) {
      final b = _backup;
      if (b != null) _run(() => b.accountChanged(prev, next));
    });
    ref.listen(emergencyContactProvider, (prev, next) {
      final b = _backup;
      if (b != null && b.ready) _run(() => b.contactChanged(next));
    });
    return widget.child;
  }
}
