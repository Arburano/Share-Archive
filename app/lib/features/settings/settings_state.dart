import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/rate_limiter.dart';
import '../../downloaders/instagram.dart';
import '../../platform/downloader_api.g.dart';
import '../../providers/secrets.dart';

/// User preferences that live on this device only (not in `Inbox/`).
class AppSettings {
  const AppSettings({
    this.languageCode,
    this.inboxPath,
    this.aiAuto = true,
    this.geminiModel,
    this.videoMode,
  });

  /// `en`, `uk`, or null to follow the system.
  final String? languageCode;

  /// Absolute path of `Inbox/`, or null for the app-private default.
  final String? inboxPath;

  /// Process new items with AI automatically.
  final bool aiAuto;

  /// Gemini model id (`GeminiModel.id`), or null for the default.
  final String? geminiModel;

  /// `VideoMode.name`: `off`, `wifi` (default) or `always`.
  final String? videoMode;
}

final sharedPrefsProvider = FutureProvider<SharedPreferences>(
  (ref) => SharedPreferences.getInstance(),
);

final settingsProvider = AsyncNotifierProvider<SettingsNotifier, AppSettings>(
  SettingsNotifier.new,
);

class SettingsNotifier extends AsyncNotifier<AppSettings> {
  static const _language = 'settings.language';
  static const _inboxPath = 'settings.inboxPath';
  static const _aiAuto = 'settings.aiAuto';
  static const _geminiModel = 'settings.geminiModel';
  static const _videoMode = 'settings.videoMode';

  @override
  Future<AppSettings> build() async {
    final prefs = await ref.watch(sharedPrefsProvider.future);
    return AppSettings(
      languageCode: prefs.getString(_language),
      inboxPath: prefs.getString(_inboxPath),
      aiAuto: prefs.getBool(_aiAuto) ?? true,
      geminiModel: prefs.getString(_geminiModel),
      videoMode: prefs.getString(_videoMode),
    );
  }

  Future<void> _setString(String key, String? value) async {
    final prefs = await ref.read(sharedPrefsProvider.future);
    value == null ? await prefs.remove(key) : await prefs.setString(key, value);
    state = AsyncData(await build());
  }

  Future<void> setLanguage(String? code) => _setString(_language, code);

  Future<void> setInboxPath(String? path) => _setString(_inboxPath, path);

  Future<void> setGeminiModel(String? id) => _setString(_geminiModel, id);

  Future<void> setVideoMode(String mode) => _setString(_videoMode, mode);

  Future<void> setAiAuto({required bool on}) async {
    final prefs = await ref.read(sharedPrefsProvider.future);
    await prefs.setBool(_aiAuto, on);
    state = AsyncData(await build());
  }
}

/// Device-local counters (rate limits, retries) in shared preferences.
class PrefsCounterStore implements CounterStore {
  PrefsCounterStore(this.prefs);

  final SharedPreferences prefs;

  @override
  int read(String key) => prefs.getInt(key) ?? 0;

  @override
  void write(String key, int value) {
    unawaited(prefs.setInt(key, value));
  }
}

final secretStoreProvider = Provider<SecretStore>((ref) => SecureSecretStore());

final cookieStoreProvider = Provider<CookieStore>((ref) => SecureCookieStore());

/// Whether the user signed in to their own Instagram account in the app.
final instagramSessionProvider =
    AsyncNotifierProvider<InstagramSessionNotifier, bool>(
      InstagramSessionNotifier.new,
    );

class InstagramSessionNotifier extends AsyncNotifier<bool> {
  @override
  Future<bool> build() async {
    final c = await ref.read(cookieStoreProvider).read(Account.instagram);
    return c != null && Instagram.hasSession(c);
  }

  /// Keeps [raw] cookies (header, `cookies.txt` or JSON export) when they
  /// hold a session. Returns false when they do not.
  Future<bool> save(String raw) async {
    final cookies = Instagram.normalizeCookies(raw);
    if (!Instagram.hasSession(cookies)) return false;
    await ref.read(cookieStoreProvider).write(Account.instagram, cookies);
    state = const AsyncData(true);
    return true;
  }

  /// Forgets the session here and in the in-app browser.
  Future<void> signOut() async {
    await ref.read(cookieStoreProvider).delete(Account.instagram);
    if (Platform.isAndroid) {
      try {
        await DownloaderHostApi().clearWebCookies();
      } on PlatformException {
        // The saved copy is gone; the browser's is cleared next sign-in.
      }
    }
    state = const AsyncData(false);
  }
}

/// Which services have a key saved.
final apiKeysProvider =
    AsyncNotifierProvider<ApiKeysNotifier, Map<ApiService, bool>>(
      ApiKeysNotifier.new,
    );

class ApiKeysNotifier extends AsyncNotifier<Map<ApiService, bool>> {
  SecretStore get _store => ref.read(secretStoreProvider);

  @override
  Future<Map<ApiService, bool>> build() async {
    final store = ref.watch(secretStoreProvider);
    return {
      for (final s in ApiService.values)
        s: ((await store.read(s)) ?? '').isNotEmpty,
    };
  }

  Future<void> save(ApiService service, String value) async {
    await _store.write(service, value);
    ref.invalidateSelf();
  }

  Future<void> remove(ApiService service) async {
    await _store.delete(service);
    ref.invalidateSelf();
  }
}
