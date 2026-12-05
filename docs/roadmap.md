# Етапи розробки

Кожен етап закінчується робочим додатком, яким можна користуватися щодня. Задачі — у [tasks/](../tasks/).

| Етап | Результат | Задачі |
| --- | --- | --- |
| M0 — Фундамент | Flutter-проект, структура модулів, CI, `vault` з записом/читанням `item.json`, схеми | [M0-foundation.md](../tasks/M0-foundation.md) |
| M1 — Збирач | Share-екран, список і картка запису, ручні проекти, FTS5-пошук | [M1-collector.md](../tasks/M1-collector.md) |
| M2 — Сортування | Gemini Flash (enrich) + Decisions API (classify), сповіщення з кнопками, Review, правки → описи | [M2-classification.md](../tasks/M2-classification.md) |
| M3 — Завантаження | yt-dlp, gallery-dl, Reddit JSON, trafilatura, TDLib; транскрипція Groq/Voxtral; OCR | [M3-downloads.md](../tasks/M3-downloads.md) |
| M4 — Пошук і RAG | фрагменти, ембедінги, гібридний пошук, три режими, збереження відповідей | [M4-search-rag.md](../tasks/M4-search-rag.md) |
| M5 — ПК і синхронізація | Windows-клієнт, Syncthing, злиття конфліктів, `queue/`, faster-whisper | [M5-desktop-sync.md](../tasks/M5-desktop-sync.md) |
| M6 — Дошук | каталог джерел, підписки, Trawl, google-ai-mode-mcp на ПК, кандидати, аудит проектів | [M6-discovery.md](../tasks/M6-discovery.md) |

Порядок M3 і M4 можна поміняти: пошук по тексту з M1 корисний одразу, а завантаження відео дають основну цінність для соцмереж.
