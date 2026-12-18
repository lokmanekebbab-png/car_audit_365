import 'package:caraudit/api/credits/credits_api.dart';
import 'package:caraudit/auth/auth_service.dart';
import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/providers/auth_provider.dart';
import 'package:caraudit/report/account_store.dart';
import 'package:caraudit/report/car_report.dart';
import 'package:caraudit/report/offers.dart';
import 'package:caraudit/ui/account/contact_screen.dart';
import 'package:caraudit/ui/account/legal_screen.dart';
import 'package:caraudit/ui/account/legal_texts.dart';
import 'package:caraudit/ui/account/network_diagnostic_screen.dart';
import 'package:caraudit/ui/guide/guide_screen.dart';
import 'package:caraudit/ui/login_screen.dart';
import 'package:caraudit/ui/marketplace/social_screens.dart';
import 'package:caraudit/ui/payment/offers_screen.dart';
import 'package:caraudit/ui/widgets/ca_widgets.dart';
import 'package:caraudit/ui/insurance/insurance_screen.dart';
import 'package:caraudit/safety/sos.dart';
import 'package:caraudit/ui/safety/emergency_contact_screen.dart';
import 'package:caraudit/ui/safety/incident_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:caraudit/marketplace/social.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:caraudit/maintenance/maintenance_repository.dart';
import 'package:caraudit/ui/maintenance/maintenance_screen.dart';
import 'package:caraudit/ui/marketplace/market_widgets.dart';
import 'package:caraudit/ui/marketplace/reels_screens.dart';
import 'package:caraudit/ui/marketplace/spaces_screens.dart';

