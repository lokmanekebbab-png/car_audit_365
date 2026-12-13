import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/marketplace/chat_service.dart';
import 'package:caraudit/marketplace/market_cloud.dart';
import 'package:caraudit/marketplace/social.dart';
import 'package:caraudit/report/car_report.dart';
import 'package:caraudit/report/offers.dart';
import 'package:caraudit/safety/safety_service.dart';
import 'package:caraudit/ui/login_screen.dart';
import 'package:caraudit/ui/marketplace/market_widgets.dart';
import 'package:caraudit/ui/marketplace/social_screens.dart';
import 'package:caraudit/ui/marketplace/call_screens.dart';
import 'package:caraudit/ui/widgets/emoji_panel.dart';
import 'package:caraudit/ui/marketplace/review_screens.dart';
import 'package:caraudit/ui/widgets/ca_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

/// Ouvre « Mes messages » (connexion demandée si besoin).
Future<void> openMessages(BuildContext context) async {
  marketPush(context, const ThreadsScreen());
}

Future<void> _login(BuildContext context) =>
    Navigator.of(context, rootNavigator: true)
        .push(MaterialPageRoute(builder: (_) => const LoginScreen()));

String chatError(BuildContext context, Object e) {
  final code = e is ChatException ? e.code : '';
  return context.tr(switch (code) {
    'peer_no_key' =>
      'Le vendeur doit ouvrir l\'application une fois pour activer la messagerie chiffrée.',
    'too_large' => 'Fichier trop lourd (25 Mo au maximum).',
    'too_long' => 'Message trop long (2 000 caractères au maximum).',
    _ => 'Envoi impossible pour le moment. Vérifie ta connexion puis réessaie.',
  });
}

/// Icône « messages » avec le nombre de conversations non lues.
class MessagesIconButton extends ConsumerWidget {
  const MessagesIconButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final n = ref.watch(unreadThreadsProvider);
    return IconButton(
      key: const Key('market-messages'),
      tooltip: context.tr('Mes messages'),
      onPressed: () => openMessages(context),
      icon: Badge(
        isLabelVisible: n > 0,
        label: Text('$n'),
        child: const Icon(Icons.chat_bubble_outline),
      ),
    );
  }
}

/// « Envoyer un message » sur une annonce.
class MessageSellerButton extends ConsumerStatefulWidget {
  final ChatSubject subject;
  const MessageSellerButton({super.key, required this.subject});

  @override
  ConsumerState<MessageSellerButton> createState() => _MsgBtnState();
}

class _MsgBtnState extends ConsumerState<MessageSellerButton> {
  bool _busy = false;

  Future<void> _go() async {
    final me = ref.read(currentMarketUserProvider);
    if (me == null) {
      await _login(context);
      return;
    }
    setState(() => _busy = true);
    try {
      final t = await ref.read(chatServiceProvider).open(
          subject: widget.subject,
          me: me.uid,
          myName: me.displayName.trim().split(RegExp(r'\s+')).first);
      if (mounted) marketPush(context, ChatScreen(thread: t));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(chatError(context, e))));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(currentMarketUserProvider);
    if (me != null && me.uid == widget.subject.ownerUid) {
      return OutlinedButton.icon(
        onPressed: () => openMessages(context),
        icon: const Icon(Icons.forum_outlined),
        label: Text(context.tr('Voir les messages reçus')),
      );
    }
    return FilledButton.icon(
      key: const Key('listing-message'),
      onPressed: _busy ? null : _go,
      icon: _busy
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2))
          : const Icon(Icons.lock_outline),
      label: Text(context.tr('Envoyer un message')),
    );
  }
}

String _typeLabel(BuildContext c, String type) => c.tr(switch (type) {
      MsgType.voice => 'Message vocal',
      MsgType.photo => 'Photo',
      MsgType.video => 'Vidéo',
      MsgType.location => 'Position partagée',
      MsgType.file => 'Document PDF',
      _ => 'Message',
    });

IconData _typeIcon(String type) => switch (type) {
      MsgType.voice => Icons.mic,
      MsgType.photo => Icons.photo_camera_outlined,
      MsgType.video => Icons.videocam_outlined,
      MsgType.location => Icons.place_outlined,
      MsgType.file => Icons.picture_as_pdf_outlined,
      _ => Icons.lock_outline,
    };

