import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/helpers/vin_utils.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/maintenance/car_catalog_dz.dart';
import 'package:caraudit/marketplace/chat_service.dart';
import 'package:caraudit/marketplace/market_cloud.dart';
import 'package:caraudit/ui/login_screen.dart';
import 'package:caraudit/ui/marketplace/chat_screens.dart';
import 'package:caraudit/marketplace/market_models.dart';
import 'package:caraudit/marketplace/market_repository.dart';
import 'package:caraudit/report/car_report.dart';
import 'package:caraudit/report/offers.dart';
import 'package:caraudit/ui/marketplace/cars_screens.dart';
import 'package:caraudit/ui/marketplace/market_widgets.dart';
import 'package:caraudit/ui/marketplace/parts_screens.dart';
import 'package:caraudit/ui/widgets/ca_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

Color statusColor(BuildContext context, ListingStatus s) => switch (s) {
      ListingStatus.published => CaTheme.success,
      ListingStatus.refused => CaTheme.danger,
      ListingStatus.sold => context.muted,
      ListingStatus.draft => context.muted,
      _ => CaTheme.warning,
    };

/// Les statuts dans l'ordre du parcours (hors Refusée).
const _flow = [
  ListingStatus.draft,
  ListingStatus.awaitingVerification,
  ListingStatus.inspectionScheduled,
  ListingStatus.inspectionDone,
  ListingStatus.validating,
  ListingStatus.published,
  ListingStatus.sold,
];

/// Frise des statuts d'une annonce.
class StatusTimeline extends StatelessWidget {
  final ListingStatus status;
  const StatusTimeline(this.status, {super.key});

  @override
  Widget build(BuildContext context) {
    final cur = _flow.indexOf(status);
    return Column(children: [
      for (var i = 0; i < _flow.length; i++)
        Row(children: [
          Icon(
            i < cur
                ? Icons.check_circle
                : i == cur
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
            size: 20,
            color: i <= cur ? CaTheme.success : context.muted,
          ),
          const SizedBox(width: 10),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Text(context.tr(_flow[i].label),
                style: TextStyle(
                    fontWeight: i == cur ? FontWeight.w700 : null,
                    color: i > cur ? context.muted : null)),
          ),
        ]),
      if (status == ListingStatus.refused)
        Callout(
            level: ReportLevel.warning,
            title: context.tr(ListingStatus.refused.label)),
    ]);
  }
}

class _StatusPill extends StatelessWidget {
  final ListingStatus s;
  const _StatusPill(this.s);

  @override
  Widget build(BuildContext context) {
    final c = statusColor(context, s);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
          color: c.withOpacity(.13), borderRadius: BorderRadius.circular(6)),
      child: Text(context.tr(s.label),
          style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: !context.isDark && c == CaTheme.warning
                  ? const Color(0xFF8A5A00)
                  : c)),
    );
  }
}

// ───────────────────────── Mon espace ─────────────────────────

class MySpaceScreen extends ConsumerWidget {
  const MySpaceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mine = ref.watch(myCloudListingsProvider).valueOrNull ?? const [];
    final unread = ref.watch(unreadThreadsProvider);
    final favs = ref.watch(marketFavoritesProvider);
    final inspections = mine
        .where((l) => l.status.index >= ListingStatus.inspectionScheduled.index)
        .length;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Mon espace'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Card(
          child: Column(children: [
            MarketMenuRow(
                icon: Icons.campaign_outlined,
                label: 'Mes annonces',
                trailing: '${mine.length}',
                onTap: () => marketPush(context, const MyListingsScreen())),
            const Divider(height: 1),
            MarketMenuRow(
                icon: Icons.favorite_border,
                label: 'Mes favoris',
                trailing: '${favs.length}',
                onTap: () => marketPush(context, const FavoritesScreen())),
            const Divider(height: 1),
            MarketMenuRow(
                icon: Icons.chat_bubble_outline,
                label: 'Mes messages',
                trailing: unread > 0 ? '$unread' : null,
                onTap: () => openMessages(context)),
            const Divider(height: 1),
            MarketMenuRow(
                icon: Icons.shopping_bag_outlined,
                label: 'Mes achats',
                trailing: '0',
                onTap: () => _info(
                    context, 'Mes achats', 'Aucun achat pour le moment.')),
            const Divider(height: 1),
            MarketMenuRow(
                icon: Icons.sell_outlined,
                label: 'Mes ventes',
                trailing:
                    '${mine.where((l) => l.status == ListingStatus.sold).length}',
                onTap: () => marketPush(context, const MyListingsScreen())),
            const Divider(height: 1),
            MarketMenuRow(
                icon: Icons.fact_check_outlined,
                label: 'Mes inspections',
                trailing: '$inspections',
                onTap: () =>
                    marketPush(context, const VerificationCenterScreen())),
          ]),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: () => marketPush(context, const SellFlowScreen()),
          icon: const Icon(Icons.add),
          label: Text(context.tr('Déposer une annonce')),
        ),
      ]),
    );
  }
}

