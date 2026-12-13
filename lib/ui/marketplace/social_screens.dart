// Communauté : type de compte, invitations et discussions entre utilisateurs.

import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/marketplace/chat_service.dart';
import 'package:caraudit/marketplace/market_cloud.dart';
import 'package:caraudit/marketplace/pro_cloud.dart';
import 'package:caraudit/marketplace/pro_models.dart';
import 'package:caraudit/marketplace/social.dart';
import 'package:caraudit/report/car_report.dart';
import 'package:caraudit/safety/safety_service.dart';
import 'package:caraudit/ui/marketplace/chat_screens.dart';
import 'package:caraudit/ui/marketplace/market_widgets.dart';
import 'package:caraudit/ui/marketplace/pro_screens.dart';
import 'package:caraudit/ui/widgets/ca_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

String _firstName(String s) {
  final t = s.contains('@') ? s.split('@').first : s.trim();
  return t.isEmpty ? '' : t.split(RegExp(r'\s+')).first;
}

/// Fenêtre « Particulier ou professionnel ? ».
Future<void> showAccountTypeSheet(BuildContext context, WidgetRef ref) async {
  final me = ref.read(currentMarketUserProvider);
  if (me == null) {
    await goLogin(context);
    return;
  }
  final current = ref.read(accountTypeProvider).valueOrNull;
  final picked = await showModalBottomSheet<AccountType>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (c) => AccountTypeChooser(current: current),
  );
  if (picked == null) return;
  await saveAccountType(ref.read(socialCloudProvider), me.uid, picked);
  ref.invalidate(accountTypeProvider);
  if (picked == AccountType.pro && context.mounted) {
    final pro = ref.read(myProProvider).valueOrNull;
    if (pro == null || pro.status != ProStatus.approved) {
      await Navigator.of(context, rootNavigator: true).push(
          MaterialPageRoute(builder: (_) => ProApplyScreen(initial: pro)));
    }
  }
}

class AccountTypeChooser extends StatelessWidget {
  final AccountType? current;
  const AccountTypeChooser({super.key, this.current});

  @override
  Widget build(BuildContext context) {
    Widget option(
        AccountType t, IconData icon, String title, List<String> pts) {
      final sel = current == t;
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: CaCard(
          key: Key('acct-${t.name}'),
          onTap: () => Navigator.pop(context, t),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            CircleAvatar(
              backgroundColor: CaTheme.yellow,
              foregroundColor: CaTheme.ink,
              child: Icon(icon),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Expanded(
                        child: Text(context.tr(title),
                            style: const TextStyle(
                                fontSize: 17, fontWeight: FontWeight.w800)),
                      ),
                      if (sel)
                        const Icon(Icons.check_circle, color: CaTheme.yellow),
                    ]),
                    const SizedBox(height: 6),
                    for (final p in pts)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Text('• ${context.tr(p)}',
                            style:
                                TextStyle(fontSize: 13, color: context.muted)),
                      ),
                  ]),
            ),
          ]),
        ),
      );
    }

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(context.tr('Quel type de compte ?'),
              style:
                  const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text(
              context
                  .tr('Tu pourras changer plus tard dans Compte › Communauté.'),
              style: TextStyle(color: context.muted)),
          const SizedBox(height: 16),
          option(AccountType.private, Icons.person_outline, 'Particulier', [
            'Gratuit',
            'Vérifier des véhicules, carnet d\'entretien, messagerie',
            'Vendre 1 voiture tous les 3 mois et 10 pièces par mois',
          ]),
          option(AccountType.pro, Icons.storefront_outlined, 'Professionnel', [
            'Magasins de pièces, accessoires et showrooms',
            'Registre du commerce, NIF et NIS vérifiés',
            'Ventes illimitées · 5 000 DA / mois',
          ]),
        ]),
      ),
    );
  }
}

/// Demande le type de compte une seule fois après la connexion, crée le
/// profil public (identifiant d'invitation) et la clé de messagerie.
class AccountTypePrompt extends ConsumerStatefulWidget {
  final Widget child;
  const AccountTypePrompt({super.key, required this.child});

  @override
  ConsumerState<AccountTypePrompt> createState() => _PromptState();
}

class _PromptState extends ConsumerState<AccountTypePrompt> {
  final Set<String> _asked = {};

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(currentMarketUserProvider);
    if (me != null) {
      ref.watch(myProfileProvider);
      final t = ref.watch(accountTypeProvider);
      if (t.hasValue && t.value == null && _asked.add(me.uid)) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          ref.read(chatServiceProvider).ensureKey(me.uid).catchError((_) => '');
          showAccountTypeSheet(context, ref);
        });
      }
    }
    return widget.child;
  }
}