String _hhmm(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

String _when(DateTime d, DateTime now) =>
    d.year == now.year && d.month == now.month && d.day == now.day
        ? _hhmm(d)
        : formatDate(d);

String _dur(int ms) {
  final s = (ms / 1000).round();
  return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
}

/// Mes messages : toutes les conversations (acheteur ou vendeur).
class ThreadsScreen extends ConsumerWidget {
  const ThreadsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(currentMarketUserProvider);
    final threads = ref.watch(chatThreadsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Mes messages'))),
      floatingActionButton: me == null
          ? null
          : FloatingActionButton.extended(
              key: const Key('new-chat'),
              onPressed: () => marketPush(context, const NewChatScreen()),
              icon: const Icon(Icons.edit_outlined),
              label: Text(context.tr('Nouvelle discussion')),
            ),
      body: me == null
          ? ListView(padding: const EdgeInsets.all(24), children: [
              const SizedBox(height: 30),
              const Icon(Icons.forum_outlined, size: 64, color: CaTheme.yellow),
              const SizedBox(height: 12),
              Text(
                  context.tr(
                      'Connecte-toi pour écrire aux vendeurs et recevoir les messages des acheteurs.'),
                  textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => _login(context),
                child: Text(context.tr('Se connecter')),
              ),
            ])
          : threads.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, __) =>
                  ListView(padding: const EdgeInsets.all(16), children: [
                Callout(
                    level: ReportLevel.unknown,
                    title:
                        context.tr('Messagerie indisponible pour le moment.'),
                    body: context.tr('Vérifie ta connexion puis réessaie.')),
              ]),
              data: (list) => ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  const _E2eeBanner(),
                  const SizedBox(height: 10),
                  if (list.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                          context.tr(
                              'Aucune conversation. Écris à un ami avec « Nouvelle discussion » ou ouvre une annonce et touche « Envoyer un message ».'),
                          textAlign: TextAlign.center,
                          style: TextStyle(color: context.muted)),
                    ),
                  for (final t in list) _ThreadTile(thread: t, me: me.uid),
                ],
              ),
            ),
    );
  }
}

class _ThreadTile extends ConsumerWidget {
  final ChatThread thread;
  final String me;
  const _ThreadTile({required this.thread, required this.me});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = thread;
    final unread = t.unreadFor(me);
    final preview =
        ref.watch(threadPreviewProvider((thread: t, me: me))).valueOrNull;
    final text = t.lastType.isEmpty
        ? context.tr('Nouvelle conversation')
        : t.lastType == MsgType.text
            ? (preview?.data == null
                ? context.tr('Message chiffré')
                : preview!.text)
            : _typeLabel(context, t.lastType);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: () => marketPush(context, ChatScreen(thread: t)),
        leading: CircleAvatar(
          backgroundColor: CaTheme.yellow,
          foregroundColor: CaTheme.ink,
          child: Text((t.otherName(me).isEmpty ? '?' : t.otherName(me))
              .characters
              .first
              .toUpperCase()),
        ),
        title: Row(children: [
          Expanded(
            child: Text(
                t.otherName(me).isEmpty
                    ? context.tr('Utilisateur')
                    : t.otherName(me),
                style: TextStyle(
                    fontWeight: unread ? FontWeight.w800 : FontWeight.w600)),
          ),
          Text(_when(t.lastAt, DateTime.now()),
              style: TextStyle(fontSize: 12, color: context.muted)),
        ]),
        subtitle:
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(
              t.isDirect
                  ? context.tr('Discussion privée')
                  : '${context.tr(t.iAmSeller(me) ? 'Acheteur' : 'Vendeur')} · ${t.listingTitle}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12)),
          const SizedBox(height: 2),
          Row(children: [
            if (t.lastType.isNotEmpty && t.lastType != MsgType.text) ...[
              Icon(_typeIcon(t.lastType), size: 14, color: context.muted),
              const SizedBox(width: 4),
            ],
            Expanded(
              child: Text(text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontWeight: unread ? FontWeight.w700 : null,
                      color: unread ? null : context.muted)),
            ),
            if (unread) const GlowDot(CaTheme.yellow),
          ]),
        ]),
      ),
    );
  }
}

