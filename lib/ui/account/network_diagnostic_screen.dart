import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:caraudit/api/credits/api_endpoint.dart';
import 'package:caraudit/auth/auth_service.dart';
import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

enum NetState { waiting, ok, warn, fail }

/// Résultat d'un test : état, détail technique, temps de réponse.
class NetCheck {
  final String label;
  NetState state;
  String detail;
  int? ms;
  NetCheck(this.label) : state = NetState.waiting, detail = '';
}

typedef NetGet = Future<http.Response> Function(Uri uri,
    {Map<String, String>? headers});

/// Écrit puis relit un petit document Firestore du compte. Renvoie null si
/// tout va bien, sinon la cause.
typedef DbProbe = Future<String?> Function();

Future<String?> firestoreProbe() async {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return 'non connecté';
  final ref = FirebaseFirestore.instance.doc('users/$uid/private/netcheck');
  await ref.set({'at': FieldValue.serverTimestamp()});
  await ref.get(const GetOptions(source: Source.server));
  return null;
}

/// Teste un par un tous les services dont l'application a besoin, pour savoir
/// lequel ne répond pas sur le réseau du téléphone (4G, Wi-Fi…).
class NetworkDiagnostic {
  final Future<String?> Function() token;
  final NetGet get;
  final DbProbe db;
  final Duration timeout;
  NetworkDiagnostic(
      {required this.token,
      NetGet? get,
      DbProbe? db,
      this.timeout = const Duration(seconds: 12)})
      : get = get ?? ((u, {headers}) => http.get(u, headers: headers)),
        db = db ?? firestoreProbe;

  /// Hôtes simplement « joignables » : n'importe quelle réponse HTTP suffit.
  static const hosts = <(String, String)>[
    ('Internet (Google)', 'https://www.google.com/generate_204'),
    ('Connexion au compte (Firebase)',
        'https://identitytoolkit.googleapis.com/'),
    ('Base de données (Firestore)', 'https://firestore.googleapis.com/'),
    ('Paiement (Chargily Pay)', 'https://pay.chargily.net/'),
    ('Fiche véhicule (NHTSA)', 'https://vpic.nhtsa.dot.gov/api/'),
    ('Historique véhicule (carapi.dev)', 'https://api.carapi.dev/'),
    ('Historique véhicule (CarsXE)', 'https://api.carsxe.com/'),
    ('Historique véhicule (auto.dev)', 'https://api.auto.dev/'),
    ('Voitures asiatiques (Cardog)', 'https://api.cardog.app/'),
    ('Voitures coréennes (vehicleapi.dev)', 'https://vehicleapi.dev/'),
  ];

  /// Liste des tests, dans l'ordre d'affichage.
  List<NetCheck> plan() => [
        for (final (i, u) in ApiEndpoint.candidates.indexed)
          NetCheck(i == 0
              ? 'Serveur CarAudit365'
              : 'Serveur CarAudit365 (secours)')
            ..detail = Uri.parse(u).host,
        NetCheck('Session du compte'),
        NetCheck('Enregistrement des données (Firestore)'),
        NetCheck('Relais d\'appels (TURN)'),
        for (final (l, _) in hosts) NetCheck(l),
      ];

  /// Lance tous les tests ; [onUpdate] est appelé après chacun.
  Future<void> run(List<NetCheck> checks, void Function() onUpdate) async {
    final servers = ApiEndpoint.candidates;
    final n = servers.length;
    final jobs = <Future<void>>[];
    for (final (i, (_, u)) in hosts.indexed) {
      jobs.add(_reach(checks[n + 3 + i], u).whenComplete(onUpdate));
    }
    jobs.add(_write(checks[n + 1]).whenComplete(onUpdate));
    // Session et relais : via la 1re adresse du serveur qui répond.
    await Future.wait([
      for (final (i, u) in servers.indexed)
        _server(checks[i], u).whenComplete(onUpdate),
    ]);
    final ok = [
      for (final (i, u) in servers.indexed)
        if (checks[i].state == NetState.ok) u
    ];
    final base = ok.isEmpty ? ApiEndpoint.current : ok.first;
    jobs.add(_session(checks[n], base).whenComplete(onUpdate));
    jobs.add(_turn(checks[n + 2], base).whenComplete(onUpdate));
    await Future.wait(jobs);
  }

