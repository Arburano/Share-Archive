import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Root widget of Share Archive.
class ShareArchiveApp extends StatelessWidget {
  const ShareArchiveApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Share Archive',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF3B6EA8),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorSchemeSeed: const Color(0xFF3B6EA8),
        brightness: Brightness.dark,
        useMaterial3: true,
      ),
      routerConfig: _router,
    );
  }
}

final GoRouter _router = GoRouter(
  routes: <RouteBase>[
    GoRoute(
      path: '/',
      builder: (context, state) => const HomePage(),
    ),
  ],
);

/// Placeholder home screen until the Inbox feed lands (M1-06).
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Share Archive')),
      body: const Center(
        child: Text('Inbox is empty. Share something to get started.'),
      ),
    );
  }
}
