// Appels audio / vidéo chiffrés de bout en bout (WebRTC).

import 'dart:async';

import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/marketplace/calls.dart';
import 'package:caraudit/marketplace/market_cloud.dart';
import 'package:caraudit/notifications/push_service.dart';
import 'package:caraudit/ui/widgets/responsive.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum CallPhase { preparing, outgoing, incoming, connecting, connected, ended }

const _native = MethodChannel('caraudit/safety');

Future<void> _ring(bool on, {bool incoming = false}) async {
  try {
    await _native.invokeMethod(
        on ? 'ringStart' : 'ringStop', on ? {'incoming': incoming} : null);
  } catch (_) {}
}

/// État d'un appel, affiché par [CallScreen].
abstract class CallController extends ChangeNotifier {
  /// Un seul appel à la fois.
  static CallController? active;

  CallPhase get phase;
  bool get video;
  String get otherName;
  String get safetyCode;
  bool get muted;
  bool get speaker;
  bool get cameraOff;
  DateTime? get connectedAt;

  /// Motif de fin (traduit à l'affichage).
  String get endReason;

  Widget? remoteView(BuildContext context) => null;
  Widget? localView(BuildContext context) => null;

  Future<void> accept();
  Future<void> decline();
  Future<void> hangUp();
  void toggleMute();
  void toggleSpeaker();
  void toggleCamera();
  Future<void> switchCamera();
}

/// Appel réel : WebRTC + signalisation chiffrée.
class RtcCallController extends CallController {
  final CallSignaling sig;
  final CallCrypto crypto;
  final String me;

  /// Fait sonner le téléphone de l'autre même application fermée (push).
  void Function(String callId)? onRinging;
  @override
  final String otherName;
  @override
  final bool video;

  CallInfo? _info;
  CallPhase _phase;
  bool _muted = false, _speaker, _cameraOff = false;
  DateTime? _connectedAt;
  String _endReason = '';
  RTCPeerConnection? _pc;
  MediaStream? _local;
  final _localR = RTCVideoRenderer();
  final _remoteR = RTCVideoRenderer();
  bool _renderers = false;
  final _subs = <StreamSubscription>[];
  final Set<String> _seenIce = {};
  final List<RTCIceCandidate> _pendingIce = [];
  bool _remoteSet = false;
  Timer? _timeout;
  bool _closed = false;

  RtcCallController._(
      this.sig, this.crypto, this.me, this.otherName, this.video, this._phase)
      : _speaker = video {
    CallController.active = this;
  }

  @override
  CallPhase get phase => _phase;
  @override
  String get safetyCode => _info == null ? '' : CallCrypto.safetyCode(_info!);
  @override
  bool get muted => _muted;
  @override
  bool get speaker => _speaker;
  @override
  bool get cameraOff => _cameraOff;
  @override
  DateTime? get connectedAt => _connectedAt;
  @override
  String get endReason => _endReason;

  void _set(CallPhase p) {
    if (_closed && p != CallPhase.ended) return;
    _phase = p;
    notifyListeners();
  }

  /// Appel sortant.
  static RtcCallController outgoing(
      {required CallSignaling sig,
      required CallCrypto crypto,
      required String me,
      required String myName,
      required String other,
      required String otherName,
      required bool video,
      void Function(String callId)? onRinging}) {
    final c = RtcCallController._(
        sig, crypto, me, otherName, video, CallPhase.preparing);
    c.onRinging = onRinging;
    c._startOutgoing(other, myName);
    return c;
  }

  /// Appel entrant (sonne jusqu'à « Répondre » ou « Refuser »).
  static RtcCallController incoming(
      {required CallSignaling sig,
      required CallCrypto crypto,
      required String me,
      required CallInfo info}) {
    final c = RtcCallController._(
        sig,
        crypto,
        me,
        info.callerName.isEmpty ? '' : info.callerName,
        info.video,
        CallPhase.incoming);
    c._info = info;
    c._watchCall();
    _ring(true, incoming: true);
    c._timeout = Timer(kCallRingTimeout, () {
      if (c._phase == CallPhase.incoming) c._finish('Appel manqué');
    });
    return c;
  }

