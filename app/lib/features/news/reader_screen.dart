import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/dates.dart';
import '../../core/design/icons.dart';
import '../../core/design/tokens.dart';
import '../../downloaders/detect.dart';
import '../../downloaders/page_fetcher.dart';
import '../../vault/vault.dart';
import '../common/l10n.dart';
import '../common/markdown_text.dart';
import '../common/pipeline.dart';
import '../common/providers.dart';

/// A news link as clean text, downloaded on open and not stored.
final readerPageProvider = FutureProvider.autoDispose
    .family<FetchedPage, String>(
      (ref, url) => ref.read(pageFetcherProvider).fetch(Uri.parse(url)),
    );

/// Opens [url] in the in-app reader; videos and posts open outside.
Future<void> openReader(
  BuildContext context, {
  required String url,
  String? title,
  String summary = '',
  String? note,
}) async {
  final uri = Uri.tryParse(url);
  if (uri == null) return;
  if (prefersYtDlp(uri)) {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
    return;
  }
  await Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      builder: (_) =>
          ReaderScreen(url: url, title: title, summary: summary, note: note),
    ),
  );
}

class ReaderScreen extends ConsumerStatefulWidget {
  const ReaderScreen({
    required this.url,
    this.title,
    this.summary = '',
    this.note,
    super.key,
  });

  final String url;

  /// From the feed, shown while the page loads and when it cannot be read.
  final String? title;
  final String summary;

  /// Note for the saved item (e.g. the source name).
  final String? note;

  @override
  ConsumerState<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends ConsumerState<ReaderScreen> {
  bool _saved = false;

  Future<void> _save() async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final r = await ref
        .read(itemsProvider.notifier)
        .create(CaptureInput(text: widget.url, note: widget.note));
    if (!mounted) return;
    setState(() => _saved = true);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          r is Duplicate ? l10n.alreadyInArchive : l10n.savedToArchive,
        ),
      ),
    );
  }

  void _openOutside() =>
      launchUrl(Uri.parse(widget.url), mode: LaunchMode.externalApplication);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final page = ref.watch(readerPageProvider(widget.url));
    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: l10n.saveToArchive,
            icon: Icon(_saved ? AppIcons.checkCircle : AppIcons.trayArrowDown),
            onPressed: _saved ? null : _save,
          ),
          IconButton(
            tooltip: l10n.openInBrowser,
            icon: const Icon(AppIcons.arrowUpRight),
            onPressed: _openOutside,
          ),
        ],
      ),
      body: SelectionArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.gutter,
            AppSpace.s,
            AppSpace.gutter,
            AppSpace.huge,
          ),
          children: switch (page) {
            AsyncData(:final value) => _article(context, value),
            AsyncError() => _fallback(context, failed: true),
            _ => [
              ..._fallback(context, failed: false),
              const Padding(
                padding: EdgeInsets.all(AppSpace.xl),
                child: Center(child: CircularProgressIndicator()),
              ),
            ],
          },
        ),
      ),
    );
  }

  List<Widget> _fallback(BuildContext context, {required bool failed}) => [
    if (widget.title != null) ...[
      Text(widget.title!, style: AppType.headline),
      const SizedBox(height: AppSpace.l),
    ],
    if (widget.summary.isNotEmpty) MarkdownText(widget.summary),
    if (failed) ...[
      const SizedBox(height: AppSpace.l),
      Text(
        context.l10n.readerFailed,
        style: AppType.meta.copyWith(color: AppColors.smoke),
      ),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: _openOutside,
          child: Text(context.l10n.openInBrowser),
        ),
      ),
    ],
  ];

  List<Widget> _article(BuildContext context, FetchedPage page) {
    var body = page.text.trim();
    final title = page.title ?? widget.title;
    if (title != null && body.startsWith('## $title')) {
      body = body.substring('## $title'.length).trim();
    }
    // Feeds often carry more than a page shell gives away (Telegram).
    if (body.length < 200) {
      body = widget.summary.length > body.length
          ? widget.summary
          : (page.description ?? body);
    }
    final meta = [
      ?page.siteName,
      ?page.author,
      if (page.publishedAt != null)
        context.dateLabelOf(dayOf(page.publishedAt!.toLocal())),
    ].join(' · ');
    return [
      if (title != null) ...[
        Text(title, style: AppType.headline),
        const SizedBox(height: AppSpace.s),
      ],
      if (meta.isNotEmpty) ...[
        Text(meta, style: AppType.meta),
        const SizedBox(height: AppSpace.l),
      ],
      if (page.imageUrl != null) ...[
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.control),
          child: Image.network(
            page.imageUrl!,
            fit: BoxFit.fitWidth,
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
          ),
        ),
        const SizedBox(height: AppSpace.l),
      ],
      MarkdownText(body),
      const SizedBox(height: AppSpace.xl),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: _openOutside,
          icon: const Icon(AppIcons.arrowUpRight, size: 18),
          label: Text(Uri.parse(widget.url).host.replaceFirst('www.', '')),
        ),
      ),
    ];
  }
}
