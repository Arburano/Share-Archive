// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Ukrainian (`uk`).
class AppLocalizationsUk extends AppLocalizations {
  AppLocalizationsUk([String locale = 'uk']) : super(locale);

  @override
  String get navInbox => 'Вхідні';

  @override
  String get navSearch => 'Пошук';

  @override
  String get navTopics => 'Теми';

  @override
  String get today => 'Сьогодні';

  @override
  String get yesterday => 'Вчора';

  @override
  String get inboxEmptyTitle => 'Тут поки порожньо';

  @override
  String get inboxEmptyBody =>
      'Поділіться постом, відео чи відповіддю ШІ з будь-якого застосунку або натисніть +, щоб вставити посилання чи додати файл.';

  @override
  String get saveALink => 'Зберегти посилання';

  @override
  String get captureTooltip => 'Зберегти посилання, текст або файл';

  @override
  String archiveOpenError(String error) {
    return 'Не вдалося відкрити папку архіву: $error';
  }

  @override
  String get somethingWentWrong => 'Щось пішло не так';

  @override
  String get tryAgain => 'Спробувати ще раз';

  @override
  String get calendarTooltip => 'Вибрати дату';

  @override
  String get settingsTooltip => 'Налаштування';

  @override
  String get showAllDays => 'Показати всі дні';

  @override
  String get dayFilterEmpty => 'Цього дня нічого не збережено.';

