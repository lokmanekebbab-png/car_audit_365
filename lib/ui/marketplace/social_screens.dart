import 'dart:async';

// Communauté : type de compte, invitations et discussions entre utilisateurs.

import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/marketplace/chat_service.dart';
import 'package:caraudit/marketplace/market_cloud.dart';
import 'package:caraudit/marketplace/pro_cloud.dart';
import 'package:caraudit/marketplace/pro_models.dart';
import 'package:caraudit/marketplace/social.dart';
import 'package:caraudit/notifications/push_service.dart';
import 'package:caraudit/report/car_report.dart';
import 'package:caraudit/safety/safety_service.dart';
import 'package:caraudit/ui/marketplace/chat_screens.dart';
import 'package:caraudit/ui/marketplace/market_widgets.dart';
import 'package:caraudit/ui/marketplace/pro_screens.dart';
import 'package:caraudit/ui/marketplace/parts_market_screens.dart';
import 'package:caraudit/ui/widgets/ca_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

String _firstName(String s) {
  final t = s.contains('@') ? s.split('@').first : s.trim();
  return t.isEmpty ? '' : t.split(RegExp(r'\s+')).first;
}

/// « Mon compte » : le compte personnel est inclus pour tout le monde
/// (même compte Google) ; le professionnel s'ajoute en option payante.
Future<void> showAccountTypeSheet(BuildContext context, WidgetRef ref) async {
  final me = ref.read(currentMarketUserProvider);
  if (me == null) {
    await goLogin(context);
    return;
  }
  final pro = ref.read(proActiveProvider);
  final picked = await showModalBottomSheet<AccountType>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (c) => AccountTypeChooser(proActive: pro),
  );
  if (picked == AccountType.pro && context.mounted) {
    await Navigator.of(context, rootNavigator: true)
        .push(MaterialPageRoute(builder: (_) => const ProSpaceScreen()));
  }
}

class AccountTypeChooser extends StatelessWidget {
  final bool proActive;
  const AccountTypeChooser({super.key, this.proActive = false});

  @override
  Widget build(BuildContext context) {
    Widget option(
        AccountType t, IconData icon, String title, List<String> pts) {
      final sel = t == AccountType.private || proActive;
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
          Text(context.tr('Mon compte'),
              style:
                  const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text(
              context.tr(
                  'Un seul compte Google pour tout : le compte personnel est inclus, le professionnel s\'ajoute en plus.'),
              style: TextStyle(color: context.muted)),
          const SizedBox(height: 16),
          option(AccountType.private, Icons.person_outline, 'Personnel', [
            'Inclus · gratuit',
            'Vérifier des véhicules, carnet d\'entretien, messagerie',
            'Vendre 1 voiture tous les 3 mois et 10 pièces par mois',
          ]),
          option(
              AccountType.pro,
              Icons.storefront_outlined,
              proActive ? 'Professionnel · actif' : 'Ajouter le professionnel',
              [
                'Garde tous les avantages du compte personnel',
                'Magasins de pièces, accessoires et showrooms',
                'Ventes illimitées · 5 000 DA / mois',
              ]),
        ]),
      ),
    );
  }
}

/// Après la connexion : crée le profil public (identifiant d'invitation) et
/// la clé de messagerie. Tout compte est personnel d'office.
class AccountTypePrompt extends ConsumerStatefulWidget {
  final Widget child;
  const AccountTypePrompt({super.key, required this.child});

  @override
  ConsumerState<AccountTypePrompt> createState() => _PromptState();
}

class _PromptState extends ConsumerState<AccountTypePrompt> {
  final Set<String> _asked = {};
  StreamSubscription<Map<String, String>>? _opened;

  @override
  void initState() {
    super.initState();
    _opened = ref.read(pushServiceProvider).opened.listen(_route);
  }

  @override
  void dispose() {
    _opened?.cancel();
    super.dispose();
  }

