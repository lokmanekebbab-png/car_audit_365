import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/maintenance/car_catalog_dz.dart';
import 'package:caraudit/marketplace/market_cloud.dart';
import 'package:caraudit/marketplace/market_models.dart';
import 'package:caraudit/ui/marketplace/chat_screens.dart';
import 'package:caraudit/marketplace/market_repository.dart';
import 'package:caraudit/report/car_report.dart';
import 'package:caraudit/report/offers.dart';
import 'package:caraudit/safety/safety_service.dart';
import 'package:caraudit/ui/marketplace/market_widgets.dart';
import 'package:caraudit/ui/marketplace/media_editor.dart';
import 'package:caraudit/ui/marketplace/review_screens.dart';
import 'package:caraudit/marketplace/pro_cloud.dart';
import 'package:caraudit/ui/marketplace/parts_screens.dart';
import 'package:caraudit/ui/marketplace/spaces_screens.dart';
import 'package:caraudit/ui/widgets/ca_widgets.dart';
import 'package:caraudit/ui/widgets/responsive.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Univers 2 : CarAudit365 Cars, avec son propre menu (4 espaces) et son
/// propre moteur de recherche.
class CarsHomeScreen extends ConsumerStatefulWidget {
  final CarSpace? initialSpace;
  const CarsHomeScreen({super.key, this.initialSpace});

  @override
  ConsumerState<CarsHomeScreen> createState() => _CarsHomeState();
}

class _CarsHomeState extends ConsumerState<CarsHomeScreen> {
  late CarSpace? _space = widget.initialSpace;
  CarFilter _f = const CarFilter();

  @override
  Widget build(BuildContext context) {
    final repo = ref.watch(marketRepositoryProvider);
    final favs = ref.watch(marketFavoritesProvider);
    final now = repo.clock();
    final f = _space == null ? _f : _f.forSpace(_space!);
    final items = _space == CarSpace.showroom
        ? <CarListing>[]
        : repo.searchCars(f, from: ref.watch(allListingsProvider));
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('Vente automobile')),
        actions: [
          IconButton(
            tooltip: context.tr('Mes favoris'),
            icon: const Icon(Icons.favorite_border),
            onPressed: () => marketPush(context, const FavoritesScreen()),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: CaTheme.yellow,
        foregroundColor: CaTheme.ink,
        onPressed: () => marketPush(context, const SellFlowScreen()),
        icon: const Icon(Icons.add),
        label: Text(context.tr('Déposer une annonce')),
      ),
      body: ListView(
        key: const Key('cars-scroll'),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
        children: [
          Row(children: [
            Expanded(
              child: TextField(
                onChanged: (s) => setState(() => _f = _withQuery(s)),
                decoration: InputDecoration(
                  hintText: context.tr('Marque, modèle, wilaya…'),
                  prefixIcon: const Icon(Icons.search),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Badge(
              isLabelVisible: _f.activeCount > 0,
              label: Text('${_f.activeCount}'),
              child: IconButton.filledTonal(
                key: const Key('cars-filters'),
                onPressed: () async {
                  final r = await showCarFilters(context, _f);
                  if (r != null) setState(() => _f = r);
                },
                icon: const Icon(Icons.tune),
              ),
            ),
          ]),
          const SizedBox(height: 14),
          // Menu propre à la vente automobile : les quatre espaces.
          SizedBox(
            height: 112,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final s in CarSpace.values)
                  _SpaceCard(
                    space: s,
                    selected: _space == s,
                    onTap: () =>
                        setState(() => _space = _space == s ? null : s),
                  ),
              ],
            ),
          ),
          if (_space != null) ...[
            const SizedBox(height: 10),
            Text(context.tr(_space!.description),
                style: TextStyle(color: context.muted, height: 1.35)),
          ],
          const SizedBox(height: 10),
          Row(children: [
            const Icon(Icons.verified, size: 16, color: CaTheme.success),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                  context.tr(
                      'Seules les annonces ayant passé la vérification obligatoire sont publiées.'),
                  style: TextStyle(fontSize: 12, color: context.muted)),
            ),
          ]),
          if (_space == CarSpace.showroom) ...[
            const SizedBox(height: 8),
            for (final s in repo.showrooms) ShowroomCard(showroom: s),
          ] else ...[
            MarketSection(
                _space == null ? 'Toutes les annonces' : _space!.label,
                trailing: Text(context.tr('{n} véhicules', {'n': items.length}),
                    style: CaTheme.mono(size: 12, color: context.muted))),
            for (final l in items)
              ListingCard(
                listing: l,
                now: now,
                favorite: favs.contains(l.id),
                onFavorite: () =>
                    ref.read(marketFavoritesProvider.notifier).toggle(l.id),
                onTap: () => marketPush(context, ListingDetailScreen(id: l.id)),
              ),
            if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text(context.tr('Aucun véhicule vérifié ne correspond.'),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: context.muted)),
              ),
          ],
        ],
      ),
    );
  }

  CarFilter _withQuery(String q) => CarFilter(
        query: q,
        isNew: _f.isNew,
        under3Years: _f.under3Years,
        make: _f.make,
        model: _f.model,
        yearMin: _f.yearMin,
        yearMax: _f.yearMax,
        kmMin: _f.kmMin,
        kmMax: _f.kmMax,
        fuel: _f.fuel,
        displacement: _f.displacement,
        gearbox: _f.gearbox,
        body: _f.body,
        powerMin: _f.powerMin,
        priceMin: _f.priceMin,
        priceMax: _f.priceMax,
        wilaya: _f.wilaya,
        seller: _f.seller,
      );
}

