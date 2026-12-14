import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/marketplace/market_models.dart';
import 'package:caraudit/marketplace/market_repository.dart';
import 'package:caraudit/marketplace/market_cloud.dart';
import 'package:caraudit/ui/marketplace/cars_screens.dart';
import 'package:caraudit/ui/marketplace/chat_screens.dart';
import 'package:caraudit/ui/marketplace/market_widgets.dart';
import 'package:caraudit/ui/marketplace/parts_screens.dart';
import 'package:caraudit/ui/marketplace/spaces_screens.dart';
import 'package:caraudit/ui/marketplace/pro_screens.dart';
import 'package:caraudit/ui/marketplace/reels_screens.dart';
import 'package:caraudit/ui/marketplace/stories_screens.dart';
import 'package:caraudit/ui/widgets/ca_widgets.dart';
import 'package:caraudit/ui/widgets/responsive.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Onglet « Marketplace » : pièces et accessoires, vente automobile,
/// showrooms, espaces vendeur et centre de vérification.
class MarketplaceScreen extends StatelessWidget {
  const MarketplaceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: RadarBackdrop(
        child: SafeArea(
          child: ListView(
            key: const Key('market-scroll'),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            children: [
              Row(children: [
                const Expanded(
                    child: FitLine(CaLogoTitle(height: 26))),
                const MessagesIconButton(),
                IconButton(
                  tooltip: context.tr('Mon espace'),
                  onPressed: () => marketPush(context, const MySpaceScreen()),
                  icon: const Icon(Icons.person_outline),
                ),
              ]),
              const SizedBox(height: 18),
              RadarLabel(context.tr('CarAudit365 Marketplace'),
                  color: context.isDark ? CaTheme.yellow : null),
              const SizedBox(height: 6),
              Text(context.tr('Marketplace automobile'),
                  style: const TextStyle(
                      fontSize: 26,
                      height: 1.1,
                      letterSpacing: -.4,
                      fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Text(context.tr('Tout pour votre véhicule. En toute confiance.'),
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Text(
                  context.tr(
                      'Pièces, équipements, accessoires et véhicules vérifiés.'),
                  style: TextStyle(color: context.muted, height: 1.4)),
              const SizedBox(height: 16),
              // « Que recherchez-vous ? »
              TextField(
                key: const Key('market-search'),
                readOnly: true,
                onTap: () => marketPush(context, const MarketSearchScreen()),
                decoration: InputDecoration(
                  hintText: context.tr('Que recherchez-vous ?'),
                  prefixIcon: const Icon(Icons.search),
                ),
              ),
              const SizedBox(height: 16),
              const StoriesBar(),
              MarketSection('Reels et vidéos',
                  subtitle: 'Les vidéos de la communauté',
                  trailing: TextButton(
                    key: const Key('reels-all'),
                    onPressed: () =>
                        marketPush(context, const ReelsFeedScreen()),
                    child: Text(context.tr('Tout voir')),
                  )),
              const ReelsStrip(),
              const MarketSection('Explorer les deux univers'),
              UniverseTile(
                tileKey: const Key('market-parts'),
                icon: Icons.build_outlined,
                tag: 'CarAudit365 Parts',
                title: 'Pièces et accessoires',
                body: 'Pièces, huiles, consommables et équipements.',
                onTap: () => marketPush(context, const PartsHomeScreen()),
              ),
              const SizedBox(height: 4),
              UniverseTile(
                tileKey: const Key('market-cars'),
                icon: Icons.directions_car_filled_outlined,
                tag: 'CarAudit365 Cars',
                title: 'Vente automobile',
                body: 'Véhicules neufs et occasions vérifiés.',
                highlight: true,
                onTap: () => marketPush(context, const CarsHomeScreen()),
              ),
              const SizedBox(height: 4),
              UniverseTile(
                icon: Icons.storefront_outlined,
                tag: 'CarAudit365 Showroom',
                title: 'Showroom automobile',
                body:
                    'Vitrines des concessionnaires, distributeurs et professionnels de l\'automobile.',
                onTap: () => marketPush(context, const ShowroomListScreen()),
              ),
              const SizedBox(height: 14),
              _TrustCard(),
              const MarketSection('Mes espaces'),
              Card(
                child: Column(children: [
                  MarketMenuRow(
                      icon: Icons.person_outline,
                      label: 'Mon espace',
                      onTap: () => marketPush(context, const MySpaceScreen())),
                  const Divider(height: 1),
                  MarketMenuRow(
                      icon: Icons.video_library_outlined,
                      label: 'Mes Reels',
                      onTap: () => marketPush(context, const MyReelsScreen())),
                  const Divider(height: 1),
                  MarketMenuRow(
                      icon: Icons.business_center_outlined,
                      label: 'Espace professionnel',
                      onTap: () => marketPush(context, const ProSpaceScreen())),
                  const Divider(height: 1),
                  MarketMenuRow(
                      icon: Icons.fact_check_outlined,
                      label: 'Centre de vérification',
                      onTap: () => marketPush(
                          context, const VerificationCenterScreen())),
                ]),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                key: const Key('market-sell'),
                onPressed: () => marketPush(context, const SellFlowScreen()),
                icon: const Icon(Icons.add),
                label: Text(context.tr('Vendre mon véhicule')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TrustCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: CaTheme.success.withOpacity(context.isDark ? .12 : .10),
          border: Border.all(color: CaTheme.success.withOpacity(.35)),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.verified_user, color: CaTheme.success, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(context.tr('La confiance CarAudit365'),
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(
                  context.tr(
                      'Les annonces automobiles sont soumises à un processus de vérification avant leur publication.'),
                  style: const TextStyle(height: 1.35)),
              const SizedBox(height: 6),
              InkWell(
                onTap: () =>
                    marketPush(context, const VerificationCenterScreen()),
                child: Text(context.tr('Comment ça marche ?'),
                    style: const TextStyle(
                        color: CaTheme.success, fontWeight: FontWeight.w700)),
              ),
            ]),
          ),
        ]),
      );
}

/// Recherche globale : pièces + véhicules.
class MarketSearchScreen extends ConsumerStatefulWidget {
  final String initialQuery;
  const MarketSearchScreen({super.key, this.initialQuery = ''});

  @override
  ConsumerState<MarketSearchScreen> createState() => _MarketSearchState();
}

class _MarketSearchState extends ConsumerState<MarketSearchScreen> {
  late final _q = TextEditingController(text: widget.initialQuery);

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.watch(marketRepositoryProvider);
    final q = _q.text.trim();
    final parts =
        q.isEmpty ? <PartProduct>[] : repo.searchParts(PartFilter(query: q));
    final cars = q.isEmpty
        ? <CarListing>[]
        : repo.searchCars(CarFilter(query: q),
            from: ref.watch(allListingsProvider));
    final now = repo.clock();
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _q,
          autofocus: widget.initialQuery.isEmpty,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: context.tr('Que recherchez-vous ?'),
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            filled: false,
          ),
        ),
      ),
      body: q.isEmpty
          ? ListView(padding: const EdgeInsets.all(16), children: [
              Text(context.tr('Suggestions'),
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final s in const [
                  'Plaquettes',
                  'Huile 5W-30',
                  'Batterie',
                  'Clio',
                  'Golf',
                  'SUV',
                  'Constantine'
                ])
                  ActionChip(
                    label: Text(context.tr(s)),
                    onPressed: () => setState(() => _q.text = context.tr(s)),
                  ),
              ]),
            ])
          : ListView(padding: const EdgeInsets.all(16), children: [
              MarketSection('Véhicules',
                  trailing: Text('${cars.length}',
                      style: CaTheme.mono(size: 13, color: context.muted))),
              if (cars.isEmpty)
                Text(context.tr('Aucun véhicule vérifié ne correspond.'),
                    style: TextStyle(color: context.muted)),
              for (final l in cars)
                ListingCard(
                    listing: l,
                    now: now,
                    onTap: () =>
                        marketPush(context, ListingDetailScreen(id: l.id))),
              MarketSection('Pièces et accessoires',
                  trailing: Text('${parts.length}',
                      style: CaTheme.mono(size: 13, color: context.muted))),
              if (parts.isEmpty)
                Text(context.tr('Aucun produit ne correspond.'),
                    style: TextStyle(color: context.muted)),
              for (final p in parts)
                ProductTile(
                    product: p,
                    shop: repo.shop(p.shopId),
                    onTap: () =>
                        marketPush(context, ProductDetailScreen(id: p.id))),
            ]),
    );
  }
}
