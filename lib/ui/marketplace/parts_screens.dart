import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/helpers/dz_plate.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/maintenance/car_catalog_dz.dart';
import 'package:caraudit/maintenance/maintenance_model.dart';
import 'package:caraudit/maintenance/maintenance_repository.dart';
import 'package:caraudit/marketplace/market_models.dart';
import 'package:caraudit/marketplace/market_repository.dart';
import 'package:caraudit/report/car_report.dart';
import 'package:caraudit/report/offers.dart';
import 'package:caraudit/ui/marketplace/market_widgets.dart';
import 'package:caraudit/ui/marketplace/parts_market_screens.dart';
import 'package:caraudit/marketplace/pro_cloud.dart';
import 'package:caraudit/ui/widgets/ca_widgets.dart';
import 'package:caraudit/marketplace/pro_models.dart';
import 'package:caraudit/ui/widgets/responsive.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

IconData partIcon(PartCategory c) => switch (c) {
      PartCategory.spareParts => Icons.settings_outlined,
      PartCategory.oils => Icons.water_drop_outlined,
      PartCategory.consumables => Icons.filter_alt_outlined,
      PartCategory.accessories => Icons.speaker_outlined,
      PartCategory.tyres => Icons.trip_origin,
      PartCategory.tools => Icons.handyman_outlined,
    };

/// Liste des 58 wilayas (« 25 · Constantine »).
List<String> get kWilayaNames => [
      for (final e in DzPlate.wilayas.entries.where((e) => e.key <= 58)) e.value
    ];

String wilayaLabel(String name) {
  final code = DzPlate.wilayas.entries
      .firstWhere((e) => e.value == name, orElse: () => const MapEntry(0, ''))
      .key;
  return code == 0 ? name : '${code.toString().padLeft(2, '0')} · $name';
}

/// Univers 1 : CarAudit365 Parts.
class PartsHomeScreen extends ConsumerWidget {
  const PartsHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(marketRepositoryProvider);
    final ads = sortPartsBoostedFirst(
        ref.watch(allPartAdsProvider).where((a) => a.published).toList());
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Pièces et accessoires'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          TextField(
            readOnly: true,
            onTap: () => marketPush(context, const PartsListScreen()),
            decoration: InputDecoration(
              hintText: context.tr('Pièce, marque ou référence OEM'),
              prefixIcon: const Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 14),
          _VehicleSearchBanner(),
          const MarketSection('Catégories principales'),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: gridRatio(context, .95),
            children: [
              for (final c in PartCategory.values)
                Card(
                  margin: EdgeInsets.zero,
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => marketPush(
                        context,
                        PartsListScreen(
                            initial: PartFilter(category: c), title: c.label)),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: CaTheme.yellow.withOpacity(.2),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(partIcon(c),
                                  color: context.isDark
                                      ? CaTheme.yellow
                                      : CaTheme.ink),
                            ),
                            const Spacer(),
                            Text(context.tr(c.label),
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700, fontSize: 14)),
                            const SizedBox(height: 3),
                            Text(context.tr(c.description),
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    color: context.muted,
                                    fontSize: 12,
                                    height: 1.25)),
                          ]),
                    ),
                  ),
                ),
            ],
          ),
          MarketSection('Annonces de pièces',
              subtitle:
                  'Achat payé sur CarAudit365, livraison à domicile ou stop desk.',
              trailing: TextButton.icon(
                key: const Key('sell-part'),
                onPressed: () => marketPush(context, const SellPartScreen()),
                icon: const Icon(Icons.add, size: 18),
                label: Text(context.tr('Vendre')),
              )),
          if (ads.isEmpty)
            Text(context.tr('Aucune annonce pour le moment.'),
                style: TextStyle(color: context.muted))
          else
            for (final a in ads.take(6)) PartAdTile(a),
          const MarketSection('Boutiques professionnelles',
              subtitle:
                  'Magasins, importateurs, grossistes, fabricants et particuliers.'),
          for (final s in repo.shops)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: _ShopAvatar(s),
                title: Row(children: [
                  Flexible(child: Text(s.name)),
                  if (s.verified) ...[
                    const SizedBox(width: 4),
                    const Icon(Icons.verified,
                        size: 16, color: CaTheme.success),
                  ],
                ]),
                subtitle: Text(
                    '${context.tr(s.kind.label)} · ${s.wilaya} · ★ ${s.rating}'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => marketPush(context, ShopScreen(id: s.id)),
              ),
            ),
          const SizedBox(height: 10),
          Callout(
            level: ReportLevel.unknown,
            title: context.tr('Qui peut vendre ?'),
            body: context.tr(
                'Magasins de pièces de rechange, importateurs et distributeurs, grossistes, fabricants, et vendeurs particuliers selon la catégorie de produits autorisée.'),
          ),
        ],
      ),
    );
  }
}

