import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../providers/secrets.dart';

/// User preferences that live on this device only (not in `Inbox/`).
class AppSettings {
  const AppSettings({this.languageCode, this.inboxPath});

  /// `en`, `uk`, or null to follow the system.
  final String? languageCode;

  /// Absolute path of `Inbox/`, or null for the app-private default.
  final String? inboxPath;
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

  @override
  Future<AppSettings> build() async {
    final prefs = await ref.watch(sharedPrefsProvider.future);
    return AppSettings(
      languageCode: prefs.getString(_language),
      inboxPath: prefs.getString(_inboxPath),
    );
  }

  Future<void> setLanguage(String? code) async {
    final prefs = await ref.read(sharedPrefsProvider.future);
    code == null
        ? await prefs.remove(_language)
        : await prefs.setString(_language, code);
    state = AsyncData(
      AppSettings(languageCode: code, inboxPath: state.value?.inboxPath),
    );
  }

  Future<void> setInboxPath(String? path) async {
    final prefs = await ref.read(sharedPrefsProvider.future);
    path == null
        ? await prefs.remove(_inboxPath)
        : await prefs.setString(_inboxPath, path);
    state = AsyncData(
      AppSettings(languageCode: state.value?.languageCode, inboxPath: path),
    );
  }
}

final secretStoreProvider = Provider<SecretStore>((ref) => SecureSecretStore());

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