  Future<void> _prepareMedia() async {
    if (!_renderers) {
      await _localR.initialize();
      await _remoteR.initialize();
      _renderers = true;
    }
    _local = await navigator.mediaDevices.getUserMedia({
      'audio': {'echoCancellation': true, 'noiseSuppression': true},
      'video': video
          ? {
              'facingMode': 'user',
              'width': {'ideal': 640},
              'height': {'ideal': 480},
              'frameRate': {'ideal': 24},
            }
          : false,
    });
    _localR.srcObject = _local;
    final servers = await sig.iceServers();
    _pc = await createPeerConnection(
        {'iceServers': servers, 'sdpSemantics': 'unified-plan'});
    for (final t in _local!.getTracks()) {
      await _pc!.addTrack(t, _local!);
    }
    _pc!.onTrack = (e) {
      if (e.streams.isNotEmpty) {
        _remoteR.srcObject = e.streams.first;
        notifyListeners();
      }
    };
    _pc!.onIceCandidate = (cand) async {
      if (cand.candidate == null || _info == null) return;
      try {
        final s = await crypto.seal(_info!, me, 'ice', cand.toMap());
        await sig.addIce(_info!.id, me, s);
      } catch (_) {}
    };
    _pc!.onConnectionState = (s) {
      if (s == RTCPeerConnectionState.RTCPeerConnectionStateConnected) {
        _ring(false);
        _connectedAt ??= DateTime.now();
        _set(CallPhase.connected);
      } else if (s == RTCPeerConnectionState.RTCPeerConnectionStateFailed) {
        _finish('Connexion perdue');
      }
    };
    await Helper.setSpeakerphoneOn(_speaker);
  }

  Future<void> _startOutgoing(String other, String myName) async {
    try {
      final keys = await crypto.keysFor(me, other);
      final id = sig.newId();
      _info = CallInfo(
          id: id,
          caller: me,
          callee: other,
          callerName: myName,
          video: video,
          sp: keys.mine,
          rp: keys.other,
          createdAt: DateTime.now());
      await _prepareMedia();
      final offer = await _pc!.createOffer();
      await _pc!.setLocalDescription(offer);
      final sealed = await crypto
          .seal(_info!, me, 'offer', {'sdp': offer.sdp, 'type': offer.type});
      _info = CallInfo(
          id: id,
          caller: me,
          callee: other,
          callerName: myName,
          video: video,
          offer: sealed,
          sp: keys.mine,
          rp: keys.other,
          createdAt: DateTime.now());
      await sig.create(_info!);
      onRinging?.call(id);
      _set(CallPhase.outgoing);
      _ring(true);
      _watchCall();
      _watchIce();
      _timeout = Timer(kCallRingTimeout, () {
        if (_phase == CallPhase.outgoing) {
          sig.end(id, missed: true).catchError((_) {});
          _finish('Pas de réponse');
        }
      });
    } on CallException catch (e) {
      _finish(e.code == 'peer_no_key'
          ? 'Ton contact doit ouvrir l\'application une fois pour activer les appels chiffrés.'
          : 'Appel impossible pour le moment.');
    } catch (_) {
      _finish(video
          ? 'Autorise le micro et la caméra pour appeler.'
          : 'Autorise le micro pour appeler.');
    }
  }

  void _watchCall() {
    _subs.add(sig.watch(_info!.id).listen((c) async {
      if (c == null || _closed) return;
      if (c.status == CallStatus.accepted &&
          _info!.caller == me &&
          !_remoteSet) {
        _timeout?.cancel();
        _ring(false);
        _set(CallPhase.connecting);
        try {
          final a = await crypto.open(_info!, me, c.callee, 'answer', c.answer);
          await _pc!.setRemoteDescription(
              RTCSessionDescription('${a['sdp']}', '${a['type']}'));
          _remoteSet = true;
          for (final i in _pendingIce) {
            await _pc!.addCandidate(i);
          }
          _pendingIce.clear();
        } catch (_) {
          _finish('Appel impossible : réponse illisible.');
        }
      } else if (c.status == CallStatus.declined) {
        _finish('Appel refusé');
      } else if (c.status == CallStatus.missed) {
        _finish(
            _phase == CallPhase.incoming ? 'Appel manqué' : 'Pas de réponse');
      } else if (c.status == CallStatus.ended) {
        _finish('Appel terminé');
      }
    }));
  }

