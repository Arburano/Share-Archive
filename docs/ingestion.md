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

### Транскрипція — деталі

1. Є субтитри (YouTube auto-subs, VTT від yt-dlp) → використовуємо їх, крок `done`.
2. Аудіо → ffmpeg: Opus, 16 кГц, моно, ~16 кбіт/с (година ≈ 7–8 МБ — у межах ліміту файлу Groq 25 МБ). Довше за ~2 год — нарізка на шматки з перекриттям 5 с.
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

yt-dlp і gallery-dl оновлюються з додатка (кнопка + автоматично раз на тиждень), бо платформи часто ламають завантаження. Невдале завантаження не ламає запис: текст і посилання вже збережені.