void _info(BuildContext context, String title, String body) => showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(c.tr(title)),
        content: Text(c.tr(body)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c), child: const Text('OK')),
        ],
      ),
    );

class MyListingsScreen extends ConsumerWidget {
  const MyListingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mine = ref.watch(myCloudListingsProvider).valueOrNull ?? const [];
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Mes annonces'))),
      body: mine.isEmpty
          ? ListView(padding: const EdgeInsets.all(24), children: [
              const SizedBox(height: 30),
              Icon(Icons.campaign_outlined, size: 64, color: context.muted),
              const SizedBox(height: 12),
              Text(context.tr('Aucune annonce pour le moment.'),
                  textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => marketPush(context, const SellFlowScreen()),
                child: Text(context.tr('Déposer une annonce')),
              ),
            ])
          : ListView(padding: const EdgeInsets.all(16), children: [
              for (final l in mine)
                Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            BrandLogo(l.make, size: 40),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('${l.title} ${l.year}',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w700)),
                                    Text(formatDa(l.price),
                                        style: CaTheme.mono(size: 13)),
                                  ]),
                            ),
                            _StatusPill(l.status),
                          ]),
                          const Divider(height: 22),
                          StatusTimeline(l.status),
                        ]),
                  ),
                ),
            ]),
    );
  }
}

class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(marketRepositoryProvider);
    final favs = ref.watch(marketFavoritesProvider);
    final all = ref.watch(allListingsProvider);
    final list = [
      for (final id in favs)
        if (all.where((x) => x.id == id).firstOrNull case final l?) l
    ];
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Mes favoris'))),
      body: list.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                    context.tr(
                        'Touche le cœur d\'une annonce pour la retrouver ici.'),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: context.muted)),
              ),
            )
          : ListView(padding: const EdgeInsets.all(16), children: [
              for (final l in list)
                ListingCard(
                  listing: l,
                  now: repo.clock(),
                  favorite: true,
                  onFavorite: () =>
                      ref.read(marketFavoritesProvider.notifier).toggle(l.id),
                  onTap: () =>
                      marketPush(context, ListingDetailScreen(id: l.id)),
                ),
            ]),
    );
  }
}

// ───────────────────────── Espace professionnel ─────────────────────────

