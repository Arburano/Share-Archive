# Модель даних

Джерело правди — папка `Inbox/`. SQLite — лише локальний індекс на кожному пристрої, який будується з файлів і ніколи не синхронізується ([ADR-0002](decisions/0002-files-as-source-of-truth.md)).

## Розташування

| Пристрій | `Inbox/` | Індекс і секрети |
| --- | --- | --- |
| Android | за замовчуванням app-private `files/…/ShareArchive/Inbox/`; у Settings → Storage — `/storage/emulated/0/Documents/ShareArchive/Inbox/` або будь-яка тека (доступ через `MANAGE_EXTERNAL_STORAGE`, видно Syncthing, [ADR-0008](decisions/0008-shared-archive-folder.md)) | app-private: `files/index.sqlite`, `flutter_secure_storage` |
| Windows | обирається в налаштуваннях, за замовчуванням `%USERPROFILE%\ShareArchive\Inbox\`. **Поки M0-06 не зроблено** — `Documents\ShareArchive\Inbox\` | `%APPDATA%\ShareArchive\` |

## Структура папки

```text
Inbox/
  .stignore                       # що Syncthing не синхронізує (див. sync.md)
  projects/
    <project-slug>.json           # project.schema.json
  boards/
    <topic-id>.json               # board.schema.json — розкладка мудборду теми
  sources/
    <source-id>.json              # source.schema.json
  items/
    2026/12/
      <uuidv7>/
        item.json                 # item.schema.json — метадані, статуси, AI-шари
        note.md                   # людиночитана версія: заголовок, саммарі, текст
        raw.txt                   # оригінальний текст із Share (незмінний)
        content.md                # текст сторінки або опис відео від fetch (перезаписується)
        transcript.vtt            # якщо є аудіо/відео (субтитри або Groq)
        ocr.md                    # якщо був OCR
        chunks.jsonl              # фрагменти для пошуку: {idx, text, tStart?, tEnd?}
        embeddings.bin            # вектори фрагментів (формат нижче)
        media/
          video.mp4 | img_1.jpg | audio.opus | thumb.jpg | subs.uk.vtt
        source.info.json          # сирі метадані від yt-dlp / сторінки (пишеться один раз)
        factcheck.json            # AI-шар: результат «Fact check» (перераховується)
  queue/
    <uuidv7>.json                 # задачі для іншого пристрою (напр. runOn: pc)
  candidates/
    <uuidv7>.json                 # знайдене «Дошуком», ще не підтверджене
  trash/                          # м'яко видалені записи (очищення через 30 днів)