IconData spaceIcon(CarSpace s) => switch (s) {
      CarSpace.newCars => Icons.new_releases_outlined,
      CarSpace.used => Icons.directions_car_outlined,
      CarSpace.recent => Icons.timelapse,
      CarSpace.showroom => Icons.storefront_outlined,
    };

class _SpaceCard extends StatelessWidget {
  final CarSpace space;
  final bool selected;
  final VoidCallback onTap;
  const _SpaceCard(
      {required this.space, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final hi = selected;
    final fg = hi ? CaTheme.ink : null;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: Material(
        color: hi
            ? CaTheme.yellow
            : Theme.of(context).cardTheme.color ?? context.cs.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
              color: hi ? CaTheme.yellow : context.cs.outlineVariant),
        ),
        child: InkWell(
          key: Key('space-${space.name}'),
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: SizedBox(
            width: 136,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Text(space.number,
                          style: CaTheme.mono(
                              size: 12,
                              weight: FontWeight.w700,
                              color: fg ?? context.muted)),
                      const Spacer(),
                      Icon(spaceIcon(space), size: 20, color: fg),
                    ]),
                    const Spacer(),
                    Text(context.tr(_short(space)),
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            height: 1.15,
                            color: fg)),
                  ]),
            ),
          ),
        ),
      ),
    );
  }

  static String _short(CarSpace s) => switch (s) {
        CarSpace.newCars => 'Neufs',
        CarSpace.used => 'Occasions',
        CarSpace.recent => 'Moins de 3 ans',
        CarSpace.showroom => 'Showrooms',
      };
}

/// Moteur de recherche automobile : tous les filtres.
Future<CarFilter?> showCarFilters(BuildContext context, CarFilter f) =>
    showModalBottomSheet<CarFilter>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _CarFilterSheet(initial: f),
    );

class _CarFilterSheet extends StatefulWidget {
  final CarFilter initial;
  const _CarFilterSheet({required this.initial});

  @override
  State<_CarFilterSheet> createState() => _CarFilterSheetState();
}

class _CarFilterSheetState extends State<_CarFilterSheet> {
  late bool? isNew = widget.initial.isNew;
  late bool? under3 = widget.initial.under3Years;
  late String? make = widget.initial.make;
  late String? model = widget.initial.model;
  late int? yMin = widget.initial.yearMin, yMax = widget.initial.yearMax;
  late int? kMin = widget.initial.kmMin, kMax = widget.initial.kmMax;
  late Fuel? fuel = widget.initial.fuel;
  late String? cc = widget.initial.displacement;
  late Gearbox? box = widget.initial.gearbox;
  late BodyType? body = widget.initial.body;
  late int? power = widget.initial.powerMin;
  late int? pMin = widget.initial.priceMin, pMax = widget.initial.priceMax;
  late String? wilaya = widget.initial.wilaya;
  late SellerType? seller = widget.initial.seller;

