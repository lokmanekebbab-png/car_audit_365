// Stories 24 h : barre de bulles, lecteur plein écran, publication.

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/helpers/rear_camera.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/marketplace/market_cloud.dart';
import 'package:caraudit/marketplace/pro_cloud.dart';
import 'package:caraudit/marketplace/social.dart';
import 'package:caraudit/marketplace/stories.dart';
import 'package:caraudit/safety/safety_service.dart';
import 'package:caraudit/ui/marketplace/market_widgets.dart';
import 'package:caraudit/ui/marketplace/pro_screens.dart' show goLogin;
import 'package:caraudit/ui/marketplace/social_screens.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';

String _firstName(String s) {
  final t = s.contains('@') ? s.split('@').first : s.trim();
  return t.isEmpty ? '' : t.split(RegExp(r'\s+')).first;
}

String storyAge(BuildContext context, DateTime t) {
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return context.tr('à l\'instant');
  if (d.inHours < 1) return context.tr('il y a {n} min', {'n': d.inMinutes});
  return context.tr('il y a {n} h', {'n': d.inHours});
}

/// Photo de story : orientation appliquée, 1440 px max, JPEG.
Uint8List? storyJpeg(Uint8List bytes) {
  final d = img.decodeImage(bytes);
  if (d == null) return null;
  var im = img.bakeOrientation(d);
  if (im.width > 1440) im = img.copyResize(im, width: 1440);
  if (im.height > 2560) im = img.copyResize(im, height: 2560);
  return Uint8List.fromList(img.encodeJpg(im, quality: 85));
}

/// Anneau autour d'un avatar : jaune si non vue, gris si vue.
class StoryRing extends StatelessWidget {
  final bool unseen;
  final Widget child;
  final double width;
  const StoryRing(
      {super.key, required this.unseen, required this.child, this.width = 3});

  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.all(width),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: unseen
              ? const SweepGradient(colors: [
                  CaTheme.yellow,
                  Color(0xFFFF8A00),
                  Color(0xFFFF3B5C),
                  CaTheme.yellow
                ])
              : null,
          color: unseen ? null : Colors.grey.shade400,
        ),
        child: Container(
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
              color: Theme.of(context).scaffoldBackgroundColor,
              shape: BoxShape.circle),
          child: child,
        ),
      );
}

// ───────────────────────── Barre des stories ─────────────────────────

class StoriesBar extends ConsumerWidget {
  const StoriesBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(currentMarketUserProvider);
    final mine = ref.watch(myProfileProvider).valueOrNull;
    final groups = ref.watch(storyGroupsProvider);
    final seen = ref.watch(seenStoriesProvider);
    final myGroup = groups.where((g) => g.uid == me?.uid).firstOrNull;
    final others = groups.where((g) => g.uid != me?.uid).toList();
    Widget bubble(
            {required Key key,
            required Widget avatar,
            required String label,
            required VoidCallback onTap,
            Widget? badge}) =>
        Padding(
          padding: const EdgeInsetsDirectional.only(end: 12),
          child: InkWell(
            key: key,
            onTap: onTap,
            borderRadius: BorderRadius.circular(40),
            child: SizedBox(
              width: 74,
              child: Column(children: [
                Stack(clipBehavior: Clip.none, children: [
                  avatar,
                  if (badge != null)
                    Positioned(right: -2, bottom: -2, child: badge),
                ]),
                const SizedBox(height: 5),
                Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 12.5, fontWeight: FontWeight.w600)),
              ]),
            ),
          ),
        );
    return SizedBox(
      height: 104,
      child: ListView(
        key: const Key('stories-bar'),
        scrollDirection: Axis.horizontal,
        children: [
          bubble(
            key: const Key('story-mine'),
            avatar: myGroup == null
                ? StoryRing(
                    unseen: false,
                    width: 0,
                    child: UserAvatar(
                        uid: me?.uid ?? '',
                        name: mine?.name ?? '',
                        radius: 30,
                        avatarKey: mine?.avatar))
                : StoryRing(
                    unseen: true,
                    child: UserAvatar(
                        uid: me!.uid,
                        name: mine?.name ?? '',
                        radius: 30,
                        avatarKey: mine?.avatar)),
            label: context.tr('Ma story'),
            onTap: () => myGroup == null
                ? openStoryComposer(context, ref)
                : openStories(context, [myGroup], 0),
            badge: InkWell(
              key: const Key('story-add'),
              onTap: () => openStoryComposer(context, ref),
              child: Container(
                decoration: BoxDecoration(
                    color: CaTheme.yellow,
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: Theme.of(context).scaffoldBackgroundColor,
                        width: 2)),
                child: const Icon(Icons.add, size: 20, color: CaTheme.ink),
              ),
            ),
          ),
          for (var i = 0; i < others.length; i++)
            bubble(
              key: Key('story-${others[i].uid}'),
              avatar: StoryRing(
                unseen: others[i].stories.any((s) => !seen.contains(s.id)),
                child: UserAvatar(
                    uid: others[i].uid, name: others[i].name, radius: 30),
              ),
              label: others[i].name,
              onTap: () => openStories(context, others, i),
            ),
        ],
      ),
    );
  }
}

