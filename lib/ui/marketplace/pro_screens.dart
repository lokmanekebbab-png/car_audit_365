import 'dart:typed_data';

import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/marketplace/market_cloud.dart';
import 'package:caraudit/marketplace/market_models.dart';
import 'package:caraudit/marketplace/pro_cloud.dart';
import 'package:caraudit/marketplace/pro_models.dart';
import 'package:caraudit/report/car_report.dart';
import 'package:caraudit/report/offers.dart';
import 'package:caraudit/ui/login_screen.dart';
import 'package:caraudit/ui/marketplace/market_widgets.dart';
import 'package:caraudit/ui/marketplace/parts_market_screens.dart';
import 'package:caraudit/ui/marketplace/review_screens.dart';
import 'package:caraudit/ui/marketplace/parts_screens.dart' show kWilayaNames;
import 'package:caraudit/ui/payment/chargily_payment.dart';
import 'package:caraudit/ui/widgets/ca_widgets.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

String fmtDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

Uint8List _shrink(Uint8List raw) {
  var im = img.decodeImage(raw);
  if (im == null) return raw;
  im = img.bakeOrientation(im);
  final m = im.width > im.height ? im.width : im.height;
  if (m > 1600) {
    im = im.width >= im.height
        ? img.copyResize(im, width: 1600)
        : img.copyResize(im, height: 1600);
  }
  im.exif = img.ExifData();
  return Uint8List.fromList(img.encodeJpg(im, quality: 80));
}

/// Photo réduite (1600 px, JPEG, sans EXIF ni position GPS).
Future<Uint8List> compressPhoto(XFile f) async =>
    compute(_shrink, await f.readAsBytes());

Future<XFile?> pickPhoto(BuildContext context) async {
  final src = await showModalBottomSheet<ImageSource>(
    context: context,
    showDragHandle: true,
    builder: (c) => SafeArea(
      child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: Text(c.tr('Prendre une photo')),
            onTap: () => Navigator.pop(c, ImageSource.camera)),
        ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: Text(c.tr('Choisir dans la galerie')),
            onTap: () => Navigator.pop(c, ImageSource.gallery)),
      ])),
    ),
  );
  if (src == null) return null;
  return ImagePicker().pickImage(source: src, imageQuality: 90);
}

Future<void> goLogin(BuildContext context) =>
    Navigator.of(context, rootNavigator: true)
        .push(MaterialPageRoute(builder: (_) => const LoginScreen()));

/// Fenêtre « limite atteinte » : propose le compte professionnel.
Future<void> showLimitReached(BuildContext context, String body) =>
    showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        icon: const Icon(Icons.storefront_outlined, size: 44),
        title: Text(c.tr('Limite des particuliers atteinte')),
        content: Text(c.tr(body)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c),
              child: Text(c.tr('Plus tard'))),
          FilledButton(
            onPressed: () {
              Navigator.pop(c);
              marketPush(context, const ProSpaceScreen());
            },
            child: Text(c.tr('Passer professionnel')),
          ),
        ],
      ),
    );

/// Paie (ou prolonge) l'abonnement professionnel.
Future<void> payProSubscription(BuildContext context, WidgetRef ref) async {
  final pay = await payOnServer(context, ref,
      summary:
          '${context.tr('Abonnement professionnel · 30 jours')} · ${formatDa(kProMonthlyPrice)}',
      checkout: (api, method, locale) =>
          api.proCheckout(method: method, locale: locale));
  if (pay == null || !pay.paid || !context.mounted) return;
  final e = pay.expiresAt;
  await showPaymentResult(
      context,
      true,
      context.tr('Abonnement professionnel actif jusqu\'au {date}.',
          {'date': e == null ? '—' : fmtDate(e.toLocal())}));
}

// ───────────────────────── Carte d'état du compte pro ─────────────────────

