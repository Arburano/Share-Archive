# Підпис APK власним ключем

## Навіщо це потрібно

Debug-APK з CI повністю робочий, але кожен запуск CI створює новий випадковий debug-ключ. Тому новий APK має інший підпис, і Android відмовляється ставити його поверх старого («Додаток не встановлено»). Доводиться видаляти старий додаток, а разом з ним — архів, API-ключі та налаштування.

Власний ключ розв'язує це: усі збірки, підписані ним, ставляться одна поверх одної без втрати даних. Крім того, CI тепер збирає **release-APK** (AOT замість JIT-коду) — це в рази менший файл, ніж debug.

## Розмір APK

| Збірка | ABI | Приблизний розмір | Призначення |
|---|---|---|---|
| `share-archive-debug-apk` | arm64-v8a | ~125 МБ | Налагодження |
| `share-archive-release-apk` | arm64-v8a | ~63 МБ | Встановлення на телефон |
| `share-archive-release-apk-armv7` | armeabi-v7a | ~56 МБ | Старі 32-бітні телефони |

Більшу частину розміру займають yt-dlp, Python і ffmpeg (~50 МБ на архітектуру), тому CI збирає окремий APK на кожну архітектуру (`--split-per-abi`). Release-збірка вмикає R8 з правилами з `proguard-rules.pro` (класи, які yt-dlp-бібліотека шукає через рефлексію).

## 1. Згенерувати ключ (один раз)

Потрібен `keytool` — він є в будь-якому JDK.

```bash
keytool -genkeypair -v \
  -keystore ~/share-archive-release.jks \
  -storetype PKCS12 -keyalg RSA -keysize 4096 -validity 36500 \
  -alias share-archive
```

`keytool` спитає пароль сховища, пароль ключа (можеш той самий — натисни Enter) та ім'я/організацію. `validity 36500` — ключ дійсний 100 років.

> **Збережи `.jks` і паролі в менеджері паролів і ще в одному місці.** Якщо файл або пароль загубиться, наступні збірки знову не стануть поверх встановленої — доведеться перевстановлювати з втратою локальних даних. Ніколи не клади `.jks` у репозиторій (`*.jks` уже в `.gitignore`).

## 2. Додати ключ у GitHub (для збірок у CI)

Закодуй файл у base64:

```bash
base64 -w0 ~/share-archive-release.jks | xclip -selection clipboard   # Linux
base64 -i ~/share-archive-release.jks | pbcopy                        # macOS
```

```powershell
# Windows
[Convert]::ToBase64String([IO.File]::ReadAllBytes("$env:USERPROFILE\share-archive-release.jks")) | Set-Clipboard
```

```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes("$env:USERPROFILE\share-archive-release.jks")) | Set-Clipboard
```

У репозиторії на GitHub створи чотири секрети
(**Settings → Secrets and variables → Actions → New repository secret**):

| Ім'я | Значення |
|---|---|
| `SA_KEYSTORE_BASE64` | вміст буфера з попереднього кроку |
| `SA_KEYSTORE_PASSWORD` | пароль сховища |
| `SA_KEY_ALIAS` | `share-archive` |
| `SA_KEY_PASSWORD` | пароль ключа (або той самий, що й сховища) |

Після цього кожен запуск CI публікує артефакт **`share-archive-release-apk`** — підписаний твоїм ключем. Номер збірки (`versionCode`) = номер запуску CI, тож нова збірка завжди «новіша» за попередню. Крок «Verify signature» друкує SHA-256 сертифіката — він має бути однаковим у всіх запусках.

Без секретів CI просто пропускає релізну збірку, нічого не ламається.

## 3. Локальна збірка (необов'язково)

Створи `app/android/key.properties` (файл у `.gitignore`):

```properties
storeFile=C:/Users/<ти>/share-archive-release.jks
storePassword=<пароль сховища>
keyAlias=share-archive
keyPassword=<пароль ключа>
```

`storeFile` — абсолютний шлях (прямі слеші працюють і у Windows) або шлях відносно `app/android/`. Потім:

```bash
cd app
flutter build apk --release --split-per-abi
```

Gradle читає ці значення в `app/android/app/build.gradle.kts`: спершу `key.properties`, потім змінні оточення `SA_KEYSTORE_PATH`, `SA_KEYSTORE_PASSWORD`, `SA_KEY_ALIAS`, `SA_KEY_PASSWORD`. Без `key.properties` і без змінних `SA_*` релізна збірка підписується debug-ключем, як раніше.

## 4. Перехід з debug-збірки (один раз)

Перший підписаний APK не стане поверх debug-версії — підписи різні. Перед видаленням старої версії:

1. **Налаштування → Сховище → Папка архіву → «Використати Documents/ShareArchive»**, щоб архів лежав у спільній папці й пережив видалення; **або**
2. **Налаштування → Резервні копії → Створити копію** і збережи `.zip` у «Завантаження».

Потім видали старий додаток, встанови `share-archive-release-apk`, вкажи ту саму папку (або відновись з копії) і заново введи API-ключі. Далі оновлення ставляться поверх без видалення.
