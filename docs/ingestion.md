# Захоплення і обробка

## Share

Android-маніфест реєструє `MainActivity` (той самий екран, що й лаунчер) для:
- `ACTION_SEND` — `text/plain`, `image/*`, `video/*`, `audio/*`, `application/pdf`, `*/*`;
- `ACTION_SEND_MULTIPLE` — `image/*`, `video/*`, `*/*`.

Міст — Pigeon (`app/pigeons/share_api.dart` → `ShareApi.g.kt` / `share_api.g.dart`):
- `ShareHostApi.takePendingShare()` — Kotlin (`ShareIntents.kt`) читає `EXTRA_TEXT`, `EXTRA_SUBJECT`, `EXTRA_STREAM` / `ClipData`, копіює content URI у `cache/shared/<час>/` (у фоні) і повертає `SharePayload`;
- `ShareFlutterApi.onShareReceived()` — новий Share, коли застосунок уже відкритий (`onNewIntent`);
- `ShareHostApi.finishShare()` — повертає користувача в застосунок-джерело (`finish()`, якщо активність стартувала заради Share; інакше `moveTaskToBack`).

Екран Share (Flutter, маршрут `/share`, компонент `CaptureComposer` — [design.md](design.md)):
1. Прев'ю: текст / посилання в полі, список файлів із розмірами.
2. Вибір теми: «Auto topic» (за замовчуванням) або конкретна; «Add a note» (`userNote`).
3. «Save» → `vault.createItem()` пише `item.json` (`status` усіх кроків — `pending`), `raw.txt`, копію файлів у `media/` (sha256, mime, розмір) → «Saved» → повернення в застосунок-джерело.
4. Дубль URL (канонічний, без `utm_*`, `si`, `fbclid`…) → «Already saved» з кнопкою «Open», нічого не пишеться.

Окрема легка `ShareActivity` з власним Flutter-entrypoint — можлива оптимізація холодного старту, якщо < 1 с не тримається.

Додатково в самому застосунку (лист «+» на Inbox): поле для посилання/тексту, кнопка **Paste** (буфер обміну), **Attach files** (PDF, MD, TXT, DOCX, фото, відео — будь-які файли через системний вибір). Пізніше: плитка у шторці «зберегти буфер обміну», пакетний імпорт списку посилань.

## Визначення джерела

`downloaders/detect.dart` за URL повертає `platform` і `kind`:

| Платформа | Ознаки URL | Інструмент |
| --- | --- | --- |
| youtube | `youtube.com/watch`, `youtu.be`, `/shorts/` | yt-dlp (youtubedl-android) |
| youtube (пост) | `youtube.com/post/<id>`, `…/community?lb=<id>` | сторінка: `ytInitialData` (`YoutubePosts`), `kind: post` |
| tiktok | `tiktok.com/@…/video/`, `vm.tiktok.com` | yt-dlp |
| instagram | `instagram.com/p/`, `/reel/` | yt-dlp (reels), gallery-dl (каруселі) |
| pinterest | `pinterest.*/pin/`, `pin.it` | gallery-dl |
| reddit | `reddit.com/r/…/comments/`, `redd.it` | HTTP `.json` + yt-dlp для відео |
| x | `x.com/…/status/`, `twitter.com` | gallery-dl / yt-dlp |
| telegram | `t.me/<channel>/<id>` | `t.me/s/<channel>` (публічні) → TDLib |
| web | інше | trafilatura (Chaquopy) |
| ai_chat | без URL, довгий текст / посилання chatgpt.com, gemini.google.com, claude.ai | лише текст |

Короткі посилання спершу розгортаються (HEAD з редиректами).

## Кроки pipeline