class _E2eeBanner extends StatelessWidget {
  const _E2eeBanner();

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: CaTheme.yellow.withOpacity(context.isDark ? .10 : .22),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.lock,
              size: 16,
              color: context.isDark ? CaTheme.yellow : const Color(0xFF6B5500)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
                context.tr(
                    'Messages, photos, vidéos, vocaux et positions sont chiffrés de bout en bout. Personne en dehors de cette conversation, pas même CarAudit365, ne peut les lire.'),
                style: const TextStyle(fontSize: 12, height: 1.35)),
          ),
        ]),
      );
}

// ───────────────────────────── Conversation ─────────────────────────────

class _Voice {
  static const _ch = MethodChannel('caraudit/safety');
  static Future<bool> start() async {
    try {
      return await _ch.invokeMethod<bool>('recStart') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<(String, int)?> stop() async {
    try {
      final m = await _ch.invokeMapMethod<String, dynamic>('recStop');
      if (m == null) return null;
      return (m['path'] as String, (m['ms'] as num).toInt());
    } catch (_) {
      return null;
    }
  }

  static Future<void> cancel() async {
    try {
      await _ch.invokeMethod('recCancel');
    } catch (_) {}
  }

  static Future<bool> play(Uint8List bytes) async {
    try {
      return await _ch.invokeMethod<bool>('playAudio', {'bytes': bytes}) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> stopPlay() async {
    try {
      await _ch.invokeMethod('stopAudio');
    } catch (_) {}
  }
}

class ChatScreen extends ConsumerStatefulWidget {
  final ChatThread thread;
  const ChatScreen({super.key, required this.thread});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _text = TextEditingController();
  bool _sending = false;
  bool _recording = false;
  bool _emoji = false;
  String? _progress; // « 3/12 » pendant un envoi groupé
  final _focus = FocusNode();
  DateTime? _recStart;
  Timer? _recTimer;
  String? _lastReadId;

  ChatThread get t => widget.thread;

  @override
  void dispose() {
    _text.dispose();
    _recTimer?.cancel();
    if (_recording) _Voice.cancel();
    _Voice.stopPlay();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function(ChatService s, String me) f) async {
    final me = ref.read(currentMarketUserProvider);
    if (me == null) return;
    setState(() => _sending = true);
    try {
      await f(ref.read(chatServiceProvider), me.uid);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(chatError(context, e))));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _sendText() async {
    final body = _text.text;
    if (body.trim().isEmpty) return;
    _text.clear();
    setState(() {});
    await _run((s, me) => s.sendText(t, me, body));
  }

  Future<void> _sendPicked(XFile? f, String type) async {
    if (f == null) return;
    final bytes = await f.readAsBytes();
    final name = f.name.toLowerCase();
    final ext = name.contains('.')
        ? name.split('.').last
        : (type == MsgType.video ? 'mp4' : 'jpg');
    await _run((s, me) => s.sendMedia(t, me, type, bytes, ext: ext));
  }

  static const _videoExt = {'mp4', 'mov', '3gp', 'webm', 'mkv', 'm4v'};

  /// Galerie : jusqu'à [kMaxChatPhotos] photos et [kMaxChatVideos] vidéos
  /// par envoi, chacune chiffrée séparément.
  Future<void> _pickGallery() async {
    final files = await ImagePicker().pickMultipleMedia(
        imageQuality: 80,
        maxWidth: 1920,
        limit: kMaxChatPhotos + kMaxChatVideos);
    if (files.isEmpty || !mounted) return;
    bool isVideo(XFile f) {
      final n = f.name.toLowerCase();
      return (f.mimeType ?? '').startsWith('video/') ||
          (n.contains('.') && _videoExt.contains(n.split('.').last));
    }

    final videos = files.where(isVideo).toList();
    final photos = files.where((f) => !isVideo(f)).toList();
    if (photos.length > kMaxChatPhotos || videos.length > kMaxChatVideos) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(context.tr(
              '10 photos et 5 vidéos au maximum par envoi : les premières ont été gardées.'))));
    }
    final batch = [
      for (final f in photos.take(kMaxChatPhotos)) (f, MsgType.photo),
      for (final f in videos.take(kMaxChatVideos)) (f, MsgType.video),
    ];
    await _sendBatch(batch);
  }

  Future<void> _sendBatch(List<(XFile, String)> batch) async {
    for (var i = 0; i < batch.length; i++) {
      if (!mounted) return;
      setState(() =>
          _progress = batch.length > 1 ? '${i + 1}/${batch.length}' : null);
      await _sendPicked(batch[i].$1, batch[i].$2);
    }
    if (mounted) setState(() => _progress = null);
  }

  Future<void> _pickPdf() async {
    final f = await const SafetyService().pickFile();
    if (f == null || !mounted) return;
    if (f.tooLarge || f.bytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(context.tr(f.tooLarge
              ? 'Fichier trop lourd (25 Mo au maximum).'
              : 'Fichier illisible.'))));
      return;
    }
    final b = f.bytes!;
    if (b.length < 5 || String.fromCharCodes(b.sublist(0, 5)) != '%PDF-') {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(context.tr('Seuls les fichiers PDF sont acceptés.'))));
      return;
    }
    await _run((s, me) =>
        s.sendMedia(t, me, MsgType.file, b, ext: 'pdf', fileName: f.name));
  }

  Future<void> _shareLocation() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(c.tr('Partager ma position ?')),
        content: Text(c.tr(
            'Ta position actuelle sera envoyée, chiffrée, à ton interlocuteur uniquement. Pour un premier rendez-vous, préfère un lieu public.')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(c.tr('Annuler'))),
          FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(c.tr('Partager'))),
        ],
      ),
    );
    if (ok != true) return;
    final g = await const SafetyService().location();
    final fix = g.fix;
    if (fix == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(
                context.tr('Position indisponible. Active la localisation.'))));
      }
      return;
    }
    await _run((s, me) => s.sendLocation(t, me,
        lat: fix.lat, lng: fix.lng, accuracy: fix.accuracy));
  }

  void _attach() => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (c) => SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: Text(c.tr('Prendre une photo')),
              onTap: () async {
                Navigator.pop(c);
                await _sendPicked(
                    await ImagePicker().pickImage(
                        source: ImageSource.camera,
                        imageQuality: 80,
                        maxWidth: 1920),
                    MsgType.photo);
              },
            ),
            ListTile(
              key: const Key('attach-gallery'),
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(c.tr('Photos et vidéos de la galerie')),
              subtitle: Text(c.tr('10 photos et 5 vidéos maximum')),
              onTap: () {
                Navigator.pop(c);
                _pickGallery();
              },
            ),
            ListTile(
              leading: const Icon(Icons.videocam_outlined),
              title: Text(c.tr('Filmer une vidéo (2 min max.)')),
              onTap: () async {
                Navigator.pop(c);
                await _sendPicked(
                    await ImagePicker().pickVideo(
                        source: ImageSource.camera,
                        maxDuration: const Duration(minutes: 2)),
                    MsgType.video);
              },
            ),
            ListTile(
              key: const Key('attach-pdf'),
              leading: const Icon(Icons.picture_as_pdf_outlined),
              title: Text(c.tr('Document PDF')),
              onTap: () {
                Navigator.pop(c);
                _pickPdf();
              },
            ),
            ListTile(
              leading: const Icon(Icons.place_outlined),
              title: Text(c.tr('Ma position')),
              onTap: () {
                Navigator.pop(c);
                _shareLocation();
              },
            ),
          ]),
        ),
      );

  Future<void> _toggleRecord() async {
    if (!_recording) {
      final ok = await _Voice.start();
      if (!ok) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(context.tr(
                  'Micro indisponible. Autorise le micro pour CarAudit365.'))));
        }
        return;
      }
      setState(() {
        _recording = true;
        _recStart = DateTime.now();
      });
      _recTimer = Timer.periodic(
          const Duration(milliseconds: 500), (_) => setState(() {}));
      return;
    }
    _recTimer?.cancel();
    setState(() => _recording = false);
    final r = await _Voice.stop();
    if (r == null) return;
    final f = File(r.$1);
    final bytes = await f.readAsBytes();
    await f.delete().catchError((_) => f);
    await _run((s, me) =>
        s.sendMedia(t, me, MsgType.voice, bytes, ext: 'm4a', durationMs: r.$2));
  }

  Future<void> _cancelRecord() async {
    _recTimer?.cancel();
    await _Voice.cancel();
    setState(() => _recording = false);
  }

  Future<void> _safety() async {
    final me = ref.read(currentMarketUserProvider);
    if (me == null) return;
    final code = await ref.read(chatServiceProvider).safetyCode(t, me.uid);
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        icon: const Icon(Icons.lock, color: CaTheme.success),
        title: Text(c.tr('Chiffrement de bout en bout')),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(c.tr(
              'Compare ce code de sécurité avec celui affiché sur le téléphone de ton interlocuteur. S\'ils sont identiques, personne ne peut lire vos échanges.')),
          const SizedBox(height: 14),
          Text(code ?? '—',
              textAlign: TextAlign.center,
              style: CaTheme.mono(
                  size: 16, weight: FontWeight.w700, letterSpacing: 1)),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c), child: const Text('OK')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(currentMarketUserProvider);
    if (me == null) {
      return Scaffold(appBar: AppBar());
    }
    final msgs = ref.watch(chatMessagesProvider((threadId: t.id, me: me.uid)));
    final list = msgs.valueOrNull ?? const <ChatMessage>[];
    // Marque la conversation comme lue quand un nouveau message arrive.
    if (list.isNotEmpty && list.last.id != _lastReadId) {
      _lastReadId = list.last.id;
      if (list.last.from != me.uid) {
        ref.read(marketCloudProvider).markRead(t, me.uid).catchError((_) {});
      }
    }
    final other = t.otherName(me.uid);
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: InkWell(
          key: const Key('chat-profile'),
          onTap: () => openPublicProfile(context,
              UserProfile(uid: t.otherUid(me.uid), name: other, code: '')),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(other.isEmpty ? context.tr('Utilisateur') : other,
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            Text(
                t.isDirect
                    ? context.tr('Discussion privée chiffrée')
                    : '${t.listingTitle} · ${formatDa(t.price)}',
                style: TextStyle(fontSize: 12, color: context.muted)),
          ]),
        ),
        actions: [
          IconButton(
            key: const Key('chat-call'),
            tooltip: context.tr('Appel vocal'),
            onPressed: () => startCall(context, ref,
                other: t.otherUid(me.uid), otherName: other, video: false),
            icon: const Icon(Icons.call_outlined),
          ),
          IconButton(
            key: const Key('chat-video'),
            tooltip: context.tr('Appel vidéo'),
            onPressed: () => startCall(context, ref,
                other: t.otherUid(me.uid), otherName: other, video: true),
            icon: const Icon(Icons.videocam_outlined),
          ),
          IconButton(
            key: const Key('chat-safety'),
            tooltip: context.tr('Chiffrement de bout en bout'),
            onPressed: _safety,
            icon: const Icon(Icons.lock_outline),
          ),
          if (t.isDirect)
            PopupMenuButton<String>(
              key: const Key('chat-menu'),
              onSelected: (_) => reportSeller(context, ref,
                  sellerUid: t.otherUid(me.uid),
                  subjectId: t.id,
                  subjectTitle: context.tr('Discussion privée')),
              itemBuilder: (c) => [
                PopupMenuItem(
                    value: 'report',
                    child: Text(c.tr('Signaler cet utilisateur'))),
              ],
            )
          else if (!t.iAmSeller(me.uid))
            PopupMenuButton<String>(
              key: const Key('chat-menu'),
              onSelected: (v) => v == 'rate'
                  ? rateSeller(context, ref,
                      reviewId: t.id,
                      kind: 'car',
                      sellerUid: t.sellerUid,
                      subjectTitle: t.listingTitle)
                  : reportSeller(context, ref,
                      sellerUid: t.sellerUid,
                      subjectId: t.listingId,
                      subjectTitle: t.listingTitle),
              itemBuilder: (c) => [
                if (t.kind == 'car')
                  PopupMenuItem(
                      value: 'rate', child: Text(c.tr('Noter le vendeur'))),
                PopupMenuItem(
                    value: 'report', child: Text(c.tr('Signaler le vendeur'))),
              ],
            ),
        ],
      ),
      body: Column(children: [
        Expanded(
          child: ListView(
            reverse: true,
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            children: [
              for (final m in list.reversed)
                _Bubble(
                    msg: m, mine: m.from == me.uid, threadId: t.id, me: me.uid),
              const SizedBox(height: 8),
              if (!t.isDirect)
                Callout(
                  level: ReportLevel.unknown,
                  title: context.tr('Conseil de sécurité'),
                  body: context.tr(
                      'Ne verse jamais d\'acompte avant d\'avoir vu le véhicule, ses papiers et son rapport CarAudit365. Rencontre le vendeur dans un lieu public.'),
                ),
              const SizedBox(height: 8),
              const _E2eeBanner(),
            ],
          ),
        ),
        if (_sending || _progress != null)
          Row(children: [
            const Expanded(child: LinearProgressIndicator(minHeight: 2)),
            if (_progress != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text('${context.tr('Envoi')} $_progress',
                    style: CaTheme.mono(size: 12)),
              ),
          ]),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
            child: _recording
                ? Row(children: [
                    IconButton(
                      tooltip: context.tr('Annuler'),
                      onPressed: _cancelRecord,
                      icon: const Icon(Icons.delete_outline,
                          color: CaTheme.danger),
                    ),
                    const GlowDot(CaTheme.danger),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                          '${context.tr('Enregistrement…')} ${_dur(DateTime.now().difference(_recStart ?? DateTime.now()).inMilliseconds)}',
                          style: CaTheme.mono(size: 14)),
                    ),
                    IconButton.filled(
                      style: IconButton.styleFrom(
                          backgroundColor: CaTheme.yellow,
                          foregroundColor: CaTheme.ink),
                      onPressed: _toggleRecord,
                      icon: const Icon(Icons.send),
                    ),
                  ])
                : Row(children: [
                    IconButton(
                      key: const Key('chat-attach'),
                      tooltip: context.tr('Joindre'),
                      onPressed: _sending ? null : _attach,
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                    Expanded(
                      child: TextField(
                        key: const Key('chat-input'),
                        controller: _text,
                        focusNode: _focus,
                        onTap: () {
                          if (_emoji) setState(() => _emoji = false);
                        },
                        minLines: 1,
                        maxLines: 5,
                        maxLength: kMaxMessageLength,
                        textCapitalization: TextCapitalization.sentences,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: context.tr('Message'),
                          counterText: '',
                          suffixIcon: IconButton(
                            key: const Key('chat-emoji'),
                            tooltip: context.tr('Émojis'),
                            onPressed: () {
                              setState(() => _emoji = !_emoji);
                              if (_emoji) {
                                _focus.unfocus();
                              } else {
                                _focus.requestFocus();
                              }
                            },
                            icon: Icon(_emoji
                                ? Icons.keyboard_outlined
                                : Icons.emoji_emotions_outlined),
                          ),
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    IconButton.filled(
                      key: const Key('chat-send'),
                      style: IconButton.styleFrom(
                          backgroundColor: CaTheme.yellow,
                          foregroundColor: CaTheme.ink),
                      onPressed: _sending
                          ? null
                          : (_text.text.trim().isEmpty
                              ? _toggleRecord
                              : _sendText),
                      tooltip: context.tr(_text.text.trim().isEmpty
                          ? 'Message vocal'
                          : 'Envoyer'),
                      icon: Icon(
                          _text.text.trim().isEmpty ? Icons.mic : Icons.send),
                    ),
                  ]),
          ),
        ),
        if (_emoji && !_recording)
          EmojiPanel(controller: _text, onChanged: () => setState(() {})),
      ]),
    );
  }
}

