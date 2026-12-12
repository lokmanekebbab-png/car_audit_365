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
import 'package:caraudit/ui/login_screen.dart';
import 'package:caraudit/ui/payment/offers_screen.dart';
import 'package:caraudit/ui/widgets/ca_widgets.dart';
import 'package:caraudit/ui/insurance/insurance_screen.dart';
import 'package:caraudit/safety/sos.dart';
import 'package:caraudit/ui/safety/emergency_contact_screen.dart';
import 'package:caraudit/ui/safety/incident_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Onglet « Compte ».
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
            {Widget? trailing,
            Key? key,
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
      appBar: AppBar(title: Text(context.tr('Compte'))),
      body: RadarBackdrop(
          child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _ProfileCard(user: user),
          const SizedBox(height: 14),
          _BalanceCard(
              credits: account.credits,
              onBuy: () => push(const OffersScreen())),
          const SizedBox(height: 16),
          group(label: 'Rapports', children: [
            tile(Icons.receipt_long_outlined, 'Facturation',
                onTap: () => push(const _InvoicesScreen())),
            tile(Icons.bar_chart, "Historique d'utilisation",
                onTap: () => push(const _UsageScreen())),
          ]),
          group(label: 'Assurance', children: [
            tile(Icons.shield_outlined, 'Assurance auto',
                onTap: () => push(const InsuranceScreen())),
          ]),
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
          group(label: 'Apparence', children: [
            SwitchListTile(
              key: const Key('sound-switch'),
              secondary: const Icon(Icons.music_note_outlined),
              title: Text(context.tr('Son au démarrage'),
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(context.tr(
                  "Joue la signature sonore CarAudit365 à l'ouverture (jamais en mode silencieux).")),
              value: account.startupSound,
              onChanged: notifier.setStartupSound,
            ),
            SwitchListTile(
              key: const Key('search-sound-switch'),
              secondary: const Icon(Icons.radar),
              title: Text(context.tr('Son radar pendant la recherche'),
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(context.tr(
                  "Joue l'effet sonore radar quand tu lances la recherche d'une voiture.")),
              value: account.searchSound,
              onChanged: notifier.setSearchSound,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
              child: SegmentedButton<ThemeMode>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                      value: ThemeMode.system,
                      icon: const Icon(Icons.brightness_auto),
                      label: Text(context.tr('Système'))),
                  ButtonSegment(
                      value: ThemeMode.light,
                      icon: const Icon(Icons.light_mode),
                      label: Text(context.tr('Clair'))),
                  ButtonSegment(
                      value: ThemeMode.dark,
                      icon: const Icon(Icons.dark_mode),
                      label: Text(context.tr('Sombre'))),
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
            tile(null, 'Contacte-nous',
                onTap: () => push(const ContactScreen())),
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
            if (user != null && ref.read(creditsApiProvider) != null)
              tile(Icons.delete_forever_outlined, 'Supprimer mon compte',
                  key: const Key('delete-account'),
                  color: CaTheme.danger,
                  onTap: () => deleteAccountFlow(context, ref)),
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
          ]),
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
        CircleAvatar(
          radius: 26,
          backgroundColor: CaTheme.yellow,
          foregroundImage:
              u.photoUrl == null ? null : NetworkImage(u.photoUrl!),
          child: Text(initials,
              style: const TextStyle(
                  color: CaTheme.ink,
                  fontWeight: FontWeight.w800,
                  fontSize: 20)),
        ),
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
            const SizedBox(height: 4),
            Row(children: [
              const Icon(Icons.verified, size: 15, color: CaTheme.success),
              const SizedBox(width: 4),
              Text(context.tr('Connecté avec Google'),
                  style: const TextStyle(fontSize: 12.5)),
            ]),
          ]),
        ),
      ]),
    );
  }
}

/// Suppression définitive du compte (exigée par Google Play) : serveur
/// (Firestore, photos, compte Google/e-mail) puis données du téléphone.
Future<void> deleteAccountFlow(BuildContext context, WidgetRef ref) async {
  final yes = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      icon: const Icon(Icons.warning_amber_rounded,
          color: CaTheme.danger, size: 40),
      title: Text(c.tr('Supprimer ton compte ?')),
      content: Text(c.tr(
          'Ton compte et toutes ses données seront supprimés définitivement : crédits restants, rapports achetés, factures, carnet d’entretien (véhicules, dépenses, photos, vidéos), contact d’urgence et réglages sauvegardés. Les crédits ne sont pas remboursés. Cette action est irréversible.')),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(c.tr('Annuler'))),
        FilledButton(
            key: const Key('delete-account-confirm'),
            style: FilledButton.styleFrom(backgroundColor: CaTheme.danger),
            onPressed: () => Navigator.pop(c, true),
            child: Text(c.tr('Supprimer définitivement'))),
      ],
    ),
  );
  if (yes != true || !context.mounted) return;
  final api = ref.read(creditsApiProvider);
  if (api == null) return;
  showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()));
  try {
    await api.deleteAccount().timeout(const Duration(seconds: 60));
  } catch (_) {
    if (!context.mounted) return;
    Navigator.of(context, rootNavigator: true).pop();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(context.tr(
            'Suppression impossible pour le moment. Vérifie ta connexion et réessaie.'))));
    return;
  }
  await ref.read(accountProvider.notifier).wipeAccountData();
  await ref.read(emergencyContactProvider.notifier).clear();
  await const SosNative().configure(null);
  await ref.read(authServiceProvider).signOut();
  await GuestMode.set(false);
  await const FlutterSecureStorage().delete(key: 'token');
  ref.read(authProvider.notifier).setToken('');
  if (!context.mounted) return;
  Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
  ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(context.tr('Ton compte a été supprimé.'))));
}
