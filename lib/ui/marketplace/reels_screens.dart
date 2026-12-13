// Reels et vidéos : fil vertical plein écran, publication, j'aime,
// commentaires, partage, signalement et boost.

import 'dart:io';

import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/marketplace/market_cloud.dart';
import 'package:caraudit/marketplace/pro_cloud.dart';
import 'package:caraudit/marketplace/reels.dart';
import 'package:caraudit/report/car_report.dart';
import 'package:caraudit/marketplace/social.dart';
import 'package:caraudit/safety/safety_service.dart';
import 'package:caraudit/ui/marketplace/boost_screens.dart';
import 'package:caraudit/ui/marketplace/pro_screens.dart' show goLogin;
import 'dart:typed_data';
import 'package:caraudit/ui/marketplace/market_widgets.dart';
import 'package:caraudit/ui/marketplace/review_screens.dart';
import 'package:caraudit/ui/marketplace/social_screens.dart';
import 'package:caraudit/ui/widgets/ca_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';

String _firstName(String s) {
  final t = s.contains('@') ? s.split('@').first : s.trim();
  return t.isEmpty ? '' : t.split(RegExp(r'\s+')).first;
}

String compactCount(int n) {
  if (n < 1000) return '$n';
  if (n < 1000000) {
    final k = n / 1000;
    return '${k < 10 ? k.toStringAsFixed(1) : k.round()} k';
  }
  return '${(n / 1000000).toStringAsFixed(1)} M';
}

/// Aperçu d'un Reel (image serveur ou dégradé).
class ReelThumb extends ConsumerWidget {
  final Reel reel;
  final BoxFit fit;
  const ReelThumb(this.reel, {super.key, this.fit = BoxFit.cover});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const fallback = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF2A2A2A), Color(0xFF0B0B0B)]),
      ),
      child: Center(
          child:
              Icon(Icons.play_circle_outline, color: Colors.white54, size: 48)),
    );
    if (reel.thumb.isEmpty) return fallback;
    return ref.watch(listingPhotoProvider(reel.thumb)).maybeWhen(
        data: (b) => Image.memory(b, fit: fit, gaplessPlayback: true),
        orElse: () => fallback);
  }
}

// ───────────────────────── Bandeau de l'accueil Marketplace ──────────────

class ReelsStrip extends ConsumerWidget {
  const ReelsStrip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reels = ref.watch(reelsFeedProvider).valueOrNull ?? const <Reel>[];
    final shown = reels.take(12).toList();
    return SizedBox(
      height: 200,
      child: ListView(
        key: const Key('reels-strip'),
        scrollDirection: Axis.horizontal,
        children: [
          _CreateCard(),
          for (final r in shown)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 10),
              child: _ReelCard(
                  reel: r,
                  onTap: () => marketPush(
                      context, ReelsFeedScreen(initialId: r.id, reels: shown))),
            ),
        ],
      ),
    );
  }
}

class _CreateCard extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) => InkWell(
        key: const Key('reel-create'),
        onTap: () => openReelComposer(context, ref),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: 112,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: CaTheme.yellow, width: 2),
            color: CaTheme.yellow.withValues(alpha: .12),
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Container(
              width: 46,
              height: 46,
              decoration: const BoxDecoration(
                  color: CaTheme.yellow, shape: BoxShape.circle),
              child: const Icon(Icons.add, color: CaTheme.ink, size: 28),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(context.tr('Publier un Reel'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
          ]),
        ),
      );
}

class _ReelCard extends StatelessWidget {
  final Reel reel;
  final VoidCallback onTap;
  final double width;
  const _ReelCard({required this.reel, required this.onTap, this.width = 112});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            width: width,
            child: Stack(fit: StackFit.expand, children: [
              ReelThumb(reel),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.transparent, Color(0xCC000000)],
                      stops: [.45, 1]),
                ),
              ),
              if (reel.boosted)
                const PositionedDirectional(
                    top: 8, start: 8, child: SponsoredTag()),
              PositionedDirectional(
                start: 8,
                end: 8,
                bottom: 8,
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(reel.ownerName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700)),
                      Row(children: [
                        const Icon(Icons.favorite,
                            color: Colors.white, size: 13),
                        const SizedBox(width: 3),
                        Text(compactCount(reel.likes),
                            style: const TextStyle(
                                color: Colors.white, fontSize: 12)),
                        const Spacer(),
                        Text(
                            '0:${reel.duration.toString().padLeft(2, '0')}'
                                .replaceFirst(RegExp(r'^0:(\d{3,})'), r'$1'),
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 12)),
                      ]),
                    ]),
              ),
            ]),
          ),
        ),
      );
}