  @override
  String itemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count запису',
      many: '$count записів',
      few: '$count записи',
      one: '1 запис',
    );
    return '$_temp0';
  }

  @override
  String filesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count файлу',
      many: '$count файлів',
      few: '$count файли',
      one: '1 файл',
    );
    return '$_temp0';
  }

  @override
  String get saveToArchive => 'Зберегти в архів';

  @override
  String get captureHint => 'Вставте посилання або напишіть щось';

  @override
  String get paste => 'Вставити';

  @override
  String get attachFiles => 'Додати файли';

  @override
  String get addNote => 'Додати нотатку';

  @override
  String get noteHint => 'Навіщо ви це зберегли';

  @override
  String get autoTopic => 'Тема автоматично';

  @override
  String get save => 'Зберегти';

  @override
  String get clipboardEmpty => 'У буфері обміну немає тексту.';

  @override
  String get someFilesUnreadable => 'Деякі файли не вдалося прочитати.';

  @override
  String notSaved(String error) {
    return 'Не збережено: $error';
  }

  @override
  String get remove => 'Прибрати';

  @override
  String get saved => 'Збережено';

  @override
  String get alreadySaved => 'Вже є в архіві';

  @override
  String get open => 'Відкрити';

  @override
  String get cancel => 'Скасувати';

  @override
  String get find => 'Знайти';

  @override
  String get ask => 'Запитати';

  @override
  String get findHint => 'Слова з назви, тексту чи посилання';

  @override
  String get askHint => 'Запитайте про збережене';

  @override
  String get clear => 'Очистити';

  @override
  String get findEmptyTitle => 'Пошук по всьому збереженому';

  @override
  String get findEmptyBody =>
      'Шукаю в назвах, тексті, нотатках, посиланнях і назвах файлів.';

  @override
  String get noMatchesTitle => 'Нічого не знайдено';

  @override
  String noMatchesBody(String query) {
    return 'Ніде немає «$query». Спробуйте менше або коротші слова.';
  }

  @override
  String get askEmptyTitle => 'Запитайте свій архів';

  @override
  String get askEmptyBody =>
      'Наприклад: «що я зберігав про аукціони?» Ви отримаєте уривки із записів, які відповідають найкраще.';

  @override
  String get askNothingTitle => 'В архіві немає нічого про це';

  @override
  String askNothingBody(String question) {
    return 'Жоден запис не згадує слів із «$question».';
  }

  @override
  String get askPassagesNote =>
      'Уривки, що підходять найкраще. Відповідь ШІ з посиланнями з\'явиться тут, коли буде налаштовано AI-пошук.';

  @override
  String get topicsTitle => 'Теми';

  @override
  String savedInLastDays(int days) {
    return 'збережено за $days днів';
  }

  @override
  String get bookmarks => 'Закладки';

  @override
  String get bookmarksSubtitle => 'Записи, які ви позначили';

  @override
  String get allItems => 'Усі записи';

  @override
  String get allItemsSubtitle => 'Усе, за датою';

  @override
  String get withoutTopic => 'Без теми';

  @override
  String get withoutTopicSubtitle => 'Чекають на сортування';

  @override
  String get yourTopics => 'Ваші теми';

  @override
  String get newTopic => 'Нова тема';

  @override
  String get topicsEmptyHint =>
      'Створіть теми для своїх проектів та інтересів. Записи можна буде розкладати в них вручну, а згодом — за допомогою ШІ.';

  @override
  String get noBookmarksTitle => 'Закладок поки немає';

  @override
  String get noBookmarksBody =>
      'Відкрийте запис і натисніть значок закладки, щоб він з\'явився тут.';

  @override
  String get noTopicItemsTitle => 'Тут поки немає записів';

  @override
  String get noTopicItemsBody =>
      'Відкрийте запис і виберіть для нього цю тему.';

  @override
  String get topicNameHint => 'Назва';

  @override
  String get topicDescriptionHint =>
      'Що сюди належить (допоможе ШІ сортувати записи)';

  @override
  String get createTopic => 'Створити тему';

  @override
  String get itemGoneTitle => 'Цього запису більше немає';

  @override
  String get itemGoneBody => 'Його видалено або переміщено в кошик.';

  @override
  String get bookmark => 'Додати в закладки';

  @override
  String get removeBookmark => 'Прибрати із закладок';

  @override
  String get copyText => 'Копіювати текст';

  @override
  String get copied => 'Скопійовано';

  @override
  String get delete => 'Видалити';

  @override
  String get deleteItemTitle => 'Видалити цей запис?';

  @override
  String get deleteItemBody =>
      'Його буде переміщено в кошик. Записи з кошика видаляються через 30 днів.';

  @override
  String savedAt(String day, String date, String time) {
    return '$day, $date о $time';
  }

  @override
  String get topicsHeading => 'Теми';

  @override
  String get processingQueued => 'Обробка: у черзі';

  @override
  String get processingNotStarted => 'Обробка: не почалась';

  @override
  String processingSteps(int done, int total) {
    return 'Обробка: виконано $done з $total кроків';
  }

  @override
  String get settings => 'Налаштування';

  @override
  String get language => 'Мова';

  @override
  String get languageSystem => 'Як у системі';

  @override
  String get apiKeys => 'API-ключі';

  @override
  String get apiKeysNote =>
      'Ключі зберігаються лише на цьому пристрої в зашифрованому сховищі. Вони не потрапляють у папку архіву і не синхронізуються.';

  @override
  String get keySet => 'Додано';

  @override
  String get keyNotSet => 'Не додано';

  @override
  String get keyHint => 'Вставте ключ';

  @override
  String keyGetAt(String host) {
    return 'Безкоштовний ключ: $host';
  }

  @override
  String get keySaved => 'Ключ збережено';

  @override
  String get keyRemoved => 'Ключ видалено';

  @override
  String keyUsedFor(String purpose) {
    return 'Для чого: $purpose';
  }

  @override
  String get keyGeminiPurpose => 'саммарі, теми, ембедінги, відповіді';

  @override
  String get keyGroqPurpose => 'транскрипція аудіо й відео';

  @override
  String get keyMistralPurpose => 'OCR, резервна транскрипція';

  @override
  String get keyTrawlPurpose => 'пошук у соцмережах';

  @override
  String get storage => 'Сховище';

  @override
  String get archiveFolder => 'Папка архіву';

  @override
  String get archiveFolderPrivate =>
      'Всередині застосунку. Видаляється разом із застосунком, Syncthing її не бачить.';

  @override
  String get useDocumentsFolder => 'Використати Documents/ShareArchive';

  @override
  String get chooseFolder => 'Вибрати іншу папку';

  @override
  String get folderPermissionNeeded =>
      'Дозвольте доступ до всіх файлів, щоб архів міг лежати у спільній папці.';

  @override
  String get folderNotWritable =>
      'У цю папку неможливо записувати. Виберіть іншу.';

  @override
  String folderChanged(int count) {
    return 'Папку архіву змінено. Скопійовано записів: $count.';
  }

  @override
  String get sync => 'Синхронізація';

  @override
  String get syncHelp =>
      'Пристрої синхронізують папку архіву напряму через Syncthing — без сервера. Вкажіть Syncthing папку архіву на кожному пристрої.';

  @override
  String get writeStignore => 'Створити .stignore';

  @override
  String get stignoreWritten => 'Файл .stignore створено';

  @override
  String get backups => 'Резервні копії';

  @override
  String get createBackup => 'Створити копію';

  @override
  String get restoreBackup => 'Відновити з копії';

  @override
  String get backupCreated => 'Копію збережено';

  @override
  String backupFailed(String error) {
    return 'Не вдалося створити копію: $error';
  }

  @override
  String restoreDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Відновлено $count запису',
      many: 'Відновлено $count записів',
      few: 'Відновлено $count записи',
      one: 'Відновлено 1 запис',
      zero: 'У копії немає нового',
    );
    return '$_temp0';
  }

  @override
  String restoreFailed(String error) {
    return 'Не вдалося відновити: $error';
  }

  @override
  String get backupHelp =>
      'Архів .zip з усім: записи, файли, теми. Відновлення додає відсутні записи й нічого не перезаписує.';

  @override
  String get trash => 'Кошик';

  @override
  String get trashSubtitle => 'Видалені записи зберігаються 30 днів';

  @override
  String get trashEmptyTitle => 'Кошик порожній';

  @override
  String get trashEmptyBody =>
      'Видалені записи лежать тут 30 днів, потім видаляються остаточно.';

  @override
  String get emptyTrash => 'Очистити кошик';

  @override
  String get emptyTrashTitle => 'Видалити все з кошика?';

  @override
  String get emptyTrashBody =>
      'Ці записи та їхні файли буде видалено остаточно.';

  @override
  String get restore => 'Відновити';

  @override
  String get restored => 'Відновлено';

  @override
  String get deleteForever => 'Видалити остаточно';

  @override
  String deletedOn(String date) {
    return 'Видалено $date';
  }

  @override
  String get about => 'Про застосунок';

  @override
  String get version => 'Версія';

  @override
  String get licenses => 'Ліцензії відкритого коду';

  @override
  String get sourceCode => 'Вихідний код';

  @override
  String get done => 'Готово';

  @override
  String thisDevice(String kind) {
    return 'Цей пристрій: $kind';
  }

  @override
  String get devicePhone => 'телефон';

  @override
  String get devicePc => 'комп\'ютер';

  @override
  String get aiProcessing => 'Обробка AI';

  @override
  String get aiProcessingNote =>
      'Нові записи отримують заголовок, саммарі й теги від Gemini. Їхній текст надсилається в Google на безкоштовному тарифі; записи з локальних тем не надсилаються ніколи.';

  @override
  String get aiAuto => 'Обробляти автоматично';

  @override
  String get aiModel => 'Модель';

  @override
  String get modelFlash => 'Gemini Flash';

  @override
  String get modelFlashNote => 'Кращі саммарі, 250 запитів на день';

  @override
  String get modelFlashLite => 'Gemini Flash-Lite';

  @override
  String get modelFlashLiteNote => 'Швидша, 1000 запитів на день';

  @override
  String aiUsageToday(int used, int limit) {
    return 'Сьогодні: $used з $limit запитів';
  }

  @override
  String get processNow => 'Обробити зараз';

  @override
  String get aiStatusIdle => 'Усе оброблено';

  @override
  String get aiStatusRunning => 'Обробка…';

  @override
  String get aiStatusPaused => 'Пауза — нові записи чекають';

  @override
  String get aiStatusNeedsKey => 'Додай ключ Gemini, щоб почати';

  @override
  String get aiStatusKeyRejected =>
      'Gemini відхилив ключ. Перевір його в API-ключах';

  @override
  String aiStatusWaitingQuota(String time) {
    return 'Безкоштовний ліміт вичерпано. Продовжиться о $time';
  }

  @override
  String get aiStatusOffline =>
      'Немає з\'єднання. Спробую ще раз за кілька хвилин';

  @override
  String get keyPoints => 'Головне';

  @override
  String enrichFailed(String error) {
    return 'Обробка AI не вдалася: $error';
  }

  @override
  String get retry => 'Повторити';

  @override
  String get enrichWaitingContent =>
      'AI-опис з\'явиться, коли сторінку чи відео буде завантажено';

  @override
  String get enrichWaitingQuota =>
      'Саммарі AI чекає, поки оновиться безкоштовний ліміт';

  @override
  String get enrichSkipped => 'Не надсилалось в AI: тема локальна';

  @override
  String get privateTopic => 'Приватна тема';

  @override
  String get privateTopicNote =>
      'Записи цієї теми ніколи не надсилаються в AI: без саммарі, дошуку й факт-чеку';

  @override
  String get privateTopicOnNote =>
      'Ніколи не надсилається в AI. Уже зроблені саммарі лишаються';

  @override
  String get research => 'Дошук';

  @override
  String get factCheck => 'Факт-чек';

  @override
  String get researchHint => 'Про що дізнатися більше?';

  @override
  String get factCheckHint => 'Напиши твердження для перевірки';

  @override
  String get researchEmptyTitle => 'Знайди, чого бракує в архіві';

  @override
  String get researchEmptyBody =>
      'Дошук дивиться, що вже збережено на тему, шукає у Wikipedia, Hacker News і Reddit і показує, що нового. Нічого не зберігається, поки не натиснеш «Зберегти».';

  @override
  String get factCheckEmptyTitle => 'Перевір факти';

  @override
  String get factCheckEmptyBody =>
      'Напиши твердження або вибери збережений запис: його твердження перевіряються за Wikipedia, Hacker News і Reddit.';

  @override
  String get pickFromArchive => 'Вибрати з архіву';

  @override
  String get pickItemTitle => 'Вибери запис для перевірки';

  @override
  String get stagePlanning => 'З\'ясовую, чого бракує…';

  @override
  String get stageSearching => 'Шукаю у Wikipedia, Hacker News і Reddit…';

  @override
  String get stageWriting => 'Пишу, що нового…';

  @override
  String get stageClaims => 'Шукаю твердження для перевірки…';

  @override
  String get stageJudging => 'Перевіряю твердження…';

  @override
  String get inArchive => 'Уже є в архіві';

  @override
  String get newFindings => 'Нове';

  @override
  String get stillOpen => 'Лишається відкритим';

  @override
  String get sourcesHeading => 'Джерела';

  @override
  String get savedToArchive => 'Збережено в архів';

  @override
  String get nothingNew => 'Джерел не знайдено. Спробуй інші слова.';

  @override
  String get verdictSupported => 'Підтверджено';

  @override
  String get verdictContradicted => 'Спростовано';

  @override
  String get verdictMixed => 'Частково правда';

  @override
  String get verdictUnverified => 'Не перевірено';

  @override
  String get basisModel => 'Джерела не знайдено; зі знань самої моделі';

  @override
  String get noClaims => 'У тексті немає тверджень, які можна перевірити.';

  @override
  String get checkAgain => 'Перевірити знову';

  @override
  String checkedOn(String date) {
    return 'Перевірено $date';
  }

  @override
  String get aiNeedsKey =>
      'Додай ключ Gemini в Налаштуваннях, щоб скористатися цим.';

  @override
  String get aiKeyRejected =>
      'Gemini відхилив ключ. Перевір його в Налаштуваннях.';

  @override
  String aiQuota(String time) {
    return 'Безкоштовний ліміт вичерпано. Спробуй о $time.';
  }

  @override
  String get aiOffline => 'Немає з\'єднання. Спробуй, коли будеш онлайн.';

  @override
  String aiFailed(String error) {
    return 'Щось пішло не так: $error';
  }

  @override
  String get privateItemNoAi =>
      'Запис у приватній темі й ніколи не надсилається в AI.';

  @override
  String researchNote(String question) {
    return 'Дошук: $question';
  }

  @override
  String get navNews => 'Новини';

  @override
  String get newsTitle => 'Новини';

  @override
  String get period4h => '4 год';

  @override
  String get periodDay => 'День';

  @override
  String get periodWeek => 'Тиждень';

  @override
  String get periodMonth => 'Місяць';

  @override
  String get digest => 'Дайджест';

  @override
  String get makeDigest => 'Зробити дайджест';

  @override
  String get remakeDigest => 'Оновити дайджест';

  @override
  String digestMaking(int count) {
    return 'Читаю $count новин…';
  }

  @override
  String digestMadeAt(String time) {
    return 'Зроблено $time';
  }

  @override
  String get digestNote =>
      'AI-підсумок періоду: теми, що важливо, без повторів і шуму.';

  @override
  String get noEntriesInPeriod =>
      'За цей період нічого нового. Вибери довший або онови.';

  @override
  String get newsEmptyTitle => 'Твої новини без шуму';

  @override
  String get newsEmptyBody =>
      'Додай джерела: сайти з RSS, YouTube-канали, сабредіти, Hacker News, публічні Telegram-канали. Роби AI-дайджест за 4 години, день, тиждень чи місяць і зберігай важливе в архів.';

  @override
  String get addSource => 'Додати джерело';

  @override
  String get sources => 'Джерела';

  @override
  String get suggestedSources => 'Популярні джерела';

  @override
  String get typeRss => 'Сайт (RSS)';

  @override
  String get typeYoutube => 'YouTube-канал';

  @override
  String get typeSubreddit => 'Сабредіт';

  @override
  String get typeHackernews => 'Hacker News';

  @override
  String get typeTelegram => 'Telegram-канал';

  @override
  String get hintRss => 'Адреса стрічки, напр. https://site.com/feed';

  @override
  String get hintYoutube => 'Id каналу (UC…) або адреса стрічки';

  @override
  String get hintSubreddit => 'Назва сабредіту, напр. LocalLLaMA';

  @override
  String get hintTelegram => 'Назва публічного каналу, напр. durov';

  @override
  String get sourceNameHint => 'Назва (необов\'язково)';

  @override
  String get sourceAboutHint => 'Що тут шукати (необов\'язково)';

  @override
  String get add => 'Додати';

  @override
  String updatedAt(String time) {
    return 'Оновлено $time';
  }

  @override
  String get researchThis => 'Дошукати';

  @override
  String get openLink => 'Відкрити';

  @override
  String fromSource(String name) {
    return 'З $name';
  }

  @override
  String get deleteSource => 'Видалити джерело';

  @override
  String get refresh => 'Оновити';

  @override
  String sourcesFailed(String names) {
    return 'Не вдалося прочитати: $names';
  }

  @override
  String get sourcesHelp =>
      'Джерела зберігаються в папці архіву (sources/) і синхронізуються з нею. Вимкнені джерела лишаються, але не читаються.';

  @override
  String get enrichWaitingTranscript => 'AI-опис з\'явиться після транскрипції';

  @override
  String get enrichNeedsContent => 'Поки нема що описувати';

  @override
  String fetchRunning(String percent) {
    return 'Завантаження…$percent';
  }

  @override
  String get fetchQueued => 'Завантаження: у черзі';

  @override
  String get fetchWaitingWifi => 'Відео чекає на Wi-Fi';

  @override
  String get downloadNow => 'Завантажити зараз';

  @override
  String fetchFailed(String error) {
    return 'Не вдалося завантажити: $error';
  }

  @override
  String transcribeRunning(String percent) {
    return 'Транскрипція…$percent';
  }

  @override
  String get transcribeWaitingQuota =>
      'Транскрипція чекає, доки оновиться безкоштовний ліміт Groq';

  @override
  String transcribeFailed(String error) {
    return 'Не вдалося транскрибувати: $error';
  }

  @override
  String get transcribeNoKey =>
      'Додайте безкоштовний ключ Groq у Налаштуваннях, щоб отримати транскрипт';

  @override
  String get transcribeNoSpeech => 'Мовлення не знайдено';

  @override
  String get videoDescription => 'Опис відео';

  @override
  String get downloadedText => 'Завантажений текст';

  @override
  String get transcript => 'Транскрипт';

  @override
  String get showAll => 'Показати все';

  @override
  String get showLess => 'Згорнути';

  @override
  String get videos => 'Відео';

  @override
  String get videosNote =>
      'Посилання на YouTube, TikTok, Instagram, X і Reddit завантажуються через yt-dlp: опис, субтитри, прев\'ю і саме відео (до 720p). Мовлення без субтитрів транскрибує Groq Whisper (безкоштовний ключ).';

  @override
  String get videoDownload => 'Завантажувати відео';

  @override
  String get videoModeOff => 'Ніколи (лише текст)';

  @override
  String get videoModeWifi => 'Лише через Wi-Fi';

  @override
  String get videoModeAlways => 'Завжди';

  @override
  String get videoModeOffNote =>
      'Опис, субтитри і прев\'ю все одно зберігаються';

  @override
  String get videoModeWifiNote =>
      'На мобільних даних відео чекають; «Завантажити зараз» у записі — щоб не чекати';

  @override
  String get videoModeAlwaysNote => 'Також через мобільні дані';

  @override
  String get downloaderVersion => 'Завантажувач (yt-dlp)';

  @override
  String get downloaderUpdate => 'Оновити завантажувач';

  @override
  String downloaderUpdated(String version) {
    return 'Завантажувач: $version';
  }

  @override
  String downloaderUpdateFailed(String error) {
    return 'Не вдалося оновити: $error';
  }

  @override
  String get downloaderUnavailable =>
      'Завантаження відео працює лише на Android';

  @override
  String get alreadyInArchive => 'Вже є в архіві';

  @override
  String get enrichNoSpeech =>
      'Немає мовлення і майже немає тексту: опис не робився. «Підсумувати» — зробити все одно';

  @override
  String get summarize => 'Підсумувати';

  @override
  String get summarizeAgain => 'Підсумувати знову';

  @override
  String get summarizing => 'Підсумовую…';

  @override
  String get videoCannotPlay => 'Це відео не відтворюється тут';

  @override
  String get openInOtherApp => 'Відкрити в іншому застосунку';

  @override
  String get openInBrowser => 'Відкрити в браузері';

  @override
  String get readerFailed =>
      'Не вдалося завантажити статтю. Показано те, що було в стрічці';

  @override
  String get openItem => 'Відкрити запис';

  @override
  String get topicItems => 'Записи';

  @override
  String get moodboard => 'Мудборд';

  @override
  String get moodFeed => 'Стрічка';

  @override
  String get moodCanvas => 'Полотно';

  @override
  String get moodAll => 'Усе';

  @override
  String get moodPhotos => 'Фото';

  @override
  String get moodVideos => 'Відео';

  @override
  String get moodByDate => 'За датою';

  @override
  String get moodByGroup => 'За групами';

  @override
  String get moodGroup => 'Група';

  @override
  String get moodUngrouped => 'Без групи';

  @override
  String get moodAddGroup => 'Група';

  @override
  String get moodRenameGroup => 'Перейменувати групу';

  @override
  String get moodDeleteGroup => 'Видалити групу';

  @override
  String get moodDeleteGroupNote => 'Фото й відео лишаються на полотні';

  @override
  String get moodGroupHint => 'Назва групи, напр. Сцена';

  @override
  String get moodCanvasHint =>
      'Додай групу й перетягни в неї фото та відео. Щипок — масштаб';

  @override
  String get moodEmptyTitle => 'Поки немає фото чи відео';

  @override
  String get moodEmptyBody =>
      'Тут з\'являться фото і завантажені відео записів цієї теми';

  @override
  String get videoNotDownloaded => 'Відео не завантажене';

  @override
  String get downloadVideo => 'Завантажити відео';

  @override
  String get nothingDownloaded => 'З посилання нічого не завантажилось';

  @override
  String get downloadAgain => 'Завантажити ще раз';

  @override
  String get dontDownloadVideo => 'Не скачувати відео';

  @override
  String get dontDownloadVideoHint => 'Зберегти лише прев\'ю та опис';

  @override
  String get playbackSpeed => 'Швидкість відтворення';

  @override
  String get instagram => 'Instagram';

  @override
  String get instagramNote =>
      'Instagram показує фото-пости лише тим, хто увійшов. Увійди тут у власний акаунт: додаток зберігає лише сесію, зашифровано на цьому пристрої, і використовує її тільки для завантаження збережених посилань Instagram. Ніколи — у папці архіву чи резервних копіях.';

  @override
  String get instagramSignIn => 'Увійти в Instagram';

  @override
  String get instagramSignInAgain => 'Увійти знову';

  @override
  String get instagramSignInNote =>
      'Увійди у власний акаунт. Коли закінчиш, натисни «Готово».';

  @override
  String get instagramSignedIn => 'Вхід виконано';

  @override
  String get instagramSignedOut => 'Не увійдено';

  @override
  String get instagramPasteCookies => 'Вставити cookies';

  @override
  String get instagramPasteCookiesNote =>
      'З браузера, де ти увійшов: заголовок Cookie, cookies.txt або JSON-експорт';

  @override
  String get instagramCookiesHint => 'sessionid=…; csrftoken=…';

  @override
  String get instagramNoSession =>
      'У вставленому немає сесії Instagram (sessionid)';

  @override
  String get instagramSignedInNote => 'Вхід в Instagram виконано';

  @override
  String instagramRetrying(int count) {
    return 'Вхід виконано. Завантажую знову: $count';
  }

  @override
  String get instagramSignOut => 'Вийти з Instagram';

  @override
  String get instagramSignedOutNote => 'Вихід з Instagram виконано';

  @override
  String get instagramSessionEnded =>
      'Сесія Instagram завершилась. Увійди знову в Налаштуваннях';

  @override
  String get instagramNeedsSignIn =>
      'Instagram показує цей пост лише тим, хто увійшов';

  @override
  String get signIn => 'Увійти';

  @override
  String get instagramOpen => 'Відкрити Instagram';

  @override
  String get instagramOpenNote =>
      'Користуйся акаунтом у додатку: пройди перевірки безпеки, які просить Instagram';

  @override
  String get instagramSessionSaved =>
      'Вхід виконано, сесію збережено. Пройди перевірки, які показує Instagram, і натисни «Готово».';
}
