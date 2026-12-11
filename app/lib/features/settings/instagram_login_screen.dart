import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../core/design/icons.dart';
import '../../core/design/tokens.dart';
import '../../downloaders/instagram.dart';
import '../../downloaders/page_fetcher.dart';
import '../../platform/downloader_api.g.dart';
import '../common/l10n.dart';
import 'settings_state.dart';

/// Instagram in an in-app browser (Android): the login page, or the feed
/// to finish security checks and use the account. The session cookies are
/// saved to the keystore whenever they change; the screen stays open until
/// the user taps Done, so checks Instagram shows after logging in can be
/// finished here. Closes with whether a session is saved.
class InstagramLoginScreen extends ConsumerStatefulWidget {
  const InstagramLoginScreen({this.browse = false, super.key});

  /// Open the feed instead of the login page.
  final bool browse;

  static final loginUrl = Uri.https('www.instagram.com', '/accounts/login/');
  static final homeUrl = Uri.https('www.instagram.com', '/');

  @override
  ConsumerState<InstagramLoginScreen> createState() =>
      _InstagramLoginScreenState();
}

class _InstagramLoginScreenState extends ConsumerState<InstagramLoginScreen> {
  final _api = DownloaderHostApi();
  late final WebViewController _web;
  Timer? _poll;
  bool _loading = true;
  bool _canGoBack = false;
  String? _saved;

  @override
  void initState() {
    super.initState();
    _web = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      // The same browser identity as the app's downloads, so Instagram
      // sees one device instead of a WebView and a separate client.
      ..setUserAgent(PageFetcher.userAgent)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) => setState(() => _loading = true),
          onPageFinished: (_) {
            setState(() => _loading = false);
            unawaited(_sync());
          },
          onUrlChange: (_) => unawaited(_sync()),
        ),
      )
      ..loadRequest(
        widget.browse
            ? InstagramLoginScreen.homeUrl
            : InstagramLoginScreen.loginUrl,
      );
    // Logging in may not navigate (two-factor, "save login info").
    _poll = Timer.periodic(const Duration(seconds: 3), (_) => _sync());
  }

  /// Saves the browser's session when it changed.
  Future<void> _sync() async {
    final String cookies;
    try {
      cookies = await _api.webCookies('https://www.instagram.com/');
      final back = await _web.canGoBack();
      if (mounted && back != _canGoBack) setState(() => _canGoBack = back);
    } on Object {
      return;
    }
    if (!Instagram.hasSession(cookies)) return;
    final session = Instagram.cookieValue(cookies, 'sessionid');
    if (session == _saved) return;
    await ref.read(instagramSessionProvider.notifier).save(cookies);
    if (mounted) setState(() => _saved = session);
  }

  Future<void> _close() async {
    _poll?.cancel();
    await _sync();
    if (mounted) Navigator.of(context).pop(_saved != null);
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return PopScope(
      canPop: false,
      // System back walks back in Instagram first, then closes.
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _web.canGoBack()) {
          await _web.goBack();
        } else {
          await _close();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: l10n.cancel,
            icon: const Icon(AppIcons.x),
            onPressed: _close,
          ),
          title: Text(widget.browse ? l10n.instagram : l10n.instagramSignIn),
          actions: [
            if (_canGoBack)
              IconButton(
                icon: const Icon(AppIcons.arrowLeft),
                onPressed: () => _web.goBack(),
              ),
            IconButton(
              icon: const Icon(AppIcons.arrowCounterClockwise),
              onPressed: () => _web.reload(),
            ),
            TextButton(onPressed: _close, child: Text(l10n.done)),
          ],
          bottom: _loading
              ? const PreferredSize(
                  preferredSize: Size.fromHeight(2),
                  child: LinearProgressIndicator(minHeight: 2),
                )
              : null,
        ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.gutter,
                AppSpace.s,
                AppSpace.gutter,
                AppSpace.m,
              ),
              child: Text(
                _saved != null
                    ? l10n.instagramSessionSaved
                    : l10n.instagramSignInNote,
                style: AppType.meta.copyWith(
                  color: _saved != null ? AppColors.white : AppColors.smoke,
                ),
              ),
            ),
            Expanded(child: WebViewWidget(controller: _web)),
          ],
        ),
      ),
    );
  }
}