/// Menu ☰ du profil : sécurité (SOS), facturation, apparence, langue, aide,
/// mentions légales et déconnexion.
class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(accountProvider);
    final notifier = ref.read(accountProvider.notifier);
    final sosContact = ref.watch(emergencyContactProvider);
    final user = ref.watch(authUserProvider).valueOrNull ??
        ref.read(authServiceProvider).currentUser;
    void push(Widget w) =>
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => w));

    Widget group({String? label, required List<Widget> children}) => Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (label != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                child: RadarLabel(context.tr(label)),
              ),
            CaCard(
              padding: EdgeInsets.zero,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: children),
            ),
          ]),
        );

    Widget tile(IconData? icon, String title,
            {Key? key,
            Widget? trailing,
            VoidCallback? onTap,
            Color? color,
            String? subtitle}) =>
        ListTile(
          key: key,
          leading: icon == null
              ? null
              : Icon(icon, color: color ?? context.muted, size: 22),
          title: Text(context.tr(title),
              style: TextStyle(fontWeight: FontWeight.w600, color: color)),
          subtitle: subtitle == null ? null : Text(subtitle),
          trailing: trailing ?? const Icon(Icons.chevron_right),
          onTap: onTap,
        );

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Menu'))),
      body: RadarBackdrop(
          child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          group(label: 'Sécurité', children: [
            tile(Icons.sos, 'Signaler un incident',
                color: CaTheme.danger,
                onTap: () => push(const IncidentScreen())),
            tile(Icons.contact_emergency_outlined, "Contact d'urgence",
                subtitle: sosContact == null
                    ? context.tr('Aucun : personne ne sera prévenu')
                    : '${sosContact.name} · ${sosContact.phone}',
                onTap: () => push(const EmergencyContactScreen())),
            SwitchListTile(
              key: const Key('fall-switch'),
              secondary: const Icon(Icons.vibration),
              title: Text(context.tr('Détection de chute'),
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(context.tr(
                  "Si le téléphone détecte une chute ou un choc violent pendant que l'application est ouverte, il te demande si tout va bien.")),
              value: account.fallDetection,
              onChanged: notifier.setFallDetection,
            ),
          ]),
          group(label: 'Rapports', children: [
            tile(Icons.receipt_long_outlined, 'Facturation',
                onTap: () => push(const _InvoicesScreen())),
            tile(Icons.bar_chart, "Historique d'utilisation",
                onTap: () => push(const _UsageScreen())),
          ]),
          group(label: 'Apparence', children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
              child: SegmentedButton<ThemeMode>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                      value: ThemeMode.system,
                      icon: const Icon(Icons.brightness_auto),
                      label: _OneLine(context.tr('Système'))),
                  ButtonSegment(
                      value: ThemeMode.light,
                      icon: const Icon(Icons.light_mode),
                      label: _OneLine(context.tr('Clair'))),
                  ButtonSegment(
                      value: ThemeMode.dark,
                      icon: const Icon(Icons.dark_mode),
                      label: _OneLine(context.tr('Sombre'))),
                ],
                selected: {account.themeMode},
                onSelectionChanged: (s) => notifier.setThemeMode(s.first),
              ),
            ),
          ]),
          group(label: 'Langue', children: [
            tile(Icons.language, context.lang.nativeName,
                onTap: () => _pickLanguage(context, ref)),
          ]),
          group(label: 'Aide', children: [
            tile(Icons.help_outline, "Guide d'utilisation",
                key: const Key('account-guide'),
                onTap: () => push(const GuideScreen())),
            tile(null, 'Contacte-nous',
                onTap: () => push(const ContactScreen())),
            tile(Icons.network_check, 'Diagnostic réseau',
                key: const Key('account-network'),
                onTap: () => push(const NetworkDiagnosticScreen())),
          ]),
          group(label: 'Juridique', children: [
            tile(null, 'Politique de confidentialité',
                onTap: () =>
                    push(const LegalScreen(kind: LegalDocKind.privacy))),
            tile(null, "Conditions générales d'utilisation",
                onTap: () => push(const LegalScreen(kind: LegalDocKind.terms))),
            tile(null, 'Cookies',
                onTap: () =>
                    push(const LegalScreen(kind: LegalDocKind.cookies))),
          ]),
          group(children: [
            tile(null,
                user != null ? 'Déconnexion' : 'Quitter le mode sans compte',
                onTap: () async {
              await ref.read(authServiceProvider).signOut();
              if (ref.read(creditsApiProvider) != null) {
                // Les crédits appartiennent au compte : on ne les garde pas.
                await notifier.setServerCredits(0, unlocked: const []);
              }
              await GuestMode.set(false);
              await const FlutterSecureStorage().delete(key: 'token');
              ref.read(authProvider.notifier).setToken('');
              if (!context.mounted) return;
              Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (_) => false);
            }),
          ]),
          const SizedBox(height: 10),
          const Center(child: CaLogoTitle(height: 26)),
          const SizedBox(height: 4),
          Center(
              child: Text('Version 1.0.0',
                  style: TextStyle(color: context.muted, fontSize: 12))),
          const SizedBox(height: 20),
        ],
      )),
    );
  }

  void _pickLanguage(BuildContext context, WidgetRef ref) =>
      showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (c) => SafeArea(
          child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
            ListTile(
              title: Text(c.tr('Langue du téléphone')),
              trailing: ref.read(accountProvider).lang == null
                  ? const Icon(Icons.check)
                  : null,
              onTap: () {
                ref.read(accountProvider.notifier).setLang(null);
                Navigator.pop(c);
              },
            ),
            for (final l in AppLang.values)
              ListTile(
                title: Text(l.nativeName),
                trailing: ref.read(accountProvider).lang == l
                    ? const Icon(Icons.check)
                    : null,
                onTap: () {
                  ref.read(accountProvider.notifier).setLang(l);
                  Navigator.pop(c);
                },
              ),
          ])),
        ),
      );
}

class _InvoicesScreen extends ConsumerWidget {
  const _InvoicesScreen();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final invoices = ref.watch(accountProvider).invoices;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Facturation'))),
      body: invoices.isEmpty
          ? _Empty(
              icon: Icons.receipt_long_outlined,
              title: context.tr("Tu n'as pas encore de factures"),
              body: context.tr(
                  'Une fois ton premier achat effectué, les informations de ta facture apparaîtront ici.'))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final i in invoices) ...[
                  CaCard(
                    child: Row(children: [
                      const Icon(Icons.receipt_long_outlined),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                  context.tr(
                                      i.reports == 1
                                          ? '1 rapport'
                                          : '{n} rapports',
                                      {'n': i.reports}),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700)),
                              Text(
                                  '${formatDateTime(i.date)} · ${i.method.toUpperCase()}',
                                  style: TextStyle(color: context.muted)),
                              Text('Chargily : ${i.id}',
                                  style: TextStyle(
                                      color: context.muted, fontSize: 11)),
                            ]),
                      ),
                      Text(formatDa(i.amount),
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                    ]),
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            ),
    );
  }
}