class ProStatusCard extends ConsumerWidget {
  const ProStatusCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentMarketUserProvider);
    final pro = ref.watch(myProProvider).valueOrNull;
    final now = DateTime.now();
    if (user == null) {
      return _box(context,
          icon: Icons.account_circle_outlined,
          color: context.muted,
          title: 'Connecte-toi pour créer ton compte professionnel.',
          action: FilledButton(
              onPressed: () => goLogin(context),
              child: Text(context.tr('Se connecter'))));
    }
    if (pro == null) {
      return _box(context,
          icon: Icons.add_business_outlined,
          color: CaTheme.yellow,
          title: 'Ajoute le compte professionnel',
          body:
              'Même compte, avantages en plus. Magasins de pièces et accessoires, showrooms : importe ton registre du commerce, ton NIF et ton NIS, puis paie {p} par mois. Tu gardes tous les avantages du compte personnel.',
          args: {'p': formatDa(kProMonthlyPrice)},
          action: FilledButton.icon(
            key: const Key('pro-apply'),
            onPressed: () => marketPush(context, const ProApplyScreen()),
            icon: const Icon(Icons.upload_file),
            label: Text(context.tr('Passer professionnel')),
          ));
    }
    return switch (pro.status) {
      ProStatus.pending when !pro.paid(now) => _box(context,
          icon: Icons.verified_outlined,
          color: CaTheme.yellow,
          title: 'Documents reçus : active ton abonnement',
          body:
              '{name} · paie {p} pour 30 jours et profite tout de suite des avantages pro. L\'équipe CarAudit365 vérifie ensuite ton RC, ton NIF et ton NIS.',
          args: {'name': pro.businessName, 'p': formatDa(kProMonthlyPrice)},
          action: FilledButton.icon(
            key: const Key('pro-pay'),
            onPressed: () => payProSubscription(context, ref),
            icon: const Icon(Icons.credit_card),
            label: Text(
                context.tr('Payer {p}', {'p': formatDa(kProMonthlyPrice)})),
          )),
      ProStatus.pending => _box(context,
          icon: Icons.verified,
          color: CaTheme.success,
          title: '{name} · professionnel actif',
          body:
              'Abonnement actif jusqu\'au {date} ({n} jours). Vérification de tes documents en cours.',
          args: {
            'name': pro.businessName,
            'date': fmtDate(pro.paidUntil!),
            'n': pro.daysLeft(now)
          },
          action: OutlinedButton(
              onPressed: () =>
                  marketPush(context, ProApplyScreen(initial: pro)),
              child: Text(context.tr('Voir ma demande')))),
      ProStatus.none => _box(context,
          icon: Icons.hourglass_top,
          color: CaTheme.warning,
          title: 'Documents en cours de vérification',
          body:
              '{name} · demande envoyée le {date}. Tu seras activé dès que l\'équipe CarAudit365 aura vérifié ton registre du commerce, ton NIF et ton NIS.',
          args: {
            'name': pro.businessName,
            'date': pro.submittedAt == null ? '—' : fmtDate(pro.submittedAt!)
          },
          action: OutlinedButton(
              onPressed: () =>
                  marketPush(context, ProApplyScreen(initial: pro)),
              child: Text(context.tr('Voir ma demande')))),
      ProStatus.rejected => _box(context,
          icon: Icons.error_outline,
          color: CaTheme.danger,
          title: 'Demande refusée',
          body: pro.reviewNote.isEmpty
              ? 'Un document est illisible ou ne correspond pas. Corrige ta demande puis renvoie-la.'
              : 'Motif : {note}',
          args: {'note': pro.reviewNote},
          action: FilledButton(
              onPressed: () =>
                  marketPush(context, ProApplyScreen(initial: pro)),
              child: Text(context.tr('Corriger ma demande')))),
      ProStatus.approved when !pro.paid(now) => _box(context,
          icon: Icons.verified_outlined,
          color: CaTheme.success,
          title: 'Compte validé : active ton abonnement',
          body: pro.paidUntil == null
              ? '{name} est vérifié. Active l\'abonnement professionnel ({p} / 30 jours) pour vendre sans limite.'
              : 'Ton abonnement a expiré le {date}. Renouvelle-le pour vendre sans limite.',
          args: {
            'name': pro.businessName,
            'p': formatDa(kProMonthlyPrice),
            'date': pro.paidUntil == null ? '' : fmtDate(pro.paidUntil!)
          },
          action: FilledButton.icon(
            key: const Key('pro-pay'),
            onPressed: () => payProSubscription(context, ref),
            icon: const Icon(Icons.credit_card),
            label: Text(
                context.tr('Payer {p}', {'p': formatDa(kProMonthlyPrice)})),
          )),
      _ => _box(context,
          icon: Icons.verified,
          color: CaTheme.success,
          title: '{name} · professionnel vérifié',
          body:
              'Abonnement actif jusqu\'au {date} ({n} jours). Annonces illimitées.',
          args: {
            'name': pro.businessName,
            'date': fmtDate(pro.paidUntil!),
            'n': pro.daysLeft(now)
          },
          action: OutlinedButton(
              onPressed: () => payProSubscription(context, ref),
              child: Text(context.tr('Prolonger de 30 jours')))),
    };
  }

  Widget _box(BuildContext context,
      {required IconData icon,
      required Color color,
      required String title,
      String? body,
      Map<String, Object>? args,
      required Widget action}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(context.isDark ? .14 : .10),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withOpacity(.45)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Icon(icon,
              color: color == CaTheme.yellow && !context.isDark
                  ? CaTheme.ink
                  : color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(context.tr(title, args),
                style:
                    const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
          ),
        ]),
        if (body != null) ...[
          const SizedBox(height: 8),
          Text(context.tr(body, args), style: const TextStyle(height: 1.35)),
        ],
        const SizedBox(height: 12),
        action,
      ]),
    );
  }
}