/// Grille de Reels (profil public, mes Reels).
class ReelGrid extends StatelessWidget {
  final List<Reel> reels;
  const ReelGrid(this.reels, {super.key});

  @override
  Widget build(BuildContext context) => GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 6,
        crossAxisSpacing: 6,
        childAspectRatio: 9 / 15,
        children: [
          for (final r in reels)
            _ReelCard(
                reel: r,
                width: double.infinity,
                onTap: () => marketPush(
                    context, ReelsFeedScreen(initialId: r.id, reels: reels))),
        ],
      );
}

// ───────────────────────── Fil plein écran ─────────────────────────

class ReelsFeedScreen extends ConsumerStatefulWidget {
  final String? initialId;
  final List<Reel>? reels; // liste figée (profil, bandeau) ; sinon le fil
  const ReelsFeedScreen({super.key, this.initialId, this.reels});

  @override
  ConsumerState<ReelsFeedScreen> createState() => _ReelsFeedState();
}

class _ReelsFeedState extends ConsumerState<ReelsFeedScreen> {
  late final PageController _pages;
  int _index = 0;
  String _topic = '';

  @override
  void initState() {
    super.initState();
    final l = widget.reels ?? const <Reel>[];
    _index = widget.initialId == null
        ? 0
        : l.indexWhere((r) => r.id == widget.initialId).clamp(0, 1 << 20);
    _pages = PageController(initialPage: _index);
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final feed = ref.watch(reelsFeedProvider).valueOrNull ?? const <Reel>[];
    // Met à jour les compteurs d'une liste figée avec le fil en direct.
    final byId = {for (final r in feed) r.id: r};
    var list = [
      for (final r in widget.reels ?? feed) byId[r.id] ?? r,
    ];
    if (_topic.isNotEmpty) list = list.where((r) => r.topic == _topic).toList();
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(children: [
        if (list.isEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.video_library_outlined,
                    color: Colors.white54, size: 64),
                const SizedBox(height: 12),
                Text(context.tr('Aucun Reel pour le moment. Sois le premier !'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white)),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () => openReelComposer(context, ref),
                  icon: const Icon(Icons.add),
                  label: Text(context.tr('Publier un Reel')),
                ),
              ]),
            ),
          )
        else
          PageView.builder(
            key: const Key('reels-pages'),
            controller: _pages,
            scrollDirection: Axis.vertical,
            itemCount: list.length,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (_, i) => ReelPage(reel: list[i], active: i == _index),
          ),
        SafeArea(
          child: Column(children: [
            Row(children: [
              const BackButton(color: Colors.white),
              Text(context.tr('Reels'),
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800)),
              const Spacer(),
              IconButton(
                tooltip: context.tr('Mes Reels'),
                onPressed: () => marketPush(context, const MyReelsScreen()),
                icon: const Icon(Icons.video_library_outlined,
                    color: Colors.white),
              ),
              IconButton(
                key: const Key('reels-add'),
                tooltip: context.tr('Publier un Reel'),
                onPressed: () => openReelComposer(context, ref),
                icon: const Icon(Icons.add_box_outlined, color: Colors.white),
              ),
            ]),
            if (widget.reels == null)
              SizedBox(
                height: 38,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  children: [
                    for (final e in {'': 'Tout', ...kReelTopics}.entries)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 6),
                        child: ChoiceChip(
                          label: Text(context.tr(e.value)),
                          selected: _topic == e.key,
                          onSelected: (_) => setState(() {
                            _topic = e.key;
                            _index = 0;
                            if (_pages.hasClients) _pages.jumpToPage(0);
                          }),
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                  ],
                ),
              ),
          ]),
        ),
      ]),
    );
  }
}