  /// Notification touchée : ouvre l'écran correspondant. (Un appel qui
  /// sonne encore s'affiche tout seul grâce à l'écoute des appels.)
  void _route(Map<String, String> d) {
    if (!mounted) return;
    switch (d['kind']) {
      case 'message':
        openMessages(context);
      case 'friend' || 'friend_ok':
        marketPush(context, const InviteScreen());
      case 'order_paid' || 'order_received':
        marketPush(context, const OrdersScreen(sales: true));
      case 'order_shipped':
        marketPush(context, const OrdersScreen(sales: false));
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(currentMarketUserProvider);
    if (me != null) {
      ref.watch(myProfileProvider);
      if (_asked.add(me.uid)) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          ref.read(chatServiceProvider).ensureKey(me.uid).catchError((_) => '');
          ref.read(pushServiceProvider).register(me.uid, context.lang.name);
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
    final pro = ref.watch(myProProvider).valueOrNull;
    final proOn = ref.watch(proActiveProvider);
    final profile = ref.watch(myProfileProvider).valueOrNull;
    final buddies = ref.watch(buddiesProvider);
    final requests = ref.watch(pendingFriendRequestsProvider);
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
            tile(Icons.badge_outlined, 'Mon compte',
                key: const Key('community-type'),
                subtitle: me == null
                    ? context.tr('Connecte-toi')
                    : proOn
                        ? context.tr('Personnel + Professionnel')
                        : pro != null && pro.status != ProStatus.none
                            ? '${context.tr('Personnel')} · ${context.tr(pro.status.label)}'
                            : context.tr('Personnel'),
                onTap: () => showAccountTypeSheet(context, ref)),
            tile(Icons.group_add_outlined, 'Amis et invitations',
                key: const Key('community-invite'),
                subtitle: profile == null
                    ? null
                    : '${context.tr('Mon identifiant')} : ${profile.code}'
                        '${buddies.isEmpty ? '' : ' · ${buddies.length} ${context.tr('amis')}'}',
                trailing: _badgeChevron(requests),
                onTap: () =>
                    me == null ? goLogin(context) : push(const InviteScreen())),
            tile(Icons.forum_outlined, 'Discussions',
                key: const Key('community-chats'),
                trailing: _badgeChevron(unread),
                onTap: () => openMessages(context)),
          ]),
        ),
      ]),
    );
  }
}

Widget _badgeChevron(int n) => Row(mainAxisSize: MainAxisSize.min, children: [
      if (n > 0)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
          decoration: BoxDecoration(
              color: CaTheme.yellow, borderRadius: BorderRadius.circular(10)),
          child: Text('$n',
              style: const TextStyle(
                  color: CaTheme.ink,
                  fontWeight: FontWeight.w800,
                  fontSize: 12)),
        ),
      const Icon(Icons.chevron_right),
    ]);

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
      'already_friends' => 'Vous êtes déjà amis.',
      'already_requested' => 'Demande déjà envoyée, en attente de réponse.',
      _ => 'Impossible pour le moment. Vérifie ta connexion puis réessaie.',
    });

/// Une personne de ma liste : ami accepté ou lien de parrainage.
class Buddy {
  final UserProfile profile;
  final String relation; // friend | inviter | invitee
  final FriendLink? link;
  const Buddy(this.profile, this.relation, [this.link]);
}

/// Amis acceptés + parrain + filleuls, sans doublon.
final buddiesProvider = Provider<List<Buddy>>((ref) {
  final me = ref.watch(currentMarketUserProvider)?.uid;
  if (me == null) return const [];
  final links = ref.watch(friendLinksProvider).valueOrNull ?? const [];
  final contacts = ref.watch(contactsProvider).valueOrNull ?? const [];
  final out = <String, Buddy>{};
  for (final l in links.where((l) => l.accepted)) {
    final uid = l.otherUid(me);
    out[uid] = Buddy(
        UserProfile(uid: uid, name: l.otherName(me), code: ''), 'friend', l);
  }
  for (final c in contacts) {
    out.putIfAbsent(c.profile.uid,
        () => Buddy(c.profile, c.invitedMe ? 'inviter' : 'invitee'));
  }
  final list = out.values.toList()
    ..sort((a, b) =>
        a.profile.name.toLowerCase().compareTo(b.profile.name.toLowerCase()));
  return list;
});