| Крок | Що робить | Де виконується | Провайдер / інструмент |
| --- | --- | --- | --- |
| `normalize` | канонічний URL, дедуп за URL і sha256 | телефон/ПК | — |
| `fetch` | метадані, опис, медіа, `source.info.json` | телефон (Wi-Fi для відео) | yt-dlp, gallery-dl, TDLib, trafilatura |
| `transcribe` | субтитри або аудіо → `transcript.vtt` | телефон / ПК | субтитри yt-dlp → Groq → Mistral Voxtral → ПК (faster-whisper) |
| `ocr` | текст зі скріншотів, слайдів, PDF → `ocr.md` | телефон | Mistral OCR → Gemini Flash (vision) |
| `enrich` | заголовок, саммарі, теги, тип, мова | телефон | Gemini Flash (structured output) |
| `classify` | проект(и), значущість | телефон | Gemini Decisions API ([classification.md](classification.md)) |
| `chunk` | фрагменти ~500–800 токенів з перекриттям, таймкоди | телефон/ПК | — |
| `embed` | вектори фрагментів → `embeddings.bin` | телефон | Gemini Embedding |
| `index` | оновити SQLite | кожен пристрій | — |

Кроки ідемпотентні: повторний запуск перезаписує лише свій результат.

### Поточна реалізація (M2, частково)

Працює крок `enrich` (`app/lib/pipeline/enrich.dart`, черга `enrich_queue.dart`):
- Черга будується з `status.enrich` у `item.json` (`pending`, `waiting_quota`), новіші записи першими; окремої таблиці `jobs` поки немає.
- Запуск — поки додаток відкритий: на старті, при поверненні в додаток, після збереження, після зміни ключа чи моделі, кнопкою «Process now». Фонова робота (WorkManager) — M2-01.
- Для запису потрібно ≥ 40 символів власного тексту (без URL) або нотатки. Голе посилання чи медіа без тексту чекають `fetch` / `ocr` / `transcribe` і лишаються `pending`.
- Записи з тем `localOnly: true` → `skipped`, у Gemini не надсилаються.
- Результат — об'єкт `ai` (`title`, `summary`, `keyPoints`, `tags`, `contentType`, `language`) + `status.enrich = done`; невідомі поля `ai` зберігаються. Текст обрізається до 24 000 символів.
- Ліміт → `waiting_quota`, черга зупиняється до `retryAt`; немає ключа / ключ відхилено / немає мережі → записи не змінюються, повтор пізніше. Відмова моделі чи сміття у відповіді → `failed` + `errors.enrich`; на картці запису є «Retry».
- **Автоповтор `failed`.** Черга сама повторює невдалі записи із затримками 2 хв → 10 хв → 1 год → 6 год → 24 год (від часу статусу в `item.json`). Після п'ятої невдачі запис лишається `failed` до ручного «Retry». Лічильник спроб — локально на пристрої (`shared_preferences`, `retry.enrich.<id>`), не в `Inbox/`: файли лишаються джерелом правди, а лічильник — лише розклад. Поки додаток відкритий, таймер будить чергу до найближчого повтору. Успіх або ручний «Retry» скидає лічильник.
- `skipped` через приватну тему: коли тему зроблено не приватною, записи обробляються при наступному проході.

### Поточна реалізація: `fetch` і `transcribe` (M3, частково)

Три смуги — `fetch`, `transcribe`, `enrich` — працюють паралельно (`app/lib/pipeline/step_queue.dart`: спільна черга з планом `Run` / `Skip` / `Wait` для кожного запису, автоповтор `failed` 2 хв → 24 год з лічильником `retry.<step>.<id>`). Довге завантаження відео не тримає саммарі інших записів. Завершений `fetch` будить `transcribe` і `enrich`.

