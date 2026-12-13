import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/marketplace/market_cloud.dart';
import 'package:caraudit/marketplace/market_models.dart';
import 'package:caraudit/marketplace/pro_cloud.dart';
import 'package:caraudit/marketplace/pro_models.dart';
import 'package:caraudit/report/car_report.dart';
import 'package:caraudit/report/offers.dart';
import 'package:caraudit/ui/marketplace/chat_screens.dart';
import 'package:caraudit/ui/marketplace/market_widgets.dart';
import 'package:caraudit/ui/marketplace/media_editor.dart';
import 'package:caraudit/ui/marketplace/review_screens.dart';
import 'package:caraudit/ui/marketplace/parts_screens.dart'
    show kWilayaNames, partIcon;
import 'package:caraudit/ui/marketplace/pro_screens.dart';
import 'package:caraudit/ui/payment/chargily_payment.dart';
import 'package:caraudit/ui/widgets/ca_widgets.dart';
import 'package:caraudit/notifications/push_service.dart';
import 'package:flutter/material.dart';
import 'package:caraudit/ui/marketplace/boost_screens.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

int _int(String s) => int.tryParse(s.replaceAll(RegExp(r'\D'), '')) ?? 0;

/// Photo d'annonce de pièce (serveur), ou icône de la catégorie.
class PartPhoto extends ConsumerWidget {
  final PartAd ad;
  final double size;
  final double radius;
  const PartPhoto(this.ad, {super.key, this.size = 64, this.radius = 12});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final icon = Container(
      width: size,
      height: size,
      color: context.surfaceAlt,
      child: Icon(partIcon(ad.category),
          size: size * .45,
          color: context.isDark ? CaTheme.yellow : CaTheme.ink),
    );
    final Widget child = ad.photos.isEmpty
        ? icon
        : ref.watch(listingPhotoProvider(ad.photos.first)).maybeWhen(
            data: (b) =>
                Image.memory(b, width: size, height: size, fit: BoxFit.cover),
            orElse: () => icon);
    return ClipRRect(borderRadius: BorderRadius.circular(radius), child: child);
  }
}

String sellerKindLabel(PartAd ad) => ad.sellerType == SellerType.pro
    ? 'Professionnel vérifié'
    : 'Vendeur particulier';

class PartAdTile extends StatelessWidget {
  final PartAd ad;
  const PartAdTile(this.ad, {super.key});

  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.only(bottom: 8),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => marketPush(context, PartAdScreen(ad: ad)),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(children: [
              PartPhoto(ad),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(ad.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 3),
                      Text(
                          '${context.tr(ad.condition.label)} · ${ad.wilaya} · ${context.tr(sellerKindLabel(ad))}',
                          style:
                              TextStyle(color: context.muted, fontSize: 12.5)),
                      const SizedBox(height: 4),
                      Text(formatDa(ad.price),
                          style:
                              CaTheme.mono(size: 15, weight: FontWeight.w700)),
                    ]),
              ),
              if (!ad.published)
                Chip(
                    label: Text(
                        context.tr(ad.status == 'sold' ? 'Vendue' : 'Retirée')))
              else if (ad.boosted)
                const SponsoredTag(),
            ]),
          ),
        ),
      );
}

// ───────────────────────── Fiche d'une pièce ─────────────────────────

