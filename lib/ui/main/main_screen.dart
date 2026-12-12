import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/ui/account/account_screen.dart';
import 'package:caraudit/ui/check/check_screen.dart';
import 'package:caraudit/account/cloud_backup.dart';
import 'package:caraudit/ui/main/credits_sync.dart';
import 'package:caraudit/ui/maintenance/maintenance_screen.dart';
import 'package:caraudit/ui/reports/reports_screen.dart';
import 'package:caraudit/ui/safety/fall_watcher.dart';
import 'package:flutter/material.dart';

/// Écran principal : Rapports · Vérifie une auto · Compte.
class MainScreen extends StatefulWidget {
  final int initialTab;
  const MainScreen({super.key, this.initialTab = 1});

  @override
  State<MainScreen> createState() => MainScreenState();
}

class MainScreenState extends State<MainScreen> {
  late int _index = widget.initialTab;

  void goTo(int index) => setState(() => _index = index);

  @override
  Widget build(BuildContext context) {
    return CloudBackupSync(
        child: CreditsSync(
            child: FallWatcher(
                child: Scaffold(
      body: IndexedStack(
        index: _index,
        children: const [
          ReportsScreen(),
          CheckScreen(),
          MaintenanceScreen(),
          AccountScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: goTo,
        destinations: [
          NavigationDestination(
              icon: const Icon(Icons.description_outlined),
              selectedIcon: const Icon(Icons.description),
              label: context.tr('Rapports')),
          NavigationDestination(
              icon: const Icon(Icons.radar),
              selectedIcon: const Icon(Icons.radar),
              label: context.tr('Vérifier')),
          NavigationDestination(
              icon: const Icon(Icons.menu_book_outlined),
              selectedIcon: const Icon(Icons.menu_book),
              label: context.tr('Carnet')),
          NavigationDestination(
              icon: const Icon(Icons.person_outline),
              selectedIcon: const Icon(Icons.person),
              label: context.tr('Compte')),
        ],
      ),
    ))));
  }
}