// ───────────────────────── Espace professionnel ─────────────────────────

class ProSpaceScreen extends ConsumerWidget {
  const ProSpaceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pro = ref.watch(myProProvider).valueOrNull;
    final active = pro?.active() ?? false;
    final admin = ref.watch(isMarketAdminProvider).valueOrNull ?? false;
    void locked() => showDialog<void>(
          context: context,
          builder: (c) => AlertDialog(
            title: Text(c.tr('Réservé aux professionnels')),
            content: Text(c.tr(
                'Cet outil s\'ouvre quand ton compte professionnel est validé et ton abonnement actif.')),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(c), child: const Text('OK'))
            ],
          ),
        );
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Espace professionnel'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text(
            context.tr(
                'Concessionnaires, distributeurs, magasins de pièces, importateurs, grossistes et fabricants.'),
            style: TextStyle(color: context.muted, height: 1.4)),
        const SizedBox(height: 12),
        const ProStatusCard(),
        const SizedBox(height: 12),
        Card(
          child: Column(children: [
            MarketMenuRow(
                icon: Icons.store_outlined,
                label: 'Ma boutique',
                trailing: active ? null : 'PRO',
                onTap: active
                    ? () => marketPush(context, const MyPartAdsScreen())
                    : locked),
            const Divider(height: 1),
            MarketMenuRow(
                icon: Icons.add_box_outlined,
                label: 'Vendre une pièce ou un accessoire',
                onTap: () => marketPush(context, const SellPartScreen())),
            const Divider(height: 1),
            MarketMenuRow(
                icon: Icons.local_shipping_outlined,
                label: 'Mes ventes à expédier',
                onTap: () =>
                    marketPush(context, const OrdersScreen(sales: true))),
            const Divider(height: 1),
            MarketMenuRow(
                icon: Icons.storefront_outlined,
                label: 'Mon showroom',
                trailing: active ? null : 'PRO',
                onTap: locked),
            const Divider(height: 1),
            MarketMenuRow(
                icon: Icons.insights_outlined,
                label: 'Statistiques',
                trailing: active ? null : 'PRO',
                onTap: locked),
          ]),
        ),
        if (admin) ...[
          const SizedBox(height: 12),
          Card(
            child: Column(children: [
              MarketMenuRow(
                  icon: Icons.admin_panel_settings_outlined,
                  label: 'Administration : comptes professionnels',
                  onTap: () => marketPush(context, const AdminProScreen())),
              const Divider(height: 1),
              MarketMenuRow(
                  icon: Icons.payments_outlined,
                  label: 'Administration : vendeurs à payer',
                  onTap: () => marketPush(context, const AdminPayoutsScreen())),
              const Divider(height: 1),
              MarketMenuRow(
                  icon: Icons.flag_outlined,
                  label: 'Administration : signalements',
                  onTap: () => marketPush(context, const AdminReportsScreen())),
            ]),
          ),
        ],
        const MarketSection('Particulier ou professionnel'),
        const SellerLimitsTable(),
        const MarketSection('Commission sur les ventes de pièces',
            subtitle:
                'Paiement obligatoire sur CarAudit365. Commission prélevée sur le prix de l\'article, pas sur la livraison.'),
        const CommissionTable(),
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
}

