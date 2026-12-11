import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/icons.dart';
import '../../core/design/tokens.dart';
import '../../downloaders/detect.dart';
import '../../pipeline/enrich.dart';
import '../../pipeline/enrich_queue.dart';
import '../../pipeline/fetch.dart';
import '../../pipeline/transcribe.dart';
import '../../vault/item.dart';
import '../common/l10n.dart';
import '../common/markdown_text.dart';
import '../common/pipeline.dart';
import '../research/ai_error.dart';
import '../settings/instagram_login_screen.dart';
import 'video_screen.dart';

/// The downloaded video (or the page's preview image) at the top of an item.
class ItemCover extends StatelessWidget {
  const ItemCover({required this.item, super.key});

  final Item item;

  static MediaFile? videoOf(Item item) =>
      item.media.where((m) => m.isVideo).firstOrNull;

  static MediaFile? thumbnailOf(Item item) =>
      item.media.where((m) => m.role == 'thumbnail').firstOrNull;

  @override
  Widget build(BuildContext context) {
    final video = videoOf(item);
    final thumb = thumbnailOf(item);
    if (video == null && thumb == null) return const SizedBox.shrink();
    final image = thumb == null
        ? Container(color: AppColors.coal)
        : Image.file(
            File(thumb.absolutePath),
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Container(color: AppColors.coal),
          );
    final duration = item.durationSec;
    final cover = ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.control),
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: Stack(
          fit: StackFit.expand,
          children: [
            image,
            if (video != null) ...[
              const Center(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Color(0x99000000),
                    shape: BoxShape.circle,
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(AppSpace.l),
                    child: Icon(
                      AppIcons.playFill,
                      size: 28,
                      color: AppColors.white,
                    ),
                  ),
                ),
              ),
              if (duration != null)
                Positioned(
                  right: AppSpace.s,
                  bottom: AppSpace.s,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.s,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xCC000000),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      formatDuration(duration),
                      style: AppType.meta.copyWith(color: AppColors.white),
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
    if (video == null) return cover;
    return GestureDetector(
      onTap: () => openVideo(context, video.absolutePath, mime: video.mime),
      child: cover,
    );
  }
}

/// `1:05`, `1:02:05`.
String formatDuration(num seconds) {
  final s = seconds.round();
  final h = s ~/ 3600;
  final m = (s % 3600) ~/ 60;
  final sec = (s % 60).toString().padLeft(2, '0');
  return h > 0 ? '$h:${m.toString().padLeft(2, '0')}:$sec' : '$m:$sec';
}

/// A long text (downloaded page, transcript) folded to a few lines.
class FoldedText extends StatefulWidget {
  const FoldedText({
    required this.title,
    required this.text,
    this.lines = 8,
    this.markdown = false,
    super.key,
  });

  final String title;
  final String text;
  final int lines;

  /// Render `##` headings, lists and quotes (downloaded pages).
  final bool markdown;

  @override
  State<FoldedText> createState() => _FoldedTextState();
}

class _FoldedTextState extends State<FoldedText> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final long =
        widget.text.length > 600 ||
        '\n'.allMatches(widget.text).length > widget.lines;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.title, style: AppType.title),
          const SizedBox(height: AppSpace.s),
          if (widget.markdown)
            MarkdownText(
              widget.text,
              maxBlocks: _open || !long ? null : (widget.lines / 2).ceil(),
            )
          else
            Text(
              widget.text,
              style: AppType.body,
              maxLines: _open || !long ? null : widget.lines,
              overflow: _open || !long ? null : TextOverflow.fade,
            ),
          if (long)
            TextButton(
              onPressed: () => setState(() => _open = !_open),
              child: Text(_open ? context.l10n.showLess : context.l10n.showAll),
            ),
        ],
      ),
    );
  }
}

/// Body of `content.md` without its first `# title` line (shown above).
String fetchedBody(String markdown) {
  final lines = markdown.split('\n');
  if (lines.isNotEmpty && lines.first.startsWith('# ')) lines.removeAt(0);
  return lines.join('\n').trim();
}

/// A video link whose video file is not saved: the mode was Never, the
/// download was skipped, or the item was saved before videos were
/// downloaded. Image posts read as pages do not count.
bool missingVideo(Item item) {
  final url = item.url == null ? null : Uri.tryParse(item.url!);
  if (url == null || !prefersYtDlp(url)) return false;
  if (item.media.any((m) => m.isVideo)) return false;
  return item.status['fetch'] == 'skipped' ||
      item.kind == 'video' ||
      item.durationSec != null;
}

/// What each pipeline step is doing with this item: downloading (with
/// progress), waiting for Wi-Fi, failed (with Retry), and so on.
class ItemSteps extends ConsumerWidget {
  const ItemSteps({required this.entry, super.key});

  final ItemEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final item = entry.item;
    final progress = ref.watch(downloadProgressProvider)[item.id];
    final metered = ref.watch(meteredProvider);
    final pipeline = ref.read(pipelineProvider.notifier);
    String? error(String step) => item.errors[step];
    // yt-dlp reports -1 while it reads the page or merges files.
    String pct() =>
        progress == null || progress < 0 ? '' : ' ${progress.round()}%';

    final lines = <Widget>[];
    void add(String text, {String? action, VoidCallback? onAction}) {
      lines.add(_StepLine(text: text, action: action, onAction: onAction));
    }