  void _watchIce() {
    _subs.add(sig.ice(_info!.id).listen((list) async {
      for (final m in list) {
        if (m.from == me || !_seenIce.add(m.id)) continue;
        try {
          final d = await crypto.open(_info!, me, m.from, 'ice', m.cipher);
          final cand = RTCIceCandidate('${d['candidate']}',
              d['sdpMid'] as String?, (d['sdpMLineIndex'] as num?)?.toInt());
          if (_remoteSet) {
            await _pc?.addCandidate(cand);
          } else {
            _pendingIce.add(cand);
          }
        } catch (_) {}
      }
    }));
  }

  @override
  Future<void> accept() async {
    if (_phase != CallPhase.incoming) return;
    _timeout?.cancel();
    await _ring(false);
    _set(CallPhase.connecting);
    try {
      final o =
          await crypto.open(_info!, me, _info!.caller, 'offer', _info!.offer);
      await _prepareMedia();
      await _pc!.setRemoteDescription(
          RTCSessionDescription('${o['sdp']}', '${o['type']}'));
      _remoteSet = true;
      final ans = await _pc!.createAnswer();
      await _pc!.setLocalDescription(ans);
      final sealed = await crypto
          .seal(_info!, me, 'answer', {'sdp': ans.sdp, 'type': ans.type});
      await sig.accept(_info!.id, sealed);
      _watchIce();
    } on CallException {
      await sig.decline(_info!.id).catchError((_) {});
      _finish('Appel illisible sur ce téléphone (clé de chiffrement changée).');
    } catch (_) {
      await sig.end(_info!.id).catchError((_) {});
      _finish(video
          ? 'Autorise le micro et la caméra pour répondre.'
          : 'Autorise le micro pour répondre.');
    }
  }

  @override
  Future<void> decline() async {
    if (_info != null) await sig.decline(_info!.id).catchError((_) {});
    _finish('Appel refusé');
  }

  @override
  Future<void> hangUp() async {
    final id = _info?.id;
    final ringing = _phase == CallPhase.outgoing;
    if (id != null && !_closed) {
      await sig.end(id, missed: ringing).catchError((_) {});
    }
    _finish('Appel terminé');
  }

  void _finish(String reason) {
    if (_closed) return;
    _closed = true;
    _endReason = reason;
    _timeout?.cancel();
    _ring(false);
    _native.invokeMethod('callEnded').catchError((_) {});
    for (final s in _subs) {
      s.cancel();
    }
    _local?.getTracks().forEach((t) => t.stop());
    _local?.dispose();
    _pc?.close();
    if (CallController.active == this) CallController.active = null;
    _set(CallPhase.ended);
  }

  @override
  void dispose() {
    _finish(_endReason.isEmpty ? 'Appel terminé' : _endReason);
    if (_renderers) {
      _localR.srcObject = null;
      _remoteR.srcObject = null;
      _localR.dispose();
      _remoteR.dispose();
    }
    super.dispose();
  }

  @override
  void toggleMute() {
    _muted = !_muted;
    for (final t in _local?.getAudioTracks() ?? const <MediaStreamTrack>[]) {
      t.enabled = !_muted;
    }
    notifyListeners();
  }

  @override
  void toggleSpeaker() {
    _speaker = !_speaker;
    Helper.setSpeakerphoneOn(_speaker).catchError((_) {});
    notifyListeners();
  }

  @override
  void toggleCamera() {
    _cameraOff = !_cameraOff;
    for (final t in _local?.getVideoTracks() ?? const <MediaStreamTrack>[]) {
      t.enabled = !_cameraOff;
    }
    notifyListeners();
  }

