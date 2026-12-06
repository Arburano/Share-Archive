# M6 — Дошук

Мета: база сама знаходить, чого бракує, у джерелах, які я описав. Дизайн: [discovery.md](../docs/discovery.md).

- [~] **M6-01 Каталог джерел** — CRUD `Inbox/sources/*.json`, екран джерел, прив'язка до проектів.
  - Зроблено: `vault` add/update/delete/list джерел, екран News → Sources (додати, вимкнути, видалити, пресети). Лишилось: прив'язка до проектів, редагування `about`/`access`.
- [ ] **M6-02 Пропозиція джерел** — ≥ 3 збережені записи від одного автора/каналу → «додати як джерело?».
- [~] **M6-03 Безкоштовні SocialSearch** — Reddit `search.json`, YouTube RSS, `t.me/s/`, RSS сайтів; обробка обмежень частоти.
  - Зроблено: `providers/web/web_search.dart` (Wikipedia, HN Algolia, Reddit search) і `providers/feeds/feed_reader.dart` (RSS/Atom, YouTube Atom, `r/<sub>/top.json`, HN, `t.me/s/`) з лімітами й 429 → `QuotaExceeded`; тести на fixtures. Лишилось: пошук у межах конкретного сабредіту/каналу, перевірка на реальних API.
- [ ] **M6-04 Trawl-клієнт** — REST API з ключем (звірити ендпоінти з `/docs`), бюджет кредитів, кеш у `.cache/trawl/`.
- [ ] **M6-05 Вибір джерел** — Decisions API `noul` по `about` джерел, топ-3–5.
- [~] **M6-06 Потік «Дошукати»** — прогалини з RAG → запити → безкоштовні → Trawl → фільтр → `candidates/`.
  - Зроблено: режим Research у Search (`pipeline/research.dart`): контекст з бази → Flash план (прогалини, запити) → безкоштовний пошук → відповідь з `[A1]`/`[n]`; «Save» біля кожного джерела замість `candidates/`. Лишилось: Trawl, фільтр Decisions API, екран кандидатів.
- [ ] **M6-07 Екран кандидатів** — свайп «в базу» / «відкинути», пам'ять відкинутого.
- [ ] **M6-08 Підписки watch** — нічний збір з `access: free`, фільтр за проектами.
- [ ] **M6-09 Аудит проекту** — щотижня: питання без відповіді → дошук безкоштовними способами.
- [ ] **M6-10 Веб-пошук на ПК** — задача `web_search` у `queue/`, виконання через google-ai-mode-mcp (Chrome + розширення + relay), результат у `candidates/`.
- [x] **M6-11 Вкладка News** — стрічка новин з джерел (як ClawFeed), періоди, AI-дайджест.
  - Зроблено: `features/news/` (стрічка по днях, чипи 4 h / Day / Week / Month, картка Digest, Save / Research this / Open), `pipeline/digest.dart`, кеш `news_cache.json` поза `Inbox/` ([ADR-0009](../docs/decisions/0009-news-feed-local-cache.md)); оновлення при відкритті (> 30 хв) і кнопкою. Тести `test/news_test.dart`.
- [ ] **M6-12 News у фоні** — оновлення стрічки WorkManager-ом і сповіщення про дайджест; фільтр стрічки за проектами через Decisions API.
- [x] **M6-13 Fact check** — перевірка тверджень запису або довільного тексту за безкоштовними джерелами.
  - Зроблено: `pipeline/fact_check.dart` (до 5 тверджень, вердикт + `basis`), режим Fact check у Search з вибором запису з бази, кнопка на екрані запису, шар `factcheck.json`. Приватні теми виключено.
