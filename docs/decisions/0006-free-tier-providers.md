# ADR-0006: Лише безкоштовні AI-API

- Статус: accepted
- Дата: 2026-12-05

## Контекст

Особистий проект без бюджету на API.

## Рішення

Gemini API free tier (Decisions, Flash, Embedding), Groq free (Whisper — основна транскрипція), Mistral Experiment (Voxtral, OCR — запасні), Trawl Free (пошук у соцмережах). Усі виклики — через `RateLimiter`; вичерпаний ліміт = задача чекає. Важке без лімітів — на ПК (faster-whisper на GTX 1660 Ti).

## Наслідки

- Обробка може затримуватися до скидання лімітів.
- Google і Mistral можуть використовувати запити free tier для навчання → прапорець `localOnly` у проекті.
- Google Search grounding недоступний на free tier → веб-пошук через ПК (google-ai-mode-mcp).

## Розглянуті альтернативи

- Платні тарифи — поза бюджетом.
- Лише локальні моделі — телефон і GPU 6 ГБ не тягнуть LLM потрібної якості.