  Widget _chips<T>(String label, List<T> values, T? sel,
          String Function(T) name, void Function(T?) set) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(context.tr(label),
              style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Wrap(spacing: 8, runSpacing: 6, children: [
            for (final v in values)
              ChoiceChip(
                label: Text(context.tr(name(v))),
                selected: sel == v,
                onSelected: (s) => setState(() => set(s ? v : null)),
              ),
          ]),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final models = make == null
        ? const <String>[]
        : (kCarCatalog[make]?.keys.toList() ?? const <String>[]);
    final y = DateTime.now().year;
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: .92,
      maxChildSize: .95,
      builder: (c, sc) => Column(children: [
        Expanded(
          child: ListView(
            controller: sc,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            children: [
              Text(context.tr('Moteur de recherche automobile'),
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 14),
              _chips<bool>('État', const [true, false], isNew,
                  (b) => b ? 'Neuf' : 'Occasion', (v) => isNew = v),
              _chips<bool>(
                  'Catégorie',
                  const [true, false],
                  under3,
                  (b) => b ? 'Moins de 3 ans' : 'Plus de 3 ans',
                  (v) => under3 = v),
              FilterPickField(
                  label: 'Marque',
                  value: make,
                  onClear: () => setState(() {
                        make = null;
                        model = null;
                      }),
                  onTap: () async {
                    final v = await pickFrom<String>(
                        context, 'Marque', kCarCatalog.keys.toList(), (s) => s);
                    if (v != null) {
                      setState(() {
                        make = v;
                        model = null;
                      });
                    }
                  }),
              if (models.isNotEmpty)
                FilterPickField(
                    label: 'Modèle',
                    value: model,
                    onClear: () => setState(() => model = null),
                    onTap: () async {
                      final v = await pickFrom<String>(
                          context, 'Modèle', models, (s) => s);
                      if (v != null) setState(() => model = v);
                    }),
              Row(children: [
                Expanded(
                  child: FilterPickField(
                      label: 'Année min.',
                      value: yMin?.toString(),
                      onClear: () => setState(() => yMin = null),
                      onTap: () async {
                        final v = await pickFrom<int>(context, 'Année',
                            [for (var i = y; i >= 1990; i--) i], (i) => '$i');
                        if (v != null) setState(() => yMin = v);
                      }),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilterPickField(
                      label: 'Année max.',
                      value: yMax?.toString(),
                      onClear: () => setState(() => yMax = null),
                      onTap: () async {
                        final v = await pickFrom<int>(context, 'Année',
                            [for (var i = y; i >= 1990; i--) i], (i) => '$i');
                        if (v != null) setState(() => yMax = v);
                      }),
                ),
              ]),
              RangeFields(
                  label: 'Kilométrage',
                  min: kMin,
                  max: kMax,
                  onChanged: (a, b) {
                    kMin = a;
                    kMax = b;
                  }),
              _chips<Fuel>('Motorisation', Fuel.values, fuel, (f) => f.label,
                  (v) => fuel = v),
              _chips<String>(
                  'Cylindrée',
                  const [
                    '1.0',
                    '1.2',
                    '1.4',
                    '1.5',
                    '1.6',
                    '2.0',
                    '2.5',
                    '3.0'
                  ],
                  cc,
                  (s) => s,
                  (v) => cc = v),
              _chips<Gearbox>(
                  'Boîte', Gearbox.values, box, (g) => g.label, (v) => box = v),
              _chips<BodyType>('Carrosserie', BodyType.values, body,
                  (b) => b.label, (v) => body = v),
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: TextFormField(
                  initialValue: power?.toString(),
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                      labelText: context.tr('Puissance min. (ch)'),
                      helperText: context.tr('1 ch = 0,7355 kW')),
                  onChanged: (s) => power = int.tryParse(s),
                ),
              ),
              RangeFields(
                  label: 'Prix (DA)',
                  min: pMin,
                  max: pMax,
                  onChanged: (a, b) {
                    pMin = a;
                    pMax = b;
                  }),
              FilterPickField(
                  label: 'Wilaya',
                  value: wilaya == null ? null : wilayaLabel(wilaya!),
                  onClear: () => setState(() => wilaya = null),
                  onTap: () async {
                    final v = await pickFrom<String>(
                        context, 'Wilaya', kWilayaNames, wilayaLabel);
                    if (v != null) setState(() => wilaya = v);
                  }),
              _chips<SellerType>('Vendeur', SellerType.values, seller,
                  (s) => s.label, (v) => seller = v),
              Text(context.tr('Vérification'),
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              Row(children: [
                const Icon(Icons.verified, color: CaTheme.success, size: 18),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(context.tr(
                      'Vérifié : seules les annonces vérifiées sont publiées.')),
                ),
              ]),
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
                  onPressed: () => Navigator.of(context).pop(const CarFilter()),
                  child: Text(context.tr('Réinitialiser')),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  key: const Key('cars-apply'),
                  onPressed: () => Navigator.of(context).pop(CarFilter(
                    query: widget.initial.query,
                    isNew: isNew,
                    under3Years: under3,
                    make: make,
                    model: model,
                    yearMin: yMin,
                    yearMax: yMax,
                    kmMin: kMin,
                    kmMax: kMax,
                    fuel: fuel,
                    displacement: cc,
                    gearbox: box,
                    body: body,
                    powerMin: power,
                    priceMin: pMin,
                    priceMax: pMax,
                    wilaya: wilaya,
                    seller: seller,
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

/// Fiche détaillée d'une annonce automobile.
class ListingDetailScreen extends ConsumerStatefulWidget {
  final String id;
  const ListingDetailScreen({super.key, required this.id});

  @override
  ConsumerState<ListingDetailScreen> createState() => _ListingDetailState();
}

class _ListingDetailState extends ConsumerState<ListingDetailScreen> {
  int _photo = 0;

  @override
  Widget build(BuildContext context) {
    final repo = ref.watch(marketRepositoryProvider);
    final found = ref
        .watch(allListingsProvider)
        .where((x) => x.id == widget.id)
        .firstOrNull;
    if (found == null) {
      final loading = ref.watch(cloudListingsProvider).isLoading;
      return Scaffold(
        appBar: AppBar(),
        body: Center(
            child: loading
                ? const CircularProgressIndicator()
                : Text(context.tr('Annonce introuvable ou retirée.'))),
      );
    }
    final l = found;
    final mine = l.ownerUid != null &&
        ref.watch(currentMarketUserProvider)?.uid == l.ownerUid;
    final fav = ref.watch(marketFavoritesProvider).contains(l.id);
    final now = repo.clock();
    final insp = l.inspection;
    final sr = l.showroomId == null ? null : repo.showroom(l.showroomId!);
    final msg = context.tr(
        'Bonjour, je suis intéressé par votre {v} ({p}) vue sur CarAudit365.',
        {'v': '${l.title} ${l.year}', 'p': formatDa(l.price)});
    return Scaffold(
      appBar: AppBar(
        title: Text(l.title),
        actions: [
          IconButton(
            tooltip: context.tr('Favoris'),
            icon: Icon(fav ? Icons.favorite : Icons.favorite_border,
                color: fav ? CaTheme.danger : null),
            onPressed: () =>
                ref.read(marketFavoritesProvider.notifier).toggle(l.id),
          ),
          IconButton(
            tooltip: context.tr('Partager'),
            icon: const Icon(Icons.share_outlined),
            onPressed: () => const SafetyService().share(context.tr(
                '{v} · {p} · Véhicule vérifié CarAudit365',
                {'v': '${l.title} ${l.year}', 'p': formatDa(l.price)})),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
          child: l.ownerUid != null
              ? Row(children: [
                  if (l.phone.isNotEmpty) ...[
                    IconButton.outlined(
                      tooltip: context.tr('Appeler'),
                      onPressed: () => const SafetyService().dial(l.phone),
                      icon: const Icon(Icons.call_outlined),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(child: MessageSellerButton(subject: l.chatSubject)),
                ])
              : ContactButtons(phone: l.phone, whatsapp: l.phone, message: msg),
        ),
      ),
      body: ListView(
        key: const Key('listing-scroll'),
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          // Galerie
          if (l.photos.isNotEmpty || l.videos.isNotEmpty)
            MediaGallery(
                photos: l.photos,
                videos: l.videos,
                placeholder: CarThumb(l.make, height: 220))
          else
            SizedBox(
              height: 220,
              child: Stack(children: [
                PageView.builder(
                  itemCount: l.photoCount.clamp(1, 40),
                  onPageChanged: (i) => setState(() => _photo = i),
                  itemBuilder: (_, i) => CarThumb(l.make, height: 220),
                ),
                PositionedDirectional(
                  end: 12,
                  bottom: 12,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                        color: Colors.black.withOpacity(.6),
                        borderRadius: BorderRadius.circular(8)),
                    child: Text(
                        '${_photo + 1}/${l.photoCount} · ${l.videoCount} ${context.tr('vidéos')}',
                        style: CaTheme.mono(size: 12, color: Colors.white)),
                  ),
                ),
              ]),
            ),
          if (mine)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton.icon(
                key: const Key('listing-edit-media'),
                onPressed: () => marketPush(
                    context,
                    EditMediaScreen(
                        title: '${l.title} ${l.year}',
                        photos: l.photos,
                        videos: l.videos,
                        maxPhotos: 30,
                        maxVideos: 5,
                        save: (p, v) => ref
                            .read(proCloudProvider)
                            .updateCarMedia(l.id, p, v))),
                icon: const Icon(Icons.photo_library_outlined),
                label: Text(context.tr('Gérer les photos et vidéos')),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final b in l.badgesAt(now))
                  ListingBadgeChip(b, dense: false),
              ]),
              const SizedBox(height: 10),
              Text('${l.title} ${l.version}',
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(formatDa(l.price),
                  style: CaTheme.mono(size: 24, weight: FontWeight.w700)),
              Text(context.tr('Prix demandé'),
                  style: TextStyle(color: context.muted, fontSize: 12)),
              const SizedBox(height: 10),
              Row(children: [
                Icon(Icons.place_outlined, size: 16, color: context.muted),
                const SizedBox(width: 4),
                Text(
                    [l.commune, l.wilaya]
                        .where((s) => s.isNotEmpty)
                        .toSet()
                        .join(', '),
                    style: TextStyle(color: context.muted)),
              ]),
              const MarketSection('Identification'),
              CaCard(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      InfoRow(context.tr('Marque'), l.make),
                      InfoRow(context.tr('Modèle'), l.model),
                      if (l.version.isNotEmpty)
                        InfoRow(context.tr('Version'), l.version),
                      InfoRow(context.tr('VIN (partiellement masqué)'),
                          l.maskedVin),
                    ]),
              ),
              const MarketSection('Caractéristiques'),
              GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: gridRatio(context, 1.25),
                mainAxisSpacing: 6,
                crossAxisSpacing: 6,
                children: [
                  _Spec(Icons.calendar_today_outlined, '${l.year}', 'Année'),
                  _Spec(Icons.speed, formatKm(l.mileage), 'Kilométrage'),
                  _Spec(Icons.local_gas_station_outlined,
                      context.tr(l.fuel.label), 'Moteur'),
                  _Spec(Icons.settings_outlined, context.tr(l.gearbox.label),
                      'Boîte'),
                  _Spec(Icons.directions_car_outlined, context.tr(l.body.label),
                      'Carrosserie'),
                  _Spec(Icons.bolt, '${l.powerHp} ch · ${l.powerKw} kW',
                      'Puissance'),
                ],
              ),
              const MarketSection('État'),
              Text(context.tr(l.condition)),
              if (insp != null && insp.reserves.isNotEmpty) ...[
                const SizedBox(height: 10),
                Callout(
                  level: ReportLevel.warning,
                  title: context.tr('Réserves constatées'),
                  body:
                      insp.reserves.map((r) => '• ${context.tr(r)}').join('\n'),
                ),
              ],
              const MarketSection('Inspection CarAudit365'),
              if (insp == null)
                Callout(
                    level: ReportLevel.unknown,
                    title: context.tr('Inspection non réalisée'))
              else
                _InspectionCard(report: insp, now: now, listing: l),
              const MarketSection('Historique'),
              if (l.history.isEmpty)
                Text(context.tr('Aucun entretien documenté.'),
                    style: TextStyle(color: context.muted))
              else
                for (final h in l.history)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.receipt_long_outlined, size: 18),
                          const SizedBox(width: 8),
                          Expanded(child: Text(context.tr(h))),
                        ]),
                  ),
              const MarketSection('Vendeur'),
              Card(
                child: ListTile(
                  leading: sr != null
                      ? CircleAvatar(
                          backgroundColor: CaTheme.yellow,
                          foregroundColor: CaTheme.ink,
                          child: Text(sr.name.characters.first))
                      : const CircleAvatar(child: Icon(Icons.person)),
                  title: Text(l.sellerType == SellerType.pro
                      ? l.sellerName
                      : context.tr('Particulier')),
                  subtitle: Text(context.tr(l.sellerVerified
                      ? 'Vendeur vérifié'
                      : 'Vendeur non vérifié')),
                  trailing: sr != null ? const Icon(Icons.chevron_right) : null,
                  onTap: sr == null
                      ? null
                      : () => marketPush(context, ShowroomScreen(id: sr.id)),
                ),
              ),
              if (l.ownerUid != null) SellerRatingRow(l.ownerUid!),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => openWhatsApp(
                        l.phone,
                        context.tr(
                            'Bonjour, je souhaite visiter votre {v} vue sur CarAudit365. Quand seriez-vous disponible ?',
                            {'v': '${l.title} ${l.year}'})),
                    icon: const Icon(Icons.event_outlined),
                    label: Text(context.tr('Demander une visite')),
                  ),
                ),
              ]),
              const SizedBox(height: 6),
              Center(
                child: TextButton.icon(
                  onPressed: () => l.ownerUid != null && !mine
                      ? reportSeller(context, ref,
                          sellerUid: l.ownerUid!,
                          subjectId: l.id,
                          subjectTitle: '${l.title} ${l.year}')
                      : _report(context, l),
                  icon: const Icon(Icons.flag_outlined, size: 18),
                  label: Text(context.tr('Signaler cette annonce')),
                ),
              ),
            ]),
          ),
        ],
      ),
    );
  }

  Future<void> _report(BuildContext context, CarListing l) async {
    final r = await pickFrom<String>(
        context, 'Signaler cette annonce', kReportReasons, context.tr);
    if (r == null || !context.mounted) return;
    await openWhatsApp(
        kSupportWhatsApp,
        context.tr('Signalement CarAudit365 · annonce {id} ({v}) : {r}',
            {'id': l.id, 'v': l.title, 'r': context.tr(r)}));
  }
}