class PartAdScreen extends ConsumerWidget {
  final PartAd ad;
  const PartAdScreen({super.key, required this.ad});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(currentMarketUserProvider);
    final ad = ref
            .watch(allPartAdsProvider)
            .where((a) => a.id == this.ad.id)
            .firstOrNull ??
        this.ad;
    final mine = me?.uid == ad.ownerUid;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr(ad.category.label))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: MediaGallery(
              photos: ad.photos,
              videos: ad.videos,
              placeholder: PartPhoto(ad, size: 220, radius: 16)),
        ),
        if (mine && ad.published)
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton.icon(
              key: const Key('part-edit-media'),
              onPressed: () => marketPush(
                  context,
                  EditMediaScreen(
                      title: ad.title,
                      photos: ad.photos,
                      videos: ad.videos,
                      maxPhotos: 6,
                      maxVideos: 3,
                      save: (p, v) => ref
                          .read(proCloudProvider)
                          .updatePartMedia(ad.id, p, v))),
              icon: const Icon(Icons.photo_library_outlined),
              label: Text(context.tr('Gérer les photos et vidéos')),
            ),
          ),
        const SizedBox(height: 14),
        Text(ad.title,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Text(formatDa(ad.price),
            style: CaTheme.mono(size: 22, weight: FontWeight.w700)),
        const SizedBox(height: 12),
        CaCard(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            InfoRow(context.tr('État'), context.tr(ad.condition.label)),
            if (ad.compatibility.isNotEmpty)
              InfoRow(context.tr('Compatibilité'), ad.compatibility),
            InfoRow(context.tr('Wilaya'), ad.wilaya),
            InfoRow(context.tr('Vendeur'), context.tr(sellerKindLabel(ad))),
            SellerRatingRow(ad.ownerUid),
          ]),
        ),
        if (ad.description.isNotEmpty) ...[
          const MarketSection('Description'),
          Text(ad.description),
        ],
        const MarketSection('Livraison'),
        Card(
          child: Column(children: [
            if (ad.homeFee != null)
              ListTile(
                leading: const Icon(Icons.home_outlined),
                title: Text(context.tr(DeliveryMode.home.label)),
                trailing: Text(ad.homeFee == 0
                    ? context.tr('Gratuite')
                    : formatDa(ad.homeFee!)),
              ),
            if (ad.stopDeskFee != null)
              ListTile(
                leading: const Icon(Icons.storefront_outlined),
                title: Text(context.tr(DeliveryMode.stopdesk.label)),
                trailing: Text(ad.stopDeskFee == 0
                    ? context.tr('Gratuite')
                    : formatDa(ad.stopDeskFee!)),
              ),
          ]),
        ),
        const SizedBox(height: 12),
        Callout(
          level: ReportLevel.ok,
          title: context.tr('Achat protégé par CarAudit365'),
          body: context.tr(
              'Tu paies sur la plateforme (Edahabia ou CIB). Le vendeur et toi restez anonymes jusqu\'à la confirmation du paiement : ensuite vous voyez vos coordonnées et pouvez discuter. Le vendeur est payé après ta confirmation de réception.'),
        ),
        const SizedBox(height: 90),
      ]),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: mine
              ? OutlinedButton.icon(
                  onPressed: ad.published
                      ? () async {
                          await ref.read(proCloudProvider).removePart(ad.id);
                          if (context.mounted) Navigator.pop(context);
                        }
                      : null,
                  icon: const Icon(Icons.delete_outline),
                  label: Text(context.tr('Retirer l\'annonce')))
              : FilledButton.icon(
                  key: const Key('part-buy'),
                  onPressed: ad.published
                      ? () => me == null
                          ? goLogin(context)
                          : marketPush(context, BuyPartScreen(ad: ad))
                      : null,
                  icon: const Icon(Icons.shopping_cart_checkout),
                  label: Text(ad.published
                      ? context.tr('Acheter · {p}', {'p': formatDa(ad.price)})
                      : context.tr('Article vendu')),
                ),
        ),
      ),
    );
  }
}

// ───────────────────────── Achat (livraison + paiement) ─────────────────

class BuyPartScreen extends ConsumerStatefulWidget {
  final PartAd ad;
  const BuyPartScreen({super.key, required this.ad});

  @override
  ConsumerState<BuyPartScreen> createState() => _BuyPartState();
}

class _BuyPartState extends ConsumerState<BuyPartScreen> {
  late DeliveryMode _mode =
      widget.ad.homeFee != null ? DeliveryMode.home : DeliveryMode.stopdesk;
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _commune = TextEditingController();
  final _address = TextEditingController();
  final _stopdesk = TextEditingController();
  String? _wilaya;
  String? _error;

