# Провайдери і ліміти

Лише безкоштовні тарифи ([ADR-0006](decisions/0006-free-tier-providers.md)). Кожен провайдер — реалізація інтерфейсу з `app/lib/providers/`, кожен виклик іде через `RateLimiter` і пише в `api_usage`.

> Ліміти змінюються. Цифри нижче — орієнтир на грудень 2026; актуальні — у консолях провайдерів. У коді ліміти задаються конфігом, а не константами.

## Інтерфейси

| Інтерфейс | Призначення | Основна реалізація | Запасна |
| --- | --- | --- | --- |
| `Classifier` | вибір з варіантів з імовірностями | Gemini Decisions API (`gemini-decision-1`) | Gemini Flash + structured output |
| `Llm` | саммарі, теги, переформулювання, відповіді | Gemini Flash (free tier) | Mistral (Experiment) |
| `Embedder` | вектори тексту (і зображень) | Gemini Embedding | Mistral Embed |
| `Transcriber` | аудіо → текст з таймкодами | Groq Whisper Large v3 Turbo | Mistral Voxtral → ПК faster-whisper |
| `Ocr` | текст із зображень і PDF | Mistral OCR | Gemini Flash (vision) |
| `SocialSearch` | пошук у соцмережах | прямі безкоштовні (Reddit JSON, RSS, t.me/s) | Trawl |
| `WebSearch` | веб-пошук | ПК: google-ai-mode-mcp | — |

## Провайдери

### Gemini API (Google AI Studio, free tier)
- Моделі: Decisions (`gemini-decision-1`), Flash (актуальна безкоштовна версія), Embedding.
- Ліміти: RPM / TPM / RPD на проект (не на ключ); RPD скидається опівночі за тихоокеанським часом. Preview-моделі мають жорсткіші ліміти.
- Запити free tier Google використовує для покращення продуктів → проекти з `localOnly: true` не відправляються.
- Google Search grounding на free tier недоступний.

### Groq (free)
- `POST https://api.groq.com/openai/v1/audio/transcriptions`, моделі `whisper-large-v3-turbo` / `whisper-large-v3`.
- Файл до 25 МБ на free tier → MP3 32 кбіт/с 16 кГц моно (див. [ingestion.md](ingestion.md)).
- Ліміти free tier: 20 запитів/хв, 2000/день (rate limiter, ключ `groq.whisper-large-v3-turbo`), а також 7200 с аудіо/год і 28 800 с/день — на 429 читаємо `retry-after` і блокуємо провайдера до цього часу (`waiting_quota`).
- Реалізація: `app/lib/providers/groq/groq_transcriber.dart` за інтерфейсом `Transcriber`; `verbose_json` → сегменти → `transcript.vtt`, назва мови → ISO-код.

