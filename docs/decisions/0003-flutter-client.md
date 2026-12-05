# ADR-0003: Flutter для Android і Windows

- Статус: accepted
- Дата: 2026-12-04

## Контекст

Потрібні Android 14 (основний пристрій) і Windows (ПК) з однаковою логікою: vault, індекс, pipeline, пошук.

## Рішення

Flutter (Dart 3) для UI і всієї логіки. Нативний Kotlin — лише для Share-активності, foreground service, Chaquopy (gallery-dl, trafilatura), youtubedl-android (yt-dlp) і TDLib; зв'язок через Pigeon.

## Наслідки

- Один код для двох платформ; drift + sqlite3 + sqlite_vector працюють на обох.
- Завантажувачі на Windows — окремі бінарі yt-dlp / gallery-dl (не Chaquopy).

## Розглянуті альтернативи

- Kotlin Multiplatform + Compose — нативніше на Android, але менше готових пакетів для векторного пошуку в SQLite і слабший десктоп.
- Нативний Android + окремий десктоп — два коди.
