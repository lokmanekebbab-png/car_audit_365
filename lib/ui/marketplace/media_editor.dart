import 'dart:typed_data';

import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/marketplace/pro_cloud.dart';
import 'package:caraudit/safety/safety_service.dart';
import 'package:caraudit/ui/marketplace/pro_screens.dart';
import 'package:caraudit/ui/widgets/media_carousel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

const kListingVideoMax = 50 * 1024 * 1024;

/// Une photo ou une vidéo d'annonce : déjà en ligne (key) ou nouvelle (bytes).
class ListingMedia {
  final String? key;
  final Uint8List? bytes;
  final bool video;
  const ListingMedia({this.key, this.bytes, this.video = false});
}

/// Photos et vidéos en cours de modification (ajout, remplacement,
/// suppression, couverture).
class MediaDraft extends ChangeNotifier {
  final int maxPhotos;
  final int maxVideos;
  final List<ListingMedia> photos;
  final List<ListingMedia> videos;
  final List<String> removed = [];

  MediaDraft(
      {List<String> photos = const [],
      List<String> videos = const [],
      this.maxPhotos = 6,
      this.maxVideos = 3})
      : photos = [for (final k in photos) ListingMedia(key: k)],
        videos = [for (final k in videos) ListingMedia(key: k, video: true)];

  bool get changed =>
      removed.isNotEmpty ||
      photos.any((p) => p.bytes != null) ||
      videos.any((p) => p.bytes != null);

  List<ListingMedia> _list(bool video) => video ? videos : photos;

  void add(ListingMedia m) {
    _list(m.video).add(m);
    notifyListeners();
  }

  void replace(ListingMedia old, ListingMedia m) {
    final l = _list(old.video);
    final i = l.indexOf(old);
    if (i < 0) return;
    if (old.key != null) removed.add(old.key!);
    l[i] = m;
    notifyListeners();
  }

  void remove(ListingMedia m) {
    _list(m.video).remove(m);
    if (m.key != null) removed.add(m.key!);
    notifyListeners();
  }

  void makeCover(ListingMedia m) {
    photos
      ..remove(m)
      ..insert(0, m);
    notifyListeners();
  }

  /// Envoie les nouveaux fichiers, supprime les anciens, renvoie les clés.
  Future<(List<String>, List<String>)> upload(ProCloud cloud) async {
    Future<List<String>> keys(List<ListingMedia> l) async => [
          for (final m in l)
            m.key ??
                await (m.video
                    ? cloud.uploadListingVideo(m.bytes!)
                    : cloud.uploadListingPhoto(m.bytes!))
        ];
    final p = await keys(photos);
    final v = await keys(videos);
    return (p, v);
  }

  Future<void> purgeRemoved(ProCloud cloud) async {
    for (final k in removed) {
      await cloud.deleteListingMedia(k);
    }
    removed.clear();
  }
}

Future<ListingMedia?> pickMediaItem(BuildContext context,
    {required bool video}) async {
  if (!video) {
    final f = await pickPhoto(context);
    if (f == null) return null;
    return ListingMedia(bytes: await compressPhoto(f));
  }
  final src = await showModalBottomSheet<ImageSource>(
    context: context,
    showDragHandle: true,
    builder: (c) => SafeArea(
      child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(
            leading: const Icon(Icons.videocam_outlined),
            title: Text(c.tr('Filmer une vidéo')),
            onTap: () => Navigator.pop(c, ImageSource.camera)),
        ListTile(
            leading: const Icon(Icons.video_library_outlined),
            title: Text(c.tr('Choisir dans la galerie')),
            onTap: () => Navigator.pop(c, ImageSource.gallery)),
      ])),
    ),
  );
  if (src == null) return null;
  final f = await ImagePicker()
      .pickVideo(source: src, maxDuration: const Duration(minutes: 2));
  if (f == null) return null;
  if (await f.length() > kListingVideoMax) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(context.tr('Vidéo trop lourde (50 Mo au maximum).'))));
    }
    return null;
  }
  return ListingMedia(bytes: await f.readAsBytes(), video: true);
}

