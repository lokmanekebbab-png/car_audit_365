import 'dart:async';

// Communauté : type de compte, invitations et discussions entre utilisateurs.

import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/helpers/dz_plate.dart';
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
import 'package:caraudit/ui/marketplace/review_screens.dart';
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

  Future<void> _share(UserProfile p) => shareInvite(context, p.code);

  Future<void> _add() async {
    setState(() => _busy = true);
    await openProfileByCode(context, ref, _code.text);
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
              const SizedBox(height: 6),
              TextButton.icon(
                key: const Key('my-public-profile'),
                onPressed: () => openPublicProfile(context, p),
                icon: const Icon(Icons.badge_outlined, size: 18),
                label: Text(context.tr('Voir mon profil public')),
              ),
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
              child: Text(context.tr('Rechercher')),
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
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openPublicProfile(
            context, UserProfile(uid: link.otherUid(me), name: name, code: '')),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
          child: Row(children: [
            _avatar(name),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name.isEmpty ? context.tr('Utilisateur') : name,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text(
                        context.tr(mine
                            ? 'En attente de réponse'
                            : 'veut devenir ton ami'),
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
        onTap: () => openPublicProfile(context, p),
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

/// Ouvre le profil public d'un utilisateur.
void openPublicProfile(BuildContext context, UserProfile p) =>
    marketPush(context, PublicProfileScreen(profile: p));

/// Partage une invitation à rejoindre CarAudit365 avec mon identifiant.
Future<void> shareInvite(BuildContext context, String code) async {
  final text = context.tr(
          'Rejoins-moi sur CarAudit365 : vérification de véhicules, carnet d\'entretien et Marketplace en Algérie. Mon identifiant :') +
      ' $code\n${inviteLink(code)}';
  final ok = await const SafetyService().share(text);
  if (!ok) {
    await Clipboard.setData(ClipboardData(text: text));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.tr('Invitation copiée'))));
    }
  }
}

/// Recherche un utilisateur par identifiant puis ouvre son profil public.
Future<void> openProfileByCode(
    BuildContext context, WidgetRef ref, String code) async {
  try {
    final p = await ref.read(socialCloudProvider).profileByCode(code);
    if (p == null) throw const SocialException('code_unknown');
    if (context.mounted) openPublicProfile(context, p);
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(socialError(context, e))));
    }
  }
}

/// Profil public : prénom, identifiant, wilaya, présentation, avis vendeur,
/// et les trois façons d'entrer en contact (ami, message, invitation).
class PublicProfileScreen extends ConsumerStatefulWidget {
  final UserProfile profile;
  const PublicProfileScreen({super.key, required this.profile});

  @override
  ConsumerState<PublicProfileScreen> createState() => _PublicProfileState();
}

