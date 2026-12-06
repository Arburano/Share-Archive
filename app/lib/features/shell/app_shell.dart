import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/tokens.dart';
import '../../core/design/icons.dart';

/// Bottom navigation between Inbox, Search and Topics.
class AppShell extends StatelessWidget {
  const AppShell({required this.shell, super.key});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: shell,
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.line, width: 0.5)),
        ),
        child: NavigationBar(
          selectedIndex: shell.currentIndex,
          onDestinationSelected: (i) =>
              shell.goBranch(i, initialLocation: i == shell.currentIndex),
          destinations: const [
            NavigationDestination(
              icon: Icon(AppIcons.tray),
              selectedIcon: Icon(AppIcons.trayFill),
              label: 'Inbox',
            ),
            NavigationDestination(
              icon: Icon(AppIcons.magnifyingGlass),
              selectedIcon: Icon(AppIcons.magnifyingGlassBold),
              label: 'Search',
            ),
            NavigationDestination(
              icon: Icon(AppIcons.squaresFour),
              selectedIcon: Icon(AppIcons.squaresFourFill),
              label: 'Topics',
            ),
          ],
        ),
      ),
    );
  }
}
