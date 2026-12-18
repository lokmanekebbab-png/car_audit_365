import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/marketplace/market_cloud.dart';
import 'package:caraudit/marketplace/market_models.dart';
import 'package:caraudit/marketplace/market_repository.dart';
import 'package:caraudit/marketplace/pro_cloud.dart';
import 'package:caraudit/marketplace/reels.dart';
import 'package:caraudit/report/car_report.dart';
import 'package:caraudit/report/offers.dart';
import 'package:caraudit/ui/home/home_side_column.dart';
import 'package:caraudit/ui/main/main_screen.dart';
import 'package:caraudit/ui/marketplace/cars_screens.dart';
import 'package:caraudit/ui/marketplace/chat_screens.dart';
import 'package:caraudit/ui/marketplace/market_widgets.dart';
import 'package:caraudit/ui/marketplace/media_editor.dart';
import 'package:caraudit/ui/marketplace/reels_screens.dart';
import 'package:caraudit/ui/marketplace/social_screens.dart';
import 'package:caraudit/ui/marketplace/spaces_screens.dart';
import 'package:caraudit/ui/marketplace/stories_screens.dart';
import 'package:caraudit/ui/widgets/ca_widgets.dart';
import 'package:caraudit/ui/widgets/responsive.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Un élément du fil d'accueil : une annonce publiée ou un Reel.
sealed class FeedItem {
  DateTime get at;
}

class ListingFeedItem extends FeedItem {
  final CarListing listing;
  ListingFeedItem(this.listing);
  @override
  DateTime get at => listing.createdAt;
}

class ReelFeedItem extends FeedItem {
  final Reel reel;
  ReelFeedItem(this.reel);
  @override
  DateTime get at => reel.createdAt;
}

/// Fil : annonces publiées et Reels, du plus récent au plus ancien.
final homeFeedProvider = Provider<List<FeedItem>>((ref) {
  final listings = ref
      .watch(allListingsProvider)
      .where((l) => l.status.public)
      .map(ListingFeedItem.new);
  final reels = (ref.watch(reelsFeedProvider).valueOrNull ?? const <Reel>[])
      .where((r) => r.status == 'published')
      .map(ReelFeedItem.new);
  return <FeedItem>[...listings, ...reels]
    ..sort((a, b) => b.at.compareTo(a.at));
});

/// « il y a 2 h », « il y a 3 j »…
String feedAgo(BuildContext context, DateTime at, DateTime now) {
  final d = now.difference(at);
  if (d.inMinutes < 1) return context.tr("à l'instant");
  if (d.inHours < 1) return context.tr('il y a {n} min', {'n': d.inMinutes});
  if (d.inDays < 1) return context.tr('il y a {n} h', {'n': d.inHours});
  if (d.inDays < 30) return context.tr('il y a {n} j', {'n': d.inDays});
  return formatDate(at);
}

/// Onglet « Accueil » : stories, puis fil automobile.
class HomeFeedScreen extends ConsumerWidget {
  const HomeFeedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(homeFeedProvider);
    final now = ref.watch(marketRepositoryProvider).clock();
    final feed = ListView.builder(
      key: const Key('home-feed'),
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: items.length + 1,
      itemBuilder: (context, i) {
        if (i == 0) return const _FeedHeader();
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: switch (items[i - 1]) {
              ListingFeedItem(:final listing) =>
                ListingPost(listing: listing, now: now),
              ReelFeedItem(:final reel) => ReelPost(reel: reel, now: now),
            },
          ),
        );
      },
    );
    // Site web sur ordinateur : fil au centre, colonne à droite.
    final side = isWideWeb(context) && MediaQuery.sizeOf(context).width >= 1000;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: side
            ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: feed),
                const SizedBox(width: 36),
                const SizedBox(width: 330, child: HomeSideColumn()),
              ])
            : feed,
      ),
    );
  }
}

class _FeedHeader extends ConsumerWidget {
  const _FeedHeader();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 4, 6),
        child: Row(children: [
          const Expanded(
              child: FitLine(
                  alignment: AlignmentDirectional.centerStart,
                  CaLogoTitle(height: 26))),
          IconButton(
            key: const Key('home-create'),
            tooltip: context.tr('Publier'),
            onPressed: () => showCreateSheet(context, ref),
            icon: const Icon(Icons.add_box_outlined),
          ),
          const MessagesIconButton(),
        ]),
      ),
      const Padding(
        padding: EdgeInsetsDirectional.only(start: 14),
        child: StoriesBar(),
      ),
      Divider(height: 1, color: context.cs.outlineVariant),
      if (ref.watch(homeFeedProvider).isEmpty)
        Padding(
          padding: const EdgeInsets.all(28),
          child: Column(children: [
            Icon(Icons.dynamic_feed_outlined,
                size: 56, color: CaTheme.yellow.withValues(alpha: .9)),
            const SizedBox(height: 10),
            Text(context.tr('Ton fil est vide pour le moment.'),
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(
                context.tr(
                    'Les annonces vérifiées et les vidéos de la communauté apparaîtront ici.'),
                textAlign: TextAlign.center,
                style: TextStyle(color: context.muted)),
          ]),
        ),
    ]);
  }
}

