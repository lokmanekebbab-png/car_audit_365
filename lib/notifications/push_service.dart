import 'package:flutter/foundation.dart' show kIsWeb;
// Notifications push (Firebase Cloud Messaging).
//
// Le téléphone enregistre son jeton dans push_tokens/{uid}. Quand un
// événement se produit (message, appel, demande d'ami, commande), l'app
// demande au serveur CarAudit365 d'avertir l'autre personne ; le serveur
// vérifie que l'événement est réel avant d'envoyer. Le contenu des messages
// n'est jamais dans la notification (il reste chiffré de bout en bout).

import 'dart:async';
import 'dart:convert';

import 'package:caraudit/api/credits/credits_api.dart';
import 'package:caraudit/auth/auth_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

abstract final class PushKind {
  static const message = 'message';
  static const call = 'call';
  static const friend = 'friend';
  static const friendOk = 'friend_ok';
  static const orderShipped = 'order_shipped';
  static const orderReceived = 'order_received';
}

abstract class PushService {
  /// Enregistre ce téléphone pour recevoir les notifications du compte.
  Future<void> register(String uid, String lang);

  /// Demande au serveur d'avertir l'autre personne (jamais bloquant).
  void notify(String kind, String ref);

  /// Notifications touchées (application ouverte depuis une notification).
  Stream<Map<String, String>> get opened;
}

class NoopPushService implements PushService {
  final List<(String, String)> sent = [];
  @override
  Future<void> register(String uid, String lang) async {}
  @override
  void notify(String kind, String ref) => sent.add((kind, ref));
  @override
  Stream<Map<String, String>> get opened => const Stream.empty();
}

class FirebasePushService implements PushService {
  final String baseUrl;
  final Future<String?> Function() token;
  FirebasePushService({required this.baseUrl, required this.token});

  final _opened = StreamController<Map<String, String>>.broadcast();
  String? _registered;
  bool _listening = false;

  @override
  Stream<Map<String, String>> get opened => _opened.stream;

  Map<String, String> _data(RemoteMessage m) =>
      {for (final e in m.data.entries) e.key: '${e.value}'};

  @override
  Future<void> register(String uid, String lang) async {
    // Site web : pas de notifications (évite la demande d'autorisation).
    if (kIsWeb) return;
    if (_registered == '$uid|$lang') return;
    _registered = '$uid|$lang';
    try {
      final fm = FirebaseMessaging.instance;
      await fm.requestPermission();
      final t = await fm.getToken();
      if (t != null) await _save(uid, lang, t);
      if (!_listening) {
        _listening = true;
        fm.onTokenRefresh.listen((t) => _save(uid, lang, t));
        FirebaseMessaging.onMessageOpenedApp
            .listen((m) => _opened.add(_data(m)));
        final first = await fm.getInitialMessage();
        if (first != null) _opened.add(_data(first));
      }
    } catch (_) {
      _registered = null; // réessai à la prochaine ouverture
    }
  }

  Future<void> _save(String uid, String lang, String t) async {
    final ref = FirebaseFirestore.instance.collection('push_tokens').doc(uid);
    List<String> cur = const [];
    try {
      final d = await ref.get();
      cur = [for (final x in (d.data()?['tokens'] as List?) ?? const []) '$x'];
    } catch (_) {}
    final tokens = [...cur.where((x) => x != t), t];
    await ref.set({
      'tokens': tokens.length > 5 ? tokens.sublist(tokens.length - 5) : tokens,
      'lang': lang,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  void notify(String kind, String ref) {
    () async {
      try {
        final t = await token();
        if (t == null) return;
        await http
            .post(Uri.parse('$baseUrl/push'),
                headers: {
                  'authorization': 'Bearer $t',
                  'content-type': 'application/json'
                },
                body: jsonEncode({'kind': kind, 'ref': ref}))
            .timeout(const Duration(seconds: 10));
      } catch (_) {}
    }();
  }
}

final pushServiceProvider = Provider<PushService>((ref) => FirebasePushService(
    baseUrl: kCarauditApiUrl,
    token: () => ref.read(authServiceProvider).idToken()));