```

Шлях запису: `items/<YYYY>/<MM>/<id>/`, де `YYYY/MM` — місяць створення (UTC). ID — UUIDv7: сортується за часом і не конфліктує між пристроями.

## `item.json`

Повна схема — [schemas/item.schema.json](../schemas/item.schema.json). Приклад:

```json
{
  "schemaVersion": 2,
  "id": "019a8c3e-7b2d-7c41-9e5a-3f1b2c4d5e6f",
  "createdAt": "2026-12-05T18:20:11Z",
  "createdOn": "phone",
  "kind": "video",
  "source": {
    "platform": "tiktok",
    "url": "https://www.tiktok.com/@user/video/123",
    "author": "@user",
    "publishedAt": "2026-12-01T10:00:00Z",
    "title": "Blind auction round",
    "durationSec": 61,
    "language": "uk"
  },
  "media": [
    { "file": "media/video.mp4", "sha256": "…", "mime": "video/mp4", "bytes": 4810233, "role": "video", "durationSec": 61 },
    { "file": "media/thumb.jpg", "sha256": "…", "mime": "image/jpeg", "bytes": 48120, "role": "thumbnail" },
    { "file": "media/subs.uk.vtt", "sha256": "…", "mime": "text/vtt", "bytes": 2210, "role": "subtitles" }
  ],
  "userNote": "ідея для раунду",
  "status": {
    "fetch": "done",
    "transcribe": "done",
    "ocr": "skipped",
    "enrich": "done",
    "classify": "needs_review",
    "embed": "done"
  },
  "ai": {
    "title": "Аукціон наосліп: гравці ставлять, не бачачи лоту",
    "summary": "…",
    "tags": ["аукціон", "механіка", "шоу"],
    "contentType": "idea",
    "language": "uk",
    "value": 2.4
  },
  "projects": [
    { "id": "container-show", "primary": true, "confidence": 0.62, "by": "ai" }
  ],
  "embedding": { "model": "gemini-embedding-001", "dim": 768 },
  "fields": {
    "projects": "2026-12-05T18:21:40Z",
    "ai": "2026-12-05T18:21:02Z"
  },
  "deletedAt": null
}
```

Правила:
- `raw.txt`, `media/`, `source.info.json` після створення не змінюються.
- Кожне змінюване поле верхнього рівня має відмітку часу в `fields` — для злиття конфліктів ([sync.md](sync.md)).
- `status.<step>`: `pending | running | done | failed | skipped | needs_review | waiting_quota | waiting_pc`.
- Видалення — `deletedAt` + перенесення в `trash/`.
- **Версія 2** (крок `fetch`): необов'язкові `source.title`, `source.durationSec`, `source.language` і `media[].role` (`video | audio | thumbnail | subtitles | image` — файли, які додав `fetch`; у файлів від користувача `role` нема). Файли v1 читаються без міграції: нові поля просто відсутні; при наступному записі `schemaVersion` стає 2.
- **Версія 4**: необов'язкове `skipVideo: true` — запис збережено з перемикачем «Не скачувати»: крок `fetch` бере з відеопосилання лише прев'ю, опис і субтитри, без відеофайлу й без очікування Wi-Fi. Кнопка «Скачати відео» в записі це перекриває. Старі файли читаються як є.
- **Версія 3**: необов'язкове `ai.outline` — розділи довгих записів (`heading`, до 4 `points`, до 6 розділів), які `enrich` робить для транскриптів і статей довших за ~1500 символів. Старі файли читаються як є.
- `content.md` і `transcript.vtt` — похідні шари: `fetch` / `transcribe` перезаписують їх при повторі, а `enrich` після цього знову стає `pending`.

## `project.json`

```json
{
  "schemaVersion": 1,
  "id": "container-show",
  "name": "Шоу «Контейнери»",
  "description": "Шоу-аукціон морських контейнерів: механіки раундів, картки, візуал.",
  "include": ["ідеї раундів і ставок", "референси cartoon-візуалу"],
  "exclude": ["загальні новини про логістику"],
  "digest": "Автоматичний конспект вмісту (300–500 слів)…",
  "digestUpdatedAt": "2026-12-05T00:00:00Z",
  "localOnly": false,
  "archived": false
}
```

`description` + `include` + `exclude` стають описом варіанта в Decisions API ([classification.md](classification.md)). `localOnly: true` — записи проекту не відправляються в AI-API (в UI — перемикач «Private topic»: при створенні теми і на її екрані). Записи такої теми не обробляє `enrich` (`status.enrich = skipped`), вони не потрапляють у контекст «Research», «Fact check» і у вибір запису для перевірки. Вимкнули приватність — `skipped`-записи знову йдуть у чергу.

## `source.json`

Див. [discovery.md](discovery.md) і [schemas/source.schema.json](../schemas/source.schema.json). Файли створює вкладка News (`vault.addSource`): `id` = slug від `<type>-<handle>`, нові джерела — `access: free`, `watch: daily`, `trust: 2`. До схеми додано тип `hackernews` і необов'язкове поле `name` (назва для UI); `schemaVersion` лишився 1, бо до цього файлів джерел ще не існувало.

## `factcheck.json`

AI-шар поруч з `item.json`: останній результат «Fact check» для запису. Пише лише `vault.writeItemLayer` (білий список імен шарів). Формат: `schemaVersion: 1`, `checkedAt`, `summary`, `claims[]` (`claim`, `verdict`: `supported | contradicted | mixed | unverified`, `basis`: `sources | modelKnowledge`, `note`, `refs`), `sources[]` (`title`, `url`, `source`, `snippet`, `publishedAt`). Можна видалити й перерахувати — оригінал не змінюється.

## Кеш новин (поза `Inbox/`)

Стрічка News — тимчасовий кеш `news_cache.json` у app-support директорії пристрою (не синхронізується, не в бекапі): записи за 35 днів, до 800 штук, і останні дайджести за періодами. Втрата кешу нічого не ламає — він перезбирається з джерел. У базу новина потрапляє лише кнопкою «Save» (звичайний запис з нотаткою «From <джерело>").

## `embeddings.bin`

```
magic "SAEM" (4 bytes) | version u8 | dim u16 | count u32 | model name (u8 len + utf8)
then count × dim × float32 (little-endian), у порядку chunks.jsonl
```

Зберігаємо поруч із записом, щоб ПК не перераховував ембедінги. При зміні моделі — фонова переіндексація всіх записів.

## SQLite-індекс (drift)

```sql
CREATE TABLE items (
  id TEXT PRIMARY KEY,
  path TEXT NOT NULL,
  created_at TEXT NOT NULL,
  kind TEXT NOT NULL,
  platform TEXT,
  url TEXT,
  author TEXT,
  title TEXT,
  summary TEXT,
  content_type TEXT,
  value REAL,
  status_json TEXT NOT NULL,
  file_mtime INTEGER NOT NULL,      -- для інкрементальної переіндексації
  deleted INTEGER NOT NULL DEFAULT 0
);
CREATE INDEX items_created ON items(created_at);
CREATE UNIQUE INDEX items_url ON items(url) WHERE url IS NOT NULL;