class _Bubble extends ConsumerWidget {
  final ChatMessage msg;
  final bool mine;
  final String threadId;
  final String me;
  const _Bubble(
      {required this.msg,
      required this.mine,
      required this.threadId,
      required this.me});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bg = mine
        ? (context.isDark ? const Color(0xFF3A3210) : CaTheme.yellow)
        : context.surfaceAlt;
    final fg = mine && !context.isDark ? CaTheme.ink : null;
    Widget content;
    if (msg.data == null) {
      content = Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.lock_outline, size: 16, color: context.muted),
        const SizedBox(width: 6),
        Flexible(
          child: Text(context.tr('Message illisible sur cet appareil'),
              style:
                  TextStyle(fontStyle: FontStyle.italic, color: context.muted)),
        ),
      ]);
    } else {
      content = switch (msg.type) {
        MsgType.text =>
          Text(msg.text, style: TextStyle(color: fg, height: 1.3)),
        MsgType.location => _LocationBody(msg: msg, fg: fg),
        MsgType.voice =>
          _VoiceBody(msg: msg, threadId: threadId, me: me, fg: fg),
        MsgType.photo => _PhotoBody(msg: msg, threadId: threadId, me: me),
        MsgType.video =>
          _VideoBody(msg: msg, threadId: threadId, me: me, fg: fg),
        MsgType.file => _FileBody(msg: msg, threadId: threadId, me: me, fg: fg),
        _ => Text(context.tr('Message'), style: TextStyle(color: fg)),
      };
    }
    return Align(
      alignment: mine
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints:
            BoxConstraints(maxWidth: MediaQuery.of(context).size.width * .78),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 3),
          padding: msg.type == MsgType.photo && msg.data != null
              ? const EdgeInsets.all(4)
              : const EdgeInsets.fromLTRB(12, 8, 12, 6),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadiusDirectional.only(
              topStart: const Radius.circular(16),
              topEnd: const Radius.circular(16),
              bottomStart: Radius.circular(mine ? 16 : 4),
              bottomEnd: Radius.circular(mine ? 4 : 16),
            ),
          ),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                content,
                const SizedBox(height: 3),
                Padding(
                  padding: msg.type == MsgType.photo
                      ? const EdgeInsets.fromLTRB(0, 0, 6, 2)
                      : EdgeInsets.zero,
                  child: Text(_hhmm(msg.at),
                      style: TextStyle(
                          fontSize: 10,
                          color: (fg ?? context.cs.onSurface).withOpacity(.6))),
                ),
              ]),
        ),
      ),
    );
  }
}

