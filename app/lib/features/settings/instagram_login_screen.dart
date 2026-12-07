import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../core/design/icons.dart';
import '../../core/design/tokens.dart';
import '../../downloaders/instagram.dart';
import '../../platform/downloader_api.g.dart';
import '../common/l10n.dart';
import 'settings_state.dart';

/// Instagram's own login page in an in-app browser (Android). Once the
/// user is signed in to their own account, the session cookies are kept in
/// the keystore and the screen closes with `true`.
class InstagramLoginScreen extends ConsumerStatefulWidget {
  const InstagramLoginScreen({super.key});

  static final loginUrl = Uri.https('www.instagram.com', '/accounts/login/');

  @override
  ConsumerState<InstagramLoginScreen> createState() =>
      _InstagramLoginScreenState();
}

class _InstagramLoginScreenState extends ConsumerState<InstagramLoginScreen> {
  final _api = DownloaderHostApi();
  late final WebViewController _web;
  Timer? _poll;
  bool _loading = true;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _web = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) => setState(() => _loading = true),
          onPageFinished: (_) {
            setState(() => _loading = false);
            unawaited(_check());
          },
          onUrlChange: (_) => unawaited(_check()),
        ),
      )
      ..loadRequest(InstagramLoginScreen.loginUrl);
    // Logging in may not navigate (two-factor, "save login info").
    _poll = Timer.periodic(const Duration(seconds: 2), (_) => _check());
  }

  Future<void> _check() async {
    if (_done) return;
    final String cookies;
    try {
      cookies = await _api.webCookies('https://www.instagram.com/');
    } on Object {
      return;
    }
    if (!Instagram.hasSession(cookies) || _done) return;
    _done = true;
    _poll?.cancel();
    await ref.read(instagramSessionProvider.notifier).save(cookies);
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: l10n.cancel,
          icon: const Icon(AppIcons.x),
          onPressed: () => Navigator.of(context).pop(false),
        ),
        title: Text(l10n.instagramSignIn),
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
              l10n.instagramSignInNote,
              style: AppType.meta.copyWith(color: AppColors.smoke),
            ),
          ),
          Expanded(child: WebViewWidget(controller: _web)),
        ],
      ),
    );
  }
}