### yt-dlp (youtubedl-android)
- Не API, а завантажувач у APK: `io.github.junkfood02.youtubedl-android:library` + `:ffmpeg` (Python 3.12, yt-dlp, ffmpeg; ~50 МБ на ABI → CI збирає окремі APK на ABI).
- Інтерфейс `VideoDownloader` (`app/lib/downloaders/video_downloader.dart`): `fetch` (метадані, опис, субтитри, прев'ю, відео ≤ 720p), `audioForTranscript`, `update`, `isMetered`. На Windows поки `NoVideoDownloader` — сторінки читаються, відео ні.
- Ключів не потребує; HTTP 429 від платформи → `waiting_quota` на 30 хв.

### Mistral (план Experiment)
- Voxtral Mini Transcribe (таймкоди по словах, діаризація), OCR, Mistral Embed, чат-моделі.
- Потрібна верифікація телефоном; запити можуть використовуватись для навчання моделей.
- Низький RPS → лише запасний варіант і OCR.

### Trawl (Free)
- REST API з ключем; 1000 кредитів/міс, ≤ 250/день; ≤ 25 елементів на пошук; кеш 10 хв за 1 кредит, невдалі виклики безкоштовні.
- Деталі використання — [discovery.md](discovery.md).

### Безкоштовні джерела без ключа

| Ключ ліміту | Що | API | Бюджет у коді |
| --- | --- | --- | --- |
| `wikipedia` | `WebSearch` | MediaWiki `action=query&generator=search&prop=extracts` (мова UI) | 60/хв, 5000/доба |
| `hackernews` | `WebSearch` | HN Algolia `search` | 60/хв, 5000/доба |
| `reddit` | `WebSearch`, `FeedReader` | `reddit.com/search.json`; сабредіти — `r/<sub>/top/.rss`, запасний `top.json` | 10/хв, 1000/доба (Reddit може відповідати 403/429 без авторизації) |
| `feeds` | `FeedReader` | RSS/Atom (адреса сайту → `<link rel="alternate">`), YouTube channel Atom, HN Algolia `front_page`, `t.me/s/<channel>` | 30/хв, 2000/доба |

Реалізації: `providers/web/web_search.dart` (`WikipediaSearch`, `HackerNewsSearch`, `RedditSearch`), `providers/feeds/feed_reader.dart` (`HttpFeedReader`). User-Agent — загальний `ShareArchive/0.1 (personal archive app)`, без даних користувача. 429 → `QuotaExceeded`, ключ блокується на хвилину. Тести — на fixtures у `app/test/fixtures/web/` і `app/test/fixtures/feeds/`.

## RateLimiter

- Токен-бакети на провайдера/модель: RPM, RPD, TPM (оцінка токенів до виклику).
- 429 / `RESOURCE_EXHAUSTED` → задача отримує `waiting_quota` і `not_before` (з заголовків або до скидання доби).
- Пріоритети черги: Share-екран і ручний пошук > класифікація > ембедінги > транскрипція > фонові аудити.
- Налаштування показують використання за день/місяць по кожному провайдеру.

Реалізація (`app/lib/core/rate_limiter.dart`): ковзне вікно хвилини + лічильник доби на ключ `<провайдер>.<модель>`; доба рахується як UTC−8 (опівніч за тихоокеанським часом без урахування літнього часу). Лічильник доби зберігається в `shared_preferences` (`usage.<ключ>.<дата>`) через `CounterStore` — те саме сховище тримає лічильники автоповторів. Ліміт вичерпано або 429 → `QuotaExceeded(retryAt)`; `RetryInfo.retryDelay` з відповіді Gemini блокує ключ до цього часу.

### Моделі Gemini у додатку

| Вибір у Settings | id | Бюджет у коді |
| --- | --- | --- |
| Gemini Flash (дефолт) | `gemini-flash-latest` | 10 RPM, 250 RPD |
| Gemini Flash-Lite | `gemini-flash-lite-latest` | 15 RPM, 1000 RPD |

`-latest` — аліаси Google на поточну модель. Якщо Google змінить ліміти, правити `GeminiModel` у `providers/gemini/gemini_llm.dart`.

Помилки провайдерів — `sealed class ProviderError` (`providers/llm.dart`): `MissingKey`, `InvalidKey`, `QuotaExceeded`, `NetworkError`, `ContentBlocked`, `BadResponse`. Тести клієнта — на записаних відповідях `app/test/fixtures/gemini/`.

## Секрети

Ключі вводяться в налаштуваннях, зберігаються в `flutter_secure_storage` (Android Keystore / Windows DPAPI). Ніколи не пишуться в `Inbox/`, логи чи git. Cookies для yt-dlp/gallery-dl — файл у app-private директорії, імпорт з налаштувань.

Реалізація: `app/lib/providers/secrets.dart` — `SecretStore` (`SecureSecretStore`, у тестах `MemorySecretStore`), ключ сховища `api_key.<service>`; перелік сервісів — `ApiService`. Екран: Settings → API keys.
