# Share Archive — Flutter app

Платформи: Android (основна), Windows. Архітектура й правила — у [../AGENTS.md](../AGENTS.md) і [../docs/](../docs/).

## Команди

```bash
cd app
flutter pub get
flutter run                     # Android-пристрій або Windows
dart format .
flutter analyze
flutter test
flutter build apk --debug       # APK у build/app/outputs/flutter-apk/
flutter build windows --debug
dart run pigeon --input pigeons/share_api.dart   # після зміни Share-мосту
```

Ті самі перевірки виконує CI (`.github/workflows/ci.yml`) на кожен PR і push у `main`; debug APK доступний як артефакт збірки.

## Ідентифікатори

- Пакет / applicationId: `com.arburano.share_archive`
- Dart-пакет: `share_archive`
- Платформні папки `android/` і `windows/` згенеровано `flutter create` (Flutter 3.50.2, Dart 3.14.2).

## Шрифти та іконки

`assets/fonts/`: Onest (OFL, `OFL.txt`) і Phosphor 2.1 (MIT, `PHOSPHOR-LICENSE.txt`). Іконки — через `AppIcons`, див. [../docs/design.md](../docs/design.md).
