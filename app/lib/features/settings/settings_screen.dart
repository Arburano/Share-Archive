import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;
import 'package:url_launcher/url_launcher.dart';

import '../../core/dates.dart';
import '../../core/design/icons.dart';
import '../../core/design/tokens.dart';
import '../../downloaders/video_downloader.dart';
import '../../platform/storage_access.dart';
import '../../providers/gemini/gemini_llm.dart';
import '../../providers/secrets.dart';
import '../../vault/archive_tools.dart';
import '../common/l10n.dart';
import '../common/pipeline.dart';
import '../common/providers.dart';
import 'instagram_login_screen.dart';
import 'settings_state.dart';

final packageInfoProvider = FutureProvider<PackageInfo>(
  (ref) => PackageInfo.fromPlatform(),
);

/// Language, API keys, archive folder, sync, backups, trash, version.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final settings = ref.watch(settingsProvider).value;
    final keys = ref.watch(apiKeysProvider).value ?? const {};
    final inbox = ref.watch(inboxDirProvider).value;
    final trashCount = ref.watch(trashProvider).value?.length ?? 0;
    final info = ref.watch(packageInfoProvider).value;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settings)),
      body: ListView(
        padding: const EdgeInsets.only(bottom: AppSpace.huge),
        children: [
          _Section(l10n.language),
          _Row(
            icon: AppIcons.translate,
            title: l10n.language,
            value: _languageName(context, settings?.languageCode),
            onTap: () => _chooseLanguage(context, ref, settings?.languageCode),
          ),
          _Section(l10n.apiKeys),
          _Note(l10n.apiKeysNote),
          for (final s in ApiService.values)
            _Row(
              icon: AppIcons.key,
              title: s.label,
              subtitle: l10n.keyUsedFor(_purpose(l10n, s)),
              value: keys[s] ?? false ? l10n.keySet : l10n.keyNotSet,
              valueBright: keys[s] ?? false,
              onTap: () => _editKey(context, ref, s, hasKey: keys[s] ?? false),
            ),
          const _AiSection(),
          const _VideoSection(),
          const _InstagramSection(),
          _Section(l10n.storage),
          _Row(
            icon: AppIcons.folderSimple,
            title: l10n.archiveFolder,
            subtitle: inbox?.path,
            onTap: () => _chooseFolder(context, ref),
          ),
          if (settings?.inboxPath == null) _Note(l10n.archiveFolderPrivate),
          _Section(l10n.sync),
          _Note(l10n.syncHelp),
          _Row(
            icon: AppIcons.devices,
            title: l10n.thisDevice(
              Platform.isAndroid ? l10n.devicePhone : l10n.devicePc,
            ),
          ),
          _Row(
            icon: AppIcons.fileText,
            title: l10n.writeStignore,
            onTap: inbox == null
                ? null
                : () async {
                    await ArchiveTools.writeStignore(inbox);
                    if (context.mounted) _toast(context, l10n.stignoreWritten);
                  },
          ),
          _Section(l10n.backups),
          _Note(l10n.backupHelp),
          _Row(
            icon: AppIcons.downloadSimple,
            title: l10n.createBackup,
            onTap: inbox == null ? null : () => _backup(context, inbox),
          ),
          _Row(
            icon: AppIcons.uploadSimple,
            title: l10n.restoreBackup,
            onTap: inbox == null ? null : () => _restore(context, ref, inbox),
          ),
          _Section(l10n.trash),
          _Row(
            icon: AppIcons.trash,
            title: l10n.trash,
            subtitle: l10n.trashSubtitle,
            value: '$trashCount',
            onTap: () => context.push('/settings/trash'),
          ),
          _Section(l10n.about),
          _Row(
            icon: AppIcons.info,
            title: l10n.version,
            value: info == null ? '' : '${info.version} (${info.buildNumber})',
          ),
          _Row(
            icon: AppIcons.scroll,
            title: l10n.licenses,
            onTap: () => showLicensePage(
              context: context,
              applicationName: 'Share Archive',
              applicationVersion: info?.version,
            ),
          ),
          _Row(
            icon: AppIcons.githubLogo,
            title: l10n.sourceCode,
            onTap: () => launchUrl(
              Uri.parse('https://github.com/Arburano/Share-Archive'),
              mode: LaunchMode.externalApplication,
            ),
          ),
        ],
      ),
    );
  }

  static String _purpose(AppLocalizations l10n, ApiService s) => switch (s) {
    ApiService.gemini => l10n.keyGeminiPurpose,
    ApiService.groq => l10n.keyGroqPurpose,
    ApiService.mistral => l10n.keyMistralPurpose,
    ApiService.trawl => l10n.keyTrawlPurpose,
  };

  static String _languageName(BuildContext context, String? code) =>
      switch (code) {
        'en' => 'English',
        'uk' => 'Українська',
        _ => context.l10n.languageSystem,
      };

  static void _toast(BuildContext context, String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _chooseLanguage(
    BuildContext context,
    WidgetRef ref,
    String? current,
  ) async {
    final options = <(String?, String)>[
      (null, context.l10n.languageSystem),
      ('en', 'English'),
      ('uk', 'Українська'),
    ];
    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (code, name) in options)
              ListTile(
                title: Text(name, style: AppType.title),
                trailing: code == current
                    ? const Icon(AppIcons.check, color: AppColors.white)
                    : null,
                onTap: () {
                  ref.read(settingsProvider.notifier).setLanguage(code);
                  Navigator.pop(ctx);
                },
              ),
            const SizedBox(height: AppSpace.l),
          ],
        ),
      ),
    );
  }

  Future<void> _editKey(
    BuildContext context,
    WidgetRef ref,
    ApiService service, {
    required bool hasKey,
  }) async {
    final l10n = context.l10n;
    final controller = TextEditingController();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpace.gutter,
          0,
          AppSpace.gutter,
          AppSpace.gutter + MediaQuery.viewInsetsOf(ctx).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(service.label, style: AppType.screen),
            const SizedBox(height: AppSpace.xs),
            Text(
              l10n.keyUsedFor(_purpose(l10n, service)),
              style: AppType.preview,
            ),
            if (service.keyPage != null) ...[
              const SizedBox(height: AppSpace.s),
              InkWell(
                onTap: () => launchUrl(
                  Uri.parse('https://${service.keyPage}'),
                  mode: LaunchMode.externalApplication,
                ),
                child: Text(
                  l10n.keyGetAt(service.keyPage!),
                  style: AppType.label.copyWith(
                    decoration: TextDecoration.underline,
                    decorationColor: AppColors.ash,
                  ),
                ),
              ),
            ],
            const SizedBox(height: AppSpace.l),
            TextField(
              controller: controller,
              autofocus: true,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              style: AppType.body,
              decoration: InputDecoration(
                hintText: hasKey ? '••••••••••••' : l10n.keyHint,
                suffixIcon: IconButton(
                  tooltip: l10n.paste,
                  icon: const Icon(AppIcons.clipboardText, size: 20),
                  onPressed: () async {
                    final data = await Clipboard.getData(Clipboard.kTextPlain);
                    controller.text = data?.text?.trim() ?? '';
                  },
                ),
              ),
            ),
            const SizedBox(height: AppSpace.l),
            ListenableBuilder(
              listenable: controller,
              builder: (_, _) => FilledButton(
                onPressed: controller.text.trim().isEmpty
                    ? null
                    : () async {
                        await ref
                            .read(apiKeysProvider.notifier)
                            .save(service, controller.text);
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (context.mounted) _toast(context, l10n.keySaved);
                      },
                child: Text(l10n.save),
              ),
            ),
            if (hasKey) ...[
              const SizedBox(height: AppSpace.s),
              TextButton(
                style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                onPressed: () async {
                  await ref.read(apiKeysProvider.notifier).remove(service);
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (context.mounted) _toast(context, l10n.keyRemoved);
                },
                child: Text(l10n.delete),
              ),
            ],
          ],
        ),
      ),
    );
    controller.dispose();
  }

  Future<void> _chooseFolder(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final suggested = StorageAccess.defaultSharedPath();
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(AppIcons.folderSimple),
              title: Text(l10n.useDocumentsFolder, style: AppType.title),
              subtitle: Text(suggested, style: AppType.meta),
              onTap: () => Navigator.pop(ctx, suggested),
            ),
            ListTile(
              leading: const Icon(AppIcons.folderOpen),
              title: Text(l10n.chooseFolder, style: AppType.title),
              onTap: () async {
                final picked = await StorageAccess.pickFolder();
                if (ctx.mounted) Navigator.pop(ctx, picked);
              },
            ),
            const SizedBox(height: AppSpace.l),
          ],
        ),
      ),
    );
    if (choice == null || !context.mounted) return;

    if (!await StorageAccess.ensureSharedAccess()) {
      if (context.mounted) _toast(context, l10n.folderPermissionNeeded);
      return;
    }
    final target = Directory(choice);
    if (!await ArchiveTools.isWritable(target)) {
      if (context.mounted) _toast(context, l10n.folderNotWritable);
      return;
    }
    final current = await ref.read(inboxDirProvider.future);
    var copied = 0;
    if (p.canonicalize(current.path) != p.canonicalize(target.path)) {
      // Copy, never move: the old folder stays as it was until the user
      // deletes it.
      copied = await ArchiveTools.mergeInto(current, target);
    }
    await ref.read(settingsProvider.notifier).setInboxPath(target.path);
    if (context.mounted) _toast(context, l10n.folderChanged(copied));
  }

  Future<void> _backup(BuildContext context, Directory inbox) async {
    final l10n = context.l10n;
    try {
      final tmp = await Directory.systemTemp.createTemp('sa-backup');
      final name = ArchiveTools.backupName(DateTime.now());
      final zip = await ArchiveTools.createBackup(
        inbox,
        p.join(tmp.path, name),
      );
      final saved = await FilePicker.saveFileFromStream(
        fileName: name,
        data: zip.openRead().map(Uint8List.fromList),
        mimeType: 'application/zip',
      );
      await tmp.delete(recursive: true);
      if (saved != null && context.mounted) _toast(context, l10n.backupCreated);
    } on Exception catch (e) {
      if (context.mounted) _toast(context, l10n.backupFailed('$e'));
    }
  }

  Future<void> _restore(
    BuildContext context,
    WidgetRef ref,
    Directory inbox,
  ) async {
    final l10n = context.l10n;
    final picked = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['zip'],
    );
    if (picked.isEmpty) return;
    try {
      final file = picked.first;
      var path = file.path;
      if (path == null) {
        final tmp = await Directory.systemTemp.createTemp('sa-zip');
        final f = File(p.join(tmp.path, file.name));
        final sink = f.openWrite();
        await sink.addStream(file.readAsByteStream());
        await sink.close();
        path = f.path;
      }
      final count = await ArchiveTools.restoreBackup(path, inbox);
      ref
        ..invalidate(itemsProvider)
        ..invalidate(projectsProvider)
        ..invalidate(trashProvider);
      if (context.mounted) _toast(context, l10n.restoreDone(count));
    } on Exception catch (e) {
      if (context.mounted) _toast(context, l10n.restoreFailed('$e'));
    }
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title);
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpace.gutter,
      AppSpace.xxxl,
      AppSpace.gutter,
      AppSpace.s,
    ),
    child: Text(title, style: AppType.headline),
  );
}