  @override
  void initState() {
    super.initState();
    _name.text = ref.read(currentMarketUserProvider)?.name ?? '';
  }

  @override
  void dispose() {
    for (final c in [_name, _phone, _commune, _address, _stopdesk]) {
      c.dispose();
    }
    super.dispose();
  }

  int get _fee =>
      (_mode == DeliveryMode.home
          ? widget.ad.homeFee
          : widget.ad.stopDeskFee) ??
      0;

  String? _check() {
    if (_name.text.trim().length < 2) return 'Indique ton nom et prénom.';
    if (!validDzMobile(_phone.text)) {
      return 'Numéro de mobile invalide (05, 06 ou 07 + 8 chiffres).';
    }
    if (_wilaya == null) return 'Choisis la wilaya.';
    if (_mode == DeliveryMode.home &&
        (_commune.text.trim().isEmpty || _address.text.trim().length < 4)) {
      return 'Indique la commune et l\'adresse de livraison.';
    }
    if (_mode == DeliveryMode.stopdesk && _stopdesk.text.trim().length < 2) {
      return 'Indique l\'agence stop desk (société et commune).';
    }
    return null;
  }

  Future<void> _pay() async {
    final e = _check();
    setState(() => _error = e == null ? null : context.tr(e));
    if (e != null) return;
    final ship = Shipping(
      name: _name.text,
      phone: _phone.text.replaceAll(RegExp(r'[\s.-]'), ''),
      wilaya: _wilaya!,
      commune: _commune.text,
      address: _address.text,
      stopdesk: _stopdesk.text,
    );
    final total = widget.ad.price + _fee;
    final pay = await payOnServer(context, ref,
        summary: '${widget.ad.title} · ${formatDa(total)}',
        checkout: (api, method, locale) => api.orderCheckout(
            partId: widget.ad.id,
            delivery: _mode.name,
            shipping: ship.toMap(),
            method: method,
            locale: locale));
    if (pay == null || !pay.paid || !mounted) return;
    if (pay.order == 'refundDue') {
      await showPaymentResult(
          context,
          false,
          context.tr(
              'Cet article a été vendu juste avant ton paiement. Tu seras remboursé intégralement.'));
      return;
    }
    await showPaymentResult(
        context,
        true,
        context.tr(
            'Paiement confirmé ! Les coordonnées du vendeur sont dans « Mes achats » et tu peux lui écrire.'));
    if (mounted) {
      Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const OrdersScreen(sales: false)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final ad = widget.ad;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Acheter'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Row(children: [
          PartPhoto(ad, size: 56),
          const SizedBox(width: 12),
          Expanded(
              child: Text(ad.title,
                  style: const TextStyle(fontWeight: FontWeight.w700))),
        ]),
        const MarketSection('Mode de livraison'),
        for (final m in DeliveryMode.values)
          if ((m == DeliveryMode.home ? ad.homeFee : ad.stopDeskFee) != null)
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(
                    color: _mode == m ? CaTheme.yellow : Colors.transparent,
                    width: 2),
              ),
              child: RadioListTile<DeliveryMode>(
                value: m,
                groupValue: _mode,
                onChanged: (v) => setState(() => _mode = v!),
                title: Text(context.tr(m.label),
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(context.tr(m == DeliveryMode.home
                    ? 'Livré à ton adresse.'
                    : 'Tu récupères le colis dans l\'agence de ton choix.')),
                secondary: Text(formatDa(
                    (m == DeliveryMode.home ? ad.homeFee : ad.stopDeskFee)!)),
              ),
            ),
        const MarketSection('Destinataire',
            subtitle:
                'Transmis au vendeur seulement après la confirmation du paiement.'),
        TextField(
            controller: _name,
            decoration:
                InputDecoration(labelText: context.tr('Nom et prénom'))),
        const SizedBox(height: 10),
        TextField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(
                labelText: context.tr('Téléphone mobile'),
                hintText: '0555 12 34 56')),
        const SizedBox(height: 10),
        FilterPickField(
            label: 'Wilaya',
            value: _wilaya,
            onTap: () async {
              final v = await pickFrom<String>(
                  context, 'Wilaya', kWilayaNames, (s) => s);
              if (v != null) setState(() => _wilaya = v);
            }),
        if (_mode == DeliveryMode.home) ...[
          TextField(
              controller: _commune,
              decoration: InputDecoration(labelText: context.tr('Commune'))),
          const SizedBox(height: 10),
          TextField(
              controller: _address,
              decoration: InputDecoration(
                  labelText: context.tr('Adresse (rue, cité, bâtiment)'))),
        ] else
          TextField(
              controller: _stopdesk,
              decoration: InputDecoration(
                  labelText: context.tr('Agence stop desk'),
                  hintText: context.tr('Ex. Yalidine El Khroub'))),
        const MarketSection('Récapitulatif'),
        CaCard(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            _line(context, 'Article', formatDa(ad.price)),
            _line(context, 'Livraison',
                _fee == 0 ? context.tr('Gratuite') : formatDa(_fee)),
            const Divider(),
            _line(context, 'Total à payer', formatDa(ad.price + _fee),
                bold: true),
          ]),
        ),
        if (_error != null) ...[
          const SizedBox(height: 10),
          Text(_error!, style: const TextStyle(color: CaTheme.danger)),
        ],
        const SizedBox(height: 14),
        FilledButton.icon(
          key: const Key('part-pay'),
          onPressed: _pay,
          icon: const Icon(Icons.lock_outline),
          label:
              Text(context.tr('Payer {p}', {'p': formatDa(ad.price + _fee)})),
        ),
        const SizedBox(height: 8),
        Text(
            context.tr(
                'Paiement sécurisé par Chargily Pay. Ton nom et ton numéro restent cachés au vendeur jusqu\'au paiement.'),
            textAlign: TextAlign.center,
            style: TextStyle(color: context.muted, fontSize: 12.5)),
      ]),
    );
  }
}

