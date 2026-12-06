import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/design/icons.dart';
import '../../core/design/tokens.dart';
import '../../providers/web/web_search.dart';
import '../../vault/vault.dart';
import '../common/l10n.dart';
import '../common/providers.dart';

IconData sourceIcon(String source) => switch (source) {
  'wikipedia' => AppIcons.bookOpenText,
  'hackernews' => AppIcons.newspaperClipping,
  'reddit' => AppIcons.redditLogo,
  'youtube' => AppIcons.youtubeLogo,
  'telegram' => AppIcons.telegramLogo,
  _ => AppIcons.rss,
};

/// Text saved for a found page: title, snippet and the link.
String webResultText(WebResult r) =>
    [r.title, if (r.snippet.isNotEmpty) r.snippet, r.url].join('\n\n');

/// A numbered search result: opens in the browser; Save adds it to the
/// archive (the user's confirmation, AGENTS.md invariant 7).
class SourceTile extends ConsumerStatefulWidget {
  const SourceTile({
    required this.index,
    required this.result,
    this.note,
    super.key,
  });

  final int index;
  final WebResult result;

  /// Note stored with the saved item, e.g. the research question.
  final String? note;

  @override
  ConsumerState<SourceTile> createState() => _SourceTileState();
}

class _SourceTileState extends ConsumerState<SourceTile> {
  bool _saved = false;

  Future<void> _save() async {
    final r = widget.result;
    await ref
        .read(itemsProvider.notifier)
        .create(CaptureInput(text: webResultText(r), note: widget.note));
    if (!mounted) return;
    setState(() => _saved = true);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(context.l10n.savedToArchive)));
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.result;
    return InkWell(
      onTap: () =>
          launchUrl(Uri.parse(r.url), mode: LaunchMode.externalApplication),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.m),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 32,
              child: Text('[${widget.index}]', style: AppType.meta),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(r.title, style: AppType.title.copyWith(fontSize: 15)),
                  if (r.snippet.isNotEmpty) ...[
                    const SizedBox(height: AppSpace.xs),
                    Text(
                      r.snippet,
                      style: AppType.meta.copyWith(color: AppColors.smoke),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const SizedBox(height: AppSpace.xs),
                  Row(
                    children: [
                      Icon(
                        sourceIcon(r.source),
                        size: 14,
                        color: AppColors.ash,
                      ),
                      const SizedBox(width: AppSpace.xs),
                      Expanded(
                        child: Text(
                          Uri.parse(r.url).host.replaceFirst('www.', ''),
                          style: AppType.meta,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: context.l10n.saveToArchive,
              icon: Icon(
                _saved ? AppIcons.checkCircleFill : AppIcons.trayArrowDown,
                size: 20,
              ),
              color: _saved ? AppColors.white : AppColors.ash,
              onPressed: _saved ? null : _save,
            ),
          ],
        ),
      ),
    );
  }
}

/// Small bold heading inside AI result views.
class ResultHeading extends StatelessWidget {
  const ResultHeading(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpace.xl, bottom: AppSpace.s),
    child: Text(text, style: AppType.title),
  );
}

/// Spinner with a line saying what is happening.
class StageLine extends StatelessWidget {
  const StageLine(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(AppSpace.gutter),
    child: Row(
      children: [
        const SizedBox.square(
          dimension: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        const SizedBox(width: AppSpace.m),
        Expanded(
          child: Text(
            text,
            style: AppType.body.copyWith(color: AppColors.smoke),
          ),
        ),
      ],
    ),
  );
}
