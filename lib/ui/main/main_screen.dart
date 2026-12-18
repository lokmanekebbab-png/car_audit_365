import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/ui/account/account_screen.dart';
import 'package:caraudit/ui/check/check_screen.dart';
import 'package:caraudit/account/cloud_backup.dart';
import 'package:caraudit/ui/home/explore_screen.dart';
import 'package:caraudit/ui/home/home_feed_screen.dart';
import 'package:caraudit/ui/home/home_side_column.dart';
import 'package:caraudit/ui/main/credits_sync.dart';
import 'package:caraudit/ui/marketplace/marketplace_screen.dart';
import 'package:caraudit/ui/marketplace/social_screens.dart';
import 'package:caraudit/ui/marketplace/call_screens.dart';
import 'package:caraudit/ui/safety/fall_watcher.dart';
import 'package:caraudit/ui/widgets/ca_widgets.dart';
import 'package:caraudit/ui/widgets/carousel_transition.dart';
import 'package:caraudit/ui/widgets/responsive.dart';
import 'package:flutter/material.dart';

/// Index des onglets (barre du bas façon réseau social).
abstract final class MainTab {
  static const home = 0;
  static const explore = 1;
  static const verify = 2;
  static const market = 3;
  static const profile = 4;
}

/// Écran principal : Accueil · Explorer · Vérifier · Marketplace · Profil.
class MainScreen extends StatefulWidget implements WebWideScreen {
  final int initialTab;
  const MainScreen({super.key, this.initialTab = MainTab.home});

  @override
  State<MainScreen> createState() => MainScreenState();
}

class MainScreenState extends State<MainScreen> {
  late int _index = widget.initialTab;
  late final PageController _pages = PageController(
    initialPage: widget.initialTab,
  );