void openStories(BuildContext context, List<StoryGroup> groups, int index) =>
    Navigator.of(context).push(PageRouteBuilder(
      opaque: true,
      pageBuilder: (_, __, ___) =>
          StoryViewerScreen(groups: groups, initialGroup: index),
      transitionsBuilder: (_, a, __, child) =>
          FadeTransition(opacity: a, child: child),
    ));

// ───────────────────────── Lecteur ─────────────────────────

class StoryViewerScreen extends StatefulWidget {
  final List<StoryGroup> groups;
  final int initialGroup;
  final bool autoplay; // false : captures d'écran
  const StoryViewerScreen(
      {super.key,
      required this.groups,
      this.initialGroup = 0,
      this.autoplay = true});

  @override
  State<StoryViewerScreen> createState() => _StoryViewerState();
}

class _StoryViewerState extends State<StoryViewerScreen> {
  late final PageController _pages =
      PageController(initialPage: widget.initialGroup);

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _next(int g) {
    if (g + 1 < widget.groups.length) {
      _pages.nextPage(
          duration: const Duration(milliseconds: 280), curve: Curves.easeOut);
    } else {
      Navigator.maybePop(context);
    }
  }

  void _prev(int g) {
    if (g > 0) {
      _pages.previousPage(
          duration: const Duration(milliseconds: 280), curve: Curves.easeOut);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.black,
        body: PageView.builder(
          controller: _pages,
          itemCount: widget.groups.length,
          itemBuilder: (_, g) => _GroupPlayer(
            key: ValueKey(widget.groups[g].uid),
            group: widget.groups[g],
            autoplay: widget.autoplay,
            onDone: () => _next(g),
            onBack: () => _prev(g),
          ),
        ),
      );
}

class _GroupPlayer extends ConsumerStatefulWidget {
  final StoryGroup group;
  final bool autoplay;
  final VoidCallback onDone, onBack;
  const _GroupPlayer(
      {super.key,
      required this.group,
      required this.autoplay,
      required this.onDone,
      required this.onBack});