class _UsageScreen extends ConsumerWidget {
  const _UsageScreen();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reports = ref.watch(accountProvider).reports;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr("Historique d'utilisation"))),
      body: reports.isEmpty
          ? _Empty(
              icon: Icons.bar_chart,
              title: context.tr("Vous n'avez pas encore de rapports"),
              body: context
                  .tr('Chaque rapport obtenu avec un crédit apparaîtra ici.'))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final r in reports)
                  ListTile(
                    leading: const Icon(Icons.description_outlined),
                    title: Text(r.title),
                    subtitle:
                        Text('${r.vin}\n${formatDateTime(r.generatedAt)}'),
                    isThreeLine: true,
                  ),
              ],
            ),
    );
  }
}

class _Empty extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  const _Empty({required this.icon, required this.title, required this.body});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(16),
        child: CaCard(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 64, color: CaTheme.yellow),
            const SizedBox(height: 14),
            Text(title,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text(body,
                textAlign: TextAlign.center,
                style: TextStyle(color: context.muted)),
          ]),
        ),
      );
}

/// Compte Google connecté, ou invitation à se connecter.
/// Solde de rapports + les 3 offres, façon « instrument ».
class _BalanceCard extends StatelessWidget {
  final int credits;
  final VoidCallback onBuy;
  const _BalanceCard({required this.credits, required this.onBuy});

  @override
  Widget build(BuildContext context) {
    final accent = context.isDark ? CaTheme.yellow : CaTheme.ink;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.cs.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: CaTheme.yellow.withOpacity(.55)),
        ),
        child: Row(children: [
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              RadarLabel(context.tr('Solde')),
              const SizedBox(height: 6),
              Text.rich(TextSpan(children: [
                TextSpan(
                    text: '$credits',
                    style: CaTheme.mono(
                        size: 32, weight: FontWeight.w700, color: accent)),
                TextSpan(
                    text: '  ${context.tr('rapports')}',
                    style: CaTheme.mono(size: 14, color: context.muted)),
              ])),
            ]),
          ),
          PillButton(label: context.tr('Recharger'), onPressed: onBuy),
        ]),
      ),
      const SizedBox(height: 16),
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
        child: RadarLabel(context.tr('Offres · Edahabia / CIB')),
      ),
      Row(children: [
        for (final o in kReportOffers) ...[
          if (o != kReportOffers.first) const SizedBox(width: 8),
          Expanded(
            child: InkWell(
              onTap: onBuy,
              borderRadius: BorderRadius.circular(16),
              child: Stack(clipBehavior: Clip.none, children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: context.cs.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                        color: o.popular ? CaTheme.yellow : context.cs.outline,
                        width: o.popular ? 1.6 : 1),
                  ),
                  child: Column(children: [
                    Text('${o.reports}',
                        style: CaTheme.mono(
                            size: 22,
                            weight: FontWeight.w700,
                            color: o.popular ? accent : null)),
                    const SizedBox(height: 4),
                    Text(formatDa(o.totalPrice),
                        style: CaTheme.mono(size: 12, color: context.muted)),
                  ]),
                ),
                if (o.discountPercent != null)
                  Positioned(
                    top: -9,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                            color: CaTheme.yellow,
                            borderRadius: BorderRadius.circular(5)),
                        child: Text('-${o.discountPercent}%',
                            style: CaTheme.mono(
                                size: 10,
                                weight: FontWeight.w700,
                                color: CaTheme.ink)),
                      ),
                    ),
                  ),
              ]),
            ),
          ),
        ],
      ]),
    ]);
  }
}

class _ProfileCard extends StatelessWidget {
  final AppUser? user;
  const _ProfileCard({required this.user});