class _Spec extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  const _Spec(this.icon, this.value, this.label);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: context.surfaceAlt,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, size: 18, color: context.muted),
          const Spacer(),
          Text(value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style:
                  const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
          Text(context.tr(label),
              style: TextStyle(color: context.muted, fontSize: 11)),
        ]),
      );
}

class _InspectionCard extends StatelessWidget {
  final InspectionReport report;
  final DateTime now;
  final CarListing listing;
  const _InspectionCard(
      {required this.report, required this.now, required this.listing});

  @override
  Widget build(BuildContext context) {
    final r = report;
    final valid = r.validAt(now);
    return CaCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          GlowDot(valid ? CaTheme.success : CaTheme.warning),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
                context.tr(
                    valid
                        ? 'Badge valide jusqu\'au {d}'
                        : 'Badge expiré le {d} : nouvelle inspection nécessaire',
                    {'d': formatDate(r.expiresAt)}),
                style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
        ]),
        const SizedBox(height: 8),
        InfoRow(context.tr('Date de l\'inspection'), formatDate(r.date)),
        InfoRow(context.tr('Kilométrage constaté'), formatKm(r.mileage)),
        InfoRow(context.tr('Centre'), context.tr(r.center)),
        InfoRow(context.tr('Photos et vidéos'),
            '${r.photos} ${context.tr('photos')} · ${r.videos} ${context.tr('vidéos')}'),
        const SizedBox(height: 6),
        Text(context.tr('Périmètre des contrôles'),
            style: TextStyle(color: context.muted, fontSize: 13)),
        const SizedBox(height: 6),
        for (final a in InspectionArea.values)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(children: [
              Icon(
                  switch (r.results[a]) {
                    CheckResult.ok => Icons.check_circle,
                    CheckResult.reserve => Icons.warning_rounded,
                    _ => Icons.remove_circle_outline,
                  },
                  size: 18,
                  color: switch (r.results[a]) {
                    CheckResult.ok => CaTheme.success,
                    CheckResult.reserve => CaTheme.warning,
                    _ => context.muted,
                  }),
              const SizedBox(width: 8),
              Expanded(child: Text(context.tr(a.label))),
            ]),
          ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => showDialog<void>(
              context: context,
              builder: (c) => AlertDialog(
                title: Text(c.tr('Rapport complet')),
                content: Text(c.tr(
                    'Le rapport complet est consultable avec l\'autorisation du vendeur. Il n\'expose ni les informations personnelles du propriétaire ni le VIN intégral.')),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(c),
                      child: Text(c.tr('Fermer'))),
                  FilledButton(
                    onPressed: () {
                      Navigator.pop(c);
                      openWhatsApp(
                          listing.phone,
                          c.tr(
                              'Bonjour, pouvez-vous m\'autoriser à consulter le rapport CarAudit365 de votre {v} ?',
                              {'v': '${listing.title} ${listing.year}'}));
                    },
                    child: Text(c.tr('Demander au vendeur')),
                  ),
                ],
              ),
            ),
            icon: const Icon(Icons.description_outlined),
            label: Text(context.tr('Consulter le rapport complet')),
          ),
        ),
        const SizedBox(height: 10),
        const BadgeDisclaimer(),
      ]),
    );
  }
}