  @override
  ConsumerState<_GroupPlayer> createState() => _GroupPlayerState();
}

class _GroupPlayerState extends ConsumerState<_GroupPlayer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _timer = AnimationController(vsync: this)
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) _advance();
    });
  int _i = 0;
  VideoPlayerController? _video;
  bool _paused = false;

  List<Story> get _stories => widget.group.stories;

  @override
  void initState() {
    super.initState();
    final seen = ref.read(seenStoriesProvider);
    final first = _stories.indexWhere((s) => !seen.contains(s.id));
    _i = first < 0 ? 0 : first;
    WidgetsBinding.instance.addPostFrameCallback((_) => _show());
  }

  @override
  void dispose() {
    _timer.dispose();
    _video?.dispose();
    super.dispose();
  }

  Future<void> _show() async {
    if (!mounted) return;
    final s = _stories[_i];
    final me = ref.read(currentMarketUserProvider);
    ref.read(seenStoriesProvider.notifier).add(s.id);
    if (me != null) {
      ref
          .read(storiesCloudProvider)
          .markViewed(s, me.uid, _firstName(me.displayName));
    }
    _timer.stop();
    _timer.value = 0;
    _video?.dispose();
    _video = null;
    var seconds = s.type == 'video' ? s.duration : kStoryPhotoSeconds;
    if (s.type == 'video' && widget.autoplay) {
      try {
        final src = await ref.read(storiesCloudProvider).videoSource(s.media);
        final c =
            VideoPlayerController.networkUrl(src.uri, httpHeaders: src.headers);
        await c.initialize();
        if (!mounted || _stories[_i].id != s.id) {
          await c.dispose();
          return;
        }
        _video = c;
        seconds = c.value.duration.inSeconds.clamp(1, kStoryVideoMax);
        await c.play();
      } catch (_) {}
    }
    if (!mounted) return;
    setState(() {});
    _timer.duration = Duration(seconds: seconds);
    if (widget.autoplay && !_paused) _timer.forward(from: 0);
  }

  void _advance() {
    if (_i + 1 < _stories.length) {
      setState(() => _i++);
      _show();
    } else {
      widget.onDone();
    }
  }

  void _back() {
    if (_i > 0) {
      setState(() => _i--);
      _show();
    } else {
      widget.onBack();
    }
  }

  void _pause(bool p) {
    _paused = p;
    if (p) {
      _timer.stop();
      _video?.pause();
    } else if (widget.autoplay) {
      _timer.forward();
      _video?.play();
    }
  }

  Future<void> _ownerMenu(Story s) async {
    _pause(true);
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => _ViewsSheet(story: s),
    );
    if (mounted) _pause(false);
  }

  @override
  Widget build(BuildContext context) {
    final s = _stories[_i];
    final me = ref.watch(currentMarketUserProvider)?.uid;
    final mine = s.ownerUid == me;
    final views =
        mine ? ref.watch(storyViewsProvider(s.id)).valueOrNull?.length ?? 0 : 0;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapUp: (d) {
        final w = MediaQuery.of(context).size.width;
        final rtl = Directionality.of(context) == TextDirection.rtl;
        final left = d.localPosition.dx < w / 3;
        (left != rtl) ? _back() : _advance();
      },
      onLongPressStart: (_) => _pause(true),
      onLongPressEnd: (_) => _pause(false),
      onVerticalDragEnd: (d) {
        if ((d.primaryVelocity ?? 0) > 300) Navigator.maybePop(context);
      },
      child: Stack(fit: StackFit.expand, children: [
        _StoryContent(story: s, video: _video),
        const IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x99000000),
                    Colors.transparent,
                    Colors.transparent,
                    Color(0x88000000)
                  ],
                  stops: [
                    0,
                    .2,
                    .75,
                    1
                  ]),
            ),
          ),
        ),
        SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
              child: Row(children: [
                for (var k = 0; k < _stories.length; k++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(2),
                        child: k == _i
                            ? AnimatedBuilder(
                                animation: _timer,
                                builder: (_, __) => LinearProgressIndicator(
                                    value: widget.autoplay ? _timer.value : .4,
                                    minHeight: 3,
                                    color: Colors.white,
                                    backgroundColor: Colors.white30),
                              )
                            : LinearProgressIndicator(
                                value: k < _i ? 1 : 0,
                                minHeight: 3,
                                color: Colors.white,
                                backgroundColor: Colors.white30),
                      ),
                    ),
                  ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 4, 0),
              child: Row(children: [
                GestureDetector(
                  onTap: () {
                    _pause(true);
                    openPublicProfile(
                        context,
                        UserProfile(
                            uid: s.ownerUid, name: s.ownerName, code: ''));
                  },
                  child: UserAvatar(
                      uid: s.ownerUid, name: s.ownerName, radius: 18),
                ),
                const SizedBox(width: 10),
                Text(mine ? context.tr('Ma story') : s.ownerName,
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 15)),
                const SizedBox(width: 8),
                Text(storyAge(context, s.createdAt),
                    style: const TextStyle(color: Colors.white70)),
                if (s.friendsOnly) ...[
                  const SizedBox(width: 6),
                  const Icon(Icons.group, color: Colors.white70, size: 16),
                ],
                const Spacer(),
                IconButton(
                  onPressed: () => Navigator.maybePop(context),
                  icon: const Icon(Icons.close, color: Colors.white),
                ),
              ]),
            ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: mine
                  ? Row(children: [
                      TextButton.icon(
                        key: const Key('story-views'),
                        onPressed: () => _ownerMenu(s),
                        icon: const Icon(Icons.visibility_outlined,
                            color: Colors.white),
                        label: Text(context.tr('{n} vue(s)', {'n': views}),
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700)),
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: context.tr('Supprimer'),
                        onPressed: () async {
                          _pause(true);
                          final ok = await showDialog<bool>(
                            context: context,
                            builder: (c) => AlertDialog(
                              title: Text(c.tr('Supprimer cette story ?')),
                              actions: [
                                TextButton(
                                    onPressed: () => Navigator.pop(c, false),
                                    child: Text(c.tr('Annuler'))),
                                FilledButton(
                                    onPressed: () => Navigator.pop(c, true),
                                    child: Text(c.tr('Supprimer'))),
                              ],
                            ),
                          );
                          if (ok == true) {
                            await ref.read(storiesCloudProvider).delete(s);
                            if (context.mounted) Navigator.maybePop(context);
                          } else {
                            _pause(false);
                          }
                        },
                        icon: const Icon(Icons.delete_outline,
                            color: Colors.white),
                      ),
                    ])
                  : OutlinedButton.icon(
                      key: const Key('story-reply'),
                      style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white70)),
                      onPressed: () {
                        _pause(true);
                        openDirectChat(
                            context,
                            ref,
                            UserProfile(
                                uid: s.ownerUid, name: s.ownerName, code: ''));
                      },
                      icon: const Icon(Icons.send_outlined),
                      label: Text(context.tr('Répondre en privé')),
                    ),
            ),
          ]),
        ),
      ]),
    );
  }
}