/// Tableau des droits et limites particulier / professionnel.
class SellerLimitsTable extends StatelessWidget {
  const SellerLimitsTable({super.key});

  @override
  Widget build(BuildContext context) {
    final rows = [
      ('Voitures', '1 tous les 3 mois', 'Illimité'),
      ('Pièces et accessoires', '10 par mois', 'Illimité'),
      ('Documents exigés', 'Pièce d\'identité', 'RC, NIF, NIS'),
      ('Prix', 'Gratuit', '{p} / mois'),
      ...kSellerRights.where((r) => r.$1 != 'Gérer plusieurs véhicules'),
    ];
    Widget cell(String t, {bool head = false, bool value = false}) {
      final c = switch (t) {
        'Oui' || 'Avancées' || 'Illimité' => CaTheme.success,
        'Non' => CaTheme.danger,
        _ => null,
      };
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Text(context.tr(t, {'p': formatDa(kProMonthlyPrice)}),
            style: TextStyle(
                fontSize: 13,
                fontWeight: head || value ? FontWeight.w700 : null,
                color: value ? c : null)),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Table(
          columnWidths: const {
            0: FlexColumnWidth(1.7),
            1: FlexColumnWidth(1.4),
            2: FlexColumnWidth(1.5),
          },
          defaultVerticalAlignment: TableCellVerticalAlignment.middle,
          children: [
            TableRow(children: [
              cell('Fonctionnalité', head: true),
              cell('Particulier', head: true),
              cell('Professionnel', head: true),
            ]),
            for (final (f, a, b) in rows)
              TableRow(children: [
                cell(f),
                cell(a, value: true),
                cell(b, value: true),
              ]),
          ],
        ),
      ),
    );
  }
}

class CommissionTable extends StatelessWidget {
  const CommissionTable({super.key});

  @override
  Widget build(BuildContext context) => Card(
        child: Column(children: [
          for (final e in kCommissionRates.entries)
            ListTile(
              dense: true,
              title: Text(context.tr(e.key.label)),
              trailing: Text('${e.value} %',
                  style: CaTheme.mono(size: 15, weight: FontWeight.w700)),
            ),
        ]),
      );
}

// ───────────────────────── Demande de compte pro ─────────────────────────

class ProApplyScreen extends ConsumerStatefulWidget {
  final ProAccount? initial;
  const ProApplyScreen({super.key, this.initial});

  @override
  ConsumerState<ProApplyScreen> createState() => _ProApplyState();
}

