import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_uk.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('uk'),
  ];

  /// No description provided for @navInbox.
  ///
  /// In en, this message translates to:
  /// **'Inbox'**
  String get navInbox;

  /// No description provided for @navSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get navSearch;

  /// No description provided for @navTopics.
  ///
  /// In en, this message translates to:
  /// **'Topics'**
  String get navTopics;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get yesterday;

  /// No description provided for @inboxEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing saved yet'**
  String get inboxEmptyTitle;

  /// No description provided for @inboxEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Share a post, video or chat answer from any app, or tap + to paste a link or attach a file.'**
  String get inboxEmptyBody;

  /// No description provided for @saveALink.
  ///
  /// In en, this message translates to:
  /// **'Save a link'**
  String get saveALink;

  /// No description provided for @captureTooltip.
  ///
  /// In en, this message translates to:
  /// **'Save a link, text or file'**
  String get captureTooltip;

  /// No description provided for @archiveOpenError.
  ///
  /// In en, this message translates to:
  /// **'Could not open the archive folder: {error}'**
  String archiveOpenError(String error);

  /// No description provided for @somethingWentWrong.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get somethingWentWrong;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @calendarTooltip.
  ///
  /// In en, this message translates to:
  /// **'Pick a date'**
  String get calendarTooltip;

  /// No description provided for @settingsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTooltip;

  /// No description provided for @showAllDays.
  ///
  /// In en, this message translates to:
  /// **'Show all days'**
  String get showAllDays;

  /// No description provided for @dayFilterEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing was saved on this day.'**
  String get dayFilterEmpty;

  /// No description provided for @itemsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item} other{{count} items}}'**
  String itemsCount(int count);

  /// No description provided for @filesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 file} other{{count} files}}'**
  String filesCount(int count);

  /// No description provided for @saveToArchive.
  ///
  /// In en, this message translates to:
  /// **'Save to archive'**
  String get saveToArchive;

  /// No description provided for @captureHint.
  ///
  /// In en, this message translates to:
  /// **'Paste a link or write something'**
  String get captureHint;

  /// No description provided for @paste.
  ///
  /// In en, this message translates to:
  /// **'Paste'**
  String get paste;

  /// No description provided for @attachFiles.
  ///
  /// In en, this message translates to:
  /// **'Attach files'**
  String get attachFiles;

  /// No description provided for @addNote.
  ///
  /// In en, this message translates to:
  /// **'Add a note'**
  String get addNote;

  /// No description provided for @noteHint.
  ///
  /// In en, this message translates to:
  /// **'Why you saved this'**
  String get noteHint;

  /// No description provided for @autoTopic.
  ///
  /// In en, this message translates to:
  /// **'Auto topic'**
  String get autoTopic;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @clipboardEmpty.
  ///
  /// In en, this message translates to:
  /// **'Clipboard has no text.'**
  String get clipboardEmpty;

  /// No description provided for @someFilesUnreadable.
  ///
  /// In en, this message translates to:
  /// **'Some files could not be read.'**
  String get someFilesUnreadable;

  /// No description provided for @notSaved.
  ///
  /// In en, this message translates to:
  /// **'Not saved: {error}'**
  String notSaved(String error);

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @saved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get saved;

  /// No description provided for @alreadySaved.
  ///
  /// In en, this message translates to:
  /// **'Already saved'**
  String get alreadySaved;

  /// No description provided for @open.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get open;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @find.
  ///
  /// In en, this message translates to:
  /// **'Find'**
  String get find;

  /// No description provided for @ask.
  ///
  /// In en, this message translates to:
  /// **'Ask'**
  String get ask;

  /// No description provided for @findHint.
  ///
  /// In en, this message translates to:
  /// **'Words from a title, text or link'**
  String get findHint;

  /// No description provided for @askHint.
  ///
  /// In en, this message translates to:
  /// **'Ask about what you saved'**
  String get askHint;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @findEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Search everything you saved'**
  String get findEmptyTitle;

  /// No description provided for @findEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Titles, text, notes, links and file names are searched.'**
  String get findEmptyBody;

  /// No description provided for @noMatchesTitle.
  ///
  /// In en, this message translates to:
  /// **'No matches'**
  String get noMatchesTitle;

  /// No description provided for @noMatchesBody.
  ///
  /// In en, this message translates to:
  /// **'Nothing contains “{query}”. Try fewer or shorter words.'**
  String noMatchesBody(String query);

  /// No description provided for @askEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Ask your archive'**
  String get askEmptyTitle;

  /// No description provided for @askEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'For example: “what did I save about auctions?” You get the passages from your items that answer it best.'**
  String get askEmptyBody;

  /// No description provided for @askNothingTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing in the archive covers this'**
  String get askNothingTitle;

  /// No description provided for @askNothingBody.
  ///
  /// In en, this message translates to:
  /// **'No saved item mentions the words of “{question}”.'**
  String askNothingBody(String question);

  /// No description provided for @askPassagesNote.
  ///
  /// In en, this message translates to:
  /// **'Passages that match best. Written answers with citations will appear here once AI search is set up.'**
  String get askPassagesNote;

  /// No description provided for @topicsTitle.
  ///
  /// In en, this message translates to:
  /// **'Topics'**
  String get topicsTitle;

  /// No description provided for @savedInLastDays.
  ///
  /// In en, this message translates to:
  /// **'saved in the last {days} days'**
  String savedInLastDays(int days);

  /// No description provided for @bookmarks.
  ///
  /// In en, this message translates to:
  /// **'Bookmarks'**
  String get bookmarks;

  /// No description provided for @bookmarksSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Items you marked to keep at hand'**
  String get bookmarksSubtitle;

  /// No description provided for @allItems.
  ///
  /// In en, this message translates to:
  /// **'All items'**
  String get allItems;

  /// No description provided for @allItemsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Everything, by date'**
  String get allItemsSubtitle;

  /// No description provided for @withoutTopic.
  ///
  /// In en, this message translates to:
  /// **'Without a topic'**
  String get withoutTopic;

  /// No description provided for @withoutTopicSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Waiting to be sorted'**
  String get withoutTopicSubtitle;

  /// No description provided for @yourTopics.
  ///
  /// In en, this message translates to:
  /// **'Your topics'**
  String get yourTopics;

  /// No description provided for @newTopic.
  ///
  /// In en, this message translates to:
  /// **'New topic'**
  String get newTopic;

  /// No description provided for @topicsEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Create topics for your projects and interests. Items can then be sorted into them by hand, and later by AI.'**
  String get topicsEmptyHint;

  /// No description provided for @noBookmarksTitle.
  ///
  /// In en, this message translates to:
  /// **'No bookmarks yet'**
  String get noBookmarksTitle;

  /// No description provided for @noBookmarksBody.
  ///
  /// In en, this message translates to:
  /// **'Open an item and tap the bookmark icon to keep it here.'**
  String get noBookmarksBody;

  /// No description provided for @noTopicItemsTitle.
  ///
  /// In en, this message translates to:
  /// **'No items here yet'**
  String get noTopicItemsTitle;

  /// No description provided for @noTopicItemsBody.
  ///
  /// In en, this message translates to:
  /// **'Open an item and choose this topic for it.'**
  String get noTopicItemsBody;

  /// No description provided for @topicNameHint.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get topicNameHint;

  /// No description provided for @topicDescriptionHint.
  ///
  /// In en, this message translates to:
  /// **'What belongs here (helps AI sort items later)'**
  String get topicDescriptionHint;

  /// No description provided for @createTopic.
  ///
  /// In en, this message translates to:
  /// **'Create topic'**
  String get createTopic;

  /// No description provided for @itemGoneTitle.
  ///
  /// In en, this message translates to:
  /// **'This item is gone'**
  String get itemGoneTitle;

  /// No description provided for @itemGoneBody.
  ///
  /// In en, this message translates to:
  /// **'It was deleted or moved to the trash.'**
  String get itemGoneBody;

  /// No description provided for @bookmark.
  ///
  /// In en, this message translates to:
  /// **'Bookmark'**
  String get bookmark;

  /// No description provided for @removeBookmark.
  ///
  /// In en, this message translates to:
  /// **'Remove bookmark'**
  String get removeBookmark;

  /// No description provided for @copyText.
  ///
  /// In en, this message translates to:
  /// **'Copy text'**
  String get copyText;

  /// No description provided for @copied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get copied;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @deleteItemTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this item?'**
  String get deleteItemTitle;

  /// No description provided for @deleteItemBody.
  ///
  /// In en, this message translates to:
  /// **'It moves to the trash. Items in the trash are removed after 30 days.'**
  String get deleteItemBody;

  /// No description provided for @savedAt.
  ///
  /// In en, this message translates to:
  /// **'{day}, {date} at {time}'**
  String savedAt(String day, String date, String time);

  /// No description provided for @topicsHeading.
  ///
  /// In en, this message translates to:
  /// **'Topics'**
  String get topicsHeading;

  /// No description provided for @processingQueued.
  ///
  /// In en, this message translates to:
  /// **'Processing: queued'**
  String get processingQueued;

  /// No description provided for @processingNotStarted.
  ///
  /// In en, this message translates to:
  /// **'Processing: not started'**
  String get processingNotStarted;

  /// No description provided for @processingSteps.
  ///
  /// In en, this message translates to:
  /// **'Processing: {done} of {total} steps done'**
  String processingSteps(int done, int total);

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'Same as the system'**
  String get languageSystem;

  /// No description provided for @apiKeys.
  ///
  /// In en, this message translates to:
  /// **'API keys'**
  String get apiKeys;

  /// No description provided for @apiKeysNote.
  ///
  /// In en, this message translates to:
  /// **'Keys stay on this device in encrypted storage. They are never written to the archive folder or synced.'**
  String get apiKeysNote;

  /// No description provided for @keySet.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get keySet;

  /// No description provided for @keyNotSet.
  ///
  /// In en, this message translates to:
  /// **'Not added'**
  String get keyNotSet;

  /// No description provided for @keyHint.
  ///
  /// In en, this message translates to:
  /// **'Paste the key'**
  String get keyHint;

  /// No description provided for @keyGetAt.
  ///
  /// In en, this message translates to:
  /// **'Get a free key at {host}'**
  String keyGetAt(String host);

  /// No description provided for @keySaved.
  ///
  /// In en, this message translates to:
  /// **'Key saved'**
  String get keySaved;

  /// No description provided for @keyRemoved.
  ///
  /// In en, this message translates to:
  /// **'Key removed'**
  String get keyRemoved;

  /// No description provided for @keyUsedFor.
  ///
  /// In en, this message translates to:
  /// **'Used for: {purpose}'**
  String keyUsedFor(String purpose);

  /// No description provided for @keyGeminiPurpose.
  ///
  /// In en, this message translates to:
  /// **'summaries, topics, embeddings, answers'**
  String get keyGeminiPurpose;

  /// No description provided for @keyGroqPurpose.
  ///
  /// In en, this message translates to:
  /// **'transcribing audio and video'**
  String get keyGroqPurpose;

  /// No description provided for @keyMistralPurpose.
  ///
  /// In en, this message translates to:
  /// **'OCR, backup transcription'**
  String get keyMistralPurpose;

  /// No description provided for @keyTrawlPurpose.
  ///
  /// In en, this message translates to:
  /// **'searching social networks'**
  String get keyTrawlPurpose;

  /// No description provided for @storage.
  ///
  /// In en, this message translates to:
  /// **'Storage'**
  String get storage;

  /// No description provided for @archiveFolder.
  ///
  /// In en, this message translates to:
  /// **'Archive folder'**
  String get archiveFolder;

  /// No description provided for @archiveFolderPrivate.
  ///
  /// In en, this message translates to:
  /// **'Inside the app. Removed if the app is uninstalled, not visible to Syncthing.'**
  String get archiveFolderPrivate;

  /// No description provided for @useDocumentsFolder.
  ///
  /// In en, this message translates to:
  /// **'Use Documents/ShareArchive'**
  String get useDocumentsFolder;

  /// No description provided for @chooseFolder.
  ///
  /// In en, this message translates to:
  /// **'Choose another folder'**
  String get chooseFolder;

  /// No description provided for @folderPermissionNeeded.
  ///
  /// In en, this message translates to:
  /// **'Allow access to all files so the archive can live in a shared folder.'**
  String get folderPermissionNeeded;

  /// No description provided for @folderNotWritable.
  ///
  /// In en, this message translates to:
  /// **'This folder cannot be written to. Choose another one.'**
  String get folderNotWritable;

  /// No description provided for @folderChanged.
  ///
  /// In en, this message translates to:
  /// **'Archive folder changed. {count} items copied.'**
  String folderChanged(int count);

  /// No description provided for @sync.
  ///
  /// In en, this message translates to:
  /// **'Sync'**
  String get sync;

  /// No description provided for @syncHelp.
  ///
  /// In en, this message translates to:
  /// **'Devices sync the archive folder directly with Syncthing — no server. Point Syncthing at the archive folder on each device.'**
  String get syncHelp;

  /// No description provided for @writeStignore.
  ///
  /// In en, this message translates to:
  /// **'Write .stignore'**
  String get writeStignore;

  /// No description provided for @stignoreWritten.
  ///
  /// In en, this message translates to:
  /// **'.stignore written'**
  String get stignoreWritten;

  /// No description provided for @backups.
  ///
  /// In en, this message translates to:
  /// **'Backups'**
  String get backups;

  /// No description provided for @createBackup.
  ///
  /// In en, this message translates to:
  /// **'Create backup'**
  String get createBackup;

  /// No description provided for @restoreBackup.
  ///
  /// In en, this message translates to:
  /// **'Restore from backup'**
  String get restoreBackup;

  /// No description provided for @backupCreated.
  ///
  /// In en, this message translates to:
  /// **'Backup saved'**
  String get backupCreated;

  /// No description provided for @backupFailed.
  ///
  /// In en, this message translates to:
  /// **'Backup failed: {error}'**
  String backupFailed(String error);

  /// No description provided for @restoreDone.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nothing new in this backup} =1{1 item restored} other{{count} items restored}}'**
  String restoreDone(int count);

  /// No description provided for @restoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not restore: {error}'**
  String restoreFailed(String error);

  /// No description provided for @backupHelp.
  ///
  /// In en, this message translates to:
  /// **'A .zip of the whole archive: items, files, topics. Restoring adds missing items and never overwrites existing ones.'**
  String get backupHelp;

  /// No description provided for @trash.
  ///
  /// In en, this message translates to:
  /// **'Trash'**
  String get trash;

  /// No description provided for @trashSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Deleted items are kept for 30 days'**
  String get trashSubtitle;

  /// No description provided for @trashEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Trash is empty'**
  String get trashEmptyTitle;

  /// No description provided for @trashEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Deleted items stay here for 30 days before they are removed for good.'**
  String get trashEmptyBody;

  /// No description provided for @emptyTrash.
  ///
  /// In en, this message translates to:
  /// **'Empty trash'**
  String get emptyTrash;

  /// No description provided for @emptyTrashTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete everything in the trash?'**
  String get emptyTrashTitle;

  /// No description provided for @emptyTrashBody.
  ///
  /// In en, this message translates to:
  /// **'These items and their files are deleted for good.'**
  String get emptyTrashBody;

  /// No description provided for @restore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restore;

  /// No description provided for @restored.
  ///
  /// In en, this message translates to:
  /// **'Restored'**
  String get restored;

  /// No description provided for @deleteForever.
  ///
  /// In en, this message translates to:
  /// **'Delete for good'**
  String get deleteForever;

  /// No description provided for @deletedOn.
  ///
  /// In en, this message translates to:
  /// **'Deleted {date}'**
  String deletedOn(String date);

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// No description provided for @version.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get version;

  /// No description provided for @licenses.
  ///
  /// In en, this message translates to:
  /// **'Open-source licenses'**
  String get licenses;

  /// No description provided for @sourceCode.
  ///
  /// In en, this message translates to:
  /// **'Source code'**
  String get sourceCode;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @thisDevice.
  ///
  /// In en, this message translates to:
  /// **'This device: {kind}'**
  String thisDevice(String kind);

  /// No description provided for @devicePhone.
  ///
  /// In en, this message translates to:
  /// **'phone'**
  String get devicePhone;

  /// No description provided for @devicePc.
  ///
  /// In en, this message translates to:
  /// **'computer'**
  String get devicePc;

  /// No description provided for @aiProcessing.
  ///
  /// In en, this message translates to:
  /// **'AI processing'**
  String get aiProcessing;

  /// No description provided for @aiProcessingNote.
  ///
  /// In en, this message translates to:
  /// **'New items get a title, summary and tags from Gemini. Their text is sent to Google on the free tier; items in local-only topics are never sent.'**
  String get aiProcessingNote;

  /// No description provided for @aiAuto.
  ///
  /// In en, this message translates to:
  /// **'Process automatically'**
  String get aiAuto;

  /// No description provided for @aiModel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get aiModel;

  /// No description provided for @modelFlash.
  ///
  /// In en, this message translates to:
  /// **'Gemini Flash'**
  String get modelFlash;

  /// No description provided for @modelFlashNote.
  ///
  /// In en, this message translates to:
  /// **'Better summaries, 250 requests a day'**
  String get modelFlashNote;

  /// No description provided for @modelFlashLite.
  ///
  /// In en, this message translates to:
  /// **'Gemini Flash-Lite'**
  String get modelFlashLite;

  /// No description provided for @modelFlashLiteNote.
  ///
  /// In en, this message translates to:
  /// **'Faster, 1,000 requests a day'**
  String get modelFlashLiteNote;

  /// No description provided for @aiUsageToday.
  ///
  /// In en, this message translates to:
  /// **'Today: {used} of {limit} requests'**
  String aiUsageToday(int used, int limit);

  /// No description provided for @processNow.
  ///
  /// In en, this message translates to:
  /// **'Process now'**
  String get processNow;

  /// No description provided for @aiStatusIdle.
  ///
  /// In en, this message translates to:
  /// **'Everything is processed'**
  String get aiStatusIdle;

  /// No description provided for @aiStatusRunning.
  ///
  /// In en, this message translates to:
  /// **'Processing…'**
  String get aiStatusRunning;

  /// No description provided for @aiStatusPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused — new items wait'**
  String get aiStatusPaused;

  /// No description provided for @aiStatusNeedsKey.
  ///
  /// In en, this message translates to:
  /// **'Add a Gemini key to start'**
  String get aiStatusNeedsKey;

  /// No description provided for @aiStatusKeyRejected.
  ///
  /// In en, this message translates to:
  /// **'Gemini rejected the key. Check it in API keys'**
  String get aiStatusKeyRejected;

  /// No description provided for @aiStatusWaitingQuota.
  ///
  /// In en, this message translates to:
  /// **'Free limit reached. Resumes at {time}'**
  String aiStatusWaitingQuota(String time);

  /// No description provided for @aiStatusOffline.
  ///
  /// In en, this message translates to:
  /// **'No connection. Will try again in a few minutes'**
  String get aiStatusOffline;

  /// No description provided for @keyPoints.
  ///
  /// In en, this message translates to:
  /// **'Key points'**
  String get keyPoints;

  /// No description provided for @enrichFailed.
  ///
  /// In en, this message translates to:
  /// **'AI processing failed: {error}'**
  String enrichFailed(String error);

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @enrichWaitingContent.
  ///
  /// In en, this message translates to:
  /// **'AI summary will appear once the page or video is downloaded'**
  String get enrichWaitingContent;

  /// No description provided for @enrichWaitingQuota.
  ///
  /// In en, this message translates to:
  /// **'AI summary waits for the free limit to reset'**
  String get enrichWaitingQuota;

  /// No description provided for @enrichSkipped.
  ///
  /// In en, this message translates to:
  /// **'Not sent to AI: the topic is local-only'**
  String get enrichSkipped;

  /// No description provided for @privateTopic.
  ///
  /// In en, this message translates to:
  /// **'Private topic'**
  String get privateTopic;

  /// No description provided for @privateTopicNote.
  ///
  /// In en, this message translates to:
  /// **'Items of this topic are never sent to AI: no summaries, research or fact checks'**
  String get privateTopicNote;

  /// No description provided for @privateTopicOnNote.
  ///
  /// In en, this message translates to:
  /// **'Never sent to AI. Summaries made before stay as they are'**
  String get privateTopicOnNote;

  /// No description provided for @research.
  ///
  /// In en, this message translates to:
  /// **'Research'**
  String get research;

  /// No description provided for @factCheck.
  ///
  /// In en, this message translates to:
  /// **'Fact check'**
  String get factCheck;

  /// No description provided for @researchHint.
  ///
  /// In en, this message translates to:
  /// **'What to find out more about?'**
  String get researchHint;

  /// No description provided for @factCheckHint.
  ///
  /// In en, this message translates to:
  /// **'Type a claim to check'**
  String get factCheckHint;

  /// No description provided for @researchEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Find what the archive is missing'**
  String get researchEmptyTitle;

  /// No description provided for @researchEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Research looks at what you already saved on a topic, searches Wikipedia, Hacker News and Reddit and tells what is new. Nothing is saved until you tap Save.'**
  String get researchEmptyBody;

  /// No description provided for @factCheckEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Check facts'**
  String get factCheckEmptyTitle;

  /// No description provided for @factCheckEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Type a claim, or pick a saved item: its claims are checked against Wikipedia, Hacker News and Reddit.'**
  String get factCheckEmptyBody;

  /// No description provided for @pickFromArchive.
  ///
  /// In en, this message translates to:
  /// **'Pick from archive'**
  String get pickFromArchive;

  /// No description provided for @pickItemTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose an item to check'**
  String get pickItemTitle;

  /// No description provided for @stagePlanning.
  ///
  /// In en, this message translates to:
  /// **'Working out what is missing…'**
  String get stagePlanning;

  /// No description provided for @stageSearching.
  ///
  /// In en, this message translates to:
  /// **'Searching Wikipedia, Hacker News and Reddit…'**
  String get stageSearching;

  /// No description provided for @stageWriting.
  ///
  /// In en, this message translates to:
  /// **'Writing up what is new…'**
  String get stageWriting;

  /// No description provided for @stageClaims.
  ///
  /// In en, this message translates to:
  /// **'Finding claims to check…'**
  String get stageClaims;

  /// No description provided for @stageJudging.
  ///
  /// In en, this message translates to:
  /// **'Checking the claims…'**
  String get stageJudging;

  /// No description provided for @inArchive.
  ///
  /// In en, this message translates to:
  /// **'Already in your archive'**
  String get inArchive;

  /// No description provided for @newFindings.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get newFindings;

  /// No description provided for @stillOpen.
  ///
  /// In en, this message translates to:
  /// **'Still open'**
  String get stillOpen;

  /// No description provided for @sourcesHeading.
  ///
  /// In en, this message translates to:
  /// **'Sources'**
  String get sourcesHeading;

  /// No description provided for @savedToArchive.
  ///
  /// In en, this message translates to:
  /// **'Saved to archive'**
  String get savedToArchive;

  /// No description provided for @nothingNew.
  ///
  /// In en, this message translates to:
  /// **'No sources found for this. Try other words.'**
  String get nothingNew;

  /// No description provided for @verdictSupported.
  ///
  /// In en, this message translates to:
  /// **'Confirmed'**
  String get verdictSupported;

  /// No description provided for @verdictContradicted.
  ///
  /// In en, this message translates to:
  /// **'Contradicted'**
  String get verdictContradicted;

  /// No description provided for @verdictMixed.
  ///
  /// In en, this message translates to:
  /// **'Partly true'**
  String get verdictMixed;

  /// No description provided for @verdictUnverified.
  ///
  /// In en, this message translates to:
  /// **'Not verified'**
  String get verdictUnverified;

  /// No description provided for @basisModel.
  ///
  /// In en, this message translates to:
  /// **'No source found; from the model\'s own knowledge'**
  String get basisModel;

  /// No description provided for @noClaims.
  ///
  /// In en, this message translates to:
  /// **'No checkable claims found in this text.'**
  String get noClaims;

  /// No description provided for @checkAgain.
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get checkAgain;

  /// No description provided for @checkedOn.
  ///
  /// In en, this message translates to:
  /// **'Checked {date}'**
  String checkedOn(String date);

  /// No description provided for @aiNeedsKey.
  ///
  /// In en, this message translates to:
  /// **'Add a Gemini key in Settings to use this.'**
  String get aiNeedsKey;

  /// No description provided for @aiKeyRejected.
  ///
  /// In en, this message translates to:
  /// **'Gemini rejected the key. Check it in Settings.'**
  String get aiKeyRejected;

  /// No description provided for @aiQuota.
  ///
  /// In en, this message translates to:
  /// **'Free limit reached. Try again at {time}.'**
  String aiQuota(String time);

  /// No description provided for @aiOffline.
  ///
  /// In en, this message translates to:
  /// **'No connection. Try again when you are online.'**
  String get aiOffline;

  /// No description provided for @aiFailed.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong: {error}'**
  String aiFailed(String error);

  /// No description provided for @privateItemNoAi.
  ///
  /// In en, this message translates to:
  /// **'This item is in a private topic and is never sent to AI.'**
  String get privateItemNoAi;

  /// No description provided for @researchNote.
  ///
  /// In en, this message translates to:
  /// **'Research: {question}'**
  String researchNote(String question);

  /// No description provided for @navNews.
  ///
  /// In en, this message translates to:
  /// **'News'**
  String get navNews;

  /// No description provided for @newsTitle.
  ///
  /// In en, this message translates to:
  /// **'News'**
  String get newsTitle;

  /// No description provided for @period4h.
  ///
  /// In en, this message translates to:
  /// **'4 h'**
  String get period4h;

  /// No description provided for @periodDay.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get periodDay;

  /// No description provided for @periodWeek.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get periodWeek;

  /// No description provided for @periodMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get periodMonth;

  /// No description provided for @digest.
  ///
  /// In en, this message translates to:
  /// **'Digest'**
  String get digest;

  /// No description provided for @makeDigest.
  ///
  /// In en, this message translates to:
  /// **'Make a digest'**
  String get makeDigest;

  /// No description provided for @remakeDigest.
  ///
  /// In en, this message translates to:
  /// **'Update digest'**
  String get remakeDigest;

  /// No description provided for @digestMaking.
  ///
  /// In en, this message translates to:
  /// **'Reading {count} entries…'**
  String digestMaking(int count);

  /// No description provided for @digestMadeAt.
  ///
  /// In en, this message translates to:
  /// **'Made {time}'**
  String digestMadeAt(String time);

  /// No description provided for @digestNote.
  ///
  /// In en, this message translates to:
  /// **'An AI summary of this period: themes, what matters, without repeats and noise.'**
  String get digestNote;

  /// No description provided for @noEntriesInPeriod.
  ///
  /// In en, this message translates to:
  /// **'Nothing new in this period. Pick a longer one or refresh.'**
  String get noEntriesInPeriod;

  /// No description provided for @newsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Your news, without the noise'**
  String get newsEmptyTitle;

  /// No description provided for @newsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Add sources: sites with RSS, YouTube channels, subreddits, Hacker News, public Telegram channels. Make an AI digest for 4 hours, a day, a week or a month, and save what matters to the archive.'**
  String get newsEmptyBody;

  /// No description provided for @addSource.
  ///
  /// In en, this message translates to:
  /// **'Add source'**
  String get addSource;

  /// No description provided for @sources.
  ///
  /// In en, this message translates to:
  /// **'Sources'**
  String get sources;

  /// No description provided for @suggestedSources.
  ///
  /// In en, this message translates to:
  /// **'Popular sources'**
  String get suggestedSources;

  /// No description provided for @typeRss.
  ///
  /// In en, this message translates to:
  /// **'Site (RSS)'**
  String get typeRss;

  /// No description provided for @typeYoutube.
  ///
  /// In en, this message translates to:
  /// **'YouTube channel'**
  String get typeYoutube;

  /// No description provided for @typeSubreddit.
  ///
  /// In en, this message translates to:
  /// **'Subreddit'**
  String get typeSubreddit;

  /// No description provided for @typeHackernews.
  ///
  /// In en, this message translates to:
  /// **'Hacker News'**
  String get typeHackernews;

  /// No description provided for @typeTelegram.
  ///
  /// In en, this message translates to:
  /// **'Telegram channel'**
  String get typeTelegram;

  /// No description provided for @hintRss.
  ///
  /// In en, this message translates to:
  /// **'Feed URL, e.g. https://site.com/feed'**
  String get hintRss;

  /// No description provided for @hintYoutube.
  ///
  /// In en, this message translates to:
  /// **'Channel id (UC…) or feed URL'**
  String get hintYoutube;

  /// No description provided for @hintSubreddit.
  ///
  /// In en, this message translates to:
  /// **'Subreddit name, e.g. LocalLLaMA'**
  String get hintSubreddit;

  /// No description provided for @hintTelegram.
  ///
  /// In en, this message translates to:
  /// **'Public channel name, e.g. durov'**
  String get hintTelegram;

  /// No description provided for @sourceNameHint.
  ///
  /// In en, this message translates to:
  /// **'Name (optional)'**
  String get sourceNameHint;

  /// No description provided for @sourceAboutHint.
  ///
  /// In en, this message translates to:
  /// **'What to look for here (optional)'**
  String get sourceAboutHint;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @updatedAt.
  ///
  /// In en, this message translates to:
  /// **'Updated {time}'**
  String updatedAt(String time);

  /// No description provided for @researchThis.
  ///
  /// In en, this message translates to:
  /// **'Research this'**
  String get researchThis;

  /// No description provided for @openLink.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get openLink;

  /// No description provided for @fromSource.
  ///
  /// In en, this message translates to:
  /// **'From {name}'**
  String fromSource(String name);

  /// No description provided for @deleteSource.
  ///
  /// In en, this message translates to:
  /// **'Delete source'**
  String get deleteSource;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @sourcesFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not read: {names}'**
  String sourcesFailed(String names);

  /// No description provided for @sourcesHelp.
  ///
  /// In en, this message translates to:
  /// **'Sources are kept in the archive folder (sources/) and sync with it. Turned-off sources stay but are not read.'**
  String get sourcesHelp;

  /// No description provided for @enrichWaitingTranscript.
  ///
  /// In en, this message translates to:
  /// **'AI summary will appear after the transcript'**
  String get enrichWaitingTranscript;

  /// No description provided for @enrichNeedsContent.
  ///
  /// In en, this message translates to:
  /// **'Nothing to summarize yet'**
  String get enrichNeedsContent;

  /// No description provided for @fetchRunning.
  ///
  /// In en, this message translates to:
  /// **'Downloading…{percent}'**
  String fetchRunning(String percent);

  /// No description provided for @fetchQueued.
  ///
  /// In en, this message translates to:
  /// **'Download: queued'**
  String get fetchQueued;

  /// No description provided for @fetchWaitingWifi.
  ///
  /// In en, this message translates to:
  /// **'The video waits for Wi-Fi'**
  String get fetchWaitingWifi;

  /// No description provided for @downloadNow.
  ///
  /// In en, this message translates to:
  /// **'Download now'**
  String get downloadNow;

  /// No description provided for @fetchFailed.
  ///
  /// In en, this message translates to:
  /// **'Download failed: {error}'**
  String fetchFailed(String error);

  /// No description provided for @transcribeRunning.
  ///
  /// In en, this message translates to:
  /// **'Transcribing…{percent}'**
  String transcribeRunning(String percent);

  /// No description provided for @transcribeWaitingQuota.
  ///
  /// In en, this message translates to:
  /// **'Transcript waits for the free Groq limit to reset'**
  String get transcribeWaitingQuota;

  /// No description provided for @transcribeFailed.
  ///
  /// In en, this message translates to:
  /// **'Transcription failed: {error}'**
  String transcribeFailed(String error);

  /// No description provided for @transcribeNoKey.
  ///
  /// In en, this message translates to:
  /// **'Add a free Groq key in Settings to get a transcript'**
  String get transcribeNoKey;

  /// No description provided for @transcribeNoSpeech.
  ///
  /// In en, this message translates to:
  /// **'No speech found'**
  String get transcribeNoSpeech;

  /// No description provided for @videoDescription.
  ///
  /// In en, this message translates to:
  /// **'Video description'**
  String get videoDescription;

  /// No description provided for @downloadedText.
  ///
  /// In en, this message translates to:
  /// **'Downloaded text'**
  String get downloadedText;

  /// No description provided for @transcript.
  ///
  /// In en, this message translates to:
  /// **'Transcript'**
  String get transcript;

  /// No description provided for @showAll.
  ///
  /// In en, this message translates to:
  /// **'Show all'**
  String get showAll;

  /// No description provided for @showLess.
  ///
  /// In en, this message translates to:
  /// **'Show less'**
  String get showLess;

  /// No description provided for @videos.
  ///
  /// In en, this message translates to:
  /// **'Videos'**
  String get videos;

  /// No description provided for @videosNote.
  ///
  /// In en, this message translates to:
  /// **'Links to YouTube, TikTok, Instagram, X and Reddit are downloaded with yt-dlp: description, subtitles, preview and the video itself (up to 720p). Speech without subtitles is transcribed by Groq Whisper (free key).'**
  String get videosNote;

  /// No description provided for @videoDownload.
  ///
  /// In en, this message translates to:
  /// **'Download videos'**
  String get videoDownload;

  /// No description provided for @videoModeOff.
  ///
  /// In en, this message translates to:
  /// **'Never (text only)'**
  String get videoModeOff;

  /// No description provided for @videoModeWifi.
  ///
  /// In en, this message translates to:
  /// **'On Wi-Fi only'**
  String get videoModeWifi;

  /// No description provided for @videoModeAlways.
  ///
  /// In en, this message translates to:
  /// **'Always'**
  String get videoModeAlways;

  /// No description provided for @videoModeOffNote.
  ///
  /// In en, this message translates to:
  /// **'Description, subtitles and preview are still saved'**
  String get videoModeOffNote;

  /// No description provided for @videoModeWifiNote.
  ///
  /// In en, this message translates to:
  /// **'On mobile data videos wait; tap Download now on an item to override'**
  String get videoModeWifiNote;

  /// No description provided for @videoModeAlwaysNote.
  ///
  /// In en, this message translates to:
  /// **'Also on mobile data'**
  String get videoModeAlwaysNote;

  /// No description provided for @downloaderVersion.
  ///
  /// In en, this message translates to:
  /// **'Downloader (yt-dlp)'**
  String get downloaderVersion;

  /// No description provided for @downloaderUpdate.
  ///
  /// In en, this message translates to:
  /// **'Update downloader'**
  String get downloaderUpdate;

  /// No description provided for @downloaderUpdated.
  ///
  /// In en, this message translates to:
  /// **'Downloader: {version}'**
  String downloaderUpdated(String version);

  /// No description provided for @downloaderUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not update: {error}'**
  String downloaderUpdateFailed(String error);

  /// No description provided for @downloaderUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Video download works on Android only'**
  String get downloaderUnavailable;

  /// No description provided for @alreadyInArchive.
  ///
  /// In en, this message translates to:
  /// **'Already in the archive'**
  String get alreadyInArchive;

  /// No description provided for @enrichNoSpeech.
  ///
  /// In en, this message translates to:
  /// **'No speech and hardly any text: not summarized. Tap Summarize to do it anyway'**
  String get enrichNoSpeech;

  /// No description provided for @summarize.
  ///
  /// In en, this message translates to:
  /// **'Summarize'**
  String get summarize;

  /// No description provided for @summarizeAgain.
  ///
  /// In en, this message translates to:
  /// **'Summarize again'**
  String get summarizeAgain;

  /// No description provided for @summarizing.
  ///
  /// In en, this message translates to:
  /// **'Summarizing…'**
  String get summarizing;

  /// No description provided for @videoCannotPlay.
  ///
  /// In en, this message translates to:
  /// **'This video cannot be played here'**
  String get videoCannotPlay;

  /// No description provided for @openInOtherApp.
  ///
  /// In en, this message translates to:
  /// **'Open in another app'**
  String get openInOtherApp;

  /// No description provided for @openInBrowser.
  ///
  /// In en, this message translates to:
  /// **'Open in browser'**
  String get openInBrowser;

  /// No description provided for @readerFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load the article. Shown is what the feed gave'**
  String get readerFailed;

  /// No description provided for @openItem.
  ///
  /// In en, this message translates to:
  /// **'Open item'**
  String get openItem;

  /// No description provided for @topicItems.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get topicItems;

  /// No description provided for @moodboard.
  ///
  /// In en, this message translates to:
  /// **'Moodboard'**
  String get moodboard;

  /// No description provided for @moodFeed.
  ///
  /// In en, this message translates to:
  /// **'Feed'**
  String get moodFeed;

  /// No description provided for @moodCanvas.
  ///
  /// In en, this message translates to:
  /// **'Canvas'**
  String get moodCanvas;

  /// No description provided for @moodAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get moodAll;

  /// No description provided for @moodPhotos.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get moodPhotos;

  /// No description provided for @moodVideos.
  ///
  /// In en, this message translates to:
  /// **'Videos'**
  String get moodVideos;

  /// No description provided for @moodByDate.
  ///
  /// In en, this message translates to:
  /// **'By date'**
  String get moodByDate;

  /// No description provided for @moodByGroup.
  ///
  /// In en, this message translates to:
  /// **'By group'**
  String get moodByGroup;

  /// No description provided for @moodGroup.
  ///
  /// In en, this message translates to:
  /// **'Group'**
  String get moodGroup;

  /// No description provided for @moodUngrouped.
  ///
  /// In en, this message translates to:
  /// **'Not in a group'**
  String get moodUngrouped;

  /// No description provided for @moodAddGroup.
  ///
  /// In en, this message translates to:
  /// **'Group'**
  String get moodAddGroup;

  /// No description provided for @moodRenameGroup.
  ///
  /// In en, this message translates to:
  /// **'Rename group'**
  String get moodRenameGroup;

  /// No description provided for @moodDeleteGroup.
  ///
  /// In en, this message translates to:
  /// **'Delete group'**
  String get moodDeleteGroup;

  /// No description provided for @moodDeleteGroupNote.
  ///
  /// In en, this message translates to:
  /// **'Pictures and videos stay on the canvas'**
  String get moodDeleteGroupNote;

  /// No description provided for @moodGroupHint.
  ///
  /// In en, this message translates to:
  /// **'Group name, e.g. Stage'**
  String get moodGroupHint;

  /// No description provided for @moodCanvasHint.
  ///
  /// In en, this message translates to:
  /// **'Add a group, then drag pictures and videos into it. Pinch to zoom'**
  String get moodCanvasHint;

  /// No description provided for @moodEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No pictures or videos yet'**
  String get moodEmptyTitle;

  /// No description provided for @moodEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Photos and downloaded videos of this topic\'s items appear here'**
  String get moodEmptyBody;

  /// No description provided for @videoNotDownloaded.
  ///
  /// In en, this message translates to:
  /// **'The video is not downloaded'**
  String get videoNotDownloaded;

  /// No description provided for @downloadVideo.
  ///
  /// In en, this message translates to:
  /// **'Download video'**
  String get downloadVideo;

  /// No description provided for @nothingDownloaded.
  ///
  /// In en, this message translates to:
  /// **'Nothing was downloaded from the link'**
  String get nothingDownloaded;

  /// No description provided for @downloadAgain.
  ///
  /// In en, this message translates to:
  /// **'Download again'**
  String get downloadAgain;

  /// No description provided for @dontDownloadVideo.
  ///
  /// In en, this message translates to:
  /// **'Don\'t download video'**
  String get dontDownloadVideo;

  /// No description provided for @dontDownloadVideoHint.
  ///
  /// In en, this message translates to:
  /// **'Keep only the preview and description'**
  String get dontDownloadVideoHint;

  /// No description provided for @playbackSpeed.
  ///
  /// In en, this message translates to:
  /// **'Playback speed'**
  String get playbackSpeed;

  /// No description provided for @instagram.
  ///
  /// In en, this message translates to:
  /// **'Instagram'**
  String get instagram;

  /// No description provided for @instagramNote.
  ///
  /// In en, this message translates to:
  /// **'Instagram shows photo posts only to signed-in people. Sign in to your own account here: the app keeps only the session, encrypted on this device, and uses it only to download Instagram links you save. Never in the archive folder or backups.'**
  String get instagramNote;

  /// No description provided for @instagramSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in to Instagram'**
  String get instagramSignIn;

  /// No description provided for @instagramSignInAgain.
  ///
  /// In en, this message translates to:
  /// **'Sign in again'**
  String get instagramSignInAgain;

  /// No description provided for @instagramSignInNote.
  ///
  /// In en, this message translates to:
  /// **'Sign in to your own account. When you are done, tap Done.'**
  String get instagramSignInNote;

  /// No description provided for @instagramSignedIn.
  ///
  /// In en, this message translates to:
  /// **'Signed in'**
  String get instagramSignedIn;

  /// No description provided for @instagramSignedOut.
  ///
  /// In en, this message translates to:
  /// **'Not signed in'**
  String get instagramSignedOut;

  /// No description provided for @instagramPasteCookies.
  ///
  /// In en, this message translates to:
  /// **'Paste cookies'**
  String get instagramPasteCookies;

  /// No description provided for @instagramPasteCookiesNote.
  ///
  /// In en, this message translates to:
  /// **'From your browser where you are signed in: a Cookie header, cookies.txt or a JSON export'**
  String get instagramPasteCookiesNote;

  /// No description provided for @instagramCookiesHint.
  ///
  /// In en, this message translates to:
  /// **'sessionid=…; csrftoken=…'**
  String get instagramCookiesHint;

  /// No description provided for @instagramNoSession.
  ///
  /// In en, this message translates to:
  /// **'No Instagram session (sessionid) in what you pasted'**
  String get instagramNoSession;

  /// No description provided for @instagramSignedInNote.
  ///
  /// In en, this message translates to:
  /// **'Signed in to Instagram'**
  String get instagramSignedInNote;

  /// No description provided for @instagramRetrying.
  ///
  /// In en, this message translates to:
  /// **'Signed in. Downloading again: {count}'**
  String instagramRetrying(int count);

  /// No description provided for @instagramSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out of Instagram'**
  String get instagramSignOut;

  /// No description provided for @instagramSignedOutNote.
  ///
  /// In en, this message translates to:
  /// **'Signed out of Instagram'**
  String get instagramSignedOutNote;

  /// No description provided for @instagramSessionEnded.
  ///
  /// In en, this message translates to:
  /// **'The Instagram session ended. Sign in again in Settings'**
  String get instagramSessionEnded;

  /// No description provided for @instagramNeedsSignIn.
  ///
  /// In en, this message translates to:
  /// **'Instagram shows this post only to signed-in people'**
  String get instagramNeedsSignIn;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @instagramOpen.
  ///
  /// In en, this message translates to:
  /// **'Open Instagram'**
  String get instagramOpen;

  /// No description provided for @instagramOpenNote.
  ///
  /// In en, this message translates to:
  /// **'Use your account in the app: finish security checks Instagram asks for'**
  String get instagramOpenNote;

  /// No description provided for @instagramSessionSaved.
  ///
  /// In en, this message translates to:
  /// **'Signed in, the session is saved. Finish any checks Instagram shows, then tap Done.'**
  String get instagramSessionSaved;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'uk'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'uk':
      return AppLocalizationsUk();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