  /// Onglet suivant en carrousel (glissement animé).
  void goTo(int index) {
    if (index == _index) return;
    setState(() => _index = index);
    _pages.animateToPage(
      index,
      duration: kCarouselDuration,
      curve: kCarouselCurve,
    );
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CloudBackupSync(
      child: CreditsSync(
        child: FallWatcher(
          child: AccountTypePrompt(
            child: CallListener(
              child: Builder(builder: (context) {
                final wide = isWideWeb(context);
                // Site web sur ordinateur/tablette : chaque onglet garde une
                // largeur lisible au centre de la zone de contenu.
                Widget tab(double max, Widget child) => KeepAlivePage(
                    child:
                        wide ? WidthFrame(maxWidth: max, child: child) : child);
                final pages = PageView(
                  controller: _pages,
                  physics: wide ? const NeverScrollableScrollPhysics() : null,
                  onPageChanged: (i) {
                    if (i != _index) setState(() => _index = i);
                  },
                  children: [
                    tab(1080, const HomeFeedScreen()),
                    tab(1100, const ExploreScreen()),
                    tab(820, const CheckScreen()),
                    tab(960, const MarketplaceScreen()),
                    tab(820, const ProfileScreen()),
                  ],
                );
                return Scaffold(
                  body: wide
                      ? Row(children: [
                          CaSideBar(index: _index, onTap: goTo),
                          VerticalDivider(
                              width: 1, color: context.cs.outlineVariant),
                          Expanded(
                            child: Stack(children: [
                              pages,
                              const PositionedDirectional(
                                  end: 28, bottom: 24, child: MessagesPill()),
                            ]),
                          ),
                        ])
                      : pages,
                  bottomNavigationBar:
                      wide ? null : CaBottomBar(index: _index, onTap: goTo),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}

/// Site web sur ordinateur ou tablette : menu latéral à gauche à la place de
/// la barre du bas (libellés cachés si la fenêtre est étroite).
class CaSideBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  const CaSideBar({super.key, required this.index, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final full = MediaQuery.sizeOf(context).width >= 1200;
    Widget item(int i, IconData icon, IconData on, String label) {
      final selected = index == i;
      final verify = i == MainTab.verify;
      final fg = selected ? CaTheme.ink : context.cs.onSurface;
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Tooltip(
          message: full ? '' : context.tr(label),
          child: Material(
            color: selected ? CaTheme.yellow : Colors.transparent,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: InkWell(
              key: Key('tab-$i'),
              borderRadius: BorderRadius.circular(16),
              onTap: () => onTap(i),
              child: Padding(
                padding: EdgeInsets.symmetric(
                    horizontal: full ? 16 : 0, vertical: 13),
                child: Row(
                    mainAxisAlignment: full
                        ? MainAxisAlignment.start
                        : MainAxisAlignment.center,
                    children: [
                      verify && !selected
                          // « Vérifier » reste repérable : radar jaune.
                          ? Container(
                              padding: const EdgeInsets.all(3),
                              decoration: const BoxDecoration(
                                  color: CaTheme.yellow,
                                  shape: BoxShape.circle),
                              child: const Icon(Icons.radar,
                                  size: 22, color: CaTheme.ink))
                          : Icon(selected ? on : icon, size: 26, color: fg),
                      if (full) ...[
                        const SizedBox(width: 14),
                        Flexible(
                          child: Text(context.tr(label),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: 15.5,
                                  color: fg,
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w500)),
                        ),
                      ],
                    ]),
              ),
            ),
          ),
        ),
      );
    }

    return MediaQuery.withNoTextScaling(
      child: SafeArea(
        right: false,
        child: SizedBox(
          width: full ? 250 : 88,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 22, 14, 16),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding:
                        EdgeInsets.only(left: full ? 6 : 0, bottom: 28, top: 4),
                    child: full
                        ? const Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: CaLogoTitle(height: 30))
                        : Image.asset('assets/images/logo_emblem.png',
                            height: 34),
                  ),
                  item(MainTab.home, Icons.home_outlined, Icons.home_rounded,
                      'Accueil'),
                  item(MainTab.explore, Icons.explore_outlined, Icons.explore,
                      'Explorer'),
                  item(MainTab.verify, Icons.radar, Icons.radar, 'Vérifier'),
                  item(MainTab.market, Icons.storefront_outlined,
                      Icons.storefront, 'Marketplace'),
                  item(MainTab.profile, Icons.person_outline, Icons.person,
                      'Profil'),
                ]),
          ),
        ),
      ),
    );
  }
}

/// Barre du bas flottante en forme de pilule, avec le bouton « Vérifier »
/// rond et jaune au centre (radar).
class CaBottomBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  const CaBottomBar({super.key, required this.index, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).height < 500;
    final bg = context.isDark ? const Color(0xFF1A1A1A) : Colors.white;
    Widget item(int i, IconData icon, IconData on, String label) => Expanded(
          child: _NavItem(
            key: Key('tab-$i'),
            icon: index == i ? on : icon,
            label: context.tr(label),
            selected: index == i,
            showLabel: !compact,
            onTap: () => onTap(i),
          ),
        );
    // Libellés à taille fixe : une grande police les couperait.
    return MediaQuery.withNoTextScaling(
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 8),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
          child: SizedBox(
            height: compact ? 60 : 78,
            child: Stack(clipBehavior: Clip.none, children: [
              Positioned.fill(
                top: compact ? 0 : 8,
                child: Container(
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(34),
                    border: Border.all(color: context.cs.outlineVariant),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black
                              .withValues(alpha: context.isDark ? .5 : .14),
                          blurRadius: 24,
                          offset: const Offset(0, 8)),
                    ],
                  ),
                  child: Row(children: [
                    item(MainTab.home, Icons.home_outlined, Icons.home_rounded,
                        'Accueil'),
                    item(MainTab.explore, Icons.explore_outlined, Icons.explore,
                        'Explorer'),
                    const Expanded(child: SizedBox()),
                    item(MainTab.market, Icons.storefront_outlined,
                        Icons.storefront, 'Marketplace'),
                    item(MainTab.profile, Icons.person_outline, Icons.person,
                        'Profil'),
                  ]),
                ),
              ),
              // Bouton central « Vérifier ».
              Positioned(
                left: 0,
                right: 0,
                top: compact ? -14 : -22,
                child: Center(
                  child: _VerifyButton(
                    selected: index == MainTab.verify,
                    showLabel: !compact,
                    onTap: () => onTap(MainTab.verify),
                  ),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final bool showLabel;
  final VoidCallback onTap;
  const _NavItem(
      {super.key,
      required this.icon,
      required this.label,
      required this.selected,
      required this.showLabel,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = selected ? context.cs.onSurface : context.muted;
    return Semantics(
      selected: selected,
      button: true,
      label: label,
      child: InkResponse(
        onTap: onTap,
        radius: 34,
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
            decoration: BoxDecoration(
              color: selected ? CaTheme.yellow : Colors.transparent,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, size: 24, color: selected ? CaTheme.ink : color),
          ),
          if (showLabel) ...[
            const SizedBox(height: 3),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(label,
                  maxLines: 1,
                  style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                      color: color)),
            ),
          ],
        ]),
      ),
    );
  }
}

class _VerifyButton extends StatelessWidget {
  final bool selected;
  final bool showLabel;
  final VoidCallback onTap;
  const _VerifyButton(
      {required this.selected, required this.showLabel, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final bg = context.isDark ? const Color(0xFF0B0B0B) : context.cs.surface;
    return Semantics(
      button: true,
      selected: selected,
      label: context.tr('Vérifier'),
      child: GestureDetector(
        key: const Key('tab-${MainTab.verify}'),
        onTap: onTap,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 62,
            height: 62,
            decoration: BoxDecoration(
              color: CaTheme.yellow,
              shape: BoxShape.circle,
              border: Border.all(color: bg, width: 5),
              boxShadow: [
                BoxShadow(
                    color:
                        CaTheme.yellow.withValues(alpha: selected ? .7 : .45),
                    blurRadius: selected ? 22 : 14,
                    offset: const Offset(0, 6)),
              ],
            ),
            child: const Icon(Icons.radar, size: 30, color: CaTheme.ink),
          ),
          if (showLabel)
            Text(context.tr('Vérifier'),
                style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: context.cs.onSurface)),
        ]),
      ),
    );
  }
}