class _StoryContent extends ConsumerWidget {
  final Story story;
  final VideoPlayerController? video;
  const _StoryContent({required this.story, this.video});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = story;
    final bg = Color(kStoryBackgrounds[s.bg]);
    if (s.type == 'text') {
      final dark = bg.computeLuminance() < .5;
      return Container(
        color: bg,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(32),
        child: Text(s.text,
            textAlign: TextAlign.center,
            style: TextStyle(
                color: dark ? Colors.white : CaTheme.ink,
                fontSize: 30,
                height: 1.25,
                fontWeight: FontWeight.w800)),
      );
    }
    final v = video;
    final Widget media = v != null && v.value.isInitialized
        ? Center(
            child: AspectRatio(
                aspectRatio: v.value.aspectRatio, child: VideoPlayer(v)))
        : (s.type == 'photo'
            ? ref.watch(listingPhotoProvider(s.media)).maybeWhen(
                data: (b) => Image.memory(b,
                    fit: BoxFit.contain,
                    width: double.infinity,
                    height: double.infinity,
                    gaplessPlayback: true),
                orElse: () => const Center(
                    child: CircularProgressIndicator(color: Colors.white)))
            : const Center(
                child: CircularProgressIndicator(color: Colors.white)));
    return Stack(fit: StackFit.expand, children: [
      media,
      if (s.text.isNotEmpty)
        Align(
          alignment: const Alignment(0, .55),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 24),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
                color: bg.withValues(alpha: .85),
                borderRadius: BorderRadius.circular(12)),
            child: Text(s.text,
                textAlign: TextAlign.center,
                style: TextStyle(
                    color:
                        bg.computeLuminance() < .5 ? Colors.white : CaTheme.ink,
                    fontSize: 19,
                    fontWeight: FontWeight.w700)),
          ),
        ),
    ]);
  }
}