**`fetch`** (`app/lib/pipeline/fetch.dart`), лише для записів із посиланням (без посилання — `skipped` одразу при збереженні):
- YouTube, TikTok, Instagram, X, Reddit (`prefersYtDlp`) → yt-dlp через youtubedl-android (Pigeon `DownloaderApi`, Kotlin `Downloader.kt`): `info.json` (обрізаний до потрібних ключів → `source.info.json`), опис → `content.md`, прев'ю (`role: thumbnail`), субтитри uk/en/ru (`role: subtitles`), відео ≤ 720p mp4, ≤ 500 МБ (`role: video`). У `source` — `title`, `author`, `publishedAt`, `durationSec`, `language`; `kind` → `video`.
- Пости спільноти YouTube (`/post/<id>`) yt-dlp не підтримує («This channel does not have a … tab»): `prefersYtDlp` повертає `false`, `fetch` читає HTML сторінки й бере `backstagePostRenderer` з `ytInitialData` (десктоп — JSON-літерал, мобільна — JS-рядок з `\xNN`). Зберігаються текст з повними посиланнями (замість скорочених `youtube.com/redirect?q=`), автор, картинки (`role: image`), прикріплене відео посиланням, варіанти опитування; `kind` → `post`, крок `transcribe` пропускається. Та сама помилка yt-dlp для інших вкладок каналу вважається «немає відео» → читається сторінка.
- Пост без відео (картинки, текстовий твіт) → yt-dlp каже «no video» → читаємо сторінку.
- Інші посилання → `PageFetcher` (Dart, пакет `html`): мобільний User-Agent, ≤ 5 МБ, кодування utf-8/cp1251; метадані з og/twitter/article-тегів; основний текст — блок із найбільшою щільністю абзаців (без меню, футерів, реклами) → Markdown у `content.md`; og:image → прев'ю. Голе посилання з текстом ≥ 500 символів → `kind: article`.
- Файли спершу пишуться в кеш (`temp/fetch/<id>`), потім `vault.saveFetched` переносить їх у `media/` (sha256, `role`). `Inbox/` змінює лише `vault/`.
- **Режим відео** (Налаштування → Відео): `off` — лише опис, субтитри й прев'ю; `wifi` (за замовчуванням) — на мобільних даних запис чекає (`pending`, перевірка раз на 15 хв), у записі є «Завантажити зараз»; `always`.
- **Instagram без входу.** Фото-пости (yt-dlp: «no video») читаються зі сторінки; Instagram показує їй стіну входу, тож береться вбудований вигляд `/p/<code>/embed/captioned/`: автор, підпис (без «View all comments») і перше фото — воно зберігається як `role: image` (потрапляє в мудборд), `kind: post`. Каруселі — лише перше фото (gallery-dl — M3-05).
- **Instagram з входом** ([ADR-0012](decisions/0012-instagram-own-session.md)). Якщо в Налаштуваннях виконано вхід у власний акаунт (вбудований браузер або вставлені cookies), `fetch` спершу бере пост із веб-API Instagram: фото-пости й каруселі — усі фото (до 20, `role: image`, `image1.jpg`…), підпис, автор, дата, без yt-dlp; пости з відео — yt-dlp з `--cookies` (тимчасовий файл у кеші, видаляється після запуску). Однакові фото не дублюються (порівняння за sha256). Без сесії й без вбудованого вигляду — помилка з кнопкою «Sign in»; сесія, яку Instagram не прийняв, — «Instagram session ended». Після входу записи Instagram, що впали або лишились порожніми, повторюються автоматично.
- **Нічого не прочитано** (стіна входу, порожня сторінка) → `fetch = failed` з причиною («Nothing readable at this link» / «Instagram did not show this post without login»), автоповтор і «Retry», а не `done` з порожнім записом.
- **Зависання.** yt-dlp запускається з `--ignore-errors`: збій субтитрів (YouTube часто відповідає 429) не зупиняє відео й опис; якщо запуск усе ж завершився помилкою, але `info.json` (і відео, якщо його просили) вже є — це успіх. Запуск, що мовчить 4 хв (або триває > 45 хв), скасовується: `failed` «The download stopped responding». Поки yt-dlp читає сторінку чи склеює файли, прогрес невідомий (−1) — показується «Downloading…» без відсотка.
- **Завантажити вручну.** Якщо відео-посилання лишилось без файлу (режим `off`, пропущено, запис старший за `fetch`) або з посилання нічого не прийшло, у записі є «Download video» / «Download again»: `fetch` знову стає `pending` для цього запису з примусом (ігнорує мобільні дані й режим `off`). Запис, збережений з «Don't download video» (`skipVideo`), завантажує лише метадані, прев'ю й субтитри й не чекає Wi-Fi; «Download video» це перекриває. Сторінка, з якої прочитався лише заголовок (стіна входу Instagram у старих записах), теж вважається «нічого не завантажилось». Повтор додає лише відсутні файли: ролі, що вже є в `media[]` (прев'ю, субтитри), не дублюються.
- yt-dlp у бібліотеці старіє — додаток оновлює його сам, якщо минуло > 72 год, і кнопкою «Оновити завантажувач».
- Помилки yt-dlp класифікуються: немає мережі → повтор пізніше без зміни запису; HTTP 429 → `waiting_quota` на 30 хв; решта (приватне відео, блок) → `failed` з причиною + автоповтор.

**`transcribe`** (`app/lib/pipeline/transcribe.dart`), чекає завершення `fetch`:
1. Є субтитри → чистимо (теги, повтори авто-субтитрів) → `transcript.vtt`, без мережі й ключа.
2. Інакше аудіо/відео запису: файл ≤ 25 МБ у підтримуваному форматі йде в Groq як є; більший або лише посилання → yt-dlp + ffmpeg витягує MP3 32 кбіт/с, 16 кГц, моно (година ≈ 14 МБ).
3. Groq Whisper `whisper-large-v3-turbo` (`verbose_json`) → `transcript.vtt`, мова → `source.language`. Довше ~1,5 год (> 25 МБ) → `failed` з поясненням (нарізка — M3-09).
4. Немає ключа Groq → `skipped` з підказкою в записі; після додавання ключа запис обробиться. Приватні теми → `skipped` (аудіо не надсилається).
5. **Музика, звуки, тиша.** Whisper на таких відео вигадує «you», «Thank you», «Продолжение следует». Сегменти з `no_speech_prob > 0,6` і низькою впевненістю (`avg_logprob < −0,5`), або `no_speech_prob > 0,9`, або `compression_ratio > 2,6` відкидаються; далі `hasSpeech` (`vault/vtt.dart`) прибирає `[Music]`, ♪ і типові галюцинації й вимагає ≥ 5 слів. Інакше → `skipped` «No speech found», `transcript.vtt` не пишеться. Те саме для субтитрів. Старі транскрипти без мовлення не показуються й не йдуть в AI.

Відео без мовлення, у якого власного тексту (опис без посилань, хештегів і згадок + нотатка) < 25 слів, `enrich` пропускає (`skipped`, «No speech or text to summarize»): немає що описувати. Кнопка «Summarize» у записі запускає опис усе одно. Для довгого вмісту (транскрипт + текст > 1500 символів) модель додає `outline` — розділи з пунктами. Непередбачена помилка кроку тепер позначає запис `failed` з причиною (раніше черга мовчки зупинялась і показувала «все оброблено»), а збій усього проходу — повтор через 2 хв.

`enrich` чекає, доки `fetch` і `transcribe` зайняті, а потім бере власний текст + нотатку + `content.md` + транскрипт (спільний бюджет 24 000 символів). Новий вміст після `enrich` (перезавантаження, транскрипт) знову ставить `enrich` у `pending`.

### Транскрипція — деталі

1. Є субтитри (YouTube auto-subs, VTT від yt-dlp) → використовуємо їх, крок `done`.
2. Аудіо → ffmpeg: зараз MP3 32 кбіт/с, 16 кГц, моно (година ≈ 14 МБ — у межах ліміту файлу Groq 25 МБ). План: Opus ~16 кбіт/с і нарізка довших записів на шматки з перекриттям 5 с.
3. Groq Whisper Large v3 Turbo (`/openai/v1/audio/transcriptions`, `response_format=verbose_json` для таймкодів).
4. Помилка / ліміт → Mistral Voxtral Mini Transcribe (таймкоди по словах, розмітка спікерів).
5. Обидва недоступні або відео > N хв (налаштування) → `status.transcribe = waiting_pc`, задача в `Inbox/queue/`.

## Фонове виконання

- Короткі задачі (AI-виклики, індекс) — WorkManager, обмеження: мережа.
- Завантаження відео — foreground service з прогресом; за замовчуванням лише Wi-Fi.
- Важкі пакетні задачі (переіндексація, аудит, підписки) — уночі: зарядка + Wi-Fi.
- Повтори: експоненційна затримка, для `enrich` — 2 хв → 24 год, 5 спроб (див. вище), потім `failed` з причиною в UI.
- `waiting_quota`: задача чекає `not_before` = скидання ліміту провайдера.

## Оновлення завантажувачів

yt-dlp і gallery-dl оновлюються з додатка (кнопка + автоматично; yt-dlp — якщо минуло > 72 год), бо платформи часто ламають завантаження. Невдале завантаження не ламає запис: текст і посилання вже збережені.
