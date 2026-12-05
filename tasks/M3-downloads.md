# M3 — Завантаження і транскрипція

Мета: з посилання на відео/пост додаток сам дістає медіа, опис і текст. Дизайн: [ingestion.md](../docs/ingestion.md).

- [ ] **M3-01 youtubedl-android** — підключити, Pigeon-міст: `getInfo`, `download`, прогрес, оновлення yt-dlp з додатка.
- [ ] **M3-02 Chaquopy** — Python у APK; скрипти `app/python/gallery_dl_runner.py`, `extract_article.py` (trafilatura), JSON вхід/вихід.
- [ ] **M3-03 DownloadService** — foreground service, прогрес у сповіщенні, лише Wi-Fi для відео (налаштування).
- [ ] **M3-04 Крок fetch: YouTube/TikTok** — метадані, опис, субтитри, відео/аудіо, `source.info.json`.
- [ ] **M3-05 Крок fetch: Instagram/X/Pinterest** — gallery-dl (+ yt-dlp для reels), cookies з налаштувань.
- [ ] **M3-06 Крок fetch: Reddit** — `.json` поста з коментарями (топ-N), відео через yt-dlp.
- [ ] **M3-07 Крок fetch: веб-статті** — trafilatura → чистий текст + обкладинка.
- [ ] **M3-08 Крок fetch: Telegram** — `t.me/s/<channel>` для публічних; TDLib для медіа (авторизація в налаштуваннях).
- [ ] **M3-09 Аудіо для транскрипції** — ffmpeg → Opus 16 кГц моно, нарізка > 2 год.
- [ ] **M3-10 Groq Transcriber** — `whisper-large-v3-turbo`, `verbose_json`, таймкоди → `transcript.vtt`.
- [ ] **M3-11 Mistral Transcriber** — Voxtral як запасний; ланцюжок Groq → Mistral → `waiting_pc`.
- [ ] **M3-12 OCR** — Mistral OCR для скріншотів/PDF, запасний — Gemini vision → `ocr.md`.
- [ ] **M3-13 Обробка збоїв** — зрозумілі причини в картці запису, «повторити», автооновлення завантажувачів раз на тиждень.