/// Groupe « Communauté » de l'onglet Compte.
class CommunityGroup extends ConsumerWidget {
  const CommunityGroup({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(currentMarketUserProvider);
    final type = ref.watch(accountTypeProvider).valueOrNull;
    final profile = ref.watch(myProfileProvider).valueOrNull;
    final contacts = ref.watch(contactsProvider).valueOrNull ?? const [];
    final unread = ref.watch(unreadThreadsProvider);

    Widget tile(IconData icon, String title,
            {String? subtitle,
            Widget? trailing,
            VoidCallback? onTap,
            Key? key}) =>
        ListTile(
          key: key,
          leading: Icon(icon, color: context.muted, size: 22),
          title: Text(context.tr(title),
              style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: subtitle == null
              ? null
              : Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
          trailing: trailing ?? const Icon(Icons.chevron_right),
          onTap: onTap,
        );

    void push(Widget w) => marketPush(context, w);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
          child: RadarLabel(context.tr('Communauté')),
        ),
        CaCard(
          padding: EdgeInsets.zero,
          child: Column(children: [
            tile(Icons.badge_outlined, 'Type de compte',
                key: const Key('community-type'),
                subtitle: me == null
                    ? context.tr('Connecte-toi pour choisir')
                    : context.tr(switch (type) {
                        AccountType.pro => 'Professionnel',
                        AccountType.private => 'Particulier',
                        null => 'À choisir',
                      }),
                onTap: () => showAccountTypeSheet(context, ref)),
            tile(Icons.group_add_outlined, 'Inviter des amis',
                key: const Key('community-invite'),
                subtitle: profile == null
                    ? null
                    : '${context.tr('Mon identifiant')} : ${profile.code}',
                onTap: () =>
                    me == null ? goLogin(context) : push(const InviteScreen())),
            tile(Icons.forum_outlined, 'Discussions',
                key: const Key('community-chats'),
                subtitle: contacts.isEmpty
                    ? null
                    : '${contacts.length} ${context.tr('contacts')}',
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  if (unread > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                          color: CaTheme.yellow,
                          borderRadius: BorderRadius.circular(10)),
                      child: Text('$unread',
                          style: const TextStyle(
                              color: CaTheme.ink,
                              fontWeight: FontWeight.w800,
                              fontSize: 12)),
                    ),
                  const Icon(Icons.chevron_right),
                ]),
                onTap: () => openMessages(context)),
          ]),
        ),
      ]),
    );
  }
}

/// Ouvre une discussion directe avec un contact.
Future<void> openDirectChat(
    BuildContext context, WidgetRef ref, UserProfile other) async {
  final me = ref.read(currentMarketUserProvider);
  if (me == null) {
    await goLogin(context);
    return;
  }
  try {
    final t = await ref.read(chatServiceProvider).openDirect(
        me: me.uid,
        myName: _firstName(me.displayName),
        other: other.uid,
        otherName: other.name);
    if (context.mounted) marketPush(context, ChatScreen(thread: t));
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(chatError(context, e))));
    }
  }
}

String socialError(BuildContext context, Object e) =>
    context.tr(switch (e is SocialException ? e.code : '') {
      'code_unknown' => 'Identifiant introuvable. Vérifie les 6 caractères.',
      'own_code' => 'C\'est ton propre identifiant.',
      'already_invited' => 'Tu as déjà utilisé un code d\'invitation.',
      _ => 'Impossible pour le moment. Vérifie ta connexion puis réessaie.',
    });

/// « Inviter des amis » : mon identifiant, partage, code reçu, contacts.
class InviteScreen extends ConsumerStatefulWidget {
  const InviteScreen({super.key});

  @override
  ConsumerState<InviteScreen> createState() => _InviteState();
}

