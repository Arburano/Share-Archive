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
```

Ті самі перевірки виконує CI (`.github/workflows/ci.yml`) на кожен PR і push у `main`; debug APK доступний як артефакт збірки.

## Ідентифікатори

- Пакет / applicationId: `com.arburano.share_archive`
- Dart-пакет: `share_archive`
- Платформні папки `android/` і `windows/` згенеровано `flutter create` (Flutter 3.50.2, Dart 3.14.2).