CREATE TABLE projects (id TEXT PRIMARY KEY, name TEXT, description TEXT, local_only INTEGER, archived INTEGER);
CREATE TABLE item_projects (
  item_id TEXT, project_id TEXT, is_primary INTEGER, confidence REAL, by TEXT,
  PRIMARY KEY (item_id, project_id)
);
CREATE TABLE tags (item_id TEXT, tag TEXT, PRIMARY KEY (item_id, tag));

CREATE TABLE chunks (
  id INTEGER PRIMARY KEY,
  item_id TEXT NOT NULL,
  idx INTEGER NOT NULL,
  text TEXT NOT NULL,
  t_start REAL, t_end REAL
);
CREATE VIRTUAL TABLE chunks_fts USING fts5(text, title, content='', tokenize='unicode61 remove_diacritics 2');
-- вектори: таблиця sqlite-vector над chunks.id (dim з embeddings.bin)

-- службові (можна відновити з файлів або безпечно втратити)
CREATE TABLE jobs (
  id TEXT PRIMARY KEY, item_id TEXT, step TEXT, state TEXT,
  run_on TEXT, attempts INTEGER, not_before TEXT, last_error TEXT
);
CREATE TABLE corrections (item_id TEXT, from_project TEXT, to_project TEXT, at TEXT);
CREATE TABLE api_usage (provider TEXT, day TEXT, requests INTEGER, tokens INTEGER, credits INTEGER,
  PRIMARY KEY (provider, day));
```

`jobs` відновлюється з `status` у `item.json`; `corrections` дублюються в `item.json` (`projects[].by = "user"`); `api_usage` — локальний лічильник.

## Переіндексація

- **Повна:** обхід `items/**/item.json`, upsert усього. Запускається при першому старті, зміні схеми індексу, з налаштувань.
- **Інкрементальна:** watcher файлів + порівняння `file_mtime`. Після синхронізації Syncthing змінені записи підхоплюються автоматично.

## `boards/<topic-id>.json`

Розкладка мудборду теми ([schemas/board.schema.json](../schemas/board.schema.json)): лише групи (іменовані зони полотна: `x`, `y`, `w`, `h`) і позиції плиток (`tiles["<itemId>/<media file>"] = {x, y, w}`). Самі фото й відео лишаються в записах; видалена плитка (запис видалено) просто не показується. Група плитки визначається геометрично — група, в яку потрапляє «якір» плитки, тож окремого поля членства немає й нічого не розходиться. Пише лише `vault.writeBoard` (після перетягування, з затримкою 0,6 с). При конфлікті синхронізації виграє останній запис файлу — це лише розкладка. Нові плитки без позиції ставляться рядами під усім іншим і зберігаються з наступною зміною.