class _InviteState extends ConsumerState<InviteScreen> {
  final _code = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _share(UserProfile p) async {
    final text = context.tr(
            'Rejoins-moi sur CarAudit365 : vérification de véhicules, carnet d\'entretien et Marketplace en Algérie. Mon identifiant :') +
        ' ${p.code}\n${inviteLink(p.code)}';
    final ok = await const SafetyService().share(text);
    if (!ok) {
      await Clipboard.setData(ClipboardData(text: text));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.tr('Invitation copiée'))));
      }
    }
  }

  Future<void> _accept() async {
    final me = ref.read(currentMarketUserProvider);
    if (me == null) return;
    setState(() => _busy = true);
    try {
      final p =
          await ref.read(socialCloudProvider).acceptInvite(me.uid, _code.text);
      ref.invalidate(contactsProvider);
      _code.clear();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(
                '${context.tr('Tu es maintenant en contact avec')} ${p.name}')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(socialError(context, e))));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(myProfileProvider);
    final contacts = ref.watch(contactsProvider).valueOrNull ?? const [];
    final hasInviter = contacts.any((c) => c.invitedMe);
    final p = profile.valueOrNull;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Inviter des amis'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        CaCard(
          child: Column(children: [
            RadarLabel(context.tr('Mon identifiant CarAudit365')),
            const SizedBox(height: 10),
            if (p == null)
              profile.isLoading
                  ? const CircularProgressIndicator()
                  : Text(context.tr(
                      'Impossible pour le moment. Vérifie ta connexion puis réessaie.'))
            else ...[
              SelectableText(p.code,
                  key: const Key('my-code'),
                  style: CaTheme.mono(
                      size: 34, weight: FontWeight.w700, letterSpacing: 6)),
              const SizedBox(height: 4),
              Text(
                  context.tr(
                      'Donne-le à tes amis : ils pourront t\'écrire directement, en toute confidentialité.'),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: context.muted, fontSize: 13)),
              const SizedBox(height: 14),
              Row(children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: p.code));
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                            content: Text(context.tr('Identifiant copié'))));
                      }
                    },
                    icon: const Icon(Icons.copy, size: 18),
                    label: Text(context.tr('Copier')),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    key: const Key('invite-share'),
                    onPressed: () => _share(p),
                    icon: const Icon(Icons.share, size: 18),
                    label: Text(context.tr('Inviter')),
                  ),
                ),
              ]),
            ],
          ]),
        ),
        const SizedBox(height: 16),
        if (!hasInviter) ...[
          RadarLabel(context.tr('J\'ai un code d\'invitation')),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
              child: TextField(
                key: const Key('invite-code'),
                controller: _code,
                textCapitalization: TextCapitalization.characters,
                maxLength: 6,
                decoration: InputDecoration(
                    counterText: '',
                    hintText: 'K7Q2MX',
                    border: const OutlineInputBorder(),
                    labelText: context.tr('Code de l\'ami')),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: 120,
              child: FilledButton(
                onPressed: _busy ? null : _accept,
                child: Text(context.tr('Valider')),
              ),
            ),
          ]),
          const SizedBox(height: 16),
        ],
        RadarLabel(context.tr('Mes contacts')),
        const SizedBox(height: 8),
        if (contacts.isEmpty)
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
                context.tr(
                    'Aucun contact pour l\'instant. Invite tes amis ou saisis le code d\'un ami.'),
                style: TextStyle(color: context.muted)),
          ),
        for (final c in contacts) ContactTile(contact: c),
        const SizedBox(height: 12),
        Callout(
            level: ReportLevel.unknown,
            title: context.tr('Vie privée'),
            body: context.tr(
                'Seuls ton prénom et ton identifiant sont visibles. Ton e-mail et ton téléphone ne sont jamais montrés. Les messages sont chiffrés de bout en bout.')),
      ]),
    );
  }
}

class ContactTile extends ConsumerWidget {
  final Contact contact;
  const ContactTile({super.key, required this.contact});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = contact.profile;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: CaTheme.yellow,
          foregroundColor: CaTheme.ink,
          child: Text(
              p.name.isEmpty ? '?' : p.name.characters.first.toUpperCase()),
        ),
        title: Text(p.name.isEmpty ? context.tr('Utilisateur') : p.name,
            style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(
            '${p.code} · ${context.tr(contact.invitedMe ? 'm\'a invité' : 'invité par moi')}'),
        trailing: IconButton(
          tooltip: context.tr('Écrire'),
          icon: const Icon(Icons.chat_bubble_outline),
          onPressed: () => openDirectChat(context, ref, p),
        ),
        onTap: () => openDirectChat(context, ref, p),
      ),
    );
  }
}

/// « Nouvelle discussion » : un contact ou l'identifiant d'un utilisateur.
class NewChatScreen extends ConsumerStatefulWidget {
  const NewChatScreen({super.key});

  @override
  ConsumerState<NewChatScreen> createState() => _NewChatState();
}

class _NewChatState extends ConsumerState<NewChatScreen> {
  final _code = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _byCode() async {
    final me = ref.read(currentMarketUserProvider);
    setState(() => _busy = true);
    try {
      final p = await ref.read(socialCloudProvider).profileByCode(_code.text);
      if (p == null) throw const SocialException('code_unknown');
      if (p.uid == me?.uid) throw const SocialException('own_code');
      if (mounted) await openDirectChat(context, ref, p);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(socialError(context, e))));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final contacts = ref.watch(contactsProvider).valueOrNull ?? const [];
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Nouvelle discussion'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        RadarLabel(context.tr('Identifiant d\'un utilisateur')),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
            child: TextField(
              key: const Key('chat-code'),
              controller: _code,
              textCapitalization: TextCapitalization.characters,
              maxLength: 6,
              decoration: const InputDecoration(
                  counterText: '',
                  hintText: 'K7Q2MX',
                  border: OutlineInputBorder()),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 120,
            child: FilledButton(
              onPressed: _busy ? null : _byCode,
              child: Text(context.tr('Écrire')),
            ),
          ),
        ]),
        const SizedBox(height: 18),
        RadarLabel(context.tr('Mes contacts')),
        const SizedBox(height: 8),
        if (contacts.isEmpty)
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
                context.tr(
                    'Aucun contact pour l\'instant. Invite tes amis ou saisis le code d\'un ami.'),
                style: TextStyle(color: context.muted)),
          ),
        for (final c in contacts) ContactTile(contact: c),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => marketPush(context, const InviteScreen()),
          icon: const Icon(Icons.group_add_outlined),
          label: Text(context.tr('Inviter des amis')),
        ),
      ]),
    );
  }
}