class _ViewsSheet extends ConsumerWidget {
  final Story story;
  const _ViewsSheet({required this.story});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list =
        ref.watch(storyViewsProvider(story.id)).valueOrNull ?? const [];
    return SizedBox(
      height: MediaQuery.of(context).size.height * .55,
      child: Column(children: [
        Text(context.tr('Vue par {n} personne(s)', {'n': list.length}),
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        Expanded(
          child: list.isEmpty
              ? Center(
                  child: Text(
                      context.tr('Personne n\'a encore vu cette story.'),
                      style: TextStyle(color: context.muted)))
              : ListView(children: [
                  for (final v in list)
                    ListTile(
                      leading: UserAvatar(uid: v.uid, name: v.name),
                      title: Text(v.name,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(storyAge(context, v.at)),
                      onTap: () => openPublicProfile(context,
                          UserProfile(uid: v.uid, name: v.name, code: '')),
                    ),
                ]),
        ),
      ]),
    );
  }
}

// ───────────────────────── Publication ─────────────────────────

Future<void> openStoryComposer(BuildContext context, WidgetRef ref) async {
  if (ref.read(currentMarketUserProvider) == null) return goLogin(context);
  final choice = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (c) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(
          leading: const Icon(Icons.photo_camera_outlined),
          title: Text(c.tr('Prendre une photo')),
          onTap: () => Navigator.pop(c, 'camera'),
        ),
        ListTile(
          leading: const Icon(Icons.photo_library_outlined),
          title: Text(c.tr('Photo de la galerie')),
          onTap: () => Navigator.pop(c, 'gallery'),
        ),
        ListTile(
          leading: const Icon(Icons.videocam_outlined),
          title: Text(c.tr('Vidéo ({n} s max.)', {'n': kStoryVideoMax})),
          onTap: () => Navigator.pop(c, 'video'),
        ),
        ListTile(
          leading: const Icon(Icons.text_fields),
          title: Text(c.tr('Texte')),
          onTap: () => Navigator.pop(c, 'text'),
        ),
      ]),
    ),
  );
  if (choice == null || !context.mounted) return;
  if (choice == 'text') {
    marketPush(context, const StoryComposerScreen(type: 'text'));
    return;
  }
  if (choice == 'video') {
    final x = await ImagePicker().pickVideo(
        source: ImageSource.gallery,
        maxDuration: const Duration(seconds: kStoryVideoMax));
    if (x == null || !context.mounted) return;
    marketPush(context, StoryComposerScreen(type: 'video', path: x.path));
    return;
  }
  final x = await RearCamera.pick(
      source: choice == 'camera' ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 1440,
      imageQuality: 85);
  if (x == null || !context.mounted) return;
  final bytes = await x.readAsBytes();
  if (!context.mounted) return;
  marketPush(context, StoryComposerScreen(type: 'photo', photo: bytes));
}

class StoryComposerScreen extends ConsumerStatefulWidget {
  final String type; // photo | video | text
  final Uint8List? photo;
  final String? path; // vidéo
  final Uint8List? demoThumb; // captures d'écran (vidéo)
  const StoryComposerScreen(
      {super.key, required this.type, this.photo, this.path, this.demoThumb});

  @override
  ConsumerState<StoryComposerScreen> createState() => _StoryComposerState();
}