class _LocationBody extends StatelessWidget {
  final ChatMessage msg;
  final Color? fg;
  const _LocationBody({required this.msg, this.fg});

  @override
  Widget build(BuildContext context) {
    final lat = msg.lat, lng = msg.lng;
    return InkWell(
      onTap: lat == null
          ? null
          : () => const SafetyService().openUrl(
              'https://www.google.com/maps/search/?api=1&query=$lat,$lng'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 220,
          height: 96,
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(.08),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Center(
              child: Icon(Icons.location_on, size: 40, color: CaTheme.danger)),
        ),
        const SizedBox(height: 6),
        Text(context.tr('Position partagée'),
            style: TextStyle(fontWeight: FontWeight.w700, color: fg)),
        Text(
            lat == null
                ? ''
                : '${lat.toStringAsFixed(5)}, ${lng!.toStringAsFixed(5)}',
            style: CaTheme.mono(size: 11, color: fg)),
        Text(context.tr('Ouvrir dans Maps'),
            style: TextStyle(
                fontSize: 12, decoration: TextDecoration.underline, color: fg)),
      ]),
    );
  }
}

class _VoiceBody extends ConsumerStatefulWidget {
  final ChatMessage msg;
  final String threadId;
  final String me;
  final Color? fg;
  const _VoiceBody(
      {required this.msg, required this.threadId, required this.me, this.fg});