  @override
  Future<void> switchCamera() async {
    final v = _local?.getVideoTracks();
    if (v != null && v.isNotEmpty) await Helper.switchCamera(v.first);
  }

  @override
  Widget? remoteView(BuildContext context) => _renderers && video
      ? RTCVideoView(_remoteR,
          objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover)
      : null;

  @override
  Widget? localView(BuildContext context) => _renderers && video && !_cameraOff
      ? RTCVideoView(_localR,
          mirror: true,
          objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover)
      : null;
}

/// Démarre un appel vers un utilisateur.
Future<void> startCall(BuildContext context, WidgetRef ref,
    {required String other,
    required String otherName,
    required bool video}) async {
  final me = ref.read(currentMarketUserProvider);
  if (me == null || other.isEmpty || other == me.uid) return;
  if (CallController.active != null) {
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('Un appel est déjà en cours.'))));
    return;
  }
  final name = me.displayName.contains('@')
      ? me.displayName.split('@').first
      : me.displayName.trim().split(RegExp(r'\s+')).first;
  final c = RtcCallController.outgoing(
      sig: ref.read(callSignalingProvider),
      crypto: ref.read(callCryptoProvider),
      me: me.uid,
      myName: name,
      other: other,
      otherName: otherName,
      video: video,
      onRinging: (id) =>
          ref.read(pushServiceProvider).notify(PushKind.call, id));
  await Navigator.of(context, rootNavigator: true).push(MaterialPageRoute(
      fullscreenDialog: true, builder: (_) => CallScreen(controller: c)));
}

/// Écoute les appels entrants tant que l'application est ouverte.
class CallListener extends ConsumerStatefulWidget {
  final Widget child;
  const CallListener({super.key, required this.child});

  @override
  ConsumerState<CallListener> createState() => _CallListenerState();
}

class _CallListenerState extends ConsumerState<CallListener> {
  final Set<String> _seen = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _askFullScreen());
  }

  /// Android 14+ : sans l'autorisation « notifications plein écran », un
  /// appel entrant n'allume pas l'écran. On la demande une seule fois.
  Future<void> _askFullScreen() async {
    try {
      if (ref.read(currentMarketUserProvider) == null) return;
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool('fsi_asked') ?? false) return;
      final ok = await _native.invokeMethod<bool>('fullScreenAllowed') ?? true;
      if (ok || !mounted) return;
      await prefs.setBool('fsi_asked', true);
      if (!mounted) return;
      final go = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(c.tr('Appels entrants')),
          content: Text(c.tr(
              "Pour que l'écran s'allume quand quelqu'un t'appelle, autorise CarAudit365 à afficher les appels en plein écran.")),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: Text(c.tr('Plus tard'))),
            FilledButton(
                onPressed: () => Navigator.pop(c, true),
                child: Text(c.tr('Autoriser'))),
          ],
        ),
      );
      if (go == true) await _native.invokeMethod('openFullScreenSettings');
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<List<CallInfo>>>(incomingCallsProvider, (_, next) {
      final me = ref.read(currentMarketUserProvider);
      for (final c in next.valueOrNull ?? const <CallInfo>[]) {
        if (me == null || !_seen.add(c.id)) continue;
        if (CallController.active != null) continue; // déjà en ligne
        final ctrl = RtcCallController.incoming(
            sig: ref.read(callSignalingProvider),
            crypto: ref.read(callCryptoProvider),
            me: me.uid,
            info: c);
        Navigator.of(context, rootNavigator: true).push(MaterialPageRoute(
            fullscreenDialog: true,
            builder: (_) => CallScreen(controller: ctrl)));
      }
    });
    return widget.child;
  }
}