class _StoryComposerState extends ConsumerState<StoryComposerScreen> {
  final _text = TextEditingController();
  int _bg = 0;
  bool _friends = false;
  bool _busy = false;
  int _seconds = kStoryPhotoSeconds;
  Uint8List? _thumb;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.type == 'text') _bg = 1;
    if (widget.type == 'video') _loadVideo();
  }

  Future<void> _loadVideo() async {
    if (widget.demoThumb != null) {
      setState(() {
        _thumb = widget.demoThumb;
        _seconds = 18;
      });
      return;
    }
    final p = widget.path;
    if (p == null) return;
    final size = await File(p).length();
    final info = await const SafetyService().videoInfo(p);
    if (!mounted) return;
    setState(() {
      _thumb = info?.thumb;
      _seconds = ((info?.durationMs ?? 0) / 1000).ceil();
      if (size > 50 * 1024 * 1024) {
        _error = 'Vidéo trop lourde (50 Mo au maximum).';
      } else if (_seconds > kStoryVideoMax + 1) {
        _error = 'Vidéo trop longue ({n} secondes au maximum).';
      }
    });
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _publish() async {
    final me = ref.read(currentMarketUserProvider);
    if (me == null) return goLogin(context);
    if (widget.type == 'text' && _text.text.trim().isEmpty) return;
    setState(() => _busy = true);
    try {
      Uint8List? media;
      if (widget.type == 'photo') {
        media = await compute(storyJpeg, widget.photo!);
        if (media == null) throw StateError('bad_image');
      } else if (widget.type == 'video') {
        media = await File(widget.path!).readAsBytes();
      }
      final profile = ref.read(myProfileProvider).valueOrNull;
      await ref.read(storiesCloudProvider).publish(
            uid: me.uid,
            name: profile?.name ?? _firstName(me.displayName),
            type: widget.type,
            media: media,
            duration: widget.type == 'video'
                ? _seconds.clamp(1, kStoryVideoMax)
                : kStoryPhotoSeconds,
            text: _text.text.trim(),
            bg: _bg,
            friends: _friends ? ref.read(myFriendUidsProvider) : null,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content:
              Text(context.tr('Story publiée : visible pendant 24 heures.'))));
      Navigator.pop(context);
    } catch (_) {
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
    final bg = Color(kStoryBackgrounds[_bg]);
    final dark = bg.computeLuminance() < .5;
    final textStyle = TextStyle(
        color: dark ? Colors.white : CaTheme.ink,
        fontSize: widget.type == 'text' ? 28 : 19,
        fontWeight: FontWeight.w800);
    final field = TextField(
      key: const Key('story-text'),
      controller: _text,
      maxLength: kStoryTextMax,
      maxLines: null,
      textAlign: TextAlign.center,
      style: textStyle,
      cursorColor: textStyle.color,
      decoration: InputDecoration(
        counterText: '',
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        filled: false,
        hintText: context.tr(widget.type == 'text'
            ? 'Écris quelque chose…'
            : 'Ajouter un texte (facultatif)'),
        hintStyle:
            textStyle.copyWith(color: textStyle.color!.withValues(alpha: .6)),
      ),
    );
    final Widget preview = switch (widget.type) {
      'text' => Container(
          color: bg,
          alignment: Alignment.center,
          padding: const EdgeInsets.all(28),
          child: field),
      _ => Stack(fit: StackFit.expand, children: [
          Container(color: Colors.black),
          if (widget.type == 'photo' && widget.photo != null)
            Image.memory(widget.photo!, fit: BoxFit.contain),
          if (widget.type == 'video' && _thumb != null)
            Image.memory(_thumb!, fit: BoxFit.contain),
          if (widget.type == 'video')
            const Center(
                child: Icon(Icons.play_circle_outline,
                    color: Colors.white70, size: 64)),
          Align(
            alignment: const Alignment(0, .55),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 24),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                  color: bg.withValues(alpha: .85),
                  borderRadius: BorderRadius.circular(12)),
              child: field,
            ),
          ),
        ]),
    };
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(context.tr('Nouvelle story'),
            style: const TextStyle(color: Colors.white)),
      ),
      body: Column(children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: ClipRRect(
                borderRadius: BorderRadius.circular(18), child: preview),
          ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(context.tr(_error!, {'n': kStoryVideoMax}),
                style: const TextStyle(
                    color: Color(0xFFFF6B6B), fontWeight: FontWeight.w700)),
          ),
        SizedBox(
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            children: [
              for (var k = 0; k < kStoryBackgrounds.length; k++)
                GestureDetector(
                  onTap: () => setState(() => _bg = k),
                  child: Container(
                    width: 34,
                    height: 34,
                    margin: const EdgeInsetsDirectional.only(end: 10),
                    decoration: BoxDecoration(
                      color: Color(kStoryBackgrounds[k]),
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: _bg == k ? Colors.white : Colors.white24,
                          width: _bg == k ? 3 : 1.5),
                    ),
                  ),
                ),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Row(children: [
              Expanded(
                child: SegmentedButton<bool>(
                  key: const Key('story-audience'),
                  style: SegmentedButton.styleFrom(
                      foregroundColor: Colors.white,
                      backgroundColor: Colors.transparent,
                      textStyle: Theme.of(context)
                          .textTheme
                          .labelLarge
                          ?.copyWith(
                              fontSize: 12.5, fontWeight: FontWeight.w600),
                      visualDensity: VisualDensity.compact,
                      selectedForegroundColor: CaTheme.ink,
                      selectedBackgroundColor: CaTheme.yellow,
                      side: const BorderSide(color: Colors.white38)),
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(
                        value: false,
                        icon: const Icon(Icons.public, size: 18),
                        label: Text(context.tr('Tout le monde'))),
                    ButtonSegment(
                        value: true,
                        icon: const Icon(Icons.group, size: 18),
                        label: Text(context.tr('Amis'))),
                  ],
                  selected: {_friends},
                  onSelectionChanged: (v) => setState(() => _friends = v.first),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 110,
                child: FilledButton(
                  key: const Key('story-publish'),
                  onPressed: _busy || _error != null ? null : _publish,
                  child: _busy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : Text(context.tr('Publier')),
                ),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}