  @override
  ConsumerState<_VoiceBody> createState() => _VoiceBodyState();
}

class _VoiceBodyState extends ConsumerState<_VoiceBody> {
  bool _playing = false;
  bool _loading = false;
  Timer? _end;

  @override
  void dispose() {
    _end?.cancel();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_playing) {
      _end?.cancel();
      await _Voice.stopPlay();
      setState(() => _playing = false);
      return;
    }
    setState(() => _loading = true);
    try {
      final bytes = await ref.read(chatMediaProvider(
          (threadId: widget.threadId, me: widget.me, msg: widget.msg)).future);
      if (await _Voice.play(bytes)) {
        setState(() => _playing = true);
        _end = Timer(Duration(milliseconds: widget.msg.durationMs + 300),
            () => mounted ? setState(() => _playing = false) : null);
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(
          visualDensity: VisualDensity.compact,
          onPressed: _loading ? null : _toggle,
          icon: _loading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : Icon(_playing ? Icons.stop_circle : Icons.play_circle_fill,
                  size: 32, color: widget.fg),
        ),
        // Forme d'onde stylisée.
        for (var i = 0; i < 18; i++)
          Container(
            width: 3,
            height: 6.0 + ((i * 7 + widget.msg.durationMs ~/ 97) % 16),
            margin: const EdgeInsets.symmetric(horizontal: 1),
            decoration: BoxDecoration(
              color: (widget.fg ?? context.cs.onSurface).withOpacity(.55),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        const SizedBox(width: 8),
        Text(_dur(widget.msg.durationMs),
            style: CaTheme.mono(size: 12, color: widget.fg)),
      ]);
}

class _PhotoBody extends ConsumerWidget {
  final ChatMessage msg;
  final String threadId;
  final String me;
  const _PhotoBody(
      {required this.msg, required this.threadId, required this.me});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bytes =
        ref.watch(chatMediaProvider((threadId: threadId, me: me, msg: msg)));
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: 230,
        height: 230,
        child: bytes.when(
          loading: () => Container(
              color: Colors.black12,
              child: const Center(child: CircularProgressIndicator())),
          error: (_, __) => Container(
              color: Colors.black12,
              child: const Center(child: Icon(Icons.broken_image_outlined))),
          data: (b) => GestureDetector(
            onTap: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => Scaffold(
                      backgroundColor: Colors.black,
                      appBar: AppBar(
                          backgroundColor: Colors.black,
                          foregroundColor: Colors.white),
                      body: Center(
                          child: InteractiveViewer(child: Image.memory(b))),
                    ))),
            child: Image.memory(b, fit: BoxFit.cover),
          ),
        ),
      ),
    );
  }
}