class _ProApplyState extends ConsumerState<ProApplyScreen> {
  late final _name = TextEditingController(text: widget.initial?.businessName);
  late final _rc = TextEditingController(text: widget.initial?.rc);
  late final _nif = TextEditingController(text: widget.initial?.nif);
  late final _nis = TextEditingController(text: widget.initial?.nis);
  late final _address = TextEditingController(text: widget.initial?.address);
  late final _phone = TextEditingController(text: widget.initial?.phone);
  late ProActivity _activity = widget.initial?.activity ?? ProActivity.parts;
  late String? _wilaya =
      (widget.initial?.wilaya.isEmpty ?? true) ? null : widget.initial!.wilaya;
  late final Map<String, String> _keys = {...?widget.initial?.docs};
  final Map<String, Uint8List> _scans = {};
  bool _certify = false;
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_name, _rc, _nif, _nis, _address, _phone]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _check() {
    if (_name.text.trim().length < 2) return 'Indique le nom commercial.';
    if (!validRc(_rc.text)) {
      return 'Numéro de registre du commerce invalide (ex. 24B0074622-00/25).';
    }
    if (!validNif(_nif.text)) return 'NIF invalide : 15 à 20 chiffres.';
    if (!validNis(_nis.text)) return 'NIS invalide : 12 à 20 chiffres.';
    if (_wilaya == null) return 'Choisis la wilaya.';
    for (final (k, _) in kProDocs) {
      if (!_scans.containsKey(k) && !_keys.containsKey(k)) {
        return 'Ajoute la photo ou le scan des 3 documents.';
      }
    }
    if (!_certify) return 'Certifie que les informations sont exactes.';
    return null;
  }

  Future<void> _submit() async {
    final user = ref.read(currentMarketUserProvider);
    if (user == null) return goLogin(context);
    final e = _check();
    setState(() => _error = e == null ? null : context.tr(e));
    if (e != null) return;
    setState(() => _sending = true);
    try {
      final cloud = ref.read(proCloudProvider);
      for (final s in _scans.entries) {
        _keys[s.key] = await cloud.uploadProDoc(s.key, s.value);
      }
      await cloud.submitPro(ProAccount(
        uid: user.uid,
        businessName: _name.text,
        activity: _activity,
        rc: _rc.text,
        nif: _nif.text,
        nis: _nis.text,
        wilaya: _wilaya!,
        address: _address.text,
        phone: _phone.text,
        docs: _keys,
        displayName: user.displayName,
      ));
      if (!mounted) return;
      // Paiement immédiat : les avantages pro s'activent dès le paiement,
      // la vérification des documents se fait ensuite.
      if (!(widget.initial?.paid() ?? false)) {
        await payProSubscription(context, ref);
      }
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(context.tr(
              'Demande envoyée. Nous vérifions tes documents (24 à 48 h ouvrées).'))));
    } catch (_) {
      if (mounted) {
        setState(() => _error = context.tr(
            'Envoi impossible pour le moment. Vérifie ta connexion puis réessaie.'));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _scan(String kind) async {
    final f = await pickPhoto(context);
    if (f == null) return;
    final b = await compressPhoto(f);
    if (mounted) setState(() => _scans[kind] = b);
  }

  @override
  Widget build(BuildContext context) {
    if (ref.watch(currentMarketUserProvider) == null) {
      return Scaffold(
        appBar: AppBar(title: Text(context.tr('Compte professionnel'))),
        body: Center(
          child: FilledButton(
              onPressed: () => goLogin(context),
              child: Text(context.tr('Se connecter'))),
        ),
      );
    }
    final editing = widget.initial != null;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Compte professionnel'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text(
            context.tr(
                'Réservé aux commerçants inscrits au registre du commerce : magasins de pièces de rechange et d\'accessoires, showrooms automobiles.'),
            style: TextStyle(color: context.muted, height: 1.4)),
        if (editing) ...[
          const SizedBox(height: 10),
          Callout(
              level: ReportLevel.warning,
              title: context.tr(
                  'Toute modification repasse en vérification avant d\'être réactivée.')),
        ],
        const MarketSection('Activité'),
        Wrap(spacing: 8, runSpacing: 6, children: [
          for (final a in ProActivity.values)
            ChoiceChip(
              label: Text(context.tr(a.label)),
              selected: _activity == a,
              onSelected: (_) => setState(() => _activity = a),
            ),
        ]),
        const MarketSection('Entreprise'),
        TextField(
            controller: _name,
            decoration: InputDecoration(
                labelText: context.tr('Nom commercial (enseigne)'))),
        const SizedBox(height: 10),
        TextField(
            controller: _rc,
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(
                labelText: context.tr('N° du registre du commerce (RC)'),
                hintText: '24B0074622-00/25')),
        const SizedBox(height: 10),
        TextField(
            controller: _nif,
            keyboardType: TextInputType.number,
            decoration:
                InputDecoration(labelText: context.tr('NIF (15 chiffres)'))),
        const SizedBox(height: 10),
        TextField(
            controller: _nis,
            keyboardType: TextInputType.number,
            decoration:
                InputDecoration(labelText: context.tr('NIS (15 chiffres)'))),
        const SizedBox(height: 10),
        FilterPickField(
            label: 'Wilaya',
            value: _wilaya,
            onTap: () async {
              final v = await pickFrom<String>(
                  context, 'Wilaya', kWilayaNames, (s) => s);
              if (v != null) setState(() => _wilaya = v);
            }),
        TextField(
            controller: _address,
            decoration: InputDecoration(labelText: context.tr('Adresse'))),
        const SizedBox(height: 10),
        TextField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(
                labelText: context.tr('Téléphone professionnel'))),
        const MarketSection('Documents fiscaux',
            subtitle:
                'Photo nette ou scan de chaque document. Ils restent privés : seule l\'équipe de vérification CarAudit365 peut les voir.'),
        for (final (k, label) in kProDocs)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              key: Key('pro-doc-$k'),
              leading: _scans[k] != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: Image.memory(_scans[k]!,
                          width: 44, height: 44, fit: BoxFit.cover))
                  : Icon(
                      _keys.containsKey(k)
                          ? Icons.check_circle
                          : Icons.upload_file,
                      color: _keys.containsKey(k) ? CaTheme.success : null),
              title: Text(context.tr(label)),
              subtitle: Text(context.tr(_scans[k] != null
                  ? 'Prêt à envoyer'
                  : _keys.containsKey(k)
                      ? 'Déjà envoyé · touche pour remplacer'
                      : 'Ajouter une photo ou un scan')),
              trailing: const Icon(Icons.add_a_photo_outlined),
              onTap: () => _scan(k),
            ),
          ),
        const SizedBox(height: 6),
        CheckboxListTile(
          value: _certify,
          onChanged: (v) => setState(() => _certify = v ?? false),
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
          title: Text(context.tr(
              'Je certifie que ces informations et documents sont exacts et à jour. Je comprends que l\'abonnement professionnel ({p} / mois) est payable après validation.',
              {'p': formatDa(kProMonthlyPrice)})),
        ),
        if (_error != null) ...[
          const SizedBox(height: 6),
          Text(_error!, style: const TextStyle(color: CaTheme.danger)),
        ],
        const SizedBox(height: 12),
        FilledButton.icon(
          key: const Key('pro-submit'),
          onPressed: _sending ? null : _submit,
          icon: _sending
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.send),
          label: Text(context.tr('Envoyer pour vérification')),
        ),
      ]),
    );
  }
}