  @override
  Widget build(BuildContext context) {
    final u = user;
    if (u == null) {
      return CaCard(
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            CircleAvatar(
                radius: 24,
                backgroundColor: context.surfaceAlt,
                child: Icon(Icons.person_outline, color: context.muted)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.tr('Mode sans compte'),
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text(
                        context.tr(
                            'Connecte-toi avec Google pour retrouver tes rapports sur un autre téléphone.'),
                        style: TextStyle(color: context.muted, fontSize: 13)),
                  ]),
            ),
          ]),
          const SizedBox(height: 12),
          FilledButton(
            key: const Key('account-sign-in'),
            onPressed: () => Navigator.of(context, rootNavigator: true)
                .push(MaterialPageRoute(builder: (_) => const LoginScreen())),
            child: Text(context.tr('Continuer avec Google')),
          ),
        ]),
      );
    }
    final initials =
        u.displayName.isEmpty ? '?' : u.displayName[0].toUpperCase();
    return CaCard(
      child: Row(children: [
        Consumer(builder: (context, ref, _) {
          final mine = ref.watch(myProfileProvider).valueOrNull;
          if (mine != null && mine.avatar.isNotEmpty) {
            return GestureDetector(
              onTap: () => openPublicProfile(context, mine),
              child: UserAvatar(
                  uid: mine.uid,
                  name: mine.name,
                  radius: 26,
                  avatarKey: mine.avatar),
            );
          }
          return GestureDetector(
            onTap: mine == null ? null : () => openPublicProfile(context, mine),
            child: CircleAvatar(
              radius: 26,
              backgroundColor: CaTheme.yellow,
              foregroundImage: u.photoUrl == null
                  ? null
                  : NetworkImage(u.photoUrl!,
                      webHtmlElementStrategy: WebHtmlElementStrategy.fallback),
              child: Text(initials,
                  style: const TextStyle(
                      color: CaTheme.ink,
                      fontWeight: FontWeight.w800,
                      fontSize: 20)),
            ),
          );
        }),
        const SizedBox(width: 14),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(u.displayName,
                style:
                    const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            if (u.email != null)
              Text(u.email!,
                  style: TextStyle(color: context.muted, fontSize: 13)),
            // Identifiant attribué automatiquement à l'inscription.
            Consumer(builder: (c, ref, _) {
              final p = ref.watch(myProfileProvider).valueOrNull;
              if (p == null) return const SizedBox.shrink();
              return InkWell(
                key: const Key('profile-id'),
                onTap: () async {
                  await Clipboard.setData(ClipboardData(text: p.code));
                  if (c.mounted) {
                    ScaffoldMessenger.of(c).showSnackBar(
                        SnackBar(content: Text(c.tr('Identifiant copié'))));
                  }
                },
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  alignment: AlignmentDirectional.centerStart,
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Flexible(
                      child: Text('${c.tr('Mon identifiant')} ',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: c.muted, fontSize: 13)),
                    ),
                    Text(p.code,
                        style: CaTheme.mono(
                            size: 14,
                            weight: FontWeight.w700,
                            letterSpacing: 2)),
                    const SizedBox(width: 4),
                    Icon(Icons.copy, size: 14, color: c.muted),
                  ]),
                ),
              );
            }),
            const SizedBox(height: 4),
            Row(children: [
              const Icon(Icons.verified, size: 15, color: CaTheme.success),
              const SizedBox(width: 4),
              Flexible(
                child: Text(context.tr('Connecté avec Google'),
                    style: const TextStyle(fontSize: 12.5)),
              ),
            ]),
          ]),
        ),
      ]),
    );
  }
}

/// Libellé sur une seule ligne, réduit si la police du téléphone est grande.
class _OneLine extends StatelessWidget {
  final String text;
  const _OneLine(this.text);

  @override
  Widget build(BuildContext context) => FittedBox(
      fit: BoxFit.scaleDown, child: Text(text, maxLines: 1, softWrap: false));
}

/// Onglet « Profil » : compte, crédits, carnet d'entretien, communauté,
/// favoris et annonces. Les paramètres et la sécurité sont dans le menu ☰.
/// Haut du profil : photo de couverture et photo de profil, modifiables
/// (icône appareil photo sur chacune).
class _MyPhotosHeader extends ConsumerStatefulWidget {
  const _MyPhotosHeader();

  @override
  ConsumerState<_MyPhotosHeader> createState() => _MyPhotosHeaderState();
}

