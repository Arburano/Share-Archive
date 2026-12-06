# Архітектура

Share Archive — local-first додаток без сервера. Телефон (Android) — головний пристрій: приймає Share, сам завантажує контент, викликає безкоштовні AI-API і тримає повну базу з пошуком офлайн. ПК (Windows) — рівноправна копія, синхронізується напряму через Syncthing і бере на себе важке: довгі транскрипції, широкий веб-пошук.

## Схема

```mermaid
flowchart LR
  subgraph Sources[Джерела]
    S1[YouTube / TikTok / Instagram]
    S2[Pinterest / Reddit / X]
    S3[Telegram / сайти / AI-чати]
  end

  subgraph Phone[Телефон · Flutter]
    SH[Share-активність]
    PL[Pipeline: черга jobs]
    VA[(Inbox/ — файли)]
    IX[(SQLite-індекс)]
    UI[Пошук · RAG · Проекти]
  end

  subgraph PC[ПК · Flutter Desktop]
    VA2[(Inbox/ — файли)]
    IX2[(SQLite-індекс)]
    HW[faster-whisper · Google AI Mode]
  end

  subgraph APIs[Безкоштовні API]
    G[Gemini: Decisions, Flash, Embedding]
    GQ[Groq: Whisper]
    MI[Mistral: Voxtral, OCR]
    TR[Trawl]
  end

  Sources -->|Share| SH --> VA
  VA --> PL
  PL --> APIs
  PL --> VA
  VA --> IX --> UI
  VA <-->|Syncthing P2P| VA2
  VA2 --> IX2
  VA2 --> HW --> VA2
```

## Модулі (`app/lib/`)

| Модуль | Відповідальність | Залежить від |
| --- | --- | --- |
| `core/` | Конфіг, логування, `Result`/помилки, UUIDv7, годинник, rate limiter | — |
| `vault/` | Читання/запис папки `Inbox/`: `item.json`, `note.md`, медіа, проекти, джерела; атомарний запис; watcher змін; злиття конфліктів Syncthing | `core` |
| `index/` | drift-БД: таблиці індексу, FTS5, `sqlite-vector`; повна і інкрементальна переіндексація з `vault` | `core`, `vault` |
| `providers/` | Інтерфейси `Classifier`, `Llm`, `Embedder`, `Transcriber`, `Ocr`, `SocialSearch`, `WebSearch` і їхні реалізації (Gemini, Groq, Mistral, Trawl, Reddit JSON, RSS) | `core` |
| `downloaders/` | Міст до нативного: yt-dlp, gallery-dl, TDLib, trafilatura; визначення типу джерела за URL | `core` |
| `pipeline/` | Черга `jobs`, планувальник (WorkManager / foreground service), кроки обробки, повтори, бюджети API | усі нижче |
| `features/` | `share`, `inbox`, `item`, `review` (класифікація), `projects`, `search`, `ask` (RAG), `discovery` (кандидати, джерела), `settings` | `pipeline` і нижче |

Правило: залежності йдуть тільки вниз. `features` не знають про конкретних провайдерів.

## Життєвий цикл запису

1. **Share** → `MainActivity` (Kotlin, intent-фільтри `SEND`/`SEND_MULTIPLE`) передає payload у Flutter через Pigeon → `vault` створює `items/YYYY/MM/<uuidv7>/item.json` зі `status: pending` → екран закривається.
2. **Pipeline** бере задачі в порядку: `normalize → fetch → transcribe → ocr → enrich → classify → chunk → embed → index`. Кожен крок пише результат у файли запису й оновлює `status`.
3. **Index** підхоплює зміну файлу (watcher) і оновлює SQLite.
4. **Review**: якщо класифікація невпевнена — сповіщення з кнопками; відповідь користувача записується в `item.json` і в `corrections`.

Деталі кроків: [ingestion.md](ingestion.md), [classification.md](classification.md), [search.md](search.md).

## Нативна частина (`app/android/`)

- `MainActivity` + `ShareIntents` — приймають `ACTION_SEND` / `ACTION_SEND_MULTIPLE`, копіюють файли в кеш, віддають payload через Pigeon ([ingestion.md](ingestion.md#share)).
- `DownloadService` — foreground service для довгих завантажень з прогресом у сповіщенні.
- Chaquopy (Python у APK) — gallery-dl, trafilatura; youtubedl-android — yt-dlp з оновленням з додатка.
- TDLib — клієнт Telegram для медіа з каналів.
- Зв'язок з Dart — Pigeon.

## ПК-клієнт

Той самий Flutter-код (Windows). Відмінності:
- немає Share-активності — замість неї вставка посилань / drag-and-drop;
- виконує задачі з позначкою `runOn: pc`: faster-whisper для довгих відео, веб-пошук через google-ai-mode-mcp ([discovery.md](discovery.md));
- зберігає повний архів медіа (на телефоні старі відео можна видаляти).

## Що свідомо НЕ робимо

- Власний сервер / хмарна БД — див. [ADR-0001](decisions/0001-local-first-no-server.md).
- Синхронізація SQLite-файлу — індекс завжди локальний, див. [ADR-0002](decisions/0002-files-as-source-of-truth.md).
- Платні API — див. [ADR-0006](decisions/0006-free-tier-providers.md).