/// Un Reel plein écran : vidéo + informations + actions.
class ReelPage extends ConsumerWidget {
  final Reel reel;
  final bool active;
  const ReelPage({super.key, required this.reel, required this.active});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(currentMarketUserProvider);
    final liked = me == null
        ? false
        : ref
                .watch(reelLikedProvider((reel: reel.id, uid: me.uid)))
                .valueOrNull ??
            false;
    final mine = me?.uid == reel.ownerUid;
    final admin = ref.watch(isMarketAdminProvider).valueOrNull ?? false;

    Future<void> like() async {
      if (me == null) return goLogin(context);
      try {
        await ref.read(reelsCloudProvider).setLike(reel, me.uid, !liked);
      } catch (_) {}
    }

    return Stack(fit: StackFit.expand, children: [
      ReelVideo(reel: reel, active: active),
      const IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x88000000),
                  Colors.transparent,
                  Colors.transparent,
                  Color(0xCC000000)
                ],
                stops: [
                  0,
                  .18,
                  .55,
                  1
                ]),
          ),
        ),
      ),
      // Actions à droite
      PositionedDirectional(
        end: 8,
        bottom: 90,
        child: Column(children: [
          _Action(
              key: const Key('reel-like'),
              icon: liked ? Icons.favorite : Icons.favorite_border,
              color: liked ? const Color(0xFFFF3B5C) : Colors.white,
              label: compactCount(reel.likes),
              onTap: like),
          _Action(
              key: const Key('reel-comments'),
              icon: Icons.mode_comment_outlined,
              label: compactCount(reel.comments),
              onTap: () => showReelComments(context, reel)),
          _Action(
              icon: Icons.share_outlined,
              label: context.tr('Partager'),
              onTap: () => _share(context, ref)),
          if (mine)
            _Action(
                key: const Key('reel-boost'),
                icon: Icons.bolt,
                color: CaTheme.yellow,
                label: context.tr('Booster'),
                onTap: () => showBoostSheet(context, ref,
                    target: BoostTarget.reel,
                    id: reel.id,
                    title: reel.caption,
                    until: reel.boostUntil)),
          _Action(
              icon: Icons.more_horiz,
              label: '',
              onTap: () => _menu(context, ref, mine: mine, admin: admin)),
        ]),
      ),
      // Auteur et légende en bas
      PositionedDirectional(
        start: 14,
        end: 80,
        bottom: 28,
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (reel.boosted) ...[
                const SponsoredTag(),
                const SizedBox(height: 8),
              ],
              GestureDetector(
                key: const Key('reel-owner'),
                onTap: () => openPublicProfile(
                    context,
                    UserProfile(
                        uid: reel.ownerUid, name: reel.ownerName, code: '')),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  CircleAvatar(
                    radius: 17,
                    backgroundColor: CaTheme.yellow,
                    foregroundColor: CaTheme.ink,
                    child: Text(
                        reel.ownerName.isEmpty
                            ? '?'
                            : reel.ownerName.characters.first.toUpperCase(),
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                  ),
                  const SizedBox(width: 8),
                  Text(reel.ownerName,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w800)),
                ]),
              ),
              if (reel.caption.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(reel.caption,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, height: 1.35)),
              ],
              const SizedBox(height: 8),
              Wrap(spacing: 6, runSpacing: 6, children: [
                _Tag(context.tr(kReelTopics[reel.topic] ?? 'Autre')),
                if (reel.brand.isNotEmpty) _Tag(reel.brand),
                if (reel.wilaya.isNotEmpty) _Tag(reel.wilaya),
              ]),
            ]),
      ),
    ]);
  }

  Future<void> _share(BuildContext context, WidgetRef ref) async {
    final code = ref.read(myProfileProvider).valueOrNull?.code ?? '';
    final text = [
      context.tr(
          'Regarde ce Reel de {n} sur CarAudit365 :', {'n': reel.ownerName}),
      if (reel.caption.isNotEmpty) '« ${reel.caption} »',
      if (code.isNotEmpty) inviteLink(code),
    ].join('\n');
    await const SafetyService().share(text);
  }

  Future<void> _menu(BuildContext context, WidgetRef ref,
      {required bool mine, required bool admin}) async {
    final v = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (!mine)
            ListTile(
              leading: const Icon(Icons.flag_outlined),
              title: Text(c.tr('Signaler ce Reel')),
              onTap: () => Navigator.pop(c, 'report'),
            ),
          if (mine)
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: Text(c.tr('Supprimer ce Reel')),
              onTap: () => Navigator.pop(c, 'remove'),
            ),
          if (admin && !mine)
            ListTile(
              leading: const Icon(Icons.visibility_off_outlined),
              title: Text(c.tr('Masquer (modération)')),
              onTap: () => Navigator.pop(c, 'hide'),
            ),
        ]),
      ),
    );
    if (!context.mounted) return;
    final cloud = ref.read(reelsCloudProvider);
    switch (v) {
      case 'report':
        await reportSeller(context, ref,
            sellerUid: reel.ownerUid,
            subjectId: 'reel_${reel.id}',
            subjectTitle: 'Reel : ${reel.caption}');
      case 'remove':
        await cloud.remove(reel);
        if (context.mounted) Navigator.maybePop(context);
      case 'hide':
        await cloud.hide(reel);
    }
  }
}