// ───────────────────────── Univers 3 : Showroom ─────────────────────────

class ShowroomListScreen extends ConsumerWidget {
  const ShowroomListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(marketRepositoryProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Showroom automobile'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text(
            context.tr(
                'Vitrines des concessionnaires, distributeurs et vendeurs automobiles professionnels.'),
            style: TextStyle(color: context.muted, height: 1.4)),
        const SizedBox(height: 12),
        for (final s in repo.showrooms) ShowroomCard(showroom: s),
      ]),
    );
  }
}

class ShowroomCard extends ConsumerWidget {
  final Showroom showroom;
  const ShowroomCard({super.key, required this.showroom});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = showroom;
    final cars = ref.watch(marketRepositoryProvider).showroomCars(s.id);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => marketPush(context, ShowroomScreen(id: s.id)),
        child: Column(children: [
          _ShowroomBanner(s, height: 96),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              Expanded(
                child: Text(
                    '${context.tr('{n} véhicules', {
                          'n': cars.length
                        })} · ★ ${s.rating}',
                    style: TextStyle(color: context.muted)),
              ),
              Wrap(spacing: -6, children: [
                for (final b in s.brands.take(3)) BrandLogo(b, size: 30),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _ShowroomBanner extends StatelessWidget {
  final Showroom s;
  final double height;
  const _ShowroomBanner(this.s, {this.height = 140});

  @override
  Widget build(BuildContext context) => Container(
        height: height,
        width: double.infinity,
        color: CaTheme.ink,
        child: Stack(children: [
          Positioned.fill(
            child:
                CustomPaint(painter: _Rings(CaTheme.yellow.withOpacity(.18))),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              Container(
                width: height * .5,
                height: height * .5,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    color: CaTheme.yellow,
                    borderRadius: BorderRadius.circular(12)),
                child: Text(s.name.characters.first,
                    style: TextStyle(
                        color: CaTheme.ink,
                        fontSize: height * .26,
                        fontWeight: FontWeight.w800)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.name,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 19,
                              letterSpacing: 1.2,
                              fontWeight: FontWeight.w800)),
                      const SizedBox(height: 3),
                      if (s.verified)
                        Row(children: [
                          const Icon(Icons.verified,
                              size: 15, color: CaTheme.yellow),
                          const SizedBox(width: 4),
                          Text(context.tr('Professionnel vérifié'),
                              style: const TextStyle(
                                  color: CaTheme.yellow,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600)),
                        ]),
                      Text('${context.tr('Showroom automobile')} – ${s.city}',
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 12)),
                    ]),
              ),
            ]),
          ),
        ]),
      );
}

