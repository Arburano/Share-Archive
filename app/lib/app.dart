import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'core/design/theme.dart';
import 'features/capture/share_screen.dart';
import 'features/common/l10n.dart';
import 'features/common/providers.dart';
import 'features/common/pipeline.dart';
import 'features/inbox/inbox_screen.dart';
import 'features/item/item_screen.dart';
import 'features/news/news_screen.dart';
import 'features/news/sources_screen.dart';
import 'features/search/search_screen.dart';
import 'features/settings/settings_screen.dart';
import 'features/settings/settings_state.dart';
import 'features/settings/trash_screen.dart';
import 'features/shell/app_shell.dart';
import 'features/topics/topic_screen.dart';
import 'features/topics/topics_screen.dart';
import 'platform/share_bridge.dart';

final _rootKey = GlobalKey<NavigatorState>();

/// App routes: four tabs plus item, topic and share pages on top.
GoRouter buildRouter() => GoRouter(
  navigatorKey: _rootKey,
  initialLocation: '/inbox',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => AppShell(shell: shell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/inbox',
              builder: (context, state) => const InboxScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/news',
              builder: (context, state) => const NewsScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/search',
              builder: (context, state) => const SearchScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/topics',
              builder: (context, state) => const TopicsScreen(),
            ),
          ],
        ),
      ],
    ),
    GoRoute(
      path: '/item/:id',
      parentNavigatorKey: _rootKey,
      builder: (context, state) =>
          ItemScreen(itemId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/topic/:id',
      parentNavigatorKey: _rootKey,
      builder: (context, state) =>
          TopicScreen(topicId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/news/sources',
      parentNavigatorKey: _rootKey,
      builder: (context, state) => const SourcesScreen(),
    ),
    GoRoute(
      path: '/settings',
      parentNavigatorKey: _rootKey,
      builder: (context, state) => const SettingsScreen(),
      routes: [
        GoRoute(
          path: 'trash',
          parentNavigatorKey: _rootKey,
          builder: (context, state) => const TrashScreen(),
        ),
      ],
    ),
    GoRoute(
      path: '/share',
      parentNavigatorKey: _rootKey,
      builder: (context, state) =>
          ShareScreen(payload: state.extra! as SharePayload),
    ),
  ],
);

/// Root widget of Share Archive.
class ShareArchiveApp extends ConsumerStatefulWidget {
  const ShareArchiveApp({super.key});

  @override
  ConsumerState<ShareArchiveApp> createState() => _ShareArchiveAppState();
}

class _ShareArchiveAppState extends ConsumerState<ShareArchiveApp> {
  late final GoRouter _router = buildRouter();
  StreamSubscription<SharePayload>? _shares;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    final bridge = ref.read(shareBridgeProvider);
    _shares = bridge.payloads.listen(
      (payload) => _router.push('/share', extra: payload),
    );
    unawaited(bridge.start());
    // AI processing runs while the app is open (docs/ingestion.md).
    _lifecycle = AppLifecycleListener(onResume: _kickPipeline);
    WidgetsBinding.instance.addPostFrameCallback((_) => _kickPipeline());
  }

  void _kickPipeline() => unawaited(ref.read(pipelineProvider.notifier).kick());

  @override
  void dispose() {
    unawaited(_shares?.cancel());
    _lifecycle.dispose();
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final language = ref.watch(settingsProvider).value?.languageCode;
    return MaterialApp.router(
      title: 'Share Archive',
      debugShowCheckedModeBanner: false,
      locale: language == null ? null : Locale(language),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: buildAppTheme(),
      darkTheme: buildAppTheme(),
      themeMode: ThemeMode.dark,
      routerConfig: _router,
    );
  }
}
