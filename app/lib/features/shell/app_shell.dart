import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/tokens.dart';
import '../../core/design/icons.dart';
import '../common/l10n.dart';

/// Bottom navigation between Inbox, News, Search and Topics.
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
          destinations: [
            NavigationDestination(
              icon: const Icon(AppIcons.tray),
              selectedIcon: const Icon(AppIcons.trayFill),
              label: context.l10n.navInbox,
            ),
            NavigationDestination(
              icon: const Icon(AppIcons.newspaper),
              selectedIcon: const Icon(AppIcons.newspaperFill),
              label: context.l10n.navNews,
            ),
            NavigationDestination(
              icon: const Icon(AppIcons.magnifyingGlass),
              selectedIcon: const Icon(AppIcons.magnifyingGlassBold),
              label: context.l10n.navSearch,
            ),
            NavigationDestination(
              icon: const Icon(AppIcons.squaresFour),
              selectedIcon: const Icon(AppIcons.squaresFourFill),
              label: context.l10n.navTopics,
            ),
          ],
        ),
      ),
    );
  }
}