/// Grille de photos et vidéos modifiable.
class MediaEditor extends StatelessWidget {
  final MediaDraft draft;
  const MediaEditor({super.key, required this.draft});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: draft,
        builder: (context, _) =>
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _section(context, false),
          const SizedBox(height: 14),
          _section(context, true),
        ]),
      );

  Widget _section(BuildContext context, bool video) {
    final items = video ? draft.videos : draft.photos;
    final max = video ? draft.maxVideos : draft.maxPhotos;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(
          context.tr(video ? 'Vidéos ({n}/{m})' : 'Photos ({n}/{m})',
              {'n': items.length, 'm': max}),
          style: const TextStyle(fontWeight: FontWeight.w600)),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final (i, m) in items.indexed)
          _MediaTile(
              item: m,
              cover: !video && i == 0,
              onTap: () => _menu(context, m, cover: !video && i == 0)),
        if (items.length < max)
          InkWell(
            key: Key(video ? 'media-add-video' : 'media-add-photo'),
            borderRadius: BorderRadius.circular(10),
            onTap: () async {
              final m = await pickMediaItem(context, video: video);
              if (m != null) draft.add(m);
            },
            child: Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                  color: context.surfaceAlt,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: context.muted.withOpacity(.4))),
              child: Icon(video
                  ? Icons.video_call_outlined
                  : Icons.add_a_photo_outlined),
            ),
          ),
      ]),
    ]);
  }

  Future<void> _menu(BuildContext context, ListingMedia m,
      {required bool cover}) async {
    final a = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (!m.video && !cover)
            ListTile(
                leading: const Icon(Icons.star_outline),
                title: Text(c.tr('Mettre en photo principale')),
                onTap: () => Navigator.pop(c, 'cover')),
          ListTile(
              leading: const Icon(Icons.swap_horiz),
              title: Text(
                  c.tr(m.video ? 'Remplacer la vidéo' : 'Remplacer la photo')),
              onTap: () => Navigator.pop(c, 'replace')),
          ListTile(
              leading: const Icon(Icons.delete_outline, color: CaTheme.danger),
              title: Text(c.tr('Supprimer'),
                  style: const TextStyle(color: CaTheme.danger)),
              onTap: () => Navigator.pop(c, 'delete')),
        ])),
      ),
    );
    if (!context.mounted) return;
    switch (a) {
      case 'cover':
        draft.makeCover(m);
      case 'delete':
        draft.remove(m);
      case 'replace':
        final n = await pickMediaItem(context, video: m.video);
        if (n != null) draft.replace(m, n);
    }
  }
}

class _MediaTile extends ConsumerWidget {
  final ListingMedia item;
  final bool cover;
  final VoidCallback onTap;
  const _MediaTile(
      {required this.item, required this.cover, required this.onTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Widget inner;
    if (item.video) {
      inner = Container(
        color: Colors.black87,
        child: const Icon(Icons.play_circle_outline,
            color: Colors.white, size: 36),
      );
    } else if (item.bytes != null) {
      inner = Image.memory(item.bytes!, fit: BoxFit.cover);
    } else {
      inner = ref.watch(listingPhotoProvider(item.key!)).maybeWhen(
          data: (b) => Image.memory(b, fit: BoxFit.cover),
          orElse: () => Container(color: context.surfaceAlt));
    }
    return InkWell(
      onTap: onTap,
      child: SizedBox(
        width: 84,
        height: 84,
        child: Stack(fit: StackFit.expand, children: [
          ClipRRect(borderRadius: BorderRadius.circular(10), child: inner),
          if (cover)
            Positioned(
              left: 4,
              bottom: 4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                decoration: BoxDecoration(
                    color: CaTheme.yellow,
                    borderRadius: BorderRadius.circular(6)),
                child: Text(context.tr('Principale'),
                    style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: CaTheme.ink)),
              ),
            ),
          const Positioned(
            right: 4,
            top: 4,
            child: CircleAvatar(
                radius: 11,
                backgroundColor: Colors.black54,
                child: Icon(Icons.edit, size: 13, color: Colors.white)),
          ),
        ]),
      ),
    );
  }
}

/// Écran « Gérer les photos et vidéos » d'une annonce déjà publiée.
class EditMediaScreen extends ConsumerStatefulWidget {
  final String title;
  final List<String> photos;
  final List<String> videos;
  final int maxPhotos;
  final int maxVideos;
  final Future<void> Function(List<String> photos, List<String> videos) save;
  const EditMediaScreen(
      {super.key,
      required this.title,
      required this.photos,
      required this.videos,
      required this.maxPhotos,
      required this.maxVideos,
      required this.save});

