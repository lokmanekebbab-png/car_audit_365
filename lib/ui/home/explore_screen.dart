import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/marketplace/market_models.dart';
import 'package:caraudit/marketplace/market_repository.dart';
import 'package:caraudit/marketplace/pro_cloud.dart';
import 'package:caraudit/marketplace/pro_models.dart';
import 'package:caraudit/marketplace/reels.dart';
import 'package:caraudit/report/offers.dart';
import 'package:caraudit/ui/home/edu_videos.dart';
import 'package:caraudit/ui/home/home_feed_screen.dart';
import 'package:caraudit/ui/marketplace/cars_screens.dart';
import 'package:caraudit/ui/marketplace/market_widgets.dart';
import 'package:caraudit/ui/marketplace/marketplace_screen.dart';
import 'package:caraudit/ui/marketplace/parts_market_screens.dart';
import 'package:caraudit/ui/marketplace/parts_screens.dart';
import 'package:caraudit/ui/marketplace/reels_screens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum ExploreFilter {
  all('Tout'),
  cars('Véhicules'),
  parts('Pièces et accessoires'),
  inspections('Inspections'),
  videos('Vidéos');

  final String label;
  const ExploreFilter(this.label);
}

/// Onglet « Explorer » : recherche + grille de véhicules, inspections et
/// vidéos de la communauté.
class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreState();
}

class _ExploreState extends ConsumerState<ExploreScreen> {
  ExploreFilter _filter = ExploreFilter.all;

  @override
  Widget build(BuildContext context) {
    final now = ref.watch(marketRepositoryProvider).clock();
    final items = ref
        .watch(homeFeedProvider)
        .where((it) => switch (_filter) {
              ExploreFilter.all => true,
              ExploreFilter.cars => it is ListingFeedItem,
              ExploreFilter.inspections =>
                it is ListingFeedItem && it.listing.inspection != null,
              ExploreFilter.videos => it is ReelFeedItem,
              ExploreFilter.parts => false,
            })
        .toList();
    final reels = [
      for (final it in items)
        if (it is ReelFeedItem) it.reel
    ];
    // Pièces et accessoires : annonces publiées + catalogue des boutiques.
    final showParts =
        _filter == ExploreFilter.all || _filter == ExploreFilter.parts;
    final ads = showParts
        ? sortPartsBoostedFirst(
            ref.watch(allPartAdsProvider).where((a) => a.published).toList())
        : const <PartAd>[];
    final products = showParts
        ? ref.watch(marketRepositoryProvider).products
        : const <PartProduct>[];
    // Vidéos éducatives CarAudit365 en tête de « Tout » et « Vidéos ».
    final edu = _filter == ExploreFilter.all || _filter == ExploreFilter.videos;
    final tiles = <Widget>[
      if (edu)
        for (final v in kEduVideos) EduVideoTile(video: v),
      for (final it in items)
        switch (it) {
          ListingFeedItem(:final listing) =>
            _ListingTile(listing: listing, verified: listing.verifiedAt(now)),
          ReelFeedItem(:final reel) => _ReelTile(reel: reel, all: reels),
        },
      for (final a in ads) _PartAdTile(ad: a),
      for (final p in products) _ProductTile(product: p),
    ];
    final cols = MediaQuery.sizeOf(context).width > 600 ? 4 : 3;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(key: const Key('explore-scroll'), slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            sliver: SliverList.list(children: [
              Text(context.tr('Explorer'),
                  style: const TextStyle(
                      fontSize: 26,
                      letterSpacing: -.4,
                      fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: TextField(
                    key: const Key('explore-search'),
                    readOnly: true,
                    onTap: () =>
                        marketPush(context, const MarketSearchScreen()),
                    decoration: InputDecoration(
                      hintText: context.tr('Marque, modèle, ville…'),
                      prefixIcon: const Icon(Icons.search),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  tooltip: context.tr('Filtres'),
                  onPressed: () => marketPush(context, const CarsHomeScreen()),
                  icon: const Icon(Icons.tune),
                ),
              ]),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: [
                  for (final f in ExploreFilter.values)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: ChoiceChip(
                        key: Key('explore-${f.name}'),
                        label: Text(context.tr(f.label),
                            style: _filter == f
                                ? const TextStyle(
                                    color: CaTheme.ink,
                                    fontWeight: FontWeight.w700)
                                : null),
                        selectedColor: CaTheme.yellow,
                        selected: _filter == f,
                        showCheckmark: false,
                        onSelected: (_) => setState(() => _filter = f),
                      ),
                    ),
                ]),
              ),
            ]),
          ),
          if (tiles.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(context.tr('Rien à afficher pour le moment.'),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: context.muted)),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(3, 0, 3, 24),
              sliver: SliverGrid.builder(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: cols,
                    mainAxisSpacing: 3,
                    crossAxisSpacing: 3,
                    childAspectRatio: .8),
                itemCount: tiles.length,
                itemBuilder: (context, i) => ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: tiles[i],
                ),
              ),
            ),
        ]),
      ),
    );
  }
}