class _ShopAvatar extends StatelessWidget {
  final PartShop shop;
  const _ShopAvatar(this.shop);

  @override
  Widget build(BuildContext context) => CircleAvatar(
        backgroundColor: CaTheme.yellow,
        foregroundColor: CaTheme.ink,
        child: Text(shop.name.characters.first,
            style: const TextStyle(fontWeight: FontWeight.w800)),
      );
}

/// « Recherche par véhicule » depuis le garage numérique.
class _VehicleSearchBanner extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final garage = ref.watch(myVehiclesProvider).valueOrNull ?? const [];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.isDark ? const Color(0xFF1E1B0B) : CaTheme.yellow,
        borderRadius: BorderRadius.circular(16),
        border: context.isDark
            ? Border.all(color: CaTheme.yellow.withOpacity(.5))
            : null,
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.garage_outlined,
              color: context.isDark ? CaTheme.yellow : CaTheme.ink),
          const SizedBox(width: 8),
          Expanded(
            child: Text(context.tr('Recherche par véhicule'),
                style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                    color: context.isDark ? null : CaTheme.ink)),
          ),
        ]),
        const SizedBox(height: 6),
        Text(
            context.tr(
                'Sélectionne ta voiture dans ton garage CarAudit365 : nous te proposons les pièces compatibles.'),
            style: TextStyle(
                height: 1.35,
                color: context.isDark ? null : CaTheme.ink.withOpacity(.8))),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final v in garage.take(3))
            ActionChip(
              avatar: const Icon(Icons.directions_car, size: 16),
              label: Text('${v.make ?? ''} ${v.model ?? ''}'.trim()),
              onPressed: () => _open(context, v),
            ),
          ActionChip(
            key: const Key('parts-pick-vehicle'),
            avatar: const Icon(Icons.add, size: 16),
            label: Text(context.tr(
                garage.isEmpty ? 'Choisir mon véhicule' : 'Autre véhicule')),
            onPressed: () async {
              final v = await pickVehicle(context);
              if (v != null && context.mounted) _open(context, v);
            },
          ),
        ]),
      ]),
    );
  }

  void _open(BuildContext context, VehicleCard v) => marketPush(
      context,
      PartsListScreen(
          title: '${v.make ?? ''} ${v.model ?? ''}'.trim(),
          initial: PartFilter(
              vehicleMake: v.make,
              vehicleModel: v.model,
              vehicleYear: v.year,
              vehicleEngine: v.engine)));
}

/// Sélection d'un véhicule : marque, modèle, année (catalogue intégré).
Future<VehicleCard?> pickVehicle(BuildContext context) async {
  final make = await pickFrom<String>(
      context, 'Marque du véhicule', kCarCatalog.keys.toList(), (s) => s);
  if (make == null || !context.mounted) return null;
  final models = kCarCatalog[make]?.keys.toList() ?? const <String>[];
  String? model;
  if (models.isNotEmpty) {
    model =
        await pickFrom<String>(context, 'Modèle du véhicule', models, (s) => s);
    if (model == null || !context.mounted) return null;
  }
  final now = DateTime.now().year;
  final year = await pickFrom<int>(
      context, 'Année', [for (var y = now; y >= 1990; y--) y], (y) => '$y');
  return VehicleCard(
      vin: '', make: make, model: model, year: year, createdAt: DateTime.now());
}

/// Liste filtrée de produits.
class PartsListScreen extends ConsumerStatefulWidget {
  final PartFilter initial;
  final String? title;
  const PartsListScreen(
      {super.key, this.initial = const PartFilter(), this.title});

  @override
  ConsumerState<PartsListScreen> createState() => _PartsListState();
}

class _PartsListState extends ConsumerState<PartsListScreen> {
  late PartFilter _f = widget.initial;