Widget _line(BuildContext context, String l, String v, {bool bold = false}) =>
    Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(children: [
        Expanded(
            child: Text(context.tr(l),
                style: TextStyle(fontWeight: bold ? FontWeight.w700 : null))),
        Text(v,
            style: CaTheme.mono(
                size: bold ? 16 : 14,
                weight: bold ? FontWeight.w700 : FontWeight.w500)),
      ]),
    );

// ───────────────────────── Vendre une pièce ─────────────────────────

class SellPartScreen extends ConsumerStatefulWidget {
  const SellPartScreen({super.key});

  @override
  ConsumerState<SellPartScreen> createState() => _SellPartState();
}

class _SellPartState extends ConsumerState<SellPartScreen> {
  final _title = TextEditingController();
  final _price = TextEditingController();
  final _compat = TextEditingController();
  final _desc = TextEditingController();
  final _homeFee = TextEditingController(text: '600');
  final _deskFee = TextEditingController(text: '400');
  final _contactName = TextEditingController();
  final _contactPhone = TextEditingController();
  final _payout = TextEditingController();
  PartCategory _cat = PartCategory.spareParts;
  ItemCondition _cond = ItemCondition.used;
  bool _home = true, _desk = true;
  String? _wilaya;
  final _media = MediaDraft(maxPhotos: 6, maxVideos: 3);
  bool _sending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final u = ref.read(currentMarketUserProvider);
    _contactName.text = u?.name ?? '';
  }

  @override
  void dispose() {
    for (final c in [
      _title,
      _price,
      _compat,
      _desc,
      _homeFee,
      _deskFee,
      _contactName,
      _contactPhone,
      _payout
    ]) {
      c.dispose();
    }
    _media.dispose();
    super.dispose();
  }

  String? _check() {
    if (_title.text.trim().length < 3) return 'Indique le nom de l\'article.';
    if (_int(_price.text) <= 0) return 'Indique le prix en DA.';
    if (_wilaya == null) return 'Choisis la wilaya.';
    if (!_home && !_desk) {
      return 'Propose au moins un mode de livraison (domicile ou stop desk).';
    }
    if ((_home && _int(_homeFee.text) > 5000) ||
        (_desk && _int(_deskFee.text) > 5000)) {
      return 'Frais de livraison : 5 000 DA au maximum.';
    }
    if (_contactName.text.trim().length < 2 ||
        !validDzMobile(_contactPhone.text)) {
      return 'Indique ton nom et un numéro de mobile valide (révélés à l\'acheteur après paiement).';
    }
    return null;
  }

  Future<void> _submit(bool pro, SellerQuota quota) async {
    final user = ref.read(currentMarketUserProvider);
    if (user == null) return goLogin(context);
    if (!pro && quota.partsLeft() <= 0) {
      return showLimitReached(context,
          'Un particulier peut publier 10 articles par mois. Pour vendre davantage, crée un compte professionnel (commerçant inscrit au registre du commerce).');
    }
    final e = _check();
    setState(() => _error = e == null ? null : context.tr(e));
    if (e != null) return;
    setState(() => _sending = true);
    try {
      final cloud = ref.read(proCloudProvider);
      final (keys, vids) = await _media.upload(cloud);
      final ad = await cloud.submitPart(
        PartAd(
          id: '',
          ownerUid: user.uid,
          sellerType: pro ? SellerType.pro : SellerType.individual,
          title: _title.text,
          category: _cat,
          condition: _cond,
          price: _int(_price.text),
          wilaya: _wilaya!,
          compatibility: _compat.text,
          description: _desc.text,
          photos: keys,
          videos: vids,
          homeFee: _home ? _int(_homeFee.text) : null,
          stopDeskFee: _desk ? _int(_deskFee.text) : null,
          createdAt: DateTime.now(),
        ),
        contactName: _contactName.text.trim(),
        contactPhone: _contactPhone.text.replaceAll(RegExp(r'[\s.-]'), ''),
        payout: _payout.text.trim(),
        quota: quota,
      );
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => PartAdScreen(ad: ad)));
    } catch (_) {
      if (mounted) {
        setState(() => _error = context.tr(
            'Publication refusée : limite atteinte ou connexion impossible. Réessaie.'));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (ref.watch(currentMarketUserProvider) == null) {
      return Scaffold(
        appBar: AppBar(title: Text(context.tr('Vendre une pièce'))),
        body: Center(
            child: FilledButton(
                onPressed: () => goLogin(context),
                child: Text(context.tr('Se connecter')))),
      );
    }
    final pro = ref.watch(proActiveProvider);
    final quota = ref.watch(myQuotaProvider).valueOrNull ?? const SellerQuota();
    final price = _int(_price.text);
    final com = commissionFor(_cat, price);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Vendre une pièce'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Callout(
          level: pro
              ? ReportLevel.ok
              : (quota.partsLeft() > 0
                  ? ReportLevel.unknown
                  : ReportLevel.warning),
          title: pro
              ? context.tr('Compte professionnel : annonces illimitées')
              : context.tr(
                  'Particulier : {n} annonce(s) restante(s) ce mois-ci',
                  {'n': quota.partsLeft()}),
          body: pro
              ? null
              : context.tr(
                  'Limite : 10 articles par mois. Au-delà, il faut un compte professionnel.'),
        ),
        const MarketSection('Article'),
        TextField(
            controller: _title,
            maxLength: 80,
            decoration: InputDecoration(
                labelText: context.tr('Nom de l\'article'),
                hintText: context.tr('Ex. Rétroviseur gauche Clio 4'))),
        Wrap(spacing: 8, runSpacing: 6, children: [
          for (final c in PartCategory.values)
            ChoiceChip(
              label: Text(context.tr(c.label)),
              selected: _cat == c,
              onSelected: (_) => setState(() => _cat = c),
            ),
        ]),
        const SizedBox(height: 10),
        Wrap(spacing: 8, children: [
          for (final c in ItemCondition.values)
            ChoiceChip(
              label: Text(context.tr(c.label)),
              selected: _cond == c,
              onSelected: (_) => setState(() => _cond = c),
            ),
        ]),
        const SizedBox(height: 10),
        TextField(
            controller: _price,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(labelText: context.tr('Prix (DA)'))),
        const SizedBox(height: 10),
        TextField(
            controller: _compat,
            decoration: InputDecoration(
                labelText:
                    context.tr('Compatibilité (marque, modèle, années)'))),
        const SizedBox(height: 10),
        TextField(
            controller: _desc,
            maxLines: 3,
            maxLength: 1500,
            decoration: InputDecoration(labelText: context.tr('Description'))),
        FilterPickField(
            label: 'Wilaya',
            value: _wilaya,
            onTap: () async {
              final v = await pickFrom<String>(
                  context, 'Wilaya', kWilayaNames, (s) => s);
              if (v != null) setState(() => _wilaya = v);
            }),
        const MarketSection('Photos et vidéos',
            subtitle:
                '6 photos et 3 vidéos au maximum. Touche un élément pour le remplacer ou le supprimer.'),
        MediaEditor(draft: _media),
        const MarketSection('Livraison proposée',
            subtitle:
                'L\'acheteur choisit au moment de l\'achat. Les frais s\'ajoutent au prix et te sont reversés.'),
        Card(
          child: Column(children: [
            SwitchListTile(
              value: _home,
              onChanged: (v) => setState(() => _home = v),
              title: Text(context.tr(DeliveryMode.home.label)),
            ),
            if (_home)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: TextField(
                    controller: _homeFee,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(
                        labelText: context.tr('Frais à domicile (DA)'))),
              ),
            const Divider(height: 1),
            SwitchListTile(
              value: _desk,
              onChanged: (v) => setState(() => _desk = v),
              title: Text(context.tr(DeliveryMode.stopdesk.label)),
            ),
            if (_desk)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: TextField(
                    controller: _deskFee,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(
                        labelText: context.tr('Frais stop desk (DA)'))),
              ),
          ]),
        ),
        const MarketSection('Coordonnées privées',
            subtitle:
                'Jamais affichées dans l\'annonce : révélées à l\'acheteur seulement après son paiement.'),
        TextField(
            controller: _contactName,
            decoration: InputDecoration(
                labelText:
                    context.tr(pro ? 'Nom de la boutique' : 'Nom et prénom'))),
        const SizedBox(height: 10),
        TextField(
            controller: _contactPhone,
            keyboardType: TextInputType.phone,
            decoration:
                InputDecoration(labelText: context.tr('Téléphone mobile'))),
        const SizedBox(height: 10),
        TextField(
            controller: _payout,
            decoration: InputDecoration(
                labelText: context.tr('CCP ou RIP pour recevoir le paiement'))),
        const MarketSection('Ce que tu reçois'),
        CaCard(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            _line(context, 'Prix de vente', formatDa(price)),
            _line(
                context,
                context.tr('Commission CarAudit365 ({r} %)',
                    {'r': kCommissionRates[_cat] ?? 0}),
                '− ${formatDa(com)}'),
            const Divider(),
            _line(context, 'Tu reçois (hors livraison)', formatDa(price - com),
                bold: true),
          ]),
        ),
        const SizedBox(height: 8),
        Text(
            context.tr(
                'Paiement obligatoire sur la plateforme. Tu es payé après la confirmation de réception par l\'acheteur.'),
            style: TextStyle(color: context.muted, fontSize: 12.5)),
        if (_error != null) ...[
          const SizedBox(height: 10),
          Text(_error!, style: const TextStyle(color: CaTheme.danger)),
        ],
        const SizedBox(height: 14),
        FilledButton.icon(
          key: const Key('part-publish'),
          onPressed: _sending ? null : () => _submit(pro, quota),
          icon: _sending
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.publish),
          label: Text(context.tr('Publier l\'annonce')),
        ),
      ]),
    );
  }
}