  @override
  ConsumerState<EditMediaScreen> createState() => _EditMediaState();
}

class _EditMediaState extends ConsumerState<EditMediaScreen> {
  late final _draft = MediaDraft(
      photos: widget.photos,
      videos: widget.videos,
      maxPhotos: widget.maxPhotos,
      maxVideos: widget.maxVideos);
  bool _saving = false;

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final cloud = ref.read(proCloudProvider);
      final (p, v) = await _draft.upload(cloud);
      await widget.save(p, v);
      await _draft.purgeRemoved(cloud);
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(context.tr(
                'Envoi impossible pour le moment. Vérifie ta connexion puis réessaie.'))));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(context.tr('Photos et vidéos'))),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          Text(widget.title,
              style:
                  const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(
              context.tr(
                  'Touche une photo ou une vidéo pour la remplacer, la supprimer ou la mettre en principale.'),
              style: TextStyle(color: context.muted)),
          const SizedBox(height: 16),
          MediaEditor(draft: _draft),
        ]),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton.icon(
              key: const Key('media-save'),
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.save_outlined),
              label: Text(context.tr('Enregistrer')),
            ),
          ),
        ),
      );
}

/// Galerie d'une annonce : carrousel de photos puis vidéos. Sans média
/// réel (annonce de démonstration), [demoPhotos]/[demoVideos] cases
/// d'illustration ([placeholder]).
class MediaGallery extends ConsumerStatefulWidget {
  final List<String> photos;
  final List<String> videos;
  final double height;
  final Widget placeholder;
  final int demoPhotos;
  final int demoVideos;

  /// Appui sur une case (par défaut : lecture de la vidéo).
  final VoidCallback? onTap;
  final double dotsBottom;
  final bool showBadge;
  const MediaGallery(
      {super.key,
      required this.photos,
      required this.videos,
      this.height = 220,
      required this.placeholder,
      this.demoPhotos = 0,
      this.demoVideos = 0,
      this.onTap,
      this.dotsBottom = 12,
      this.showBadge = true});

  @override
  ConsumerState<MediaGallery> createState() => _MediaGalleryState();
}

class _MediaGalleryState extends ConsumerState<MediaGallery> {
  Future<void> _play(String key) async {
    final m = ScaffoldMessenger.of(context);
    try {
      final b = await ref.read(proCloudProvider).listingPhoto(key);
      await const SafetyService().openMedia(b, 'annonce.mp4', 'video/mp4');
    } catch (_) {
      m.showSnackBar(SnackBar(
          content: Text(context.tr('Vidéo indisponible pour le moment.'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final real = widget.photos.isNotEmpty || widget.videos.isNotEmpty;
    final items = real
        ? [
            for (final p in widget.photos) (p, false),
            for (final v in widget.videos) (v, true),
          ]
        : [
            for (var i = 0; i < widget.demoPhotos; i++) ('', false),
            for (var i = 0; i < widget.demoVideos; i++) ('', true),
          ];
    if (items.isEmpty) {
      return SizedBox(height: widget.height, child: widget.placeholder);
    }
    final nVideos = items.where((e) => e.$2).length;
    return MediaCarousel(
      count: items.length,
      height: widget.height,
      dotsBottom: widget.dotsBottom,
      badge: widget.showBadge
          ? (i) => '${i + 1}/${items.length}'
              '${nVideos > 0 ? ' · $nVideos ${context.tr('vidéos')}' : ''}'
          : null,
      onTap: (i) {
        final (k, video) = items[i];
        if (widget.onTap != null) {
          widget.onTap!();
        } else if (video && k.isNotEmpty) {
          _play(k);
        }
      },
      itemBuilder: (_, i) {
        final (k, video) = items[i];
        if (k.isEmpty) {
          return video
              ? VideoTile(background: widget.placeholder)
              : widget.placeholder;
        }
        if (video) return const VideoTile();
        return ref.watch(listingPhotoProvider(k)).maybeWhen(
            data: (b) => Image.memory(b, fit: BoxFit.cover),
            orElse: () => Container(color: context.surfaceAlt));
      },
    );
  }
}