class _Note extends StatelessWidget {
  const _Note(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpace.gutter,
      0,
      AppSpace.gutter,
      AppSpace.s,
    ),
    child: Text(text, style: AppType.meta.copyWith(color: AppColors.smoke)),
  );
}

class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.title,
    this.subtitle,
    this.value,
    this.valueBright = false,
    this.trailing,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final String? value;
  final bool valueBright;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.gutter,
            vertical: AppSpace.m,
          ),
          child: Row(
            children: [
              Icon(icon, size: 22, color: AppColors.paper),
              const SizedBox(width: AppSpace.l),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppType.title),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        style: AppType.meta.copyWith(color: AppColors.smoke),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              if (value != null) ...[
                const SizedBox(width: AppSpace.s),
                Text(
                  value!,
                  style: AppType.label.copyWith(
                    color: valueBright ? AppColors.paper : AppColors.ash,
                  ),
                ),
              ],
              ?trailing,
              if (onTap != null && trailing == null) ...[
                const SizedBox(width: AppSpace.s),
                const Icon(AppIcons.caretRight, size: 16, color: AppColors.ash),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _AiSection extends ConsumerWidget {
  const _AiSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final settings = ref.watch(settingsProvider).value;
    final model = ref.watch(geminiModelProvider).value ?? GeminiModel.flash;
    final usage = ref.watch(usageTodayProvider).value;
    final status = ref.watch(pipelineProvider);
    final auto = settings?.aiAuto ?? true;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Section(l10n.aiProcessing),
        _Note(l10n.aiProcessingNote),
        _Row(
          icon: AppIcons.sparkle,
          title: l10n.aiAuto,
          trailing: Switch(
            value: auto,
            onChanged: (on) => _setAuto(ref, on: on),
          ),
          onTap: () => _setAuto(ref, on: !auto),
        ),
        _Row(
          icon: AppIcons.cpu,
          title: l10n.aiModel,
          value: _modelName(l10n, model),
          onTap: () => _chooseModel(context, ref, model),
        ),
        _Row(
          icon: status is PipelineRunning
              ? AppIcons.circleNotch
              : AppIcons.arrowsClockwise,
          title: l10n.processNow,
          subtitle: [
            _statusText(context, status),
            if (usage != null) l10n.aiUsageToday(usage.$1, usage.$2),
          ].join('\n'),
          onTap: status is PipelineRunning
              ? null
              : () => ref.read(pipelineProvider.notifier).kick(force: true),
        ),
      ],
    );
  }

  static Future<void> _setAuto(WidgetRef ref, {required bool on}) async {
    await ref.read(settingsProvider.notifier).setAiAuto(on: on);
    if (on) await ref.read(pipelineProvider.notifier).kick();
  }

  static String _modelName(AppLocalizations l10n, GeminiModel m) => switch (m) {
    GeminiModel.flash => l10n.modelFlash,
    GeminiModel.flashLite => l10n.modelFlashLite,
  };

  static String _modelNote(AppLocalizations l10n, GeminiModel m) => switch (m) {
    GeminiModel.flash => l10n.modelFlashNote,
    GeminiModel.flashLite => l10n.modelFlashLiteNote,
  };

  static String _statusText(BuildContext context, PipelineStatus s) {
    final l10n = context.l10n;
    return switch (s) {
      PipelineIdle() => l10n.aiStatusIdle,
      PipelineRunning() => l10n.aiStatusRunning,
      PipelinePaused() => l10n.aiStatusPaused,
      PipelineNeedsKey() => l10n.aiStatusNeedsKey,
      PipelineKeyRejected() => l10n.aiStatusKeyRejected,
      PipelineWaitingQuota(:final until) => l10n.aiStatusWaitingQuota(
        _whenLabel(context, until),
      ),
      PipelineOffline() => l10n.aiStatusOffline,
    };
  }

  static String _whenLabel(BuildContext context, DateTime until) {
    final local = until.toLocal();
    final now = DateTime.now();
    final time = timeLabel(local);
    return dayOf(local) == dayOf(now)
        ? time
        : '${context.dateLabelOf(dayOf(local))}, $time';
  }

  static Future<void> _chooseModel(
    BuildContext context,
    WidgetRef ref,
    GeminiModel current,
  ) async {
    final l10n = context.l10n;
    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final m in GeminiModel.values)
              ListTile(
                title: Text(_modelName(l10n, m), style: AppType.title),
                subtitle: Text(
                  _modelNote(l10n, m),
                  style: AppType.meta.copyWith(color: AppColors.smoke),
                ),
                trailing: m == current
                    ? const Icon(AppIcons.check, color: AppColors.white)
                    : null,
                onTap: () {
                  ref.read(settingsProvider.notifier).setGeminiModel(m.id);
                  Navigator.pop(ctx);
                },
              ),
            const SizedBox(height: AppSpace.l),
          ],
        ),
      ),
    );
  }
}