// ───────────────────────── Mes annonces de pièces ─────────────────────

class MyPartAdsScreen extends ConsumerWidget {
  const MyPartAdsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(myPartAdsProvider).valueOrNull ?? const [];
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Mes pièces en vente'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        if (list.isEmpty)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Text(context.tr('Aucune annonce pour le moment.'),
                textAlign: TextAlign.center),
          ),
        for (final a in list) ...[
          PartAdTile(a),
          if (a.published)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: BoostButton(
                  target: BoostTarget.part,
                  id: a.id,
                  title: a.title,
                  until: a.boostUntil),
            ),
        ],
        const SizedBox(height: 10),
        FilledButton.icon(
          onPressed: () => marketPush(context, const SellPartScreen()),
          icon: const Icon(Icons.add),
          label: Text(context.tr('Vendre une pièce ou un accessoire')),
        ),
      ]),
    );
  }
}

// ───────────────────────── Commandes ─────────────────────────

class OrdersScreen extends ConsumerWidget {
  final bool sales;
  const OrdersScreen({super.key, required this.sales});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list =
        ref.watch(sales ? mySalesProvider : myPurchasesProvider).valueOrNull ??
            const [];
    final shown =
        list.where((o) => o.status != OrderStatus.awaitingPayment).toList();
    return Scaffold(
      appBar:
          AppBar(title: Text(context.tr(sales ? 'Mes ventes' : 'Mes achats'))),
      body: shown.isEmpty
          ? Center(
              child: Text(context.tr(sales
                  ? 'Aucune vente pour le moment.'
                  : 'Aucun achat pour le moment.')))
          : ListView(padding: const EdgeInsets.all(16), children: [
              for (final o in shown)
                Card(
                  child: ListTile(
                    leading: Icon(partIcon(o.category)),
                    title: Text(o.partTitle),
                    subtitle: Text(
                        '${context.tr(o.status.label)} · ${formatDa(sales ? o.sellerNet : o.amount)}'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => marketPush(
                        context, OrderScreen(orderId: o.id, sales: sales)),
                  ),
                ),
            ]),
    );
  }
}

