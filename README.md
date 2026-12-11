# Share Archive

> **Перенесення:** Share-Archive переїжджає на TypeScript + Tauri у монорепозиторій [`Arburano/Pitch`](https://github.com/Arburano/Pitch) як додаток `apps/archive` екосистеми LifeOS — див. [ADR-0013](docs/decisions/0013-port-to-ts-tauri.md). Формат `Inbox/` спільний; ця Flutter-версія працює до завершення перенесення UI.


Особистий мобільний «інбокс» для всього, що варто зберегти: відповіді ШІ, статті, пости й відео з Telegram, YouTube, TikTok, Instagram, Pinterest, Reddit, X. Натискаєш **Share → Share Archive** — запис зберігається за секунду, а далі додаток сам завантажує медіа, транскрибує, описує, розкладає по проектах і робить усе доступним для пошуку та запитань.

> Статус: **проектування**. Коду ще немає — є документація, задачі та схеми даних.

## Головне

- **Без сервера.** Усе працює на телефоні (Android). ПК — рівноправна копія, синхронізація напряму через Syncthing.
- **Файли — джерело правди.** Кожен запис — папка з `item.json`, `note.md` і медіа. SQLite — лише індекс, який можна перебудувати.
- **AI-сортування.** Gemini Decisions API вибирає проект за твоїми описами; якщо не впевнений — питає в сповіщенні.
- **Пошук у трьох режимах:** швидкий пошук (FTS5 + вектори), відповідь з бази (RAG з посиланнями), розмова з проектом (довгий контекст).
- **Дошук.** Каталог описаних джерел + безкоштовні способи (Reddit JSON, RSS, t.me/s) + Trawl, а на ПК — Google AI Mode.
- **Лише безкоштовні API:** Gemini (free tier), Groq (Whisper), Mistral (Experiment), Trawl (free).

## Стек

Flutter (Android 14 + Windows) · Kotlin + Chaquopy (yt-dlp, gallery-dl, trafilatura) · TDLib · SQLite + drift + FTS5 + sqlite-vector · Gemini API · Groq · Mistral · Syncthing.

## Документація

| Документ | Про що |
| --- | --- |
| [AGENTS.md](AGENTS.md) | Правила для AI-агентів і людей, які пишуть код |
| [docs/architecture.md](docs/architecture.md) | Загальна архітектура, модулі, потоки даних |
| [docs/data-model.md](docs/data-model.md) | Папка `Inbox/`, формати файлів, схема SQLite |
| [docs/ingestion.md](docs/ingestion.md) | Share, джерела, завантаження, транскрипція |
| [docs/classification.md](docs/classification.md) | Сортування по проектах через Decisions API |
| [docs/search.md](docs/search.md) | Пошук і RAG |
| [docs/discovery.md](docs/discovery.md) | Каталог джерел і «Дошукати» |
| [docs/sync.md](docs/sync.md) | Синхронізація з ПК |
| [docs/providers.md](docs/providers.md) | Безкоштовні API, ліміти, fallback |
| [docs/decisions/](docs/decisions/) | Архітектурні рішення (ADR) |
| [docs/roadmap.md](docs/roadmap.md) | Етапи розробки |
| [tasks/](tasks/) | Задачі по етапах |
| [schemas/](schemas/) | JSON Schema для `item.json`, проектів, джерел |