/// Feuille « Publier » : story, Reel ou annonce.
Future<void> showCreateSheet(BuildContext context, WidgetRef ref) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.amp_stories_outlined),
            title: Text(c.tr('Story')),
            subtitle: Text(c.tr('Photo ou texte visible 24 h')),
            onTap: () {
              Navigator.pop(c);
              openStoryComposer(context, ref);
            },
          ),
          ListTile(
            leading: const Icon(Icons.video_library_outlined),
            title: Text(c.tr('Reel')),
            subtitle: Text(c.tr('Vidéo courte de ta voiture')),
            onTap: () {
              Navigator.pop(c);
              openReelComposer(context, ref);
            },
          ),
          ListTile(
            leading: const Icon(Icons.sell_outlined),
            title: Text(c.tr('Annonce')),
            subtitle: Text(c.tr('Vendre mon véhicule')),
            onTap: () {
              Navigator.pop(c);
              marketPush(context, const SellFlowScreen());
            },
          ),
          const SizedBox(height: 8),
        ]),
      ),
    );

/// En-tête d'une publication : avatar, nom, badge, lieu et date.
class _PostHeader extends StatelessWidget {
  final String name;
  final String subtitle;
  final bool verified;
  final VoidCallback? onTap;
  const _PostHeader(
      {required this.name,
      required this.subtitle,
      this.verified = false,
      this.onTap});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
        child: Row(children: [
          Flexible(
            child: MouseRegion(
              cursor:
                  onTap == null ? MouseCursor.defer : SystemMouseCursors.click,
              child: GestureDetector(
                key: Key('post-author-$name'),
                behavior: HitTestBehavior.opaque,
                onTap: onTap,
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Container(
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(
                        color: CaTheme.yellow, shape: BoxShape.circle),
                    child: CircleAvatar(
                      radius: 16,
                      backgroundColor: CaTheme.ink,
                      foregroundColor: CaTheme.yellow,
                      child: Text(
                          name.isEmpty
                              ? '?'
                              : name.characters.first.toUpperCase(),
                          style: const TextStyle(fontWeight: FontWeight.w800)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            Flexible(
                              child: Text(name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700)),
                            ),
                            if (verified) ...[
                              const SizedBox(width: 4),
                              const VerifiedDot(),
                            ],
                          ]),
                          Text(subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: 12, color: context.muted)),
                        ]),
                  ),
                ]),
              ),
            ),
          ),
        ]),
      );
}

/// Petit badge rond jaune « vérifié ».
class VerifiedDot extends StatelessWidget {
  final double size;
  const VerifiedDot({super.key, this.size = 16});

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration:
            const BoxDecoration(color: CaTheme.yellow, shape: BoxShape.circle),
        child: Icon(Icons.verified_user, size: size * .66, color: CaTheme.ink),
      );
}

/// Photo d'une annonce (première photo du vendeur, sinon logo de marque).
class ListingImage extends ConsumerWidget {
  final CarListing listing;
  final double height;
  const ListingImage(this.listing, {super.key, required this.height});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fallback = CarThumb(listing.make, height: height);
    if (listing.photos.isEmpty) return fallback;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: ref.watch(listingPhotoProvider(listing.photos.first)).maybeWhen(
          data: (b) =>
              Image.memory(b, fit: BoxFit.cover, gaplessPlayback: true),
          orElse: () => fallback),
    );
  }
}

