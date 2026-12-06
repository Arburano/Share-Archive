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
  /// **'AI summary will appear once the page is downloaded'**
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