class ProSpaceScreen extends StatelessWidget {
  const ProSpaceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    void soon(String t) => _info(context, t,
        'Cet outil s\'ouvre après la validation de ton compte professionnel (registre du commerce, NIF). Contacte-nous pour créer ton espace.');
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Espace professionnel'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text(
            context.tr(
                'Concessionnaires, distributeurs, magasins de pièces, importateurs, grossistes et fabricants.'),
            style: TextStyle(color: context.muted, height: 1.4)),
        const SizedBox(height: 12),
        Card(
          child: Column(children: [
            MarketMenuRow(
                icon: Icons.store_outlined,
                label: 'Ma boutique',
                onTap: () => soon('Ma boutique')),
            const Divider(height: 1),
            MarketMenuRow(
                icon: Icons.storefront_outlined,
                label: 'Mon showroom',
                onTap: () => soon('Mon showroom')),
            const Divider(height: 1),
            MarketMenuRow(
                icon: Icons.inventory_2_outlined,
                label: 'Mon stock',
                onTap: () => soon('Mon stock')),
            const Divider(height: 1),
            MarketMenuRow(
                icon: Icons.group_outlined,
                label: 'Mes collaborateurs',
                onTap: () => soon('Mes collaborateurs')),
            const Divider(height: 1),
            MarketMenuRow(
                icon: Icons.insights_outlined,
                label: 'Statistiques',
                onTap: () => soon('Statistiques')),
          ]),
        ),
        const MarketSection('Particulier ou professionnel'),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Table(
              columnWidths: const {
                0: FlexColumnWidth(1.9),
                1: FlexColumnWidth(1.2),
                2: FlexColumnWidth(1.6),
              },
              defaultVerticalAlignment: TableCellVerticalAlignment.middle,
              children: [
                TableRow(children: [
                  _cell(context, 'Fonctionnalité', head: true),
                  _cell(context, 'Particulier', head: true),
                  _cell(context, 'Professionnel', head: true),
                ]),
                for (final (f, a, b) in kSellerRights)
                  TableRow(children: [
                    _cell(context, f),
                    _cell(context, a, value: true),
                    _cell(context, b, value: true),
                  ]),
              ],
            ),
          ),
        ),
        const MarketSection('Modèle économique'),
        Card(
          child: Column(children: [
            for (final (s, m) in kRevenueModel)
              ListTile(
                dense: true,
                title: Text(context.tr(s),
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(context.tr(m)),
              ),
          ]),
        ),
        const SizedBox(height: 10),
        Callout(
          level: ReportLevel.ok,
          title: context.tr('Dépôt d\'annonce gratuit'),
          body: context.tr(
              'Seule l\'inspection obligatoire est facturée, pour garder une barrière d\'entrée basse.'),
        ),
      ]),
    );
  }

  Widget _cell(BuildContext context, String t,
      {bool head = false, bool value = false}) {
    final c = switch (t) {
      'Oui' || 'Avancées' => CaTheme.success,
      'Non' => CaTheme.danger,
      'Limité' || 'Basiques' => CaTheme.warning,
      _ => null,
    };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Text(context.tr(t),
          style: TextStyle(
              fontSize: 13,
              fontWeight: head || value ? FontWeight.w700 : null,
              color: value &&
                      c != null &&
                      !(c == CaTheme.warning && !context.isDark)
                  ? c
                  : (value && c == CaTheme.warning
                      ? const Color(0xFF8A5A00)
                      : null))),
    );
  }
}

// ───────────────────────── Centre de vérification ─────────────────────────

class VerificationCenterScreen extends ConsumerWidget {
  const VerificationCenterScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(marketRepositoryProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Centre de vérification'))),
      body: ListView(
        key: const Key('verif-scroll'),
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: CaTheme.ink,
              borderRadius: BorderRadius.circular(16),
            ),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              RadarLabel(context.tr('Signature CarAudit365'),
                  color: CaTheme.yellow),
              const SizedBox(height: 6),
              Text(
                  context.tr(
                      'Aucune annonce de vente automobile ne peut être publiée sans vérification préalable.'),
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      height: 1.3,
                      fontWeight: FontWeight.w700)),
            ]),
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: () => marketPush(context, const SellFlowScreen()),
                icon: const Icon(Icons.assignment_outlined),
                label: Text(context.tr('Demande d\'inspection')),
              ),
            ),
          ]),
          const MarketSection('Le processus de vérification'),
          for (var i = 0; i < kVerificationSteps.length; i++)
            _StepRow(
                n: i + 1,
                title: kVerificationSteps[i].$1,
                body: kVerificationSteps[i].$2,
                last: i == kVerificationSteps.length - 1),
          const MarketSection('Points de contrôle'),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final a in InspectionArea.values)
              Chip(
                  avatar: const Icon(Icons.check, size: 16),
                  label: Text(context.tr(a.label))),
          ]),
          const MarketSection('Les badges des annonces'),
          for (final b in ListingBadge.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child:
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                ListingBadgeChip(b),
                const SizedBox(width: 10),
                Expanded(child: Text(context.tr(b.description))),
              ]),
            ),
          const SizedBox(height: 4),
          const BadgeDisclaimer(),
          const SizedBox(height: 10),
          Callout(
            level: ReportLevel.unknown,
            title: context.tr('Validité du badge : {n} jours',
                {'n': InspectionReport.validity.inDays}),
            body: context.tr(
                'Chaque inspection est datée et liée au kilométrage constaté. Un rapport ne peut pas être réutilisé pour un autre véhicule (empreinte du VIN).'),
          ),
          const MarketSection('Centres partenaires',
              subtitle: 'Rendez-vous en centre ou inspection mobile.'),
          for (final c in repo.centers)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: const Icon(Icons.home_repair_service_outlined),
                title: Text(context.tr(c.name)),
                subtitle: Text('${c.address}, ${c.wilaya}'),
                trailing: c.mobile
                    ? Tooltip(
                        message: context.tr('Inspection mobile'),
                        child: const Icon(Icons.local_shipping_outlined))
                    : null,
              ),
            ),
          const SizedBox(height: 6),
          Text(context.tr('Exemple fictif de présentation.'),
              style: TextStyle(
                  color: context.muted,
                  fontSize: 12,
                  fontStyle: FontStyle.italic)),
        ],
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  final int n;
  final String title;
  final String body;
  final bool last;
  const _StepRow(
      {required this.n,
      required this.title,
      required this.body,
      this.last = false});

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Column(children: [
            Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                  color: CaTheme.yellow, shape: BoxShape.circle),
              child: Text('$n',
                  style: CaTheme.mono(
                      size: 13, weight: FontWeight.w700, color: CaTheme.ink)),
            ),
            if (!last)
              Expanded(
                  child: Container(
                      width: 2, color: CaTheme.yellow.withOpacity(.4))),
          ]),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16, top: 4),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.tr(title),
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 3),
                    Text(context.tr(body),
                        style: TextStyle(
                            color: context.muted, fontSize: 13, height: 1.35)),
                  ]),
            ),
          ),
        ]),
      );
}

