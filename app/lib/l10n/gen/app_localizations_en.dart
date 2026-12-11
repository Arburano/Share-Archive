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
      'AI summary will appear once the page or video is downloaded';

  @override
  String get enrichWaitingQuota =>
      'AI summary waits for the free limit to reset';

  @override
  String get enrichSkipped => 'Not sent to AI: the topic is local-only';

  @override
  String get privateTopic => 'Private topic';

  @override
  String get privateTopicNote =>
      'Items of this topic are never sent to AI: no summaries, research or fact checks';

  @override
  String get privateTopicOnNote =>
      'Never sent to AI. Summaries made before stay as they are';

  @override
  String get research => 'Research';

  @override
  String get factCheck => 'Fact check';

  @override
  String get researchHint => 'What to find out more about?';

  @override
  String get factCheckHint => 'Type a claim to check';

  @override
  String get researchEmptyTitle => 'Find what the archive is missing';

  @override
  String get researchEmptyBody =>
      'Research looks at what you already saved on a topic, searches Wikipedia, Hacker News and Reddit and tells what is new. Nothing is saved until you tap Save.';

  @override
  String get factCheckEmptyTitle => 'Check facts';

  @override
  String get factCheckEmptyBody =>
      'Type a claim, or pick a saved item: its claims are checked against Wikipedia, Hacker News and Reddit.';

  @override
  String get pickFromArchive => 'Pick from archive';

  @override
  String get pickItemTitle => 'Choose an item to check';

  @override
  String get stagePlanning => 'Working out what is missing…';

  @override
  String get stageSearching => 'Searching Wikipedia, Hacker News and Reddit…';

  @override
  String get stageWriting => 'Writing up what is new…';

  @override
  String get stageClaims => 'Finding claims to check…';

  @override
  String get stageJudging => 'Checking the claims…';

  @override
  String get inArchive => 'Already in your archive';

  @override
  String get newFindings => 'New';

  @override
  String get stillOpen => 'Still open';

  @override
  String get sourcesHeading => 'Sources';

  @override
  String get savedToArchive => 'Saved to archive';

  @override
  String get nothingNew => 'No sources found for this. Try other words.';

  @override
  String get verdictSupported => 'Confirmed';

  @override
  String get verdictContradicted => 'Contradicted';

  @override
  String get verdictMixed => 'Partly true';

  @override
  String get verdictUnverified => 'Not verified';

  @override
  String get basisModel => 'No source found; from the model\'s own knowledge';

  @override
  String get noClaims => 'No checkable claims found in this text.';

  @override
  String get checkAgain => 'Check again';

  @override
  String checkedOn(String date) {
    return 'Checked $date';
  }

  @override
  String get aiNeedsKey => 'Add a Gemini key in Settings to use this.';

  @override
  String get aiKeyRejected => 'Gemini rejected the key. Check it in Settings.';

  @override
  String aiQuota(String time) {
    return 'Free limit reached. Try again at $time.';
  }

  @override
  String get aiOffline => 'No connection. Try again when you are online.';

  @override
  String aiFailed(String error) {
    return 'Something went wrong: $error';
  }

  @override
  String get privateItemNoAi =>
      'This item is in a private topic and is never sent to AI.';

  @override
  String researchNote(String question) {
    return 'Research: $question';
  }

  @override
  String get navNews => 'News';

  @override
  String get newsTitle => 'News';

  @override
  String get period4h => '4 h';

  @override
  String get periodDay => 'Day';

  @override
  String get periodWeek => 'Week';

  @override
  String get periodMonth => 'Month';

  @override
  String get digest => 'Digest';

  @override
  String get makeDigest => 'Make a digest';

  @override
  String get remakeDigest => 'Update digest';

  @override
  String digestMaking(int count) {
    return 'Reading $count entries…';
  }

  @override
  String digestMadeAt(String time) {
    return 'Made $time';
  }

  @override
  String get digestNote =>
      'An AI summary of this period: themes, what matters, without repeats and noise.';

  @override
  String get noEntriesInPeriod =>
      'Nothing new in this period. Pick a longer one or refresh.';

  @override
  String get newsEmptyTitle => 'Your news, without the noise';

  @override
  String get newsEmptyBody =>
      'Add sources: sites with RSS, YouTube channels, subreddits, Hacker News, public Telegram channels. Make an AI digest for 4 hours, a day, a week or a month, and save what matters to the archive.';

  @override
  String get addSource => 'Add source';

  @override
  String get sources => 'Sources';

  @override
  String get suggestedSources => 'Popular sources';

  @override
  String get typeRss => 'Site (RSS)';

  @override
  String get typeYoutube => 'YouTube channel';

  @override
  String get typeSubreddit => 'Subreddit';

  @override
  String get typeHackernews => 'Hacker News';

  @override
  String get typeTelegram => 'Telegram channel';

  @override
  String get hintRss => 'Feed URL, e.g. https://site.com/feed';

  @override
  String get hintYoutube => 'Channel id (UC…) or feed URL';

  @override
  String get hintSubreddit => 'Subreddit name, e.g. LocalLLaMA';

  @override
  String get hintTelegram => 'Public channel name, e.g. durov';

  @override
  String get sourceNameHint => 'Name (optional)';

  @override
  String get sourceAboutHint => 'What to look for here (optional)';

  @override
  String get add => 'Add';

  @override
  String updatedAt(String time) {
    return 'Updated $time';
  }

  @override
  String get researchThis => 'Research this';

  @override
  String get openLink => 'Open';

  @override
  String fromSource(String name) {
    return 'From $name';
  }

  @override
  String get deleteSource => 'Delete source';

  @override
  String get refresh => 'Refresh';

  @override
  String sourcesFailed(String names) {
    return 'Could not read: $names';
  }

  @override
  String get sourcesHelp =>
      'Sources are kept in the archive folder (sources/) and sync with it. Turned-off sources stay but are not read.';

  @override
  String get enrichWaitingTranscript =>
      'AI summary will appear after the transcript';

  @override
  String get enrichNeedsContent => 'Nothing to summarize yet';

  @override
  String fetchRunning(String percent) {
    return 'Downloading…$percent';
  }

  @override
  String get fetchQueued => 'Download: queued';

  @override
  String get fetchWaitingWifi => 'The video waits for Wi-Fi';

  @override
  String get downloadNow => 'Download now';

  @override
  String fetchFailed(String error) {
    return 'Download failed: $error';
  }

  @override
  String transcribeRunning(String percent) {
    return 'Transcribing…$percent';
  }

  @override
  String get transcribeWaitingQuota =>
      'Transcript waits for the free Groq limit to reset';

  @override
  String transcribeFailed(String error) {
    return 'Transcription failed: $error';
  }

  @override
  String get transcribeNoKey =>
      'Add a free Groq key in Settings to get a transcript';

  @override
  String get transcribeNoSpeech => 'No speech found';

  @override
  String get videoDescription => 'Video description';

  @override
  String get downloadedText => 'Downloaded text';

  @override
  String get transcript => 'Transcript';

  @override
  String get showAll => 'Show all';

  @override
  String get showLess => 'Show less';

  @override
  String get videos => 'Videos';

  @override
  String get videosNote =>
      'Links to YouTube, TikTok, Instagram, X and Reddit are downloaded with yt-dlp: description, subtitles, preview and the video itself (up to 720p). Speech without subtitles is transcribed by Groq Whisper (free key).';

  @override
  String get videoDownload => 'Download videos';

  @override
  String get videoModeOff => 'Never (text only)';

  @override
  String get videoModeWifi => 'On Wi-Fi only';

  @override
  String get videoModeAlways => 'Always';

  @override
  String get videoModeOffNote =>
      'Description, subtitles and preview are still saved';

  @override
  String get videoModeWifiNote =>
      'On mobile data videos wait; tap Download now on an item to override';

  @override
  String get videoModeAlwaysNote => 'Also on mobile data';

  @override
  String get downloaderVersion => 'Downloader (yt-dlp)';

  @override
  String get downloaderUpdate => 'Update downloader';

  @override
  String downloaderUpdated(String version) {
    return 'Downloader: $version';
  }

  @override
  String downloaderUpdateFailed(String error) {
    return 'Could not update: $error';
  }

  @override
  String get downloaderUnavailable => 'Video download works on Android only';

  @override
  String get alreadyInArchive => 'Already in the archive';

  @override
  String get enrichNoSpeech =>
      'No speech and hardly any text: not summarized. Tap Summarize to do it anyway';

  @override
  String get summarize => 'Summarize';

  @override
  String get summarizeAgain => 'Summarize again';

  @override
  String get summarizing => 'Summarizing…';

  @override
  String get videoCannotPlay => 'This video cannot be played here';

  @override
  String get openInOtherApp => 'Open in another app';

  @override
  String get openInBrowser => 'Open in browser';

  @override
  String get readerFailed =>
      'Could not load the article. Shown is what the feed gave';

  @override
  String get openItem => 'Open item';

  @override
  String get topicItems => 'Items';

  @override
  String get moodboard => 'Moodboard';

  @override
  String get moodFeed => 'Feed';

  @override
  String get moodCanvas => 'Canvas';

  @override
  String get moodAll => 'All';

  @override
  String get moodPhotos => 'Photos';

  @override
  String get moodVideos => 'Videos';

  @override
  String get moodByDate => 'By date';

  @override
  String get moodByGroup => 'By group';

  @override
  String get moodGroup => 'Group';

  @override
  String get moodUngrouped => 'Not in a group';

  @override
  String get moodAddGroup => 'Group';

  @override
  String get moodRenameGroup => 'Rename group';

  @override
  String get moodDeleteGroup => 'Delete group';

  @override
  String get moodDeleteGroupNote => 'Pictures and videos stay on the canvas';

  @override
  String get moodGroupHint => 'Group name, e.g. Stage';

  @override
  String get moodCanvasHint =>
      'Add a group, then drag pictures and videos into it. Pinch to zoom';

  @override
  String get moodEmptyTitle => 'No pictures or videos yet';

  @override
  String get moodEmptyBody =>
      'Photos and downloaded videos of this topic\'s items appear here';

  @override
  String get videoNotDownloaded => 'The video is not downloaded';

  @override
  String get downloadVideo => 'Download video';

  @override
  String get nothingDownloaded => 'Nothing was downloaded from the link';

  @override
  String get downloadAgain => 'Download again';

  @override
  String get dontDownloadVideo => 'Don\'t download video';

  @override
  String get dontDownloadVideoHint => 'Keep only the preview and description';

  @override
  String get playbackSpeed => 'Playback speed';

  @override
  String get instagram => 'Instagram';

  @override
  String get instagramNote =>
      'Instagram shows photo posts only to signed-in people. Sign in to your own account here: the app keeps only the session, encrypted on this device, and uses it only to download Instagram links you save. Never in the archive folder or backups.';

  @override
  String get instagramSignIn => 'Sign in to Instagram';

  @override
  String get instagramSignInAgain => 'Sign in again';

  @override
  String get instagramSignInNote =>
      'Sign in to your own account. When you are done, tap Done.';

  @override
  String get instagramSignedIn => 'Signed in';

  @override
  String get instagramSignedOut => 'Not signed in';

  @override
  String get instagramPasteCookies => 'Paste cookies';

  @override
  String get instagramPasteCookiesNote =>
      'From your browser where you are signed in: a Cookie header, cookies.txt or a JSON export';

  @override
  String get instagramCookiesHint => 'sessionid=…; csrftoken=…';

  @override
  String get instagramNoSession =>
      'No Instagram session (sessionid) in what you pasted';

  @override
  String get instagramSignedInNote => 'Signed in to Instagram';

  @override
  String instagramRetrying(int count) {
    return 'Signed in. Downloading again: $count';
  }

  @override
  String get instagramSignOut => 'Sign out of Instagram';

  @override
  String get instagramSignedOutNote => 'Signed out of Instagram';

  @override
  String get instagramSessionEnded =>
      'The Instagram session ended. Sign in again in Settings';

  @override
  String get instagramNeedsSignIn =>
      'Instagram shows this post only to signed-in people';

  @override
  String get signIn => 'Sign in';

  @override
  String get instagramOpen => 'Open Instagram';

  @override
  String get instagramOpenNote =>
      'Use your account in the app: finish security checks Instagram asks for';

  @override
  String get instagramSessionSaved =>
      'Signed in, the session is saved. Finish any checks Instagram shows, then tap Done.';
}