/// yt-dlp version; preparing it may update it (at most every 3 days).
final ytDlpVersionProvider = FutureProvider<String>(
  (ref) => ref.watch(videoDownloaderProvider).version(),
);

class _VideoSection extends ConsumerStatefulWidget {
  const _VideoSection();

  @override
  ConsumerState<_VideoSection> createState() => _VideoSectionState();
}

class _VideoSectionState extends ConsumerState<_VideoSection> {
  bool _updating = false;
  String? _message;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final mode = ref.watch(videoModeProvider).value ?? VideoMode.wifi;
    final downloader = ref.watch(videoDownloaderProvider);
    final version = downloader.available
        ? ref.watch(ytDlpVersionProvider)
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Section(l10n.videos),
        _Note(l10n.videosNote),
        _Row(
          icon: AppIcons.videoCamera,
          title: l10n.videoDownload,
          subtitle: _modeNote(l10n, mode),
          value: _modeName(l10n, mode),
          onTap: () => _chooseMode(context, mode),
        ),
        _Row(
          icon: _updating ? AppIcons.circleNotch : AppIcons.downloadSimple,
          title: l10n.downloaderUpdate,
          subtitle:
              _message ??
              (!downloader.available
                  ? l10n.downloaderUnavailable
                  : switch (version) {
                      AsyncData(:final value) when value.isNotEmpty =>
                        l10n.downloaderUpdated(value),
                      AsyncError(:final error) => l10n.downloaderUpdateFailed(
                        '$error',
                      ),
                      _ => l10n.downloaderVersion,
                    }),
          onTap: !downloader.available || _updating ? null : _update,
        ),
      ],
    );
  }

  Future<void> _update() async {
    final l10n = context.l10n;
    setState(() => _updating = true);
    String message;
    try {
      message = l10n.downloaderUpdated(
        await ref.read(videoDownloaderProvider).update(),
      );
      ref.invalidate(ytDlpVersionProvider);
    } on Object catch (e) {
      message = l10n.downloaderUpdateFailed('$e');
    }
    if (mounted) {
      setState(() {
        _updating = false;
        _message = message;
      });
    }
  }

  static String _modeName(AppLocalizations l10n, VideoMode m) => switch (m) {
    VideoMode.off => l10n.videoModeOff,
    VideoMode.wifi => l10n.videoModeWifi,
    VideoMode.always => l10n.videoModeAlways,
  };

  static String _modeNote(AppLocalizations l10n, VideoMode m) => switch (m) {
    VideoMode.off => l10n.videoModeOffNote,
    VideoMode.wifi => l10n.videoModeWifiNote,
    VideoMode.always => l10n.videoModeAlwaysNote,
  };

  Future<void> _chooseMode(BuildContext context, VideoMode current) async {
    final l10n = context.l10n;
    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final m in VideoMode.values)
              ListTile(
                title: Text(_modeName(l10n, m), style: AppType.title),
                subtitle: Text(
                  _modeNote(l10n, m),
                  style: AppType.meta.copyWith(color: AppColors.smoke),
                ),
                trailing: m == current
                    ? const Icon(AppIcons.check, color: AppColors.white)
                    : null,
                onTap: () {
                  ref.read(settingsProvider.notifier).setVideoMode(m.name);
                  Navigator.pop(ctx);
                },
              ),
            const SizedBox(height: AppSpace.l),
          ],
        ),
      ),
    );
  }
}