class _Tag extends StatelessWidget {
  final String text;
  const _Tag(this.text);
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .18),
            borderRadius: BorderRadius.circular(6)),
        child: Text(text,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600)),
      );
}

class _Action extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _Action(
      {super.key,
      required this.icon,
      required this.label,
      this.color = Colors.white,
      required this.onTap});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 60,
            child: Column(children: [
              Icon(icon, color: color, size: 32, shadows: const [
                Shadow(blurRadius: 8, color: Colors.black54)
              ]),
              if (label.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(label,
                    maxLines: 1,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700)),
              ],
            ]),
          ),
        ),
      );
}

/// Lecteur : aperçu tant que la vidéo n'est pas prête, lecture en boucle
/// quand la page est active, pause au toucher.
class ReelVideo extends ConsumerStatefulWidget {
  final Reel reel;
  final bool active;
  const ReelVideo({super.key, required this.reel, required this.active});

  @override
  ConsumerState<ReelVideo> createState() => _ReelVideoState();
}

class _ReelVideoState extends ConsumerState<ReelVideo> {
  VideoPlayerController? _c;
  bool _paused = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    if (widget.active) _start();
  }

  @override
  void didUpdateWidget(ReelVideo old) {
    super.didUpdateWidget(old);
    if (widget.active && _c == null) _start();
    if (!widget.active && _c != null) _stop();
  }

  Future<void> _start() async {
    try {
      final src =
          await ref.read(reelsCloudProvider).videoSource(widget.reel.video);
      if (!mounted || !widget.active) return;
      final c =
          VideoPlayerController.networkUrl(src.uri, httpHeaders: src.headers);
      _c = c;
      await c.initialize();
      await c.setLooping(true);
      if (!mounted || !widget.active) {
        await c.dispose();
        return;
      }
      await c.play();
      setState(() => _paused = false);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  void _stop() {
    final c = _c;
    _c = null;
    c?.dispose();
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    final ready = c != null && c.value.isInitialized;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (!ready) return;
        setState(() {
          _paused = !_paused;
          _paused ? c.pause() : c.play();
        });
      },
      child: Stack(fit: StackFit.expand, children: [
        ReelThumb(widget.reel),
        if (ready)
          Center(
            child: AspectRatio(
                aspectRatio: c.value.aspectRatio, child: VideoPlayer(c)),
          ),
        if (ready && _paused)
          const Center(
              child: Icon(Icons.play_arrow_rounded,
                  color: Colors.white70, size: 90)),
        if (_failed)
          const Center(
              child: Icon(Icons.play_circle_outline,
                  color: Colors.white70, size: 70)),
        if (ready)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: VideoProgressIndicator(c,
                allowScrubbing: true,
                colors: const VideoProgressColors(
                    playedColor: CaTheme.yellow,
                    backgroundColor: Colors.white24,
                    bufferedColor: Colors.white38)),
          ),
      ]),
    );
  }
}