// ───────────────────────── Administration ─────────────────────────

class AdminProScreen extends ConsumerWidget {
  const AdminProScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(_adminProsProvider).valueOrNull ?? const [];
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Comptes professionnels'))),
      body: list.isEmpty
          ? Center(child: Text(context.tr('Aucune demande pour le moment.')))
          : ListView(padding: const EdgeInsets.all(16), children: [
              for (final p in list)
                Card(
                  child: ListTile(
                    title: Text(p.businessName),
                    subtitle: Text(
                        '${context.tr(p.activity.label)} · ${p.wilaya}\n${context.tr(p.status.label)}'),
                    isThreeLine: true,
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => marketPush(context, AdminProDetail(pro: p)),
                  ),
                ),
            ]),
    );
  }
}

final _adminProsProvider = StreamProvider<List<ProAccount>>(
    (ref) => ref.watch(proCloudProvider).proApplications());

class AdminProDetail extends ConsumerStatefulWidget {
  final ProAccount pro;
  const AdminProDetail({super.key, required this.pro});

  @override
  ConsumerState<AdminProDetail> createState() => _AdminProDetailState();
}

class _AdminProDetailState extends ConsumerState<AdminProDetail> {
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _review(bool ok) async {
    await ref
        .read(proCloudProvider)
        .reviewPro(widget.pro.uid, approve: ok, note: _note.text);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.pro;
    return Scaffold(
      appBar: AppBar(title: Text(p.businessName)),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        CaCard(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            InfoRow(context.tr('Demandeur'), p.displayName),
            InfoRow(context.tr('Activité'), context.tr(p.activity.label)),
            InfoRow('RC', p.rc),
            InfoRow('NIF', p.nif),
            InfoRow('NIS', p.nis),
            InfoRow(context.tr('Wilaya'), p.wilaya),
            InfoRow(context.tr('Adresse'), p.address),
            InfoRow(context.tr('Téléphone'), p.phone),
            InfoRow(context.tr('Statut'), context.tr(p.status.label)),
            if (p.paidUntil != null)
              InfoRow(
                  context.tr('Abonnement jusqu\'au'), fmtDate(p.paidUntil!)),
          ]),
        ),
        const MarketSection('Documents fiscaux'),
        for (final (k, label) in kProDocs)
          if (p.docs[k] != null) _DocPreview(label: label, docKey: p.docs[k]!),
        const SizedBox(height: 12),
        TextField(
            controller: _note,
            decoration: InputDecoration(
                labelText: context.tr('Motif (en cas de refus)'))),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: OutlinedButton(
                onPressed: () => _review(false),
                child: Text(context.tr('Refuser'))),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FilledButton(
                onPressed: () => _review(true),
                child: Text(context.tr('Valider'))),
          ),
        ]),
      ]),
    );
  }
}