Widget _caption(String text, {IconData? icon}) => PositionedDirectional(
      start: 0,
      end: 0,
      bottom: 0,
      child: Container(
        padding: const EdgeInsets.fromLTRB(7, 18, 7, 6),
        decoration: const BoxDecoration(
            gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, Color(0xC0000000)])),
        child: Row(children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: Colors.white),
            const SizedBox(width: 3),
          ],
          Expanded(
            child: Text(text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700)),
          ),
        ]),
      ),
    );

class _ListingTile extends StatelessWidget {
  final CarListing listing;
  final bool verified;
  const _ListingTile({required this.listing, required this.verified});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () => marketPush(context, ListingDetailScreen(id: listing.id)),
        child: LayoutBuilder(
          builder: (context, c) => Stack(fit: StackFit.expand, children: [
            ListingImage(listing, height: c.maxHeight),
            if (verified)
              PositionedDirectional(
                start: 6,
                top: 6,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                      color: CaTheme.yellow,
                      borderRadius: BorderRadius.circular(6)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.verified_user,
                        size: 11, color: CaTheme.ink),
                    const SizedBox(width: 3),
                    Text(context.tr('Vérifié'),
                        style: const TextStyle(
                            color: CaTheme.ink,
                            fontSize: 10,
                            fontWeight: FontWeight.w700)),
                  ]),
                ),
              ),
            _caption(formatDa(listing.price),
                icon: listing.inspection != null
                    ? Icons.fact_check_outlined
                    : null),
          ]),
        ),
      );
}

class _ReelTile extends StatelessWidget {
  final Reel reel;
  final List<Reel> all;
  const _ReelTile({required this.reel, required this.all});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () => marketPush(
            context, ReelsFeedScreen(initialId: reel.id, reels: all)),
        child: Stack(fit: StackFit.expand, children: [
          ReelThumb(reel),
          const PositionedDirectional(
              end: 6,
              top: 6,
              child: Icon(Icons.play_arrow_rounded,
                  color: Colors.white, size: 22)),
          _caption(reel.caption.isNotEmpty ? reel.caption : reel.ownerName,
              icon: Icons.play_circle_outline),
        ]),
      );
}

/// Fond d'une pièce sans photo : icône de sa catégorie.
class _PartIconBox extends StatelessWidget {
  final PartCategory category;
  const _PartIconBox(this.category);

  @override
  Widget build(BuildContext context) => Container(
        color: context.surfaceAlt,
        alignment: Alignment.center,
        child: Icon(partIcon(category),
            size: 40, color: context.isDark ? CaTheme.yellow : CaTheme.ink),
      );
}

class _PartAdTile extends ConsumerWidget {
  final PartAd ad;
  const _PartAdTile({required this.ad});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fallback = _PartIconBox(ad.category);
    return GestureDetector(
      onTap: () => marketPush(context, PartAdScreen(ad: ad)),
      child: Stack(fit: StackFit.expand, children: [
        if (ad.photos.isEmpty)
          fallback
        else
          ref.watch(listingPhotoProvider(ad.photos.first)).maybeWhen(
              data: (b) =>
                  Image.memory(b, fit: BoxFit.cover, gaplessPlayback: true),
              orElse: () => fallback),
        _caption('${formatDa(ad.price)} · ${ad.title}',
            icon: Icons.build_outlined),
      ]),
    );
  }
}

class _ProductTile extends StatelessWidget {
  final PartProduct product;
  const _ProductTile({required this.product});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () => marketPush(context, ProductDetailScreen(id: product.id)),
        child: Stack(fit: StackFit.expand, children: [
          _PartIconBox(product.category),
          PositionedDirectional(
            start: 6,
            top: 6,
            end: 6,
            child: Text(context.tr(product.title),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 11.5, fontWeight: FontWeight.w700)),
          ),
          _caption(formatDa(product.price), icon: Icons.build_outlined),
        ]),
      );
}
