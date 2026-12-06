// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get navInbox => 'Inbox';

  @override
  String get navSearch => 'Search';

  @override
  String get navTopics => 'Topics';

  @override
  String get today => 'Today';

  @override
  String get yesterday => 'Yesterday';

  @override
  String get inboxEmptyTitle => 'Nothing saved yet';

  @override
  String get inboxEmptyBody =>
      'Share a post, video or chat answer from any app, or tap + to paste a link or attach a file.';

  @override
  String get saveALink => 'Save a link';

  @override
  String get captureTooltip => 'Save a link, text or file';

  @override
  String archiveOpenError(String error) {
    return 'Could not open the archive folder: $error';
  }

  @override
  String get somethingWentWrong => 'Something went wrong';

  @override
  String get tryAgain => 'Try again';

  @override
  String get calendarTooltip => 'Pick a date';

  @override
  String get settingsTooltip => 'Settings';

  @override
  String get showAllDays => 'Show all days';

  @override
  String get dayFilterEmpty => 'Nothing was saved on this day.';

  @override
  String itemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String filesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files',
      one: '1 file',
    );
    return '$_temp0';
  }

  @override
  String get saveToArchive => 'Save to archive';

  @override
  String get captureHint => 'Paste a link or write something';

  @override
  String get paste => 'Paste';

  @override
  String get attachFiles => 'Attach files';

  @override
  String get addNote => 'Add a note';

  @override
  String get noteHint => 'Why you saved this';

  @override
  String get autoTopic => 'Auto topic';

  @override
  String get save => 'Save';

  @override
  String get clipboardEmpty => 'Clipboard has no text.';

  @override
  String get someFilesUnreadable => 'Some files could not be read.';

  @override
  String notSaved(String error) {
    return 'Not saved: $error';
  }

  @override
  String get remove => 'Remove';

  @override
  String get saved => 'Saved';

  @override
  String get alreadySaved => 'Already saved';

  @override
  String get open => 'Open';

  @override
  String get cancel => 'Cancel';

  @override
  String get find => 'Find';

  @override
  String get ask => 'Ask';

  @override
  String get findHint => 'Words from a title, text or link';

  @override
  String get askHint => 'Ask about what you saved';

  @override
  String get clear => 'Clear';

  @override
  String get findEmptyTitle => 'Search everything you saved';

  @override
  String get findEmptyBody =>
      'Titles, text, notes, links and file names are searched.';

  @override
  String get noMatchesTitle => 'No matches';

  @override
  String noMatchesBody(String query) {
    return 'Nothing contains “$query”. Try fewer or shorter words.';
  }

  @override
  String get askEmptyTitle => 'Ask your archive';

  @override
  String get askEmptyBody =>
      'For example: “what did I save about auctions?” You get the passages from your items that answer it best.';

  @override
  String get askNothingTitle => 'Nothing in the archive covers this';

  @override
  String askNothingBody(String question) {
    return 'No saved item mentions the words of “$question”.';
  }

  @override
  String get askPassagesNote =>
      'Passages that match best. Written answers with citations will appear here once AI search is set up.';

  @override
  String get topicsTitle => 'Topics';

  @override
  String savedInLastDays(int days) {
    return 'saved in the last $days days';
  }

  @override
  String get bookmarks => 'Bookmarks';

  @override
  String get bookmarksSubtitle => 'Items you marked to keep at hand';

  @override
  String get allItems => 'All items';

  @override
  String get allItemsSubtitle => 'Everything, by date';

  @override
  String get withoutTopic => 'Without a topic';

  @override
  String get withoutTopicSubtitle => 'Waiting to be sorted';

  @override
  String get yourTopics => 'Your topics';

  @override
  String get newTopic => 'New topic';

  @override
  String get topicsEmptyHint =>
      'Create topics for your projects and interests. Items can then be sorted into them by hand, and later by AI.';

  @override
  String get noBookmarksTitle => 'No bookmarks yet';

  @override
  String get noBookmarksBody =>
      'Open an item and tap the bookmark icon to keep it here.';

  @override
  String get noTopicItemsTitle => 'No items here yet';

  @override
  String get noTopicItemsBody => 'Open an item and choose this topic for it.';

  @override
  String get topicNameHint => 'Name';

  @override
  String get topicDescriptionHint =>
      'What belongs here (helps AI sort items later)';

  @override
  String get createTopic => 'Create topic';

  @override
  String get itemGoneTitle => 'This item is gone';

  @override
  String get itemGoneBody => 'It was deleted or moved to the trash.';

  @override
  String get bookmark => 'Bookmark';

  @override
  String get removeBookmark => 'Remove bookmark';

  @override
  String get copyText => 'Copy text';

  @override
  String get copied => 'Copied';

  @override
  String get delete => 'Delete';

  @override
  String get deleteItemTitle => 'Delete this item?';

  @override
  String get deleteItemBody =>
      'It moves to the trash. Items in the trash are removed after 30 days.';

  @override
  String savedAt(String day, String date, String time) {
    return '$day, $date at $time';
  }

  @override
  String get topicsHeading => 'Topics';

  @override
  String get processingQueued => 'Processing: queued';

  @override
  String get processingNotStarted => 'Processing: not started';

  @override
  String processingSteps(int done, int total) {
    return 'Processing: $done of $total steps done';
  }

  @override
  String get settings => 'Settings';

  @override
  String get language => 'Language';

  @override
  String get languageSystem => 'Same as the system';

  @override
  String get apiKeys => 'API keys';

  @override
  String get apiKeysNote =>
      'Keys stay on this device in encrypted storage. They are never written to the archive folder or synced.';

  @override
  String get keySet => 'Added';

  @override
  String get keyNotSet => 'Not added';

  @override
  String get keyHint => 'Paste the key';

  @override
  String keyGetAt(String host) {
    return 'Get a free key at $host';
  }

  @override
  String get keySaved => 'Key saved';

  @override
  String get keyRemoved => 'Key removed';

  @override
  String keyUsedFor(String purpose) {
    return 'Used for: $purpose';
  }

  @override
  String get keyGeminiPurpose => 'summaries, topics, embeddings, answers';

  @override
  String get keyGroqPurpose => 'transcribing audio and video';

  @override
  String get keyMistralPurpose => 'OCR, backup transcription';

  @override
  String get keyTrawlPurpose => 'searching social networks';

  @override
  String get storage => 'Storage';

  @override
  String get archiveFolder => 'Archive folder';

  @override
  String get archiveFolderPrivate =>
      'Inside the app. Removed if the app is uninstalled, not visible to Syncthing.';

  @override
  String get useDocumentsFolder => 'Use Documents/ShareArchive';

  @override
  String get chooseFolder => 'Choose another folder';

  @override
  String get folderPermissionNeeded =>
      'Allow access to all files so the archive can live in a shared folder.';

  @override
  String get folderNotWritable =>
      'This folder cannot be written to. Choose another one.';

  @override
  String folderChanged(int count) {
    return 'Archive folder changed. $count items copied.';
  }

  @override
  String get sync => 'Sync';

  @override
  String get syncHelp =>
      'Devices sync the archive folder directly with Syncthing — no server. Point Syncthing at the archive folder on each device.';

  @override
  String get writeStignore => 'Write .stignore';

  @override
  String get stignoreWritten => '.stignore written';

  @override
  String get backups => 'Backups';

  @override
  String get createBackup => 'Create backup';

  @override
  String get restoreBackup => 'Restore from backup';

  @override
  String get backupCreated => 'Backup saved';

  @override
  String backupFailed(String error) {
    return 'Backup failed: $error';
  }

  @override
  String restoreDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items restored',
      one: '1 item restored',
      zero: 'Nothing new in this backup',
    );
    return '$_temp0';
  }

  @override
  String restoreFailed(String error) {
    return 'Could not restore: $error';
  }

  @override
  String get backupHelp =>
      'A .zip of the whole archive: items, files, topics. Restoring adds missing items and never overwrites existing ones.';

  @override
  String get trash => 'Trash';

  @override
  String get trashSubtitle => 'Deleted items are kept for 30 days';

  @override
  String get trashEmptyTitle => 'Trash is empty';

  @override
  String get trashEmptyBody =>
      'Deleted items stay here for 30 days before they are removed for good.';

  @override
  String get emptyTrash => 'Empty trash';

  @override
  String get emptyTrashTitle => 'Delete everything in the trash?';

  @override
  String get emptyTrashBody =>
      'These items and their files are deleted for good.';

  @override
  String get restore => 'Restore';

  @override
  String get restored => 'Restored';

  @override
  String get deleteForever => 'Delete for good';

  @override
  String deletedOn(String date) {
    return 'Deleted $date';
  }

  @override
  String get about => 'About';

  @override
  String get version => 'Version';

  @override
  String get licenses => 'Open-source licenses';

  @override
  String get sourceCode => 'Source code';

  @override
  String get done => 'Done';

  @override
  String thisDevice(String kind) {
    return 'This device: $kind';
  }

  @override
  String get devicePhone => 'phone';

  @override
  String get devicePc => 'computer';

  @override
  String get aiProcessing => 'AI processing';

  @override
  String get aiProcessingNote =>
      'New items get a title, summary and tags from Gemini. Their text is sent to Google on the free tier; items in local-only topics are never sent.';

  @override
  String get aiAuto => 'Process automatically';

  @override
  String get aiModel => 'Model';

  @override
  String get modelFlash => 'Gemini Flash';

  @override
  String get modelFlashNote => 'Better summaries, 250 requests a day';

  @override
  String get modelFlashLite => 'Gemini Flash-Lite';

  @override
  String get modelFlashLiteNote => 'Faster, 1,000 requests a day';

  @override
  String aiUsageToday(int used, int limit) {
    return 'Today: $used of $limit requests';
  }

  @override
  String get processNow => 'Process now';

  @override
  String get aiStatusIdle => 'Everything is processed';

  @override
  String get aiStatusRunning => 'Processing…';

  @override
  String get aiStatusPaused => 'Paused — new items wait';

  @override
  String get aiStatusNeedsKey => 'Add a Gemini key to start';

  @override
  String get aiStatusKeyRejected =>
      'Gemini rejected the key. Check it in API keys';

  @override
  String aiStatusWaitingQuota(String time) {
    return 'Free limit reached. Resumes at $time';
  }

  @override
  String get aiStatusOffline =>
      'No connection. Will try again in a few minutes';

  @override
  String get keyPoints => 'Key points';

  @override
  String enrichFailed(String error) {
    return 'AI processing failed: $error';
  }

  @override
  String get retry => 'Retry';

  @override
  String get enrichWaitingContent =>
      'AI summary will appear once the page is downloaded';

  @override
  String get enrichWaitingQuota =>
      'AI summary waits for the free limit to reset';

  @override
  String get enrichSkipped => 'Not sent to AI: the topic is local-only';
}