/// Écran d'appel (sortant, entrant, en cours).
class CallScreen extends StatefulWidget {
  final CallController controller;
  const CallScreen({super.key, required this.controller});

  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> {
  Timer? _tick;
  bool _closing = false;

  CallController get c => widget.controller;

  @override
  void initState() {
    super.initState();
    c.addListener(_changed);
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (c.phase == CallPhase.connected && mounted) setState(() {});
    });
  }

  void _changed() {
    if (!mounted) return;
    setState(() {});
    if (c.phase == CallPhase.ended && !_closing) {
      _closing = true;
      Future.delayed(const Duration(milliseconds: 1600), () {
        if (mounted) Navigator.of(context).maybePop();
      });
    }
  }

  @override
  void dispose() {
    _tick?.cancel();
    c.removeListener(_changed);
    if (c is RtcCallController) {
      if (c.phase != CallPhase.ended) c.hangUp();
      c.dispose();
    }
    super.dispose();
  }

  String _status(BuildContext context) => switch (c.phase) {
        CallPhase.preparing => context.tr('Préparation de l\'appel…'),
        CallPhase.outgoing => context.tr('Ça sonne…'),
        CallPhase.incoming =>
          context.tr(c.video ? 'Appel vidéo entrant' : 'Appel vocal entrant'),
        CallPhase.connecting => context.tr('Connexion sécurisée…'),
        CallPhase.connected => _duration(),
        CallPhase.ended => context.tr(c.endReason),
      };

  String _duration() {
    final s = DateTime.now().difference(c.connectedAt ?? DateTime.now());
    final m = s.inMinutes.toString().padLeft(2, '0');
    final ss = (s.inSeconds % 60).toString().padLeft(2, '0');
    return s.inHours > 0 ? '${s.inHours}:$m:$ss' : '$m:$ss';
  }

  void _showCode() {
    showDialog<void>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(d.tr('Chiffrement de bout en bout')),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(
              d.tr(
                  'La voix et l\'image passent chiffrées directement entre vos deux téléphones. Comparez ce code de vive voix : s\'il est identique des deux côtés, personne ne s\'est interposé.'),
              style: const TextStyle(fontSize: 14)),
          const SizedBox(height: 14),
          SelectableText(c.safetyCode,
              textAlign: TextAlign.center,
              style: CaTheme.mono(size: 18, weight: FontWeight.w700)),
        ])),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(d), child: const Text('OK')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final remote =
        c.phase == CallPhase.connected ? c.remoteView(context) : null;
    final local = c.localView(context);
    final name = c.otherName.isEmpty ? context.tr('Utilisateur') : c.otherName;
    const fg = Colors.white;
    return PopScope(
      canPop: c.phase == CallPhase.ended,
      child: Scaffold(
        backgroundColor: const Color(0xFF0B0D10),
        body: Stack(children: [
          if (remote != null) Positioned.fill(child: remote),
          if (remote == null)
            const Positioned.fill(child: CustomPaint(painter: _RingsPainter())),
          SafeArea(
            child: ScrollFill(
              child: Column(children: [
              const SizedBox(height: 12),
              GestureDetector(
                key: const Key('call-e2ee'),
                onTap: c.safetyCode.isEmpty ? null : _showCode,
                child:
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Icon(Icons.lock, size: 14, color: CaTheme.yellow),
                  const SizedBox(width: 6),
                  Text(context.tr('Chiffré de bout en bout'),
                      style: const TextStyle(color: fg, fontSize: 13)),
                ]),
              ),
              SizedBox(
                  height: remote == null &&
                          MediaQuery.sizeOf(context).height > 600
                      ? 60
                      : 20),
              if (remote == null)
                Container(
                  width: 120,
                  height: 120,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                      color: CaTheme.yellow, shape: BoxShape.circle),
                  child: Text(name.characters.first.toUpperCase(),
                      style: const TextStyle(
                          fontSize: 52,
                          fontWeight: FontWeight.w800,
                          color: CaTheme.ink)),
                ),
              const SizedBox(height: 18),
              Text(name,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: fg, fontSize: 28, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(_status(context),
                  key: const Key('call-status'),
                  textAlign: TextAlign.center,
                  style: CaTheme.mono(size: 15, color: Colors.white70)),
              const Spacer(),
              const SizedBox(height: 16),
              _controls(context),
              const SizedBox(height: 28),
            ])),
          ),
          if (local != null && c.phase != CallPhase.ended)
            Positioned(
              top: 70,
              right: 16,
              width: 110,
              height: 150,
              child: ClipRRect(
                  borderRadius: BorderRadius.circular(16), child: local),
            ),
        ]),
      ),
    );
  }

  Widget _round(IconData icon, String label, VoidCallback? onTap,
      {Color bg = const Color(0x33FFFFFF),
      Color fg = Colors.white,
      double size = 64,
      Key? key}) {
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Material(
        color: bg,
        shape: const CircleBorder(),
        child: InkWell(
          key: key,
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
              width: size,
              height: size,
              child: Icon(icon, color: fg, size: 28)),
        ),
      ),
      const SizedBox(height: 8),
      Text(context.tr(label),
          style: const TextStyle(color: Colors.white70, fontSize: 12)),
    ]);
  }

  Widget _controls(BuildContext context) {
    if (c.phase == CallPhase.ended) return const SizedBox(height: 90);
    if (c.phase == CallPhase.incoming) {
      return Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
        _round(Icons.call_end, 'Refuser', c.decline,
            bg: CaTheme.danger, size: 72, key: const Key('call-decline')),
        _round(c.video ? Icons.videocam : Icons.call, 'Répondre', c.accept,
            bg: CaTheme.success, size: 72, key: const Key('call-accept')),
      ]);
    }
    return Column(children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
        _round(c.muted ? Icons.mic_off : Icons.mic,
            c.muted ? 'Micro coupé' : 'Micro', c.toggleMute,
            bg: c.muted ? Colors.white : const Color(0x33FFFFFF),
            fg: c.muted ? CaTheme.ink : Colors.white),
        _round(c.speaker ? Icons.volume_up : Icons.hearing, 'Haut-parleur',
            c.toggleSpeaker,
            bg: c.speaker ? Colors.white : const Color(0x33FFFFFF),
            fg: c.speaker ? CaTheme.ink : Colors.white),
        if (c.video) ...[
          _round(c.cameraOff ? Icons.videocam_off : Icons.videocam, 'Caméra',
              c.toggleCamera),
          _round(Icons.cameraswitch, 'Retourner', c.switchCamera),
        ],
      ]),
      const SizedBox(height: 26),
      _round(Icons.call_end, 'Raccrocher', c.hangUp,
          bg: CaTheme.danger, size: 72, key: const Key('call-hangup')),
    ]);
  }
}