  Future<(http.Response?, int)> _timed(Uri u,
      {Map<String, String>? headers, required NetCheck c}) async {
    final sw = Stopwatch()..start();
    try {
      final r = await get(u, headers: headers).timeout(timeout);
      c.ms = sw.elapsedMilliseconds;
      return (r, c.ms!);
    } catch (e) {
      c.ms = sw.elapsedMilliseconds;
      c.state = NetState.fail;
      c.detail = describeError(e);
      return (null, c.ms!);
    }
  }

  Future<void> _server(NetCheck c, String base) async {
    final host = Uri.parse(base).host;
    final (r, _) = await _timed(Uri.parse('$base/'), c: c);
    if (r == null) {
      c.detail = '$host · ${c.detail}';
      return;
    }
    try {
      final j = jsonDecode(r.body);
      if (r.statusCode == 200 && j is Map && j['service'] == 'caraudit365') {
        c.state = NetState.ok;
        c.detail = '$host · version ${j['version']}';
        return;
      }
    } catch (_) {}
    c.state = NetState.fail;
    c.detail = '$host · HTTP ${r.statusCode}${_cfCode(r.body)}';
  }

  Future<void> _session(NetCheck c, String base) async {
    String? t;
    try {
      t = await token();
    } catch (_) {}
    if (t == null) {
      c.state = NetState.warn;
      c.detail = 'non connecté';
      return;
    }
    final (r, _) = await _timed(Uri.parse('$base/me'),
        headers: {'authorization': 'Bearer $t'}, c: c);
    if (r == null) return;
    c.state = r.statusCode == 200 ? NetState.ok : NetState.fail;
    c.detail = r.statusCode == 200
        ? 'OK'
        : 'HTTP ${r.statusCode} ${_errorCode(r.body)}${_cfCode(r.body)}';
  }

  Future<void> _write(NetCheck c) async {
    final sw = Stopwatch()..start();
    try {
      final r = await db().timeout(timeout);
      c.ms = sw.elapsedMilliseconds;
      c.state = r == null ? NetState.ok : NetState.warn;
      c.detail = r ?? 'OK';
    } on FirebaseException catch (e) {
      c.ms = sw.elapsedMilliseconds;
      c.state = NetState.fail;
      c.detail = switch (e.code) {
        'resource-exhausted' =>
          'quota gratuit Firebase du jour épuisé (resource-exhausted)',
        'permission-denied' => 'refusé par les règles (permission-denied)',
        'unavailable' => 'Firestore injoignable (unavailable)',
        _ => e.code,
      };
    } catch (e) {
      c.ms = sw.elapsedMilliseconds;
      c.state = NetState.fail;
      c.detail = describeError(e);
    }
  }

  Future<void> _turn(NetCheck c, String base) async {
    String? t;
    try {
      t = await token();
    } catch (_) {}
    final (r, _) = await _timed(Uri.parse('$base/turn'),
        headers: {if (t != null) 'authorization': 'Bearer $t'}, c: c);
    if (r == null) return;
    if (r.statusCode != 200) {
      c.state = NetState.fail;
      c.detail = 'HTTP ${r.statusCode} ${_errorCode(r.body)}';
      return;
    }
    try {
      final j = jsonDecode(r.body) as Map;
      final turn = j['turn'] != false &&
          '${j['iceServers']}'.contains('turn');
      c.state = turn ? NetState.ok : NetState.warn;
      c.detail = turn
          ? 'OK'
          : 'relais non configuré : appels impossibles en 4G';
    } catch (_) {
      c.state = NetState.fail;
      c.detail = 'réponse illisible';
    }
  }

  Future<void> _reach(NetCheck c, String url) async {
    final (r, _) = await _timed(Uri.parse(url), c: c);
    if (r == null) return;
    // 530 / 52x = erreur Cloudflare côté site visé.
    final bad = r.statusCode >= 520 && r.statusCode < 600;
    c.state = bad ? NetState.fail : NetState.ok;
    c.detail = bad ? 'HTTP ${r.statusCode}${_cfCode(r.body)}' : 'joignable';
  }

  static String _errorCode(String body) {
    try {
      final j = jsonDecode(body);
      if (j is Map && j['error'] != null) return '${j['error']}';
    } catch (_) {}
    return '';
  }

  static String _cfCode(String body) {
    final m = RegExp(r'error code:?\s*(1\d{3})', caseSensitive: false)
        .firstMatch(body);
    return m == null ? '' : ' (Cloudflare ${m.group(1)})';
  }

