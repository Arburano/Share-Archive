# M3 — Завантаження і транскрипція

Мета: з посилання на відео/пост додаток сам дістає медіа, опис і текст. Дизайн: [ingestion.md](../docs/ingestion.md).

- [x] **M3-01 youtubedl-android** — підключити, Pigeon-міст: `getInfo`, `download`, прогрес, оновлення yt-dlp з додатка.
  Підсумок: youtubedl-android 0.18.1 (+ffmpeg), Pigeon `DownloaderApi` (prepare/update/run/cancel/isMetered, прогрес), автооновлення yt-dlp раз на 72 год і кнопка в Налаштуваннях.
- [ ] **M3-02 Chaquopy** — Python у APK; скрипти `app/python/gallery_dl_runner.py`, `extract_article.py` (trafilatura), JSON вхід/вихід.
- [ ] **M3-03 DownloadService** — foreground service, прогрес у сповіщенні, лише Wi-Fi для відео (налаштування).
- [x] **M3-04 Крок fetch: YouTube/TikTok** — метадані, опис, субтитри, відео/аудіо, `source.info.json`.
  Підсумок: `FetchRunner` — опис → `content.md`, `source.info.json`, прев'ю, субтитри, відео ≤ 720p; режим off/Wi-Fi/завжди; «Завантажити зараз».
- [~] **M3-05 Крок fetch: Instagram/X/Pinterest** — gallery-dl (+ yt-dlp для reels), cookies з налаштувань.
  Зараз: відео/reels Instagram і X — через yt-dlp, пости без відео — як сторінка. gallery-dl і cookies — ще ні.
- [ ] **M3-06 Крок fetch: Reddit** — `.json` поста з коментарями (топ-N), відео через yt-dlp.
- [x] **M3-07 Крок fetch: веб-статті** — trafilatura → чистий текст + обкладинка.
  Підсумок: замість trafilatura — `PageFetcher` на Dart (пакет `html`): метадані og/article, основний текст за щільністю абзаців → Markdown; без Chaquopy (ADR-0010).
- [ ] **M3-08 Крок fetch: Telegram** — `t.me/s/<channel>` для публічних; TDLib для медіа (авторизація в налаштуваннях).
- [~] **M3-09 Аудіо для транскрипції** — ffmpeg → Opus 16 кГц моно, нарізка > 2 год.
  Зараз: MP3 32 кбіт/с моно через yt-dlp/ffmpeg; нарізки > 25 МБ ще нема.
- [x] **M3-10 Groq Transcriber** — `whisper-large-v3-turbo`, `verbose_json`, таймкоди → `transcript.vtt`.
  Підсумок: `GroqTranscriber`, ліміт 20/хв і 2000/день через rate limiter; субтитри мають пріоритет; без ключа — `skipped` з підказкою.
- [ ] **M3-11 Mistral Transcriber** — Voxtral як запасний; ланцюжок Groq → Mistral → `waiting_pc`.
- [ ] **M3-12 OCR** — Mistral OCR для скріншотів/PDF, запасний — Gemini vision → `ocr.md`.
- [x] **M3-14 Instagram через власний акаунт** — вхід у вбудованому браузері або вставлені cookies, фото-пости й каруселі через веб-API з сесією, відео — yt-dlp `--cookies` ([ADR-0012](../docs/decisions/0012-instagram-own-session.md)).
  Підсумок: `downloaders/instagram.dart`, `settings/instagram_login_screen.dart`, `CookieStore` у `providers/secrets.dart`, Pigeon `webCookies` / `clearWebCookies`; автоповтор записів Instagram після входу.
- [~] **M3-13 Обробка збоїв** — зрозумілі причини в картці запису, «повторити», автооновлення завантажувачів раз на тиждень.
  Зараз: причина й «Retry» для кожного кроку в записі, автоповтор 2 хв → 24 год, автооновлення yt-dlp.
- [x] **M3-15 Пости спільноти YouTube** — `youtube.com/post/<id>` не йде в yt-dlp (у нього немає екстрактора, падало з «[youtube:tab] … does not have a … tab»), а читається зі сторінки.
  - Зроблено: `downloaders/youtube_post.dart` (`ytInitialData` десктоп/мобільна), текст з повними посиланнями, картинки, прикріплене відео й опитування; `kind: post`, транскрипція пропускається. Тести `test/youtube_post_test.dart`.
