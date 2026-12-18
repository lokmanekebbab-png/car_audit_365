import 'package:caraudit/auth/auth_service.dart';
import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/marketplace/market_models.dart';
import 'package:caraudit/marketplace/market_repository.dart';
import 'package:caraudit/ui/account/legal_screen.dart';
import 'package:caraudit/ui/account/legal_texts.dart';
import 'package:caraudit/ui/home/home_feed_screen.dart';
import 'package:caraudit/ui/login_screen.dart';
import 'package:caraudit/ui/main/main_screen.dart';
import 'package:caraudit/ui/marketplace/cars_screens.dart';
import 'package:caraudit/ui/marketplace/chat_screens.dart';
import 'package:caraudit/ui/marketplace/market_widgets.dart';
import 'package:caraudit/ui/marketplace/social_screens.dart';
import 'package:caraudit/marketplace/market_cloud.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Site web sur ordinateur : colonne de droite de l'accueil (compte,
/// vérification rapide, vendeurs vérifiés, liens).
class HomeSideColumn extends ConsumerWidget {
  const HomeSideColumn({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authUserProvider).valueOrNull;
    final main = context.findAncestorStateOfType<MainScreenState>();
    final now = ref.watch(marketRepositoryProvider).clock();

    // Vendeurs vérifiés présents dans le fil, sans doublon.
    final sellers = <String, CarListing>{};
    for (final l in ref.watch(allListingsProvider)) {
      if (l.status.public &&
          l.sellerVerified &&
          l.sellerType == SellerType.pro) {
        sellers.putIfAbsent(l.sellerName, () => l);
      }
    }

    Widget avatar(String name, {double r = 22}) => Container(
          padding: const EdgeInsets.all(2),
          decoration: const BoxDecoration(
              color: CaTheme.yellow, shape: BoxShape.circle),
          child: CircleAvatar(
            radius: r,
            backgroundColor: CaTheme.ink,
            foregroundColor: CaTheme.yellow,
            child: Text(
                name.isEmpty ? '?' : name.characters.first.toUpperCase(),
                style:
                    TextStyle(fontWeight: FontWeight.w800, fontSize: r * .8)),
          ),
        );
    Widget clickable(
            {required Widget child, required VoidCallback onTap, Key? key}) =>
        MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
              key: key,
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              child: child),
        );

    Widget action(String label, VoidCallback onTap, {Key? key}) => TextButton(
          key: key,
          style: TextButton.styleFrom(
              foregroundColor: context.isDark ? CaTheme.yellow : CaTheme.ink,
              textStyle:
                  const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
          onPressed: onTap,
          child: Text(context.tr(label)),
        );

    final name = user?.displayName ?? '';
    return ListView(
      key: const Key('home-side'),
      padding: const EdgeInsetsDirectional.fromSTEB(8, 28, 24, 90),
      children: [
        // Compte.
        Row(children: [
          Expanded(
            child: clickable(
              key: const Key('side-me'),
              onTap: user == null
                  ? () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const LoginScreen()))
                  : () => main?.goTo(MainTab.profile),
              child: Row(children: [
                avatar(name.isEmpty ? 'C' : name, r: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(user == null ? context.tr('Invité') : name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 15)),
                        Text(
                            user == null
                                ? context
                                    .tr('Connecte-toi pour publier et discuter')
                                : (user.email ?? ''),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: context.muted, fontSize: 12.5)),
                      ]),
                ),
              ]),
            ),
          ),
          user == null
              ? action(
                  'Se connecter',
                  () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const LoginScreen())),
                  key: const Key('side-login'))
              : action('Profil', () => main?.goTo(MainTab.profile)),
        ]),
        const SizedBox(height: 22),

        // Vérification rapide.
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF0B0B0B),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: CaTheme.yellow.withValues(alpha: .35)),
          ),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.radar, color: CaTheme.yellow),
              const SizedBox(width: 8),
              Expanded(
                child: Text(context.tr('Vérifier une voiture'),
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 16)),
              ),
            ]),
            const SizedBox(height: 8),
            Text(
                context.tr(
                    'Kilométrage, accidents, vol et rappels en un rapport.'),
                style: const TextStyle(
                    color: Color(0xFFBDBDBD), fontSize: 13, height: 1.35)),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                key: const Key('side-verify'),
                style: FilledButton.styleFrom(
                    backgroundColor: CaTheme.yellow,
                    foregroundColor: CaTheme.ink),
                onPressed: () => main?.goTo(MainTab.verify),
                child: Text(context.tr('Entrer un VIN ou une plaque'),
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 26),

        // Vendeurs vérifiés.
        if (sellers.isNotEmpty) ...[
          Row(children: [
            Expanded(
              child: Text(context.tr('Vendeurs vérifiés'),
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 14.5)),
            ),
            action('Voir tout', () => main?.goTo(MainTab.market)),
          ]),
          const SizedBox(height: 6),
          for (final l in sellers.values.take(6))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(children: [
                Expanded(
                  child: clickable(
                    key: Key('side-seller-${l.id}'),
                    onTap: () => openProfileOf(context, ref, l.ownerUid,
                        fallback: () => marketPush(
                            context,
                            l.showroomId != null
                                ? ShowroomScreen(id: l.showroomId!)
                                : ListingDetailScreen(id: l.id))),
                    child: Row(children: [
                      avatar(l.sellerName, r: 19),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(children: [
                                Flexible(
                                  child: Text(l.sellerName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14)),
                                ),
                                const SizedBox(width: 4),
                                const VerifiedDot(),
                              ]),
                              Text(
                                  '${context.tr(l.sellerType.label)} · ${l.wilaya}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                      color: context.muted, fontSize: 12.5)),
                            ]),
                      ),
                    ]),
                  ),
                ),
                action(
                    'Voir',
                    () => marketPush(
                        context,
                        l.showroomId != null
                            ? ShowroomScreen(id: l.showroomId!)
                            : ListingDetailScreen(id: l.id))),
              ]),
            ),
          const SizedBox(height: 20),
        ],

        // Liens et mentions.
        Wrap(spacing: 4, runSpacing: 2, children: [
          for (final (label, kind) in [
            ('Confidentialité', LegalDocKind.privacy),
            ('Conditions', LegalDocKind.terms),
            ('Cookies', LegalDocKind.cookies),
          ])
            InkWell(
              onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => LegalScreen(kind: kind))),
              child: Text('${context.tr(label)} ·',
                  style: TextStyle(color: context.muted, fontSize: 12.5)),
            ),
          Text('support@caraudit365.com',
              style: TextStyle(color: context.muted, fontSize: 12.5)),
        ]),
        const SizedBox(height: 14),
        Text(
            '© ${now.year} CARAUDIT365 · '
            '${context.tr('Développé par SARL ELEGANCE EVENTS')}',
            style: TextStyle(
                color: context.muted, fontSize: 11.5, letterSpacing: .3)),
      ],
    );
  }
}

/// Site web sur ordinateur : bulle « Messages » en bas à droite.
class MessagesPill extends ConsumerWidget {
  const MessagesPill({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final n = ref.watch(unreadThreadsProvider);
    final bg = context.isDark ? const Color(0xFF1A1A1A) : Colors.white;
    return Material(
      color: bg,
      elevation: 10,
      shadowColor: Colors.black.withValues(alpha: .35),
      shape: StadiumBorder(side: BorderSide(color: context.cs.outlineVariant)),
      child: InkWell(
        key: const Key('messages-pill'),
        customBorder: const StadiumBorder(),
        onTap: () => openMessages(context),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 26, 14),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Badge(
              isLabelVisible: n > 0,
              label: Text('$n'),
              child: const Icon(Icons.chat_bubble_outline, size: 26),
            ),
            const SizedBox(width: 14),
            Text(context.tr('Messages'),
                style:
                    const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
          ]),
        ),
      ),
    );
  }
}