// ───────────────────────── Commentaires ─────────────────────────

Future<void> showReelComments(BuildContext context, Reel reel) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => ReelCommentsSheet(reel: reel),
    );

class ReelCommentsSheet extends ConsumerStatefulWidget {
  final Reel reel;
  const ReelCommentsSheet({super.key, required this.reel});

  @override
  ConsumerState<ReelCommentsSheet> createState() => _CommentsState();
}

class _CommentsState extends ConsumerState<ReelCommentsSheet> {
  final _text = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final me = ref.read(currentMarketUserProvider);
    if (me == null) return goLogin(context);
    if (_text.text.trim().isEmpty) return;
    setState(() => _busy = true);
    try {
      await ref.read(reelsCloudProvider).addComment(
          widget.reel, me.uid, _firstName(me.displayName), _text.text);
      _text.clear();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(context.tr(
                'Envoi impossible pour le moment. Vérifie ta connexion puis réessaie.'))));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(currentMarketUserProvider)?.uid;
    final list =
        ref.watch(reelCommentsProvider(widget.reel.id)).valueOrNull ?? const [];
    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * .6,
        child: Column(children: [
          Text('${context.tr('Commentaires')} (${list.length})',
              style:
                  const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Expanded(
            child: list.isEmpty
                ? Center(
                    child: Text(
                        context.tr('Aucun commentaire pour l\'instant.'),
                        style: TextStyle(color: context.muted)))
                : ListView(children: [
                    for (final c in list)
                      ListTile(
                        leading: CircleAvatar(
                          backgroundColor: CaTheme.yellow,
                          foregroundColor: CaTheme.ink,
                          child: Text(c.name.isEmpty
                              ? '?'
                              : c.name.characters.first.toUpperCase()),
                        ),
                        title: Text(c.name,
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text(c.text),
                        onTap: () => openPublicProfile(context,
                            UserProfile(uid: c.uid, name: c.name, code: '')),
                        trailing: (c.uid == me || widget.reel.ownerUid == me)
                            ? IconButton(
                                icon: const Icon(Icons.delete_outline),
                                onPressed: () => ref
                                    .read(reelsCloudProvider)
                                    .deleteComment(widget.reel.id, c.id),
                              )
                            : null,
                      ),
                  ]),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
              child: Row(children: [
                Expanded(
                  child: TextField(
                    key: const Key('reel-comment'),
                    controller: _text,
                    maxLength: kReelCommentMax,
                    minLines: 1,
                    maxLines: 3,
                    decoration: InputDecoration(
                        counterText: '',
                        hintText: context.tr('Ajouter un commentaire…'),
                        border: const OutlineInputBorder()),
                  ),
                ),
                IconButton.filled(
                  style: IconButton.styleFrom(
                      backgroundColor: CaTheme.yellow,
                      foregroundColor: CaTheme.ink),
                  onPressed: _busy ? null : _send,
                  icon: const Icon(Icons.send),
                ),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

// ───────────────────────── Publication ─────────────────────────

Future<void> openReelComposer(BuildContext context, WidgetRef ref) async {
  if (ref.read(currentMarketUserProvider) == null) return goLogin(context);
  final src = await showModalBottomSheet<ImageSource>(
    context: context,
    showDragHandle: true,
    builder: (c) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(
          leading: const Icon(Icons.video_library_outlined),
          title: Text(c.tr('Choisir une vidéo de la galerie')),
          onTap: () => Navigator.pop(c, ImageSource.gallery),
        ),
        ListTile(
          leading: const Icon(Icons.videocam_outlined),
          title: Text(
              c.tr('Filmer maintenant ({n} s max.)', {'n': kReelMaxSeconds})),
          onTap: () => Navigator.pop(c, ImageSource.camera),
        ),
      ]),
    ),
  );
  if (src == null || !context.mounted) return;
  final x = await ImagePicker().pickVideo(
      source: src, maxDuration: const Duration(seconds: kReelMaxSeconds));
  if (x == null || !context.mounted) return;
  marketPush(context, ReelComposerScreen(path: x.path));
}

class ReelComposerScreen extends ConsumerStatefulWidget {
  final String path;
  final Duration? demoDuration; // captures d'écran
  final List<int>? demoThumb;
  const ReelComposerScreen(
      {super.key, required this.path, this.demoDuration, this.demoThumb});

  @override
  ConsumerState<ReelComposerScreen> createState() => _ComposerState();
}

class _ComposerState extends ConsumerState<ReelComposerScreen> {
  final _caption = TextEditingController();
  final _brand = TextEditingController();
  String _topic = 'car';
  int _seconds = 0;
  List<int>? _thumb;
  int _size = 0;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (widget.demoDuration != null) {
      setState(() {
        _seconds = widget.demoDuration!.inSeconds;
        _thumb = widget.demoThumb;
        _size = 18 * 1024 * 1024;
      });
      return;
    }
    try {
      _size = await File(widget.path).length();
    } catch (_) {}
    final info = await const SafetyService().videoInfo(widget.path);
    if (!mounted) return;
    setState(() {
      _seconds = ((info?.durationMs ?? 0) / 1000).ceil();
      _thumb = info?.thumb;
      if (_size > 50 * 1024 * 1024) {
        _error = 'Vidéo trop lourde (50 Mo au maximum).';
      } else if (_seconds > kReelMaxSeconds) {
        _error = 'Vidéo trop longue ({n} secondes au maximum).';
      }
    });
  }

  @override
  void dispose() {
    _caption.dispose();
    _brand.dispose();
    super.dispose();
  }

  Future<void> _publish() async {
    final me = ref.read(currentMarketUserProvider);
    if (me == null) return goLogin(context);
    setState(() => _busy = true);
    try {
      final bytes = await File(widget.path).readAsBytes();
      final profile = ref.read(myProfileProvider).valueOrNull;
      final r = await ref.read(reelsCloudProvider).publish(
            uid: me.uid,
            name: profile?.name ?? _firstName(me.displayName),
            video: bytes,
            thumb: _thumb == null ? null : Uint8List.fromList(_thumb!),
            duration: _seconds.clamp(1, kReelMaxSeconds),
            caption: _caption.text,
            topic: _topic,
            brand: _brand.text,
            wilaya: profile?.wilaya ?? '',
          );
      if (!mounted) return;
      final boost = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          icon: const Icon(Icons.check_circle, color: Color(0xFF2E7D32)),
          title: Text(c.tr('Reel publié !')),
          content: Text(c.tr(
              'Booste-le pour qu\'il apparaisse en premier dans le fil (à partir de 200 DA).')),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: Text(c.tr('Plus tard'))),
            FilledButton.icon(
                onPressed: () => Navigator.pop(c, true),
                icon: const Icon(Icons.bolt),
                label: Text(c.tr('Booster'))),
          ],
        ),
      );
      if (!mounted) return;
      if (boost == true) {
        await showBoostSheet(context, ref,
            target: BoostTarget.reel, id: r.id, title: r.caption);
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(context.tr(
                'Envoi impossible pour le moment. Vérifie ta connexion puis réessaie.'))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final mb = (_size / (1024 * 1024)).toStringAsFixed(1);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Nouveau Reel'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Container(
              width: 120,
              height: 200,
              color: Colors.black,
              child: _thumb == null
                  ? const Icon(Icons.movie_outlined,
                      color: Colors.white54, size: 40)
                  : Image.memory(Uint8List.fromList(_thumb!),
                      fit: BoxFit.cover),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(context.tr('Vidéo'),
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text('$_seconds s · $mb Mo',
                  style: CaTheme.mono(size: 14, color: context.muted)),
              const SizedBox(height: 10),
              Text(
                  context.tr(
                      'Format vertical conseillé. {n} secondes et 50 Mo au maximum.',
                      {'n': kReelMaxSeconds}),
                  style: TextStyle(color: context.muted, fontSize: 13)),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(context.tr(_error!, {'n': kReelMaxSeconds}),
                    style: const TextStyle(
                        color: Color(0xFFD32F2F), fontWeight: FontWeight.w700)),
              ],
            ]),
          ),
        ]),
        const SizedBox(height: 18),
        TextField(
          key: const Key('reel-caption'),
          controller: _caption,
          maxLength: kReelCaptionMax,
          maxLines: 3,
          decoration: InputDecoration(
              labelText: context.tr('Légende'),
              hintText: context.tr(
                  'Ex. : vidange de ma Clio 4 en 10 minutes, astuces inside.'),
              border: const OutlineInputBorder()),
        ),
        const SizedBox(height: 6),
        RadarLabel(context.tr('Thème')),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final e in kReelTopics.entries)
            ChoiceChip(
              label: Text(context.tr(e.value)),
              selected: _topic == e.key,
              onSelected: (_) => setState(() => _topic = e.key),
            ),
        ]),
        const SizedBox(height: 14),
        TextField(
          controller: _brand,
          maxLength: 30,
          decoration: InputDecoration(
              counterText: '',
              labelText: context.tr('Marque du véhicule (facultatif)'),
              border: const OutlineInputBorder()),
        ),
        const SizedBox(height: 14),
        Callout(
          level: ReportLevel.unknown,
          title: context.tr('Règles des Reels'),
          body: context.tr(
              'Pas de plaque d\'immatriculation lisible, pas de visage sans accord, pas de numéro de téléphone. Les Reels signalés sont vérifiés par l\'équipe CarAudit365.'),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          key: const Key('reel-publish'),
          onPressed: _busy || _error != null || _seconds == 0 ? null : _publish,
          icon: _busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.upload),
          label: Text(context.tr(_busy ? 'Envoi en cours…' : 'Publier')),
        ),
      ]),
    );
  }
}

