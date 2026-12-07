# M2 — Сортування

Мета: записи самі розкладаються по проектах, а сумнівні — питають мене. Дизайн: [classification.md](../docs/classification.md).

- [~] **M2-01 Pipeline-ядро** — таблиця `jobs`, відновлення з `item.json`, планувальник на WorkManager, повтори з експоненційною затримкою, пріоритети.
  - Зроблено: черга `enrich` будується з `status` у `item.json` і працює, поки додаток відкритий (`features/common/pipeline.dart`: старт, resume, збереження, зміна ключа; таймер до `retryAt` / 2 хв без мережі). Автоповтор `failed` (2 хв → 10 хв → 1 год → 6 год → 24 год, лічильник у `shared_preferences`), повтор `skipped` після зняття приватності. Лишилось: `jobs` у drift, WorkManager, інші кроки, пріоритети.
- [~] **M2-02 RateLimiter** — токен-бакети RPM/RPD/TPM на провайдера, `waiting_quota` + `not_before`, лічильник `api_usage`, екран використання.
  - Зроблено: `core/rate_limiter.dart` (RPM ковзним вікном, RPD з добою UTC−8, блок до `retryAt` після 429), лічильник доби в `shared_preferences`, «Today: N of M» у Settings. Лишилось: TPM, `not_before` у файлах, місячна статистика.
- [~] **M2-03 Gemini-клієнт** — REST через dio: generateContent (structured output), embedContent, обробка 429.
  - Зроблено: `providers/gemini/gemini_llm.dart` — `generateContent` з `responseSchema`, `RetryInfo`, типізовані помилки; fixtures у `test/fixtures/gemini/`. Лишилось: `embedContent` (M4).
- [x] **M2-04 Крок enrich** — заголовок, саммарі, теги, тип, мова одним запитом Flash зі structured output; запис у `item.json` і `note.md`.
  - Залежить від: M2-01, M2-03
  - Зроблено: `pipeline/enrich.dart` + `enrich_queue.dart`, результат в `ai` у `item.json` (+ `keyPoints`), `localOnly`-теми пропускаються, помилки в `errors.enrich` з «Retry» на картці; тести `test/enrich_test.dart`. `note.md` не генеруємо: усе потрібне вже в `ai`, окремий файл з'явиться разом із ручними нотатками.
- [ ] **M2-05 Decisions-клієнт** — `Classifier` на `POST /v1beta/decisions` (`choice`, `noul`, `score`); звірити формат з актуальною документацією; fixtures для тестів.
- [ ] **M2-06 Запасний Classifier** — Flash зі structured output, той самий інтерфейс, перемикач у налаштуваннях.
- [ ] **M2-07 Крок classify** — побудова питань з проектів, пороги, `also_*`, `__new__` → пропозиція проекту.
  - Залежить від: M2-05
- [ ] **M2-08 Сповіщення з кнопками** — топ-2 проекти + «Інше», відповідь без відкриття додатка.
- [ ] **M2-09 Екран Review** — картки `needs_review`, вибір проекту, новий проект.
- [ ] **M2-10 Навчання на правках** — `corrections`, пропозиція правила в `include`/`exclude` (Flash формулює, я підтверджую).
- [ ] **M2-11 Дайджест проекту** — перегенерація `digest` кожні 20 записів / тиждень.
- [ ] **M2-12 Метрики сортування** — % авто, % правок, проблемні проекти.
- [x] **M2-13 Кнопка «Summarize» і розділи** — опис запису на вимогу (поза чергою й автообробкою), `ai.outline` для довгих транскриптів і статей (schemaVersion 3); відео без мовлення і майже без тексту не описуються автоматично.
