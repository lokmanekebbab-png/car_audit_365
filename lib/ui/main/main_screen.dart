import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/ui/account/account_screen.dart';
import 'package:caraudit/ui/check/check_screen.dart';
import 'package:caraudit/account/cloud_backup.dart';
import 'package:caraudit/ui/main/credits_sync.dart';
import 'package:caraudit/ui/maintenance/maintenance_screen.dart';
import 'package:caraudit/ui/marketplace/marketplace_screen.dart';
import 'package:caraudit/ui/marketplace/social_screens.dart';
import 'package:caraudit/ui/marketplace/call_screens.dart';
import 'package:caraudit/ui/reports/reports_screen.dart';
import 'package:caraudit/ui/safety/fall_watcher.dart';
import 'package:caraudit/ui/widgets/carousel_transition.dart';
import 'package:flutter/material.dart';

/// Écran principal : Rapports · Vérifier · Marketplace · Carnet · Compte.
class MainScreen extends StatefulWidget {
  final int initialTab;
  const MainScreen({super.key, this.initialTab = 1});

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
              child: Scaffold(
                // Carrousel : glisser le doigt ou toucher un onglet fait défiler
                // les écrans latéralement ; chaque onglet garde son état.
                body: PageView(
                  controller: _pages,
                  onPageChanged: (i) {
                    if (i != _index) setState(() => _index = i);
                  },
                  children: const [
                    KeepAlivePage(child: ReportsScreen()),
                    KeepAlivePage(child: CheckScreen()),
                    KeepAlivePage(child: MarketplaceScreen()),
                    KeepAlivePage(child: MaintenanceScreen()),
                    KeepAlivePage(child: AccountScreen()),
                  ],
                ),
                // Libellés des onglets à taille fixe (5 onglets côte à côte :
                // une grande police les couperait en deux lignes).
                bottomNavigationBar: MediaQuery.withNoTextScaling(
                    child: NavigationBar(
                  // Paysage / petit écran : barre plus basse, libellé de
                  // l'onglet actif seulement.
                  height: MediaQuery.sizeOf(context).height < 500 ? 60 : null,
                  labelBehavior: MediaQuery.sizeOf(context).height < 500 ||
                          MediaQuery.sizeOf(context).width < 360
                      ? NavigationDestinationLabelBehavior.onlyShowSelected
                      : null,
                  selectedIndex: _index,
                  onDestinationSelected: goTo,
                  destinations: [
                    NavigationDestination(
                      icon: const Icon(Icons.description_outlined),
                      selectedIcon: const Icon(Icons.description),
                      label: context.tr('Rapports'),
                    ),
                    NavigationDestination(
                      icon: const Icon(Icons.radar),
                      selectedIcon: const Icon(Icons.radar),
                      label: context.tr('Vérifier'),
                    ),
                    NavigationDestination(
                      icon: const Icon(Icons.storefront_outlined),
                      selectedIcon: const Icon(Icons.storefront),
                      label: context.tr('Marketplace'),
                    ),
                    NavigationDestination(
                      icon: const Icon(Icons.menu_book_outlined),
                      selectedIcon: const Icon(Icons.menu_book),
                      label: context.tr('Carnet'),
                    ),
                    NavigationDestination(
                      icon: const Icon(Icons.person_outline),
                      selectedIcon: const Icon(Icons.person),
                      label: context.tr('Compte'),
                    ),
                  ],
                )),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