/// Envoie une demande d'ami à partir d'un identifiant.
Future<void> addFriendByCode(
    BuildContext context, WidgetRef ref, String code) async {
  final me = ref.read(currentMarketUserProvider);
  if (me == null) {
    await goLogin(context);
    return;
  }
  final cloud = ref.read(socialCloudProvider);
  try {
    final p = await cloud.profileByCode(code);
    if (p == null) throw const SocialException('code_unknown');
    final friends =
        await cloud.requestFriend(me.uid, _firstName(me.displayName), p);
    ref.read(pushServiceProvider).notify(
        friends ? PushKind.friendOk : PushKind.friend,
        friends ? '${p.uid}_${me.uid}' : '${me.uid}_${p.uid}');
    // Premier code saisi = parrain (une seule fois, silencieux sinon).
    try {
      await cloud.acceptInvite(me.uid, code);
      ref.invalidate(contactsProvider);
    } catch (_) {}
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(friends
              ? '${context.tr('Vous êtes maintenant amis :')} ${p.name}'
              : '${context.tr('Demande d\'ami envoyée à')} ${p.name}')));
    }
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(socialError(context, e))));
    }
  }
}

/// « Amis » : mon identifiant, invitation, ajout par identifiant, demandes.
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

  Future<void> _add() async {
    setState(() => _busy = true);
    await addFriendByCode(context, ref, _code.text);
    if (mounted) {
      _code.clear();
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(currentMarketUserProvider)?.uid ?? '';
    final profile = ref.watch(myProfileProvider);
    final links = ref.watch(friendLinksProvider).valueOrNull ?? const [];
    final incoming = links.where((l) => l.incoming(me)).toList();
    final outgoing = links.where((l) => l.outgoing(me)).toList();
    final buddies = ref.watch(buddiesProvider);
    final p = profile.valueOrNull;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Amis'))),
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
                      'Donne-le à tes amis : ils pourront t\'ajouter et t\'écrire directement, en toute confidentialité.'),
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
        RadarLabel(context.tr('Ajouter un ami')),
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
                  labelText: context.tr('Identifiant de l\'ami')),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 120,
            child: FilledButton(
              key: const Key('friend-add'),
              onPressed: _busy ? null : _add,
              child: Text(context.tr('Ajouter')),
            ),
          ),
        ]),
        const SizedBox(height: 16),
        if (incoming.isNotEmpty) ...[
          RadarLabel('${context.tr('Demandes reçues')} (${incoming.length})'),
          const SizedBox(height: 8),
          for (final l in incoming) _RequestTile(link: l, me: me),
          const SizedBox(height: 12),
        ],
        RadarLabel('${context.tr('Mes amis')} (${buddies.length})'),
        const SizedBox(height: 8),
        if (buddies.isEmpty)
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
                context.tr(
                    'Aucun ami pour l\'instant. Invite tes amis ou ajoute-les avec leur identifiant.'),
                style: TextStyle(color: context.muted)),
          ),
        for (final b in buddies) BuddyTile(buddy: b),
        if (outgoing.isNotEmpty) ...[
          const SizedBox(height: 12),
          RadarLabel(context.tr('Demandes envoyées')),
          const SizedBox(height: 8),
          for (final l in outgoing) _RequestTile(link: l, me: me),
        ],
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

Widget _avatar(String name) => CircleAvatar(
      backgroundColor: CaTheme.yellow,
      foregroundColor: CaTheme.ink,
      child: Text(name.isEmpty ? '?' : name.characters.first.toUpperCase()),
    );