// ───────────────────────── Mes Reels ─────────────────────────

class MyReelsScreen extends ConsumerWidget {
  const MyReelsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = (ref.watch(myReelsProvider).valueOrNull ?? const <Reel>[])
        .where((r) => r.status != 'removed')
        .toList();
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Mes Reels'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => openReelComposer(context, ref),
        icon: const Icon(Icons.add),
        label: Text(context.tr('Publier un Reel')),
      ),
      body: list.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                    context.tr(
                        'Partage tes vidéos : ta voiture, une réparation, une astuce, un road trip…'),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: context.muted)),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
              children: [
                  for (final r in list)
                    Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      clipBehavior: Clip.antiAlias,
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Column(children: [
                          Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                GestureDetector(
                                  onTap: () => marketPush(
                                      context,
                                      ReelsFeedScreen(
                                          initialId: r.id, reels: list)),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(10),
                                    child: SizedBox(
                                        width: 72,
                                        height: 120,
                                        child: ReelThumb(r)),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                            r.caption.isEmpty
                                                ? context.tr(
                                                    kReelTopics[r.topic] ??
                                                        'Autre')
                                                : r.caption,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w700)),
                                        const SizedBox(height: 6),
                                        Row(children: [
                                          const Icon(Icons.favorite_border,
                                              size: 16),
                                          const SizedBox(width: 4),
                                          Text(compactCount(r.likes)),
                                          const SizedBox(width: 14),
                                          const Icon(
                                              Icons.mode_comment_outlined,
                                              size: 16),
                                          const SizedBox(width: 4),
                                          Text(compactCount(r.comments)),
                                        ]),
                                        if (r.status == 'hidden') ...[
                                          const SizedBox(height: 6),
                                          Text(
                                              context.tr(
                                                  'Masqué par la modération'),
                                              style: const TextStyle(
                                                  color: Color(0xFFD32F2F),
                                                  fontWeight: FontWeight.w600)),
                                        ],
                                      ]),
                                ),
                              ]),
                          if (r.published) ...[
                            const SizedBox(height: 10),
                            BoostButton(
                                target: BoostTarget.reel,
                                id: r.id,
                                title: r.caption,
                                until: r.boostUntil),
                          ],
                        ]),
                      ),
                    ),
                ]),
    );
  }
}