// ───────────────────────── Dépôt d'une annonce ─────────────────────────

/// Parcours de dépôt en 9 étapes.
class SellFlowScreen extends ConsumerStatefulWidget {
  const SellFlowScreen({super.key});

  @override
  ConsumerState<SellFlowScreen> createState() => _SellFlowState();
}

class _SellFlowState extends ConsumerState<SellFlowScreen> {
  int _step = 0;
  SellerType _seller = SellerType.individual;
  CarSpace _space = CarSpace.used;
  String? _make, _model;
  final _version = TextEditingController();
  final _vin = TextEditingController();
  final _km = TextEditingController();
  final _price = TextEditingController();
  int? _year;
  Fuel _fuel = Fuel.petrol;
  String _cc = '1.5';
  Gearbox _box = Gearbox.manual;
  BodyType _body = BodyType.hatchback;
  final _hp = TextEditingController();
  String? _wilaya;
  final List<XFile> _photos = [];
  final Set<String> _docs = {};
  InspectionCenter? _center;
  bool _mobile = false;
  bool _feesOk = false;
  String? _error;

  static const _docList = [
    'Carte grise',
    'Pièce d\'identité du vendeur',
    'Procuration (si le vendeur n\'est pas le propriétaire)',
    'Factures d\'entretien (facultatif)',
  ];

  static const _steps = [
    'Type de vendeur',
    'Véhicule',
    'Photos et vidéos',
    'Prix',
    'Documents',
    'Inspection',
    'Frais',
    'Suivi de la vérification',
    'Publication',
  ];