class _RequestTile extends ConsumerWidget {
  final FriendLink link;
  final String me;
  const _RequestTile({required this.link, required this.me});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cloud = ref.read(socialCloudProvider);
    final name = link.otherName(me);
    final mine = link.from == me;
    Future<void> run(Future<void> Function() f) async {
      try {
        await f();
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(socialError(context, e))));
        }
      }
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
        child: Row(children: [
          _avatar(name),
          const SizedBox(width: 12),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name.isEmpty ? context.tr('Utilisateur') : name,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              Text(
                  context.tr(
                      mine ? 'En attente de réponse' : 'veut devenir ton ami'),
                  style: TextStyle(color: context.muted, fontSize: 13)),
            ]),
          ),
          if (mine)
            TextButton(
              onPressed: () => run(() => cloud.removeFriend(link)),
              child: Text(context.tr('Annuler')),
            )
          else ...[
            IconButton(
              key: Key('friend-decline-${link.id}'),
              tooltip: context.tr('Refuser'),
              onPressed: () => run(() => cloud.respondFriend(link, false)),
              icon: const Icon(Icons.close),
            ),
            IconButton.filled(
              key: Key('friend-accept-${link.id}'),
              tooltip: context.tr('Accepter'),
              style: IconButton.styleFrom(
                  backgroundColor: CaTheme.yellow,
                  foregroundColor: CaTheme.ink),
              onPressed: () => run(() async {
                await cloud.respondFriend(link, true);
                ref
                    .read(pushServiceProvider)
                    .notify(PushKind.friendOk, link.id);
              }),
              icon: const Icon(Icons.check),
            ),
          ],
        ]),
      ),
    );
  }
}

class BuddyTile extends ConsumerWidget {
  final Buddy buddy;
  const BuddyTile({super.key, required this.buddy});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = buddy.profile;
    final rel = switch (buddy.relation) {
      'inviter' => 'm\'a invité',
      'invitee' => 'invité par moi',
      _ => 'Ami',
    };
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: _avatar(p.name),
        title: Text(p.name.isEmpty ? context.tr('Utilisateur') : p.name,
            style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle:
            Text([if (p.code.isNotEmpty) p.code, context.tr(rel)].join(' · ')),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          IconButton(
            tooltip: context.tr('Écrire'),
            icon: const Icon(Icons.chat_bubble_outline),
            onPressed: () => openDirectChat(context, ref, p),
          ),
          if (buddy.link != null)
            PopupMenuButton<String>(
              onSelected: (_) async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (c) => AlertDialog(
                    title: Text(c.tr('Retirer cet ami ?')),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(c, false),
                          child: Text(c.tr('Annuler'))),
                      FilledButton(
                          onPressed: () => Navigator.pop(c, true),
                          child: Text(c.tr('Retirer'))),
                    ],
                  ),
                );
                if (ok == true) {
                  await ref.read(socialCloudProvider).removeFriend(buddy.link!);
                }
              },
              itemBuilder: (c) => [
                PopupMenuItem(
                    value: 'remove', child: Text(c.tr('Retirer cet ami'))),
              ],
            ),
        ]),
        onTap: () => openDirectChat(context, ref, p),
      ),
    );
  }
}

/// « Nouvelle discussion » : un ami ou l'identifiant d'un utilisateur.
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
    final buddies = ref.watch(buddiesProvider);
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
        RadarLabel(context.tr('Mes amis')),
        const SizedBox(height: 8),
        if (buddies.isEmpty)
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
                context.tr(
                    'Aucun ami pour l\'instant. Invite tes amis ou ajoute-les avec leur identifiant.'),
                style: TextStyle(color: context.muted)),
          ),
        for (final b in buddies) BuddyTile(buddy: b),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => marketPush(context, const InviteScreen()),
          icon: const Icon(Icons.group_add_outlined),
          label: Text(context.tr('Amis et invitations')),
        ),
      ]),
    );
  }
}