    switch (item.status['fetch']) {
      case 'running':
        add(l10n.fetchRunning(pct()));
      case 'pending' when metered && item.url != null:
        add(
          l10n.fetchWaitingWifi,
          action: l10n.downloadNow,
          onAction: () => pipeline.downloadNow(item.id),
        );
      case 'pending' when item.url != null:
        add(l10n.fetchQueued);
      case 'failed'
          when Platform.isAndroid &&
              (error('fetch') ?? '').startsWith(FetchRunner.instagramSignIn):
        add(
          l10n.instagramNeedsSignIn,
          action: l10n.signIn,
          onAction: () => _signIn(context, ref),
        );
      case 'failed'
          when Platform.isAndroid &&
              error('fetch') == FetchRunner.instagramSessionEnded:
        add(
          l10n.instagramSessionEnded,
          action: l10n.signIn,
          onAction: () => _signIn(context, ref),
        );
      case 'failed':
        add(
          l10n.fetchFailed(error('fetch') ?? '?'),
          action: l10n.retry,
          onAction: () => pipeline.retry(item.id, step: 'fetch'),
        );
      case 'done' || 'skipped' when missingVideo(item):
        add(
          l10n.videoNotDownloaded,
          action: l10n.downloadVideo,
          onAction: () => pipeline.downloadNow(item.id),
        );
      case 'done' || 'skipped' when FetchRunner.gotNothing(entry):
        add(
          l10n.nothingDownloaded,
          action: l10n.downloadAgain,
          onAction: () => pipeline.downloadNow(item.id),
        );
    }

    final transcribe = item.status['transcribe'];
    switch (transcribe) {
      case 'running':
        add(l10n.transcribeRunning(pct()));
      case 'waiting_quota':
        add(l10n.transcribeWaitingQuota);
      case 'failed':
        add(
          l10n.transcribeFailed(error('transcribe') ?? '?'),
          action: l10n.retry,
          onAction: () => pipeline.retry(item.id, step: 'transcribe'),
        );
      case 'skipped' when error('transcribe') == TranscribeRunner.noKey:
        add(l10n.transcribeNoKey);
      case 'skipped' when error('transcribe') == TranscribeRunner.noSpeech:
        add(l10n.transcribeNoSpeech);
    }

    final enrich = item.status['enrich'];
    switch (enrich) {
      case 'failed':
        add(
          l10n.enrichFailed(error('enrich') ?? '?'),
          action: l10n.retry,
          onAction: () => pipeline.retry(item.id),
        );
      case 'waiting_quota':
        add(l10n.enrichWaitingQuota);
      case 'skipped' when error('enrich') == EnrichRunner.noSpeech:
        add(l10n.enrichNoSpeech);
      case 'skipped':
        add(l10n.enrichSkipped);
      case 'pending':
        switch (EnrichStep.readiness(entry)) {
          case EnrichReadiness.waitingForDownload:
            add(l10n.enrichWaitingContent);
          case EnrichReadiness.waitingForTranscript:
            add(l10n.enrichWaitingTranscript);
          case EnrichReadiness.needsContent:
            add(l10n.enrichNeedsContent);
          case EnrichReadiness.noSpeech:
            add(l10n.enrichNoSpeech);
          case EnrichReadiness.ready:
            break;
        }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(_summary(l10n, item.status), style: AppType.meta),
        ...lines,
      ],
    );
  }

  /// Instagram login in the app, then this and other Instagram items are
  /// downloaded again.
  static Future<void> _signIn(BuildContext context, WidgetRef ref) async {
    final ok = await Navigator.of(context, rootNavigator: true).push<bool>(
      MaterialPageRoute(builder: (_) => const InstagramLoginScreen()),
    );
    if (ok ?? false) {
      await ref.read(pipelineProvider.notifier).retryInstagram();
    }
  }

  static String _summary(AppLocalizations l10n, Map<String, String> status) {
    if (status.isEmpty) return l10n.processingNotStarted;
    final pending = status.values.where((s) => s == 'pending').length;
    if (pending == status.length) return l10n.processingQueued;
    final done = status.values.where((s) => s == 'done' || s == 'skipped');
    return l10n.processingSteps(done.length, status.length);
  }
}

class _StepLine extends StatelessWidget {
  const _StepLine({required this.text, this.action, this.onAction});

  final String text;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpace.s),
    child: Row(
      children: [
        Expanded(
          child: Text(
            text,
            style: AppType.meta.copyWith(color: AppColors.smoke),
          ),
        ),
        if (action != null)
          TextButton(onPressed: onAction, child: Text(action!)),
      ],
    ),
  );
}

/// Runs the AI summary of one item now: the first one, or again with a
/// structured outline after a long transcript arrived.
class SummarizeButton extends ConsumerStatefulWidget {
  const SummarizeButton({required this.entry, super.key});

  final ItemEntry entry;

  @override
  ConsumerState<SummarizeButton> createState() => _SummarizeButtonState();
}

class _SummarizeButtonState extends ConsumerState<SummarizeButton> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final item = widget.entry.item;
    final running =
        _busy ||
        ref.watch(pipelineProvider) is PipelineRunning &&
            item.status['enrich'] == 'running';
    return Align(
      alignment: Alignment.centerLeft,
      child: OutlinedButton.icon(
        onPressed: running ? null : _run,
        icon: running
            ? const SizedBox.square(
                dimension: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(AppIcons.sparkle, size: 18),
        label: Text(
          running
              ? l10n.summarizing
              : item.aiSummary == null
              ? l10n.summarize
              : l10n.summarizeAgain,
        ),
      ),
    );
  }

  Future<void> _run() async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final item = widget.entry.item;
    if (item.projectIds.any(ref.read(privateTopicIdsProvider).contains)) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.privateItemNoAi)));
      return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(pipelineProvider.notifier).summarize(item.id);
    } on Object catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text(aiErrorText(context, e))),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