class _MyPhotosHeaderState extends ConsumerState<_MyPhotosHeader> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final p = ref.watch(myProfileProvider).valueOrNull;
    if (p == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: ColoredBox(
          color: Theme.of(context).cardColor,
          child: Column(children: [
            ProfileHeaderPhotos(
              key: const Key('my-profile-photos'),
              profile: p,
              mine: true,
              busy: _busy,
              onPick: (cover) async {
                setState(() => _busy = true);
                try {
                  await changeProfilePhoto(context, ref, p, cover: cover);
                } finally {
                  if (mounted) setState(() => _busy = false);
                }
              },
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
              child: Text(
                  _busy
                      ? context.tr('Envoi de la photo…')
                      : context.tr(
                          'Touche l\'appareil photo pour changer ta photo de profil ou de couverture.'),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: context.muted, fontSize: 12.5)),
            ),
          ]),
        ),
      ),
    );
  }
}

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(accountProvider);
    final user = ref.watch(authUserProvider).valueOrNull ??
        ref.read(authServiceProvider).currentUser;
    void push(Widget w) =>
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => w));
    final name = user?.displayName ?? '';
    Widget tile(IconData icon, String title, VoidCallback onTap, {Key? key}) =>
        ListTile(
          key: key,
          leading: Icon(icon, color: context.muted, size: 22),
          title: Text(context.tr(title),
              style: const TextStyle(fontWeight: FontWeight.w600)),
          trailing: const Icon(Icons.chevron_right),
          onTap: onTap,
        );
    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        title: Text(
            name.isEmpty
                ? context.tr('Profil')
                : (name.contains('@') ? name.split('@').first : name),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          IconButton(
            key: const Key('profile-menu'),
            tooltip: context.tr('Menu'),
            onPressed: () => push(const AccountScreen()),
            icon: const Icon(Icons.menu),
          ),
        ],
      ),
      body: RadarBackdrop(
        child: ListView(
          key: const Key('profile-scroll'),
          padding: const EdgeInsets.all(16),
          children: [
            const _MyPhotosHeader(),
            _ProfileCard(user: user),
            const SizedBox(height: 14),
            _BalanceCard(
                credits: account.credits,
                onBuy: () => push(const OffersScreen())),
            const SizedBox(height: 16),
            _LogbookCard(onOpen: () => push(const MaintenanceScreen())),
            const SizedBox(height: 16),
            const CommunityGroup(),
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
              child: RadarLabel(context.tr('Mon activité')),
            ),
            CaCard(
              padding: EdgeInsets.zero,
              child: Column(children: [
                tile(Icons.favorite_border, 'Mes favoris',
                    () => marketPush(context, const FavoritesScreen()),
                    key: const Key('profile-favorites')),
                tile(Icons.sell_outlined, 'Mes annonces',
                    () => marketPush(context, const MyListingsScreen())),
                tile(Icons.video_library_outlined, 'Mes Reels',
                    () => marketPush(context, const MyReelsScreen())),
                tile(Icons.person_outline, 'Mon espace',
                    () => marketPush(context, const MySpaceScreen())),
                tile(Icons.shield_outlined, 'Assurance auto',
                    () => push(const InsuranceScreen())),
              ]),
            ),
            const SizedBox(height: 16),
            // Raccourci sécurité (aussi dans le menu ☰).
            CaCard(
              padding: EdgeInsets.zero,
              child: ListTile(
                key: const Key('profile-sos'),
                leading: const Icon(Icons.sos, color: CaTheme.danger),
                title: Text(context.tr('Signaler un incident'),
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, color: CaTheme.danger)),
                subtitle: Text(context.tr('Vol, accident, contact d\'urgence')),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => push(const IncidentScreen()),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

/// Grande carte « Carnet d'entretien » avec les véhicules du garage.
class _LogbookCard extends ConsumerWidget {
  final VoidCallback onOpen;
  const _LogbookCard({required this.onOpen});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cars = ref.watch(myVehiclesProvider).valueOrNull ?? const [];
    const ink = Color(0xFF141414);
    return Material(
      color: ink,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
              color:
                  CaTheme.yellow.withValues(alpha: context.isDark ? .45 : 0))),
      child: InkWell(
        key: const Key('profile-logbook'),
        borderRadius: BorderRadius.circular(18),
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
          child: Column(children: [
            Row(children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                    color: CaTheme.yellow,
                    borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.build_outlined,
                    size: 20, color: CaTheme.ink),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(context.tr("Carnet d'entretien"),
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w700)),
                      Text(
                          cars.isEmpty
                              ? context.tr(
                                  'Ajoute ta voiture pour suivre son entretien.')
                              : context.tr('{n} véhicule(s) suivi(s)',
                                  {'n': cars.length}),
                          style: const TextStyle(
                              color: Color(0xFFAAAAAA), fontSize: 12.5)),
                    ]),
              ),
              const Icon(Icons.chevron_right, color: CaTheme.yellow),
            ]),
            const SizedBox(height: 6),
            for (final c in cars.take(3))
              Container(
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: const BoxDecoration(
                    border: Border(top: BorderSide(color: Color(0x26FFFFFF)))),
                child: Row(children: [
                  BrandLogo(c.make, size: 34),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                        [c.make, c.model, if (c.year != null) '${c.year}']
                            .whereType<String>()
                            .where((x) => x.isNotEmpty)
                            .join(' '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w600)),
                  ),
                ]),
              ),
          ]),
        ),
      ),
    );
  }
}