  @override
  Widget build(BuildContext context) {
    final repo = ref.watch(marketRepositoryProvider);
    final items = repo.searchParts(_f);
    final vehicle = _f.vehicleMake;
    return Scaffold(
      appBar: AppBar(
          title: Text(context.tr(widget.title ?? 'Pièces et accessoires'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Row(children: [
            Expanded(
              child: TextFormField(
                initialValue: _f.query,
                onChanged: (s) => setState(() => _f = _copy(query: s)),
                decoration: InputDecoration(
                  hintText: context.tr('Pièce, marque ou référence OEM'),
                  prefixIcon: const Icon(Icons.search),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Badge(
              isLabelVisible: _f.activeCount > 0,
              label: Text('${_f.activeCount}'),
              child: IconButton.filledTonal(
                key: const Key('parts-filters'),
                onPressed: () async {
                  final f = await showPartFilters(context, repo, _f);
                  if (f != null) setState(() => _f = f);
                },
                icon: const Icon(Icons.tune),
              ),
            ),
          ]),
          if (vehicle != null) ...[
            const SizedBox(height: 12),
            Callout(
              level: ReportLevel.ok,
              title: context.tr('Pièces compatibles avec {v}', {
                'v': [_f.vehicleMake, _f.vehicleModel, _f.vehicleYear]
                    .whereType<Object>()
                    .join(' ')
              }),
              body: context.tr(
                  'Compatibilité indicative : confirme toujours avec la référence OEM ou la compatibilité constructeur avant l\'achat.'),
            ),
          ],
          const SizedBox(height: 12),
          Text(context.tr('{n} produits', {'n': items.length}),
              style: TextStyle(color: context.muted)),
          const SizedBox(height: 8),
          for (final p in items)
            ProductTile(
                product: p,
                shop: repo.shop(p.shopId),
                onTap: () =>
                    marketPush(context, ProductDetailScreen(id: p.id))),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(context.tr('Aucun produit ne correspond.'),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: context.muted)),
            ),
        ],
      ),
    );
  }

  PartFilter _copy({String? query}) => PartFilter(
        query: query ?? _f.query,
        productBrand: _f.productBrand,
        category: _f.category,
        subCategory: _f.subCategory,
        vehicleMake: _f.vehicleMake,
        vehicleModel: _f.vehicleModel,
        vehicleYear: _f.vehicleYear,
        vehicleEngine: _f.vehicleEngine,
        oemRef: _f.oemRef,
        makerRef: _f.makerRef,
        condition: _f.condition,
        minPrice: _f.minPrice,
        maxPrice: _f.maxPrice,
        wilaya: _f.wilaya,
        inStockOnly: _f.inStockOnly,
      );
}

/// Ligne produit.
class ProductTile extends StatelessWidget {
  final PartProduct product;
  final PartShop? shop;
  final VoidCallback onTap;
  const ProductTile(
      {super.key, required this.product, this.shop, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = product;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: context.surfaceAlt,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(partIcon(p.category),
                  size: 30,
                  color: context.isDark ? CaTheme.yellow : CaTheme.ink),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.tr(p.title),
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(
                        '${p.brand} · ${context.tr(p.condition.label)}'
                        '${p.oemRef == null ? '' : ' · OEM ${p.oemRef}'}',
                        style: TextStyle(color: context.muted, fontSize: 12)),
                    const SizedBox(height: 6),
                    Row(children: [
                      Text(formatDa(p.price),
                          style:
                              CaTheme.mono(size: 14, weight: FontWeight.w700)),
                      const Spacer(),
                      GlowDot(p.inStock ? CaTheme.success : CaTheme.danger,
                          size: 6),
                      const SizedBox(width: 5),
                      Text(context.tr(p.inStock ? 'En stock' : 'Rupture'),
                          style: TextStyle(fontSize: 12, color: context.muted)),
                    ]),
                    if (shop != null)
                      Text('${shop!.name} · ${shop!.wilaya}',
                          style: TextStyle(fontSize: 12, color: context.muted)),
                  ]),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Feuille des filtres de la boutique de pièces.
Future<PartFilter?> showPartFilters(
    BuildContext context, MarketRepository repo, PartFilter f) {
  return showModalBottomSheet<PartFilter>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _PartFilterSheet(repo: repo, initial: f),
  );
}

class _PartFilterSheet extends StatefulWidget {
  final MarketRepository repo;
  final PartFilter initial;
  const _PartFilterSheet({required this.repo, required this.initial});

  @override
  State<_PartFilterSheet> createState() => _PartFilterSheetState();
}

class _PartFilterSheetState extends State<_PartFilterSheet> {
  late String query = widget.initial.query;
  late String? brand = widget.initial.productBrand;
  late PartCategory? cat = widget.initial.category;
  late String? sub = widget.initial.subCategory;
  late String? vMake = widget.initial.vehicleMake;
  late String? vModel = widget.initial.vehicleModel;
  late int? vYear = widget.initial.vehicleYear;
  late String? vEngine = widget.initial.vehicleEngine;
  late String? oem = widget.initial.oemRef;
  late String? maker = widget.initial.makerRef;
  late ItemCondition? cond = widget.initial.condition;
  late int? minP = widget.initial.minPrice;
  late int? maxP = widget.initial.maxPrice;
  late String? wilaya = widget.initial.wilaya;
  late bool stock = widget.initial.inStockOnly;

  @override
  Widget build(BuildContext context) {
    final models = vMake == null
        ? const <String>[]
        : (kCarCatalog[vMake]?.keys.toList() ?? const <String>[]);
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: .9,
      maxChildSize: .95,
      builder: (c, sc) => Column(children: [
        Expanded(
          child: ListView(
            controller: sc,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            children: [
              Text(context.tr('Filtres de recherche'),
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 14),
              FilterPickField(
                  label: 'Marque du produit',
                  value: brand,
                  onClear: () => setState(() => brand = null),
                  onTap: () async {
                    final v = await pickFrom<String>(
                        context,
                        'Marque du produit',
                        widget.repo.productBrands,
                        (s) => s);
                    if (v != null) setState(() => brand = v);
                  }),
              FilterPickField(
                  label: 'Catégorie',
                  value: cat == null ? null : context.tr(cat!.label),
                  onClear: () => setState(() {
                        cat = null;
                        sub = null;
                      }),
                  onTap: () async {
                    final v = await pickFrom<PartCategory>(context, 'Catégorie',
                        PartCategory.values, (c) => context.tr(c.label));
                    if (v != null) {
                      setState(() {
                        cat = v;
                        sub = null;
                      });
                    }
                  }),
              if (cat != null)
                FilterPickField(
                    label: 'Sous-catégorie',
                    value: sub == null ? null : context.tr(sub!),
                    onClear: () => setState(() => sub = null),
                    onTap: () async {
                      final v = await pickFrom<String>(context,
                          'Sous-catégorie', cat!.subCategories, context.tr);
                      if (v != null) setState(() => sub = v);
                    }),
              const SizedBox(height: 6),
              RadarLabel(context.tr('Véhicule compatible')),
              const SizedBox(height: 8),
              FilterPickField(
                  label: 'Marque du véhicule',
                  value: vMake,
                  onClear: () => setState(() {
                        vMake = null;
                        vModel = null;
                      }),
                  onTap: () async {
                    final v = await pickFrom<String>(
                        context,
                        'Marque du véhicule',
                        kCarCatalog.keys.toList(),
                        (s) => s);
                    if (v != null) {
                      setState(() {
                        vMake = v;
                        vModel = null;
                      });
                    }
                  }),
              if (models.isNotEmpty)
                FilterPickField(
                    label: 'Modèle du véhicule',
                    value: vModel,
                    onClear: () => setState(() => vModel = null),
                    onTap: () async {
                      final v = await pickFrom<String>(
                          context, 'Modèle du véhicule', models, (s) => s);
                      if (v != null) setState(() => vModel = v);
                    }),
              Row(children: [
                Expanded(
                  child: FilterPickField(
                      label: 'Année',
                      value: vYear?.toString(),
                      onClear: () => setState(() => vYear = null),
                      onTap: () async {
                        final y = DateTime.now().year;
                        final v = await pickFrom<int>(context, 'Année',
                            [for (var i = y; i >= 1990; i--) i], (i) => '$i');
                        if (v != null) setState(() => vYear = v);
                      }),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: TextFormField(
                      initialValue: vEngine,
                      decoration: InputDecoration(
                          labelText: context.tr('Motorisation'),
                          hintText: '1.5 dCi'),
                      onChanged: (s) =>
                          vEngine = s.trim().isEmpty ? null : s.trim(),
                    ),
                  ),
                ),
              ]),
              const SizedBox(height: 6),
              RadarLabel(context.tr('Références')),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                  child: TextFormField(
                    initialValue: oem,
                    decoration:
                        InputDecoration(labelText: context.tr('Référence OEM')),
                    onChanged: (s) => oem = s.trim().isEmpty ? null : s.trim(),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    initialValue: maker,
                    decoration: InputDecoration(
                        labelText: context.tr('Référence fabricant')),
                    onChanged: (s) =>
                        maker = s.trim().isEmpty ? null : s.trim(),
                  ),
                ),
              ]),
              const SizedBox(height: 14),
              Text(context.tr('État')),
              const SizedBox(height: 6),
              Wrap(spacing: 8, children: [
                for (final c in ItemCondition.values)
                  ChoiceChip(
                    label: Text(context.tr(c.label)),
                    selected: cond == c,
                    onSelected: (s) => setState(() => cond = s ? c : null),
                  ),
              ]),
              const SizedBox(height: 14),
              RangeFields(
                  label: 'Prix (DA)',
                  min: minP,
                  max: maxP,
                  onChanged: (a, b) {
                    minP = a;
                    maxP = b;
                  }),
              FilterPickField(
                  label: 'Localisation du vendeur',
                  value: wilaya == null ? null : wilayaLabel(wilaya!),
                  onClear: () => setState(() => wilaya = null),
                  onTap: () async {
                    final v = await pickFrom<String>(
                        context, 'Wilaya', kWilayaNames, wilayaLabel);
                    if (v != null) setState(() => wilaya = v);
                  }),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(context.tr('Disponible en stock uniquement')),
                value: stock,
                onChanged: (v) => setState(() => stock = v),
              ),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: Row(children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () =>
                      Navigator.of(context).pop(PartFilter(query: query)),
                  child: Text(context.tr('Réinitialiser')),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  key: const Key('parts-apply'),
                  onPressed: () => Navigator.of(context).pop(PartFilter(
                    query: query,
                    productBrand: brand,
                    category: cat,
                    subCategory: sub,
                    vehicleMake: vMake,
                    vehicleModel: vModel,
                    vehicleYear: vYear,
                    vehicleEngine: vEngine,
                    oemRef: oem,
                    makerRef: maker,
                    condition: cond,
                    minPrice: minP,
                    maxPrice: maxP,
                    wilaya: wilaya,
                    inStockOnly: stock,
                  )),
                  child: Text(context.tr('Afficher')),
                ),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}

/// Fiche produit.
class ProductDetailScreen extends ConsumerWidget {
  final String id;
  const ProductDetailScreen({super.key, required this.id});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(marketRepositoryProvider);
    final p = repo.products.firstWhere((e) => e.id == id);
    final s = repo.shop(p.shopId);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr(p.category.label))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Container(
          height: 170,
          decoration: BoxDecoration(
            color: context.surfaceAlt,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(partIcon(p.category),
              size: 72, color: context.isDark ? CaTheme.yellow : CaTheme.ink),
        ),
        const SizedBox(height: 16),
        RadarLabel(p.brand),
        const SizedBox(height: 4),
        Text(context.tr(p.title),
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Row(children: [
          Text(formatDa(p.price),
              style: CaTheme.mono(size: 22, weight: FontWeight.w700)),
          const Spacer(),
          GlowDot(p.inStock ? CaTheme.success : CaTheme.danger),
          const SizedBox(width: 6),
          Text(p.inStock
              ? context.tr('{n} en stock', {'n': p.stock})
              : context.tr('Rupture')),
        ]),
        const SizedBox(height: 12),
        CaCard(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            InfoRow(context.tr('État'), context.tr(p.condition.label)),
            InfoRow(context.tr('Sous-catégorie'), context.tr(p.subCategory)),
            if (p.oemRef != null)
              InfoRow(context.tr('Référence OEM'), p.oemRef!),
            if (p.makerRef != null)
              InfoRow(context.tr('Référence fabricant'), p.makerRef!),
          ]),
        ),
        const MarketSection('Compatibilité'),
        if (p.universal)
          Text(context.tr('Produit universel.'),
              style: TextStyle(color: context.muted))
        else ...[
          for (final f in p.fits)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: BrandLogo(f.make, size: 34),
              title: Text(f.label),
            ),
          const SizedBox(height: 6),
          Callout(
            level: ReportLevel.unknown,
            title: context.tr('Vérifie la référence avant l\'achat'),
            body: context.tr(
                'Compatibilité indicative : confirme toujours avec la référence OEM ou la compatibilité constructeur avant l\'achat.'),
          ),
        ],
        if (p.description.isNotEmpty) ...[
          const MarketSection('Description'),
          Text(context.tr(p.description)),
        ],
        if (s != null) ...[
          const MarketSection('Vendeur'),
          Card(
            child: ListTile(
              leading: _ShopAvatar(s),
              title: Text(s.name),
              subtitle: Text(
                  '${context.tr(s.kind.label)} · ${s.wilaya} · ★ ${s.rating}'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => marketPush(context, ShopScreen(id: s.id)),
            ),
          ),
          const SizedBox(height: 12),
          ContactButtons(
              phone: s.phone,
              whatsapp: s.whatsapp,
              message: context.tr(
                  'Bonjour, je suis intéressé par « {p} » vu sur CarAudit365.',
                  {'p': context.tr(p.title)})),
        ],
      ]),
    );
  }
}