/// Publication « annonce » dans le fil, avec bandeau CarAudit365.
class ListingPost extends ConsumerWidget {
  final CarListing listing;
  final DateTime now;
  const ListingPost({super.key, required this.listing, required this.now});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = listing;
    final fav = ref.watch(marketFavoritesProvider).contains(l.id);
    final verified = l.verifiedAt(now);
    final reserves = l.inspection != null && l.inspection!.reserves.isNotEmpty;
    void open() => marketPush(context, ListingDetailScreen(id: l.id));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _PostHeader(
          name: l.sellerName,
          verified: l.sellerVerified,
          onTap: () => openProfileOf(context, ref, l.ownerUid,
              fallback: () => marketPush(
                  context,
                  l.showroomId != null
                      ? ShowroomScreen(id: l.showroomId!)
                      : ListingDetailScreen(id: l.id))),
          subtitle: '${l.wilaya} · ${feedAgo(context, l.createdAt, now)}'),
      GestureDetector(
        onTap: open,
        child: Stack(children: [
          MediaGallery(
              photos: l.photos,
              videos: l.videos,
              height: isWideWeb(context) ? 420 : 300,
              demoPhotos: l.photoCount.clamp(1, 8),
              demoVideos: l.videoCount.clamp(0, 2),
              dotsBottom: 84,
              onTap: open,
              placeholder: CarThumb(l.make, height: 300)),
          PositionedDirectional(
            start: 12,
            end: 12,
            bottom: 12,
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
              decoration: BoxDecoration(
                color: const Color(0xE60A0A0A),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(children: [
                Image.asset('assets/images/logo_emblem.png', height: 24),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                            '${l.title} ${l.year}'
                            '${verified ? ' · ${context.tr('Vérifiée')}' : ''}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w700)),
                        const SizedBox(height: 2),
                        Text.rich(
                            TextSpan(children: [
                              if (verified || reserves)
                                TextSpan(
                                    text: reserves
                                        ? '● ${context.tr('Réserves')}  '
                                        : '● ${context.tr('Inspection OK')}  ',
                                    style: TextStyle(
                                        color: reserves
                                            ? CaTheme.warning
                                            : CaTheme.success)),
                              TextSpan(
                                  text: l.isNew
                                      ? context.tr('Neuf')
                                      : formatKm(l.mileage),
                                  style: const TextStyle(
                                      color: Color(0xFFCCCCCC))),
                            ]),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12)),
                      ]),
                ),
                const SizedBox(width: 8),
                Material(
                  color: CaTheme.yellow,
                  borderRadius: BorderRadius.circular(10),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: open,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 7),
                      child: Text(context.tr('Voir'),
                          style: const TextStyle(
                              color: CaTheme.ink,
                              fontSize: 12,
                              fontWeight: FontWeight.w700)),
                    ),
                  ),
                ),
              ]),
            ),
          ),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 2, 4, 0),
        child: Row(children: [
          IconButton(
            tooltip: context.tr('Favoris'),
            onPressed: () =>
                ref.read(marketFavoritesProvider.notifier).toggle(l.id),
            icon: Icon(fav ? Icons.favorite : Icons.favorite_border,
                color: fav ? CaTheme.danger : null),
          ),
          IconButton(
            tooltip: context.tr('Contacter le vendeur'),
            onPressed: open,
            icon: const Icon(Icons.mode_comment_outlined),
          ),
          const Spacer(),
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 10),
            child: Text(formatDa(l.price),
                style: CaTheme.mono(size: 15, weight: FontWeight.w700)),
          ),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Text.rich(
          TextSpan(children: [
            TextSpan(
                text: '${l.sellerName} ',
                style: const TextStyle(fontWeight: FontWeight.w700)),
            TextSpan(
                text:
                    '${l.title} ${l.version} · ${l.year} · ${context.tr(l.fuel.label)} · ${context.tr(l.gearbox.label)}'),
          ]),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 13.5, height: 1.35),
        ),
      ),
      Divider(height: 1, color: context.cs.outlineVariant),
    ]);
  }
}

/// Publication « Reel » dans le fil.
class ReelPost extends ConsumerWidget {
  final Reel reel;
  final DateTime now;
  const ReelPost({super.key, required this.reel, required this.now});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = reel;
    void open() => marketPush(context, ReelsFeedScreen(initialId: r.id));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _PostHeader(
          name: r.ownerName,
          onTap: () => openProfileOf(context, ref, r.ownerUid),
          subtitle: [
            if (r.wilaya.isNotEmpty) r.wilaya,
            feedAgo(context, r.createdAt, now)
          ].join(' · ')),
      GestureDetector(
        onTap: open,
        child: SizedBox(
          height: 360,
          child: Stack(fit: StackFit.expand, children: [
            ReelThumb(r),
            const Center(
                child: Icon(Icons.play_circle_fill,
                    size: 64, color: Colors.white70)),
            PositionedDirectional(
              start: 12,
              top: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                    color: CaTheme.yellow,
                    borderRadius: BorderRadius.circular(7)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.play_arrow, size: 14, color: CaTheme.ink),
                  const SizedBox(width: 3),
                  Text(
                      'Reel · ${r.duration ~/ 60}:${(r.duration % 60).toString().padLeft(2, '0')}',
                      style: const TextStyle(
                          color: CaTheme.ink,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700)),
                ]),
              ),
            ),
          ]),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 2, 4, 0),
        child: Row(children: [
          IconButton(
              tooltip: context.tr("J'aime"),
              onPressed: open,
              icon: const Icon(Icons.favorite_border)),
          IconButton(
              tooltip: context.tr('Commentaires'),
              onPressed: () => showReelComments(context, r),
              icon: const Icon(Icons.mode_comment_outlined)),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(context.tr("{n} j'aime", {'n': r.likes}),
              style: const TextStyle(fontWeight: FontWeight.w700)),
          if (r.caption.isNotEmpty)
            Text.rich(
              TextSpan(children: [
                TextSpan(
                    text: '${r.ownerName} ',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                TextSpan(text: r.caption),
              ]),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13.5, height: 1.35),
            ),
        ]),
      ),
      Divider(height: 1, color: context.cs.outlineVariant),
    ]);
  }
}

/// Raccourci vers l'onglet Vérifier (utilisé par les écrans du fil).
void goToVerify(BuildContext context) =>
    context.findAncestorStateOfType<MainScreenState>()?.goTo(MainTab.verify);