/// The user's own Instagram account: photo posts are hidden from
/// logged-out visitors, so downloads use its session (ADR-0012).
class _InstagramSection extends ConsumerWidget {
  const _InstagramSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final signedIn = ref.watch(instagramSessionProvider).value ?? false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Section(l10n.instagram),
        _Note(l10n.instagramNote),
        if (Platform.isAndroid)
          _Row(
            icon: AppIcons.signIn,
            title: signedIn ? l10n.instagramSignInAgain : l10n.instagramSignIn,
            value: signedIn ? l10n.instagramSignedIn : l10n.instagramSignedOut,
            valueBright: signedIn,
            onTap: () => _signIn(context, ref),
          ),
        if (Platform.isAndroid)
          _Row(
            icon: AppIcons.globe,
            title: l10n.instagramOpen,
            subtitle: l10n.instagramOpenNote,
            onTap: () => _signIn(context, ref, browse: true),
          ),
        _Row(
          icon: AppIcons.clipboardText,
          title: l10n.instagramPasteCookies,
          subtitle: l10n.instagramPasteCookiesNote,
          value: Platform.isAndroid
              ? null
              : signedIn
              ? l10n.instagramSignedIn
              : l10n.instagramSignedOut,
          valueBright: signedIn,
          onTap: () => _paste(context, ref),
        ),
        if (signedIn)
          _Row(
            icon: AppIcons.signOut,
            title: l10n.instagramSignOut,
            onTap: () => _signOut(context, ref),
          ),
      ],
    );
  }

  Future<void> _signIn(
    BuildContext context,
    WidgetRef ref, {
    bool browse = false,
  }) async {
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => InstagramLoginScreen(browse: browse)),
    );
    if (ok ?? false) {
      if (context.mounted) await _afterSignIn(context, ref);
    }
  }

  Future<void> _paste(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final controller = TextEditingController();
    final raw = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.instagramPasteCookies),
        content: TextField(
          controller: controller,
          autofocus: true,
          minLines: 3,
          maxLines: 8,
          style: AppType.meta,
          decoration: InputDecoration(hintText: l10n.instagramCookiesHint),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: Text(l10n.save),
          ),
        ],
      ),
    );
    controller.dispose();
    if (raw == null || raw.trim().isEmpty) return;
    final ok = await ref.read(instagramSessionProvider.notifier).save(raw);
    if (!context.mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.instagramNoSession)));
      return;
    }
    await _afterSignIn(context, ref);
  }

  /// Instagram items that failed or came back empty are downloaded again.
  Future<void> _afterSignIn(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    final n = await ref.read(pipelineProvider.notifier).retryInstagram();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          n == 0 ? l10n.instagramSignedInNote : l10n.instagramRetrying(n),
        ),
      ),
    );
  }

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    await ref.read(instagramSessionProvider.notifier).signOut();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.instagramSignedOutNote)),
      );
    }
  }
}