/// Boutique professionnelle : logo, coordonnées, catalogue, stock, avis.
class ShopScreen extends ConsumerWidget {
  final String id;
  const ShopScreen({super.key, required this.id});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(marketRepositoryProvider);
    final s = repo.shop(id)!;
    final items = repo.products.where((p) => p.shopId == id).toList();
    return Scaffold(
      appBar: AppBar(title: Text(s.name)),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Row(children: [
          CircleAvatar(
            radius: 32,
            backgroundColor: CaTheme.yellow,
            foregroundColor: CaTheme.ink,
            child: Text(s.name.characters.first,
                style:
                    const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s.name,
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.w700)),
              Text(context.tr(s.kind.label),
                  style: TextStyle(color: context.muted)),
              if (s.verified)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Row(children: [
                    const Icon(Icons.verified,
                        size: 16, color: CaTheme.success),
                    const SizedBox(width: 4),
                    Text(context.tr('Professionnel vérifié'),
                        style: const TextStyle(
                            color: CaTheme.success,
                            fontWeight: FontWeight.w600)),
                  ]),
                ),
            ]),
          ),
        ]),
        const SizedBox(height: 14),
        Row(children: [
          _Stat('${items.length}', 'Produits'),
          _Stat('${items.fold<int>(0, (a, p) => a + p.stock)}', 'En stock'),
          _Stat('${s.rating}', 'Note / 5'),
        ]),
        const SizedBox(height: 14),
        Text(context.tr(s.about), style: const TextStyle(height: 1.4)),
        const SizedBox(height: 6),
        Row(children: [
          Icon(Icons.place_outlined, size: 16, color: context.muted),
          const SizedBox(width: 4),
          Text('${s.commune}, ${s.wilaya}',
              style: TextStyle(color: context.muted)),
        ]),
        const SizedBox(height: 12),
        ContactButtons(
            phone: s.phone,
            whatsapp: s.whatsapp,
            message: context.tr('Bonjour, je vous contacte via CarAudit365.')),
        const MarketSection('Catalogue'),
        for (final p in items)
          ProductTile(
              product: p,
              onTap: () => marketPush(context, ProductDetailScreen(id: p.id))),
        MarketSection('Avis et évaluations',
            trailing: Text('${s.reviews}',
                style: CaTheme.mono(size: 13, color: context.muted))),
        Row(children: [
          for (var i = 1; i <= 5; i++)
            Icon(i <= s.rating.round() ? Icons.star : Icons.star_border,
                color: CaTheme.yellow),
          const SizedBox(width: 8),
          Text('${s.rating} / 5'),
        ]),
      ]),
    );
  }
}

class _Stat extends StatelessWidget {
  final String value;
  final String label;
  const _Stat(this.value, this.label);

  @override
  Widget build(BuildContext context) => Expanded(
        child: Card(
          margin: const EdgeInsets.symmetric(horizontal: 3),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(children: [
              Text(value,
                  style: CaTheme.mono(size: 20, weight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(context.tr(label),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: context.muted, fontSize: 12)),
            ]),
          ),
        ),
      );
}

/// Compteur réutilisable (showroom).
class MarketStat extends _Stat {
  // ignore: use_key_in_widget_constructors
  const MarketStat(super.value, super.label);
}