class OrderScreen extends ConsumerStatefulWidget {
  final String orderId;
  final bool sales;
  const OrderScreen({super.key, required this.orderId, required this.sales});

  @override
  ConsumerState<OrderScreen> createState() => _OrderScreenState();
}

class _OrderScreenState extends ConsumerState<OrderScreen> {
  final _tracking = TextEditingController();

  @override
  void dispose() {
    _tracking.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final list = ref
            .watch(widget.sales ? mySalesProvider : myPurchasesProvider)
            .valueOrNull ??
        const [];
    final o = list.where((x) => x.id == widget.orderId).firstOrNull;
    if (o == null) {
      return Scaffold(
          appBar: AppBar(),
          body: const Center(child: CircularProgressIndicator()));
    }
    final threads = ref.watch(chatThreadsProvider).valueOrNull ?? const [];
    final thread = threads
        .where((t) => t.id == ChatThread.idFor(o.partId, o.buyerUid))
        .firstOrNull;
    final reviewed =
        (ref.watch(sellerReviewsProvider(o.sellerUid)).valueOrNull ?? const [])
            .any((r) => r.id == o.id);
    final steps = [
      OrderStatus.paid,
      OrderStatus.shipped,
      OrderStatus.received,
    ];
    final s = o.shipping;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Commande'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text(o.partTitle,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        if (o.status == OrderStatus.refundDue)
          Callout(
              level: ReportLevel.warning,
              title: context.tr(o.status.label),
              body: context.tr(
                  'L\'article a été vendu juste avant ton paiement. CarAudit365 te rembourse intégralement.'))
        else
          Row(children: [
            for (final st in steps) ...[
              Expanded(
                child: Column(children: [
                  Icon(
                      o.status.index >= st.index
                          ? Icons.check_circle
                          : Icons.radio_button_unchecked,
                      color: o.status.index >= st.index
                          ? CaTheme.success
                          : context.muted),
                  const SizedBox(height: 4),
                  Text(context.tr(st.label),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 12)),
                ]),
              ),
            ],
          ]),
        const MarketSection('Montants'),
        CaCard(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            _line(context, 'Article', formatDa(o.price)),
            _line(
                context, context.tr(o.delivery.label), formatDa(o.deliveryFee)),
            _line(context, 'Total payé', formatDa(o.amount),
                bold: !widget.sales),
            if (widget.sales) ...[
              const Divider(),
              _line(
                  context,
                  context.tr('Commission CarAudit365 ({r} %)',
                      {'r': o.commissionRate}),
                  '− ${formatDa(o.commission)}'),
              _line(context, 'Tu reçois', formatDa(o.sellerNet), bold: true),
            ],
          ]),
        ),
        if (widget.sales) ...[
          const MarketSection('Livrer à'),
          CaCard(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  InfoRow(context.tr('Destinataire'), s.name),
                  InfoRow(context.tr('Téléphone'), s.phone),
                  InfoRow(context.tr('Wilaya'), s.wilaya),
                  if (o.delivery == DeliveryMode.home)
                    InfoRow(context.tr('Adresse'), '${s.address}, ${s.commune}')
                  else
                    InfoRow(context.tr('Agence stop desk'), s.stopdesk),
                ]),
          ),
        ] else if (o.sellerPhone.isNotEmpty) ...[
          const MarketSection('Vendeur'),
          CaCard(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  InfoRow(context.tr('Nom'), o.sellerName),
                  InfoRow(context.tr('Téléphone'), o.sellerPhone),
                ]),
          ),
        ],
        if (o.tracking.isNotEmpty) ...[
          const SizedBox(height: 8),
          InfoRow(context.tr('N° de suivi'), o.tracking),
        ],
        const SizedBox(height: 14),
        if (thread != null)
          OutlinedButton.icon(
            onPressed: () => marketPush(context, ChatScreen(thread: thread)),
            icon: const Icon(Icons.chat_bubble_outline),
            label: Text(context.tr(
                widget.sales ? 'Écrire à l\'acheteur' : 'Écrire au vendeur')),
          ),
        const SizedBox(height: 10),
        if (widget.sales && o.status == OrderStatus.paid) ...[
          TextField(
              controller: _tracking,
              decoration: InputDecoration(
                  labelText: context.tr('N° de suivi du colis (facultatif)'))),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: () async {
              await ref
                  .read(proCloudProvider)
                  .markShipped(o.id, _tracking.text);
              ref.read(pushServiceProvider).notify(PushKind.orderShipped, o.id);
            },
            icon: const Icon(Icons.local_shipping_outlined),
            label: Text(context.tr('Marquer comme expédiée')),
          ),
        ],
        if (!widget.sales && o.status == OrderStatus.shipped)
          FilledButton.icon(
            onPressed: () async {
              await ref.read(proCloudProvider).markReceived(o.id);
              ref
                  .read(pushServiceProvider)
                  .notify(PushKind.orderReceived, o.id);
            },
            icon: const Icon(Icons.inventory_outlined),
            label: Text(context.tr('J\'ai reçu l\'article')),
          ),
        if (!widget.sales && o.status == OrderStatus.received) ...[
          if (!reviewed)
            FilledButton.icon(
              key: const Key('order-rate'),
              onPressed: () => rateSeller(context, ref,
                  reviewId: o.id,
                  kind: 'order',
                  sellerUid: o.sellerUid,
                  subjectTitle: o.partTitle),
              icon: const Icon(Icons.star_outline_rounded),
              label: Text(context.tr('Noter le vendeur')),
            )
          else
            Callout(
                level: ReportLevel.ok,
                title: context.tr('Merci ! Tu as noté ce vendeur.')),
        ],
        if (!widget.sales && o.status != OrderStatus.awaitingPayment)
          Center(
            child: TextButton.icon(
              onPressed: () => reportSeller(context, ref,
                  sellerUid: o.sellerUid,
                  subjectId: o.id,
                  subjectTitle: o.partTitle),
              icon: const Icon(Icons.flag_outlined, size: 18),
              label: Text(context.tr('Signaler un problème avec le vendeur')),
            ),
          ),
      ]),
    );
  }
}