  /// Traduit une exception réseau en cause lisible.
  static String describeError(Object e) {
    if (e is TimeoutException) return 'pas de réponse (délai dépassé)';
    if (e is HandshakeException || e is TlsException) {
      return 'connexion sécurisée refusée (TLS)';
    }
    final s = '$e';
    if (s.contains('Failed host lookup') || s.contains('No address')) {
      return 'adresse introuvable (DNS bloqué ?)';
    }
    if (s.contains('Connection refused')) return 'connexion refusée';
    if (s.contains('Connection reset') || s.contains('closed')) {
      return 'connexion coupée (blocage opérateur ?)';
    }
    if (s.contains('Network is unreachable')) return 'pas de réseau';
    return s.length > 80 ? s.substring(0, 80) : s;
  }

  /// Texte à copier et envoyer au support.
  static String report(List<NetCheck> checks) {
    final b = StringBuffer('Diagnostic réseau CarAudit365 · '
        '${DateTime.now().toIso8601String().substring(0, 16)}\n');
    for (final c in checks) {
      final s = switch (c.state) {
        NetState.ok => 'OK',
        NetState.warn => '!!',
        NetState.fail => 'ÉCHEC',
        NetState.waiting => '…',
      };
      b.writeln('[$s] ${c.label} — ${c.detail}'
          '${c.ms == null ? '' : ' (${c.ms} ms)'}');
    }
    return b.toString();
  }
}

class NetworkDiagnosticScreen extends ConsumerStatefulWidget {
  /// Pour les tests : remplace les appels HTTP.
  final NetGet? get;
  final DbProbe? db;
  const NetworkDiagnosticScreen({super.key, this.get, this.db});

  @override
  ConsumerState<NetworkDiagnosticScreen> createState() => _State();
}

class _State extends ConsumerState<NetworkDiagnosticScreen> {
  late NetworkDiagnostic diag;
  List<NetCheck> checks = const [];
  bool running = false;

  @override
  void initState() {
    super.initState();
    diag = NetworkDiagnostic(
        token: ref.read(authServiceProvider).idToken,
        get: widget.get,
        db: widget.db);
    _run();
  }

  Future<void> _run() async {
    setState(() {
      checks = diag.plan();
      running = true;
    });
    await diag.run(checks, () {
      if (mounted) setState(() {});
    });
    if (mounted) setState(() => running = false);
  }

  @override
  Widget build(BuildContext context) {
    final fails = checks.where((c) => c.state == NetState.fail).length;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Diagnostic réseau'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Text(
            context.tr(
                'Teste chaque service de l’application sur ton réseau actuel. Fais le test en 4G puis en Wi-Fi, et envoie le résultat au support.'),
            style: TextStyle(color: context.muted),
          ),
          const SizedBox(height: 12),
          if (!running)
            Card(
              color: fails == 0
                  ? CaTheme.success.withValues(alpha: .12)
                  : CaTheme.danger.withValues(alpha: .12),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Text(
                  fails == 0
                      ? context.tr('Tous les services répondent.')
                      : context.tr('{n} service(s) ne répondent pas.',
                          {'n': fails}),
                  key: const Key('net-summary'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          for (final c in checks)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: switch (c.state) {
                NetState.waiting => const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2)),
                NetState.ok =>
                  const Icon(Icons.check_circle, color: CaTheme.success),
                NetState.warn =>
                  const Icon(Icons.warning_amber, color: Colors.orange),
                NetState.fail =>
                  const Icon(Icons.cancel, color: CaTheme.danger),
              },
              title: Text(context.tr(c.label),
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(
                  '${c.detail}${c.ms == null ? '' : ' · ${c.ms} ms'}'),
            ),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                key: const Key('net-retry'),
                onPressed: running ? null : _run,
                icon: const Icon(Icons.refresh),
                label: Text(context.tr('Relancer')),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton.icon(
                key: const Key('net-copy'),
                onPressed: running
                    ? null
                    : () async {
                        await Clipboard.setData(ClipboardData(
                            text: NetworkDiagnostic.report(checks)));
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                              content: Text(context.tr('Résultat copié.'))));
                        }
                      },
                icon: const Icon(Icons.copy),
                label: Text(context.tr('Copier le résultat')),
              ),
            ),
          ]),
        ],
      ),
    );
  }
}