class _VideoBody extends ConsumerStatefulWidget {
  final ChatMessage msg;
  final String threadId;
  final String me;
  final Color? fg;
  const _VideoBody(
      {required this.msg, required this.threadId, required this.me, this.fg});

  @override
  ConsumerState<_VideoBody> createState() => _VideoBodyState();
}

class _VideoBodyState extends ConsumerState<_VideoBody> {
  bool _loading = false;

  Future<void> _open() async {
    setState(() => _loading = true);
    try {
      final b = await ref.read(chatMediaProvider(
          (threadId: widget.threadId, me: widget.me, msg: widget.msg)).future);
      final ext = RegExp(r'^[a-z0-9]{2,4}$').hasMatch(widget.msg.ext)
          ? widget.msg.ext
          : 'mp4';
      await const SafetyService().openMedia(
          b, 'chat_${widget.msg.id.hashCode.abs()}.$ext', 'video/$ext');
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: _loading ? null : _open,
        child: Container(
          width: 220,
          height: 130,
          decoration: BoxDecoration(
            color: Colors.black87,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Center(
            child: _loading
                ? const CircularProgressIndicator()
                : Column(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.play_circle_fill,
                        size: 46, color: Colors.white),
                    const SizedBox(height: 4),
                    Text(context.tr('Vidéo'),
                        style: const TextStyle(color: Colors.white70)),
                  ]),
          ),
        ),
      );
}