class _PublicProfileState extends ConsumerState<PublicProfileScreen> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() f) async {
    setState(() => _busy = true);
    try {
      await f();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(socialError(context, e))));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _addFriend(UserProfile p) async {
    final me = ref.read(currentMarketUserProvider);
    if (me == null) {
      await goLogin(context);
      return;
    }
    await _run(() async {
      final friends = await ref
          .read(socialCloudProvider)
          .requestFriend(me.uid, _firstName(me.displayName), p);
      ref.read(pushServiceProvider).notify(
          friends ? PushKind.friendOk : PushKind.friend,
          friends ? '${p.uid}_${me.uid}' : '${me.uid}_${p.uid}');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(friends
                ? '${context.tr('Vous êtes maintenant amis :')} ${p.name}'
                : '${context.tr('Demande d\'ami envoyée à')} ${p.name}')));
      }
    });
  }

  Future<void> _edit(UserProfile p) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _EditProfileSheet(profile: p),
    );
    if (saved == true) {
      ref.invalidate(publicProfileProvider(p.uid));
      ref.invalidate(myProfileProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(currentMarketUserProvider)?.uid ?? '';
    final p =
        ref.watch(publicProfileProvider(widget.profile.uid)).valueOrNull ??
            widget.profile;
    final mine = p.uid == me;
    final links = ref.watch(friendLinksProvider).valueOrNull ?? const [];
    final link = links
        .where((l) => l.from == p.uid || l.to == p.uid)
        .where((l) => l.status != FriendStatus.declined)
        .firstOrNull;
    final name = p.name.isEmpty ? context.tr('Utilisateur') : p.name;
    final myCode = ref.watch(myProfileProvider).valueOrNull?.code ?? '';

    Widget friendButton() {
      if (link == null) {
        return FilledButton.icon(
          key: const Key('profile-add'),
          onPressed: _busy ? null : () => _addFriend(p),
          icon: const Icon(Icons.person_add_alt_1),
          label: Text(context.tr('Envoyer une invitation d\'amitié')),
        );
      }
      if (link.accepted) {
        return OutlinedButton.icon(
          onPressed: null,
          icon: const Icon(Icons.check),
          label: Text(context.tr('Vous êtes amis')),
        );
      }
      if (link.incoming(me)) {
        return FilledButton.icon(
          key: const Key('profile-accept'),
          onPressed: _busy
              ? null
              : () => _run(() async {
                    await ref
                        .read(socialCloudProvider)
                        .respondFriend(link, true);
                    ref
                        .read(pushServiceProvider)
                        .notify(PushKind.friendOk, link.id);
                  }),
          icon: const Icon(Icons.check),
          label: Text(context.tr('Accepter sa demande d\'ami')),
        );
      }
      return OutlinedButton.icon(
        onPressed: _busy
            ? null
            : () =>
                _run(() => ref.read(socialCloudProvider).removeFriend(link)),
        icon: const Icon(Icons.hourglass_top),
        label: Text(context.tr('Demande envoyée · Annuler')),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Profil public')), actions: [
        if (!mine)
          PopupMenuButton<String>(
            key: const Key('profile-menu'),
            onSelected: (_) => reportSeller(context, ref,
                sellerUid: p.uid,
                subjectId: 'profile_${p.uid}',
                subjectTitle: context.tr('Profil public')),
            itemBuilder: (c) => [
              PopupMenuItem(
                  value: 'report',
                  child: Text(c.tr('Signaler cet utilisateur'))),
            ],
          ),
      ]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        CaCard(
          child: Column(children: [
            CircleAvatar(
              radius: 40,
              backgroundColor: CaTheme.yellow,
              foregroundColor: CaTheme.ink,
              child: Text(name.characters.first.toUpperCase(),
                  style: const TextStyle(
                      fontSize: 34, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(height: 12),
            Text(name,
                style:
                    const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            if (p.code.isNotEmpty)
              Row(mainAxisSize: MainAxisSize.min, children: [
                Text('ID ', style: TextStyle(color: context.muted)),
                SelectableText(p.code,
                    key: const Key('profile-code'),
                    style: CaTheme.mono(
                        size: 16, weight: FontWeight.w700, letterSpacing: 3)),
              ]),
            const SizedBox(height: 8),
            Wrap(
                alignment: WrapAlignment.center,
                spacing: 14,
                runSpacing: 4,
                children: [
                  if (p.wilaya.isNotEmpty)
                    _meta(context, Icons.place_outlined, p.wilaya),
                  if (p.since != null)
                    _meta(
                        context,
                        Icons.event_outlined,
                        context.tr('Membre depuis {d}', {
                          'd':
                              '${p.since!.month.toString().padLeft(2, '0')}/${p.since!.year}'
                        })),
                  _meta(context, Icons.lock_outline,
                      context.tr('Messages chiffrés')),
                ]),
            if (p.bio.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(p.bio, textAlign: TextAlign.center),
            ],
            const SizedBox(height: 6),
            SellerRatingRow(p.uid),
          ]),
        ),
        const SizedBox(height: 16),
        if (mine) ...[
          FilledButton.icon(
            key: const Key('profile-edit'),
            onPressed: () => _edit(p),
            icon: const Icon(Icons.edit_outlined),
            label: Text(context.tr('Modifier mon profil public')),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => shareInvite(context, p.code),
            icon: const Icon(Icons.share),
            label: Text(context.tr('Partager mon profil')),
          ),
          const SizedBox(height: 12),
          Text(
              context.tr(
                  'C\'est ce que voient les autres utilisateurs. Ton e-mail et ton téléphone ne sont jamais montrés.'),
              textAlign: TextAlign.center,
              style: TextStyle(color: context.muted, fontSize: 13)),
        ] else ...[
          RadarLabel(context.tr('Entrer en contact')),
          const SizedBox(height: 8),
          friendButton(),
          const SizedBox(height: 10),
          FilledButton.tonalIcon(
            key: const Key('profile-message'),
            onPressed: () => openDirectChat(context, ref, p),
            icon: const Icon(Icons.chat_bubble_outline),
            label: Text(context.tr('Envoyer un message')),
          ),
          const SizedBox(height: 10),
          if (myCode.isNotEmpty)
            OutlinedButton.icon(
              key: const Key('profile-invite'),
              onPressed: () => shareInvite(context, myCode),
              icon: const Icon(Icons.share),
              label: Text(context.tr('Partager mon invitation')),
            ),
        ],
      ]),
    );
  }

  Widget _meta(BuildContext context, IconData i, String t) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(i, size: 16, color: context.muted),
        const SizedBox(width: 4),
        Text(t, style: TextStyle(color: context.muted, fontSize: 13)),
      ]);
}

class _EditProfileSheet extends ConsumerStatefulWidget {
  final UserProfile profile;
  const _EditProfileSheet({required this.profile});

  @override
  ConsumerState<_EditProfileSheet> createState() => _EditProfileState();
}

class _EditProfileState extends ConsumerState<_EditProfileSheet> {
  late final _bio = TextEditingController(text: widget.profile.bio);
  late String _wilaya = widget.profile.wilaya;
  bool _busy = false;

  @override
  void dispose() {
    _bio.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      await ref
          .read(socialCloudProvider)
          .updateProfile(widget.profile.uid, bio: _bio.text, wilaya: _wilaya);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(socialError(context, e))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final names = DzPlate.wilayas.entries
        .map((e) => '${e.key.toString().padLeft(2, '0')} ${e.value}')
        .toList();
    return Padding(
      padding: EdgeInsets.fromLTRB(
          16, 16, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(context.tr('Modifier mon profil public'),
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              value: names.contains(_wilaya) ? _wilaya : null,
              isExpanded: true,
              decoration: InputDecoration(
                  labelText: context.tr('Wilaya'),
                  border: const OutlineInputBorder()),
              items: [
                DropdownMenuItem(
                    value: '', child: Text(context.tr('Non précisée'))),
                for (final n in names)
                  DropdownMenuItem(value: n, child: Text(n)),
              ],
              onChanged: (v) => setState(() => _wilaya = v ?? ''),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('profile-bio'),
              controller: _bio,
              maxLength: kProfileBioMax,
              maxLines: 3,
              decoration: InputDecoration(
                  labelText: context.tr('Présentation'),
                  hintText: context.tr(
                      'Ex. : passionné de mécanique, je vends des pièces Peugeot.'),
                  border: const OutlineInputBorder()),
            ),
            const SizedBox(height: 4),
            FilledButton(
              key: const Key('profile-save'),
              onPressed: _busy ? null : _save,
              child: Text(context.tr('Enregistrer')),
            ),
          ]),
    );
  }
}