  @override
  void dispose() {
    for (final c in [_version, _vin, _km, _price, _hp, _phone]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _validate(int step) {
    switch (step) {
      case 1:
        if (_make == null || _model == null || _year == null) {
          return 'Choisis la marque, le modèle et l\'année.';
        }
        if (!VinUtils.isValid(_vin.text)) {
          return 'Numéro VIN invalide : 17 caractères, lettres et chiffres.';
        }
        if (_wilaya == null) return 'Choisis la wilaya.';
        if (_space != CarSpace.newCars && int.tryParse(_km.text) == null) {
          return 'Indique le kilométrage.';
        }
      case 3:
        if ((int.tryParse(_price.text.replaceAll(RegExp(r'\D'), '')) ?? 0) <=
            0) {
          return 'Indique le prix en DA.';
        }
      case 4:
        if (!_docs.contains(_docList[0]) || !_docs.contains(_docList[1])) {
          return 'La carte grise et la pièce d\'identité sont obligatoires.';
        }
      case 5:
        if (_center == null && !_mobile) {
          return 'Choisis un centre partenaire ou l\'inspection mobile.';
        }
      case 6:
        if (!_feesOk) return 'Accepte les conditions de l\'inspection.';
    }
    return null;
  }

  void _next() {
    final e = _validate(_step);
    if (e != null) {
      setState(() => _error = context.tr(e));
      return;
    }
    setState(() => _error = null);
    if (_step < _steps.length - 1) {
      setState(() => _step++);
    } else {
      _submit();
    }
  }

  bool _sending = false;
  final _phone = TextEditingController();

  Future<void> _submit() async {
    final user = ref.read(currentMarketUserProvider);
    if (user == null) {
      await Navigator.of(context, rootNavigator: true)
          .push(MaterialPageRoute(builder: (_) => const LoginScreen()));
      return;
    }
    final now = DateTime.now();
    final vin = VinUtils.normalize(_vin.text);
    final first = user.displayName.trim().split(RegExp(r'\s+')).first;
    final l = CarListing(
      id: '',
      space: _space,
      make: _make!,
      model: _model!,
      version: _version.text.trim(),
      vin: vin,
      year: _year!,
      mileage: int.tryParse(_km.text) ?? 0,
      fuel: _fuel,
      displacement: _cc,
      gearbox: _box,
      body: _body,
      powerHp: int.tryParse(_hp.text) ?? 0,
      price: int.parse(_price.text.replaceAll(RegExp(r'\D'), '')),
      wilaya: _wilaya!,
      sellerType: _seller,
      // Particulier : prénom seulement (jamais le nom complet en public).
      sellerName: first.isEmpty ? context.tr(_seller.label) : first,
      phone: _phone.text.trim(),
      status: ListingStatus.awaitingVerification,
      photoCount: _photos.length,
      createdAt: now,
      ownerUid: user.uid,
    );
    setState(() => _sending = true);
    try {
      // Clé de chiffrement publiée : les acheteurs pourront écrire.
      await ref.read(chatServiceProvider).ensureKey(user.uid);
      await ref.read(marketCloudProvider).submitListing(l, vin);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const MyListingsScreen()));
    } catch (e) {
      if (mounted) {
        setState(() => _error = context.tr(
            'Envoi impossible pour le moment. Vérifie ta connexion puis réessaie.'));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (ref.watch(currentMarketUserProvider) == null) {
      return Scaffold(
        appBar: AppBar(title: Text(context.tr('Déposer une annonce'))),
        body: ListView(padding: const EdgeInsets.all(24), children: [
          const SizedBox(height: 30),
          const Icon(Icons.campaign_outlined, size: 64, color: CaTheme.yellow),
          const SizedBox(height: 12),
          Text(
              context.tr(
                  'Connecte-toi pour déposer une annonce : ton compte Marketplace reçoit les messages des acheteurs et suit la vérification.'),
              textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () => Navigator.of(context, rootNavigator: true)
                .push(MaterialPageRoute(builder: (_) => const LoginScreen())),
            child: Text(context.tr('Se connecter')),
          ),
        ]),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Déposer une annonce'))),
      body: Column(children: [
        LinearProgressIndicator(
          value: (_step + 1) / _steps.length,
          color: CaTheme.yellow,
          backgroundColor: context.surfaceAlt,
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Row(children: [
            Text('${_step + 1}/${_steps.length}',
                style: CaTheme.mono(size: 13, color: context.muted)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(context.tr(_steps[_step]),
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w700)),
            ),
          ]),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ..._body1(context),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(_error!, style: const TextStyle(color: CaTheme.danger)),
              ],
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Row(children: [
              if (_step > 0)
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => setState(() {
                      _step--;
                      _error = null;
                    }),
                    child: Text(context.tr('Retour')),
                  ),
                ),
              if (_step > 0) const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  key: const Key('sell-next'),
                  onPressed: _sending ? null : _next,
                  child: Text(context.tr(_step == _steps.length - 1
                      ? 'Envoyer pour vérification'
                      : 'Continuer')),
                ),
              ),
            ]),
          ),
        ),
      ]),
    );
  }

  List<Widget> _body1(BuildContext context) {
    switch (_step) {
      case 0:
        return [
          for (final s in SellerType.values)
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(
                    color: _seller == s ? CaTheme.yellow : Colors.transparent,
                    width: 2),
              ),
              child: RadioListTile<SellerType>(
                value: s,
                groupValue: _seller,
                onChanged: (v) => setState(() => _seller = v!),
                title: Text(context.tr(s.label),
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(context.tr(s == SellerType.individual
                    ? 'Je vends ma voiture personnelle.'
                    : 'Concessionnaire, distributeur ou négociant (registre du commerce).')),
              ),
            ),
          const SizedBox(height: 10),
          Text(context.tr('Espace de vente'),
              style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Wrap(spacing: 8, runSpacing: 6, children: [
            for (final s in const [
              CarSpace.newCars,
              CarSpace.used,
              CarSpace.recent
            ])
              if (s != CarSpace.newCars || _seller == SellerType.pro)
                ChoiceChip(
                  label: Text(context.tr(s.label)),
                  selected: _space == s,
                  onSelected: (_) => setState(() => _space = s),
                ),
          ]),
        ];
      case 1:
        final models = _make == null
            ? const <String>[]
            : (kCarCatalog[_make]?.keys.toList() ?? const <String>[]);
        final y = DateTime.now().year;
        return [
          FilterPickField(
              label: 'Marque',
              value: _make,
              onTap: () async {
                final v = await pickFrom<String>(
                    context, 'Marque', kCarCatalog.keys.toList(), (s) => s);
                if (v != null) {
                  setState(() {
                    _make = v;
                    _model = null;
                  });
                }
              }),
          FilterPickField(
              label: 'Modèle',
              value: _model,
              onTap: () async {
                if (models.isEmpty) return;
                final v =
                    await pickFrom<String>(context, 'Modèle', models, (s) => s);
                if (v != null) setState(() => _model = v);
              }),
          _tf(_version, 'Version'),
          _tf(_vin, 'Numéro VIN (carte grise, case E)', mono: true, caps: true),
          FilterPickField(
              label: 'Année',
              value: _year?.toString(),
              onTap: () async {
                final v = await pickFrom<int>(context, 'Année',
                    [for (var i = y; i >= 1990; i--) i], (i) => '$i');
                if (v != null) setState(() => _year = v);
              }),
          if (_space != CarSpace.newCars) _tf(_km, 'Kilométrage', number: true),
          _chips<Fuel>(Fuel.values, _fuel, (f) => f.label, (v) => _fuel = v,
              'Motorisation'),
          _chips<String>(
              const ['1.0', '1.2', '1.4', '1.5', '1.6', '2.0', '2.5', '3.0'],
              _cc,
              (s) => s,
              (v) => _cc = v,
              'Cylindrée'),
          _chips<Gearbox>(
              Gearbox.values, _box, (g) => g.label, (v) => _box = v, 'Boîte'),
          _chips<BodyType>(BodyType.values, _body, (b) => b.label,
              (v) => _body = v, 'Carrosserie'),
          _tf(_hp, 'Puissance (ch)', number: true),
          FilterPickField(
              label: 'Wilaya',
              value: _wilaya == null ? null : wilayaLabel(_wilaya!),
              onTap: () async {
                final v = await pickFrom<String>(
                    context, 'Wilaya', kWilayaNames, wilayaLabel);
                if (v != null) setState(() => _wilaya = v);
              }),
        ];
      case 2:
        return [
          Text(context.tr(
              '20 photos et vidéos minimum recommandées. Les photos normalisées, les vidéos de fonctionnement et le relevé kilométrique sont réalisés pendant l\'inspection.')),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final a in const [
              'Avant',
              'Arrière',
              'Côté gauche',
              'Côté droit',
              'Intérieur',
              'Tableau de bord',
              'Compteur',
              'Moteur',
              'Coffre',
              'Pneus',
            ])
              Chip(label: Text(context.tr(a))),
          ]),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: () async {
              final files = await ImagePicker()
                  .pickMultiImage(imageQuality: 80, maxWidth: 1920);
              if (files.isNotEmpty) setState(() => _photos.addAll(files));
            },
            icon: const Icon(Icons.add_photo_alternate_outlined),
            label: Text(context.tr('Ajouter des photos')),
          ),
          const SizedBox(height: 8),
          Text(context.tr('{n} photos ajoutées', {'n': _photos.length}),
              style: TextStyle(color: context.muted)),
        ];
      case 3:
        return [
          _tf(_price, 'Prix demandé (DA)', number: true),
          _tf(_phone, 'Téléphone (facultatif, affiché sur l\'annonce)',
              number: true),
          const SizedBox(height: 8),
          Callout(
            level: ReportLevel.unknown,
            title: context.tr('Contrôle de cohérence'),
            body: context.tr(
                'Le prix et les caractéristiques sont comparés aux annonces similaires avant validation.'),
          ),
        ];
      case 4:
        return [
          for (final d in _docList)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _docs.contains(d),
              onChanged: (v) =>
                  setState(() => v == true ? _docs.add(d) : _docs.remove(d)),
              title: Text(context.tr(d)),
            ),
          const SizedBox(height: 8),
          Callout(
            level: ReportLevel.unknown,
            title: context.tr('Vérification documentaire'),
            body: context.tr(
                'Les originaux sont contrôlés pendant l\'inspection : concordance du VIN, de la carte grise et de l\'identité du vendeur, et droit de vendre le véhicule.'),
          ),
        ];
      case 5:
        final repo = ref.read(marketRepositoryProvider);
        return [
          for (final c in repo.centers)
            RadioListTile<InspectionCenter>(
              contentPadding: EdgeInsets.zero,
              value: c,
              groupValue: _mobile ? null : _center,
              onChanged: (v) => setState(() {
                _center = v;
                _mobile = false;
              }),
              title: Text(context.tr(c.name)),
              subtitle: Text('${c.address}, ${c.wilaya}'),
            ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _mobile,
            onChanged: (v) => setState(() => _mobile = v),
            title: Text(context.tr('Inspection mobile (à domicile)')),
          ),
          Text(
              context.tr(
                  'Le centre te contacte pour fixer la date du rendez-vous.'),
              style: TextStyle(color: context.muted)),
        ];
      case 6:
        return [
          Callout(
            level: ReportLevel.ok,
            title: context.tr('Dépôt d\'annonce gratuit'),
            body: context.tr(
                'Seule l\'inspection obligatoire est facturée. Son tarif t\'est communiqué par le centre au moment du rendez-vous.'),
          ),
          const SizedBox(height: 8),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: _feesOk,
            onChanged: (v) => setState(() => _feesOk = v ?? false),
            title: Text(context.tr(
                'J\'accepte que l\'annonce ne soit publiée qu\'après l\'inspection et la validation par CarAudit365.')),
          ),
        ];
      case 7:
        return [
          Text(context.tr(
              'Tu suis l\'avancement de ton annonce dans « Mes annonces » :')),
          const SizedBox(height: 12),
          const StatusTimeline(ListingStatus.awaitingVerification),
        ];
      default:
        return [
          Callout(
            level: ReportLevel.ok,
            title: context.tr('Publication après validation'),
            body: context.tr(
                'Après validation, l\'annonce est publiée avec son statut de vérification et un lien vers le rapport consultable selon les droits accordés.'),
          ),
          const SizedBox(height: 12),
          if (_make != null)
            CaCard(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    InfoRow(context.tr('Véhicule'),
                        '$_make ${_model ?? ''} ${_year ?? ''}'),
                    InfoRow(
                        context.tr('Prix'),
                        formatDa(int.tryParse(
                                _price.text.replaceAll(RegExp(r'\D'), '')) ??
                            0)),
                    InfoRow(context.tr('Statut'),
                        context.tr(ListingStatus.awaitingVerification.label)),
                  ]),
            ),
        ];
    }
  }

  Widget _tf(TextEditingController c, String label,
          {bool number = false, bool mono = false, bool caps = false}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextField(
          controller: c,
          keyboardType: number ? TextInputType.number : null,
          textCapitalization:
              caps ? TextCapitalization.characters : TextCapitalization.none,
          inputFormatters: caps ? [VinInputFormatter()] : null,
          style: mono ? CaTheme.mono(size: 16, letterSpacing: 1.5) : null,
          decoration: InputDecoration(labelText: context.tr(label)),
        ),
      );

  Widget _chips<T>(List<T> values, T sel, String Function(T) name,
          void Function(T) set, String label) =>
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
                onSelected: (_) => setState(() => set(v)),
              ),
          ]),
        ]),
      );
}