class _Rings extends CustomPainter {
  final Color color;
  _Rings(this.color);
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke;
    final c = Offset(size.width * .92, size.height * .5);
    for (var r = 30.0; r < size.width; r += 34) {
      canvas.drawCircle(c, r, p);
    }
  }

  @override
  bool shouldRepaint(_Rings old) => old.color != color;
}

/// Vitrine digitale d'un professionnel.
class ShowroomScreen extends ConsumerWidget {
  final String id;
  const ShowroomScreen({super.key, required this.id});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(marketRepositoryProvider);
    final s = repo.showroom(id)!;
    final cars = repo.showroomCars(id);
    final now = repo.clock();
    final verified = cars.where((c) => c.verifiedAt(now)).length;
    final newCars = cars.where((c) => c.isNew).toList();
    final used = cars.where((c) => !c.isNew).toList();
    return Scaffold(
      appBar: AppBar(title: Text(s.name)),
      body: ListView(
        key: const Key('showroom-scroll'),
        children: [
          _ShowroomBanner(s),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                MarketStat('${cars.length}', 'Véhicules'),
                MarketStat('$verified', 'Vérifiés'),
                MarketStat('${s.rating}', 'Note / 5'),
              ]),
              const MarketSection('Présentation'),
              Text(context.tr(s.about), style: const TextStyle(height: 1.4)),
              const SizedBox(height: 8),
              Row(children: [
                Icon(Icons.place_outlined, size: 16, color: context.muted),
                const SizedBox(width: 4),
                Expanded(
                    child: Text(s.address,
                        style: TextStyle(color: context.muted))),
              ]),
              const SizedBox(height: 12),
              ContactButtons(
                  phone: s.phone,
                  whatsapp: s.whatsapp,
                  message: context.tr(
                      'Bonjour, je vous contacte via votre showroom CarAudit365.')),
              const MarketSection('Galerie photos et vidéos'),
              SizedBox(
                height: 84,
                child: ListView(scrollDirection: Axis.horizontal, children: [
                  for (final b in [...s.brands, ...s.brands])
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: SizedBox(
                              width: 120, child: CarThumb(b, height: 84))),
                    ),
                ]),
              ),
              const SizedBox(height: 4),
              Text(
                  '${s.galleryPhotos} ${context.tr('photos')} · ${s.galleryVideos} ${context.tr('vidéos')}',
                  style: TextStyle(color: context.muted, fontSize: 12)),
              if (newCars.isNotEmpty) ...[
                const MarketSection('Véhicules neufs'),
                for (final l in newCars) _CompactListing(l: l, now: now),
              ],
              if (used.isNotEmpty) ...[
                const MarketSection('Véhicules disponibles'),
                for (final l in used) _CompactListing(l: l, now: now),
              ],
              if (s.promotions.isNotEmpty) ...[
                const MarketSection('Offres promotionnelles'),
                for (final p in s.promotions)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(children: [
                      const Icon(Icons.local_offer_outlined,
                          size: 18, color: CaTheme.yellow),
                      const SizedBox(width: 8),
                      Expanded(child: Text(context.tr(p))),
                    ]),
                  ),
              ],
              if (s.financing) ...[
                const MarketSection('Financement automobile'),
                Callout(
                  level: ReportLevel.ok,
                  title: context.tr('Financement disponible'),
                  body: s.financingNote == null
                      ? null
                      : context.tr(s.financingNote!),
                ),
              ],
              MarketSection('Avis et évaluations',
                  trailing: Text('★ ${s.rating}',
                      style: CaTheme.mono(size: 13, color: context.muted))),
              for (final r in s.reviews)
                Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    title: Row(children: [
                      Text(r.author),
                      const SizedBox(width: 8),
                      for (var i = 0; i < r.stars; i++)
                        const Icon(Icons.star, size: 14, color: CaTheme.yellow),
                    ]),
                    subtitle: Text(context.tr(r.text)),
                  ),
                ),
              const SizedBox(height: 8),
              Text(context.tr('Exemple fictif de présentation.'),
                  style: TextStyle(
                      color: context.muted,
                      fontSize: 12,
                      fontStyle: FontStyle.italic)),
            ]),
          ),
        ],
      ),
    );
  }
}

class _CompactListing extends StatelessWidget {
  final CarListing l;
  final DateTime now;
  const _CompactListing({required this.l, required this.now});

  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: ListTile(
          leading: BrandLogo(l.make, size: 44),
          title: Text(l.title,
              style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(
              '${l.year} · ${l.isNew ? context.tr('Neuf') : formatKm(l.mileage)}\n${formatDa(l.price)}'),
          isThreeLine: true,
          trailing: l.verifiedAt(now)
              ? const ListingBadgeChip(ListingBadge.verified)
              : null,
          onTap: () => marketPush(context, ListingDetailScreen(id: l.id)),
        ),
      );
}