class _DocPreview extends ConsumerWidget {
  final String label;
  final String docKey;
  const _DocPreview({required this.label, required this.docKey});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final f = ref.watch(_proDocProvider(docKey));
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.only(bottom: 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Text(context.tr(label),
              style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
        f.when(
          data: (b) => InteractiveViewer(child: Image.memory(b)),
          loading: () => const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator())),
          error: (_, __) => Padding(
              padding: const EdgeInsets.all(12),
              child: Text(context.tr('Document illisible ou introuvable.'))),
        ),
      ]),
    );
  }
}

final _proDocProvider = FutureProvider.family<Uint8List, String>(
    (ref, k) => ref.watch(proCloudProvider).downloadProDoc(k));

class AdminPayoutsScreen extends ConsumerWidget {
  const AdminPayoutsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(_payoutsProvider).valueOrNull ?? const [];
    final total = list.fold<int>(0, (s, o) => s + o.commission);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Vendeurs à payer'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text(context.tr('Commissions encaissées : {a}', {'a': formatDa(total)}),
            style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        if (list.isEmpty) Text(context.tr('Aucun paiement en attente.')),
        for (final o in list)
          Card(
            child: ListTile(
              title: Text(o.partTitle),
              subtitle: Text(
                  '${context.tr(o.status.label)} · ${context.tr('À reverser')} ${formatDa(o.sellerNet)} · ${context.tr('Commission')} ${formatDa(o.commission)} (${o.commissionRate} %)'),
              trailing: o.status == OrderStatus.received
                  ? TextButton(
                      onPressed: () =>
                          ref.read(proCloudProvider).markPaidOut(o.id),
                      child: Text(context.tr('Payé')))
                  : null,
            ),
          ),
        const SizedBox(height: 8),
        Text(
            context.tr(
                'Le vendeur est payé après la confirmation de réception par l\'acheteur. Les coordonnées de versement (CCP / RIP) sont dans la fiche privée de l\'annonce.'),
            style: TextStyle(color: context.muted, fontSize: 12.5)),
      ]),
    );
  }
}

final _payoutsProvider = StreamProvider<List<PartOrder>>(
    (ref) => ref.watch(proCloudProvider).payoutsDue());
