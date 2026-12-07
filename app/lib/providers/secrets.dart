import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// External APIs that need a key. See docs/providers.md.
enum ApiService {
  gemini('Gemini', 'aistudio.google.com/apikey'),
  groq('Groq', 'console.groq.com/keys'),
  mistral('Mistral', 'console.mistral.ai/api-keys'),
  trawl('Trawl', null);

  const ApiService(this.label, this.keyPage);

  final String label;

  /// Where a free key is issued (host + path, without scheme), if known.
  final String? keyPage;
}

/// API keys in the platform keystore (Android Keystore / Windows DPAPI).
/// Never written to `Inbox/`, logs or git (AGENTS.md, invariant 8).
abstract interface class SecretStore {
  Future<String?> read(ApiService service);
  Future<void> write(ApiService service, String value);
  Future<void> delete(ApiService service);
}

class SecureSecretStore implements SecretStore {
  SecureSecretStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static String _key(ApiService s) => 'api_key.${s.name}';

  @override
  Future<String?> read(ApiService service) => _storage.read(key: _key(service));

  @override
  Future<void> write(ApiService service, String value) =>
      _storage.write(key: _key(service), value: value.trim());

  @override
  Future<void> delete(ApiService service) =>
      _storage.delete(key: _key(service));
}

/// In-memory store for tests.
class MemorySecretStore implements SecretStore {
  final _values = <ApiService, String>{};

  @override
  Future<String?> read(ApiService service) async => _values[service];

  @override
  Future<void> write(ApiService service, String value) async =>
      _values[service] = value.trim();

  @override
  Future<void> delete(ApiService service) async => _values.remove(service);
}

/// The user's own accounts whose session the app may use to download what
/// that account can see (AGENTS.md: cookies of the user's accounts only).
enum Account { instagram }

/// Session cookies (a `Cookie` header) in the platform keystore, like API
/// keys: never in `Inbox/`, logs or git.
abstract interface class CookieStore {
  Future<String?> read(Account account);
  Future<void> write(Account account, String cookies);
  Future<void> delete(Account account);
}

class SecureCookieStore implements CookieStore {
  SecureCookieStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static String _key(Account a) => 'cookies.${a.name}';

  @override
  Future<String?> read(Account account) => _storage.read(key: _key(account));

  @override
  Future<void> write(Account account, String cookies) =>
      _storage.write(key: _key(account), value: cookies.trim());

  @override
  Future<void> delete(Account account) => _storage.delete(key: _key(account));
}

/// In-memory store for tests.
class MemoryCookieStore implements CookieStore {
  final _values = <Account, String>{};

  @override
  Future<String?> read(Account account) async => _values[account];

  @override
  Future<void> write(Account account, String cookies) async =>
      _values[account] = cookies.trim();

  @override
  Future<void> delete(Account account) async => _values.remove(account);
}