/// Document PDF : nom, taille ; un appui le déchiffre et l'ouvre.
class _FileBody extends ConsumerStatefulWidget {
  final ChatMessage msg;
  final String threadId;
  final String me;
  final Color? fg;
  const _FileBody(
      {required this.msg, required this.threadId, required this.me, this.fg});

  @override
  ConsumerState<_FileBody> createState() => _FileBodyState();
}

class _FileBodyState extends ConsumerState<_FileBody> {
  bool _loading = false;

  Future<void> _open() async {
    setState(() => _loading = true);
    try {
      final b = await ref.read(chatMediaProvider(
          (threadId: widget.threadId, me: widget.me, msg: widget.msg)).future);
      var safe = widget.msg.fileName
          .replaceAll(RegExp(r'\.pdf$', caseSensitive: false), '')
          .replaceAll(RegExp(r'[^A-Za-z0-9_.-]'), '_');
      if (safe.length > 70) safe = safe.substring(0, 70);
      await const SafetyService().openMedia(
          b, '${safe.isEmpty ? 'document' : safe}.pdf', 'application/pdf');
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final kb = widget.msg.size / 1024;
    final size =
        kb >= 1024 ? '${(kb / 1024).toStringAsFixed(1)} Mo' : '${kb.ceil()} Ko';
    return InkWell(
      key: const Key('chat-file'),
      onTap: _loading ? null : _open,
      child: SizedBox(
        width: 230,
        child: Row(children: [
          Container(
            width: 44,
            height: 52,
            decoration: BoxDecoration(
                color: CaTheme.danger, borderRadius: BorderRadius.circular(6)),
            alignment: Alignment.center,
            child: _loading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white))
                : const Text('PDF',
                    style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 12)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(widget.msg.fileName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style:
                      TextStyle(color: widget.fg, fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text('$size · ${context.tr('Toucher pour ouvrir')}',
                  style: TextStyle(
                      color: widget.fg?.withValues(alpha: 0.7), fontSize: 12)),
            ]),
          ),
        ]),
      ),
    );
  }
}