/// Fond « radar » de l'écran d'appel.
class _RingsPainter extends CustomPainter {
  const _RingsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.30);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    for (var i = 1; i <= 6; i++) {
      p.color = CaTheme.yellow.withValues(alpha: 0.22 - i * 0.03);
      canvas.drawCircle(center, 70.0 + i * 46, p);
    }
    final dot = Paint()..color = const Color(0x14FFFFFF);
    for (var x = 12.0; x < size.width; x += 24) {
      for (var y = 12.0; y < size.height; y += 24) {
        canvas.drawCircle(Offset(x, y), 1, dot);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Contrôleur figé pour les captures d'écran.
class DemoCallController extends CallController {
  @override
  final CallPhase phase;
  @override
  final bool video;
  @override
  final String otherName;
  DemoCallController(this.phase,
      {this.video = false, this.otherName = 'Amine'});

  @override
  String get safetyCode => '12345 67890 11121 31415 16171 81920 21222 32425';
  @override
  bool get muted => false;
  @override
  bool get speaker => video;
  @override
  bool get cameraOff => false;
  @override
  DateTime? get connectedAt =>
      DateTime.now().subtract(const Duration(minutes: 2, seconds: 37));
  @override
  String get endReason => 'Appel terminé';
  @override
  Future<void> accept() async {}
  @override
  Future<void> decline() async {}
  @override
  Future<void> hangUp() async {}
  @override
  void toggleMute() {}
  @override
  void toggleSpeaker() {}
  @override
  void toggleCamera() {}
  @override
  Future<void> switchCamera() async {}
}
