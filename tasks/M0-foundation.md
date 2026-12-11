# M0 — Фундамент

Мета: порожній, але правильно структурований додаток, який вміє писати й читати записи у `Inbox/`.

- [~] **M0-01 Створити Flutter-проект** — `app/` з платформами android і windows, Dart 3, `flutter_lints`, Riverpod, go_router, dio, drift.
  - Готово, коли: `flutter run` запускає порожній екран на Android 14 і Windows.
  - Зроблено: проект і платформи (`flutter create`, Flutter 3.50.2), заглушка головного екрана, віджет-тест. Лишилось: запуск на реальному Android 14 і Windows.
- [ ] **M0-02 Структура модулів** — теки `core/ vault/ index/ providers/ downloaders/ pipeline/ features/` з README-рядком у кожній; правило залежностей перевіряється лінтом (custom_lint або тест імпортів).
  - Залежить від: M0-01
- [x] **M0-03 CI** — GitHub Actions: `dart format --set-exit-if-changed`, `flutter analyze`, `flutter test`, збірка debug APK як артефакт.
  - Зроблено: `.github/workflows/ci.yml` — перевірки, debug APK (артефакт `share-archive-debug-apk`), збірка Windows; запускається на PR і push у `main`.
  - Залежить від: M0-01
- [ ] **M0-04 core** — UUIDv7, UTC-час, `Result`/sealed-помилки, логер у файл (ротація), конфіг.
- [ ] **M0-05 Моделі даних** — Dart-класи `Item`, `Project`, `Source`, `QueueTask` з JSON (freezed/json_serializable), `schemaVersion`, міграція при читанні.
  - Готово, коли: тести round-trip на прикладах із `schemas/examples/`.
- [x] **M0-06 vault: шлях і доступ** — вибір папки `Inbox/` (SAF на Android, вибір теки на Windows), збереження дозволу між запусками.
  - Зроблено: Settings → Storage; замість SAF — `MANAGE_EXTERNAL_STORAGE` і звичайні шляхи ([ADR-0008](../docs/decisions/0008-shared-archive-folder.md)); `platform/storage_access.dart`, копіювання наявних записів у нову папку (`ArchiveTools.mergeInto`), шлях у `shared_preferences`.
- [~] **M0-07 vault: запис і читання** — `createItem`, `readItem`, `updateItem` (атомарно через `*.tmp` + rename, оновлення `fields.<name>`), `listItems`.
  - Готово, коли: юніт-тести на створення, оновлення, паралельний запис.
  - Зроблено: `lib/vault/vault.dart` — `createItem` (UUIDv7, `items/YYYY/MM/<id>/`, `raw.txt`, `media/` з sha256), `listItems`, `readItem`, `updateItem` з `fields.<name>`, `setPinned`, `setProjects`, `deleteItem` (у `trash/`), `createProject`/`listProjects`; атомарний запис `*.tmp` + rename; тести `test/vault_test.dart`. Лишилось: тест паралельного запису, повна модель (M0-05).
- [ ] **M0-08 index: drift-схема** — таблиці з [data-model.md](../docs/data-model.md), FTS5, повна переіндексація з vault.
  - Залежить від: M0-07
- [x] **M0-09 Сховище секретів** — `flutter_secure_storage`, екран налаштувань для ключів Gemini / Groq / Mistral / Trawl.
  - Зроблено: `providers/secrets.dart` (`SecretStore`, `ApiService`), Settings → API keys.
- [x] **M0-10 Підпис APK** — власний keystore, `key.properties` / секрети CI, підписаний release-APK у CI; [signing.md](../docs/signing.md).
- [x] **M0-11 Локалізація** — gen-l10n, англійська й українська, вибір мови в налаштуваннях, дати через `intl`.
