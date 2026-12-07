# ADR-0010: youtubedl-android для відео і власний екстрактор сторінок на Dart

- Статус: accepted
- Дата: 2026-12-07

## Контекст

Посилання на TikTok, YouTube, Instagram тощо лишались «у черзі» назавжди: кроку `fetch` не було, і AI не мав що описувати. План M3 передбачав Chaquopy (Python у APK) для gallery-dl і trafilatura та youtubedl-android для відео. Обмеження: без сервера, лише безкоштовне, APK ставиться вручну, тож розмір важливий.

## Рішення

- Відео й медіа-пости — бібліотека youtubedl-android 0.18.1 (`library` + `ffmpeg`), яка вже містить Python 3.12, yt-dlp і ffmpeg. Міст — Pigeon `DownloaderApi` (`prepare`, `update`, `run(jobId, url, args)`, `cancel`, `isMetered`, прогрес у Dart). Аргументи yt-dlp формуються в Dart (`YtDlp.fetchArgs` / `audioArgs`) і тестуються без Android.
- yt-dlp оновлюється з GitHub автоматично (раз на 72 год) і кнопкою в Налаштуваннях.
- Статті й інші сторінки — `PageFetcher` на Dart (пакет `html`): метадані og/article і основний текст за щільністю абзаців. Chaquopy і trafilatura поки не додаємо.
- CI збирає окремі APK для arm64-v8a і armeabi-v7a (`--split-per-abi`).

## Наслідки

- Відео, описи, субтитри й прев'ю працюють без нових Python-залежностей; один Kotlin-клас.
- APK для arm64 зростає приблизно на 50 МБ (до ~70 МБ); універсальний APK був би ~250 МБ, тому публікуємо по ABI.
- Екстрактор на Dart простіший за trafilatura: на незвичній верстці може взяти зайве або менше; тестується на фікстурах. Якщо стане проблемою — trafilatura через Python бібліотеки youtubedl-android або Chaquopy.
- На Windows відео поки не завантажується (`NoVideoDownloader`); сторінки читаються.
- gallery-dl (каруселі Instagram, Pinterest) і cookies — окремі задачі M3-05.

## Розглянуті альтернативи

- Chaquopy + trafilatura + gallery-dl — ще один Python (~20+ МБ) і складніша збірка; відкладено.
- Сторонні API завантаження (cobalt тощо) — це чужий сервер і ризик для приватності; суперечить ADR-0001.
- Лише метадані з HTML сторінки TikTok — там немає og-тегів, і без yt-dlp нема ні опису, ні відео.
