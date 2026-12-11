import 'dart:io';

import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/dates.dart';
import '../../core/design/tokens.dart';
import '../../vault/item.dart';
import 'kind_icon.dart';
import 'l10n.dart';
import 'providers.dart';
import '../../core/design/icons.dart';

/// One row of the feed: glyph, title and/or the first lines of the text.
///
/// Rows are not cards: they sit on the black canvas, separated by hairlines,
/// so the eye reads a column of text, not a grid of boxes.
class ItemRow extends ConsumerWidget {
  const ItemRow({required this.entry, this.highlight, super.key});

  final ItemEntry entry;

  /// Query to highlight in title and preview (search results).
  final String? highlight;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final item = entry.item;
    final title = entry.title;
    final preview = entry.preview;
    final previewLines = title == null ? 5 : 3;
    final image =
        item.media.where((m) => m.role == 'thumbnail').firstOrNull ??
        item.media.where((m) => m.isImage).firstOrNull;

    final meta = <String>[
      timeLabel(item.createdAt),
      if (item.url != null) Uri.parse(item.url!).host.replaceFirst('www.', ''),
      if (item.media.length > 1) context.l10n.filesCount(item.media.length),
    ].join('   ');

    Widget row = InkWell(
      onTap: () => context.push('/item/${item.id}'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.gutter,
          AppSpace.l,
          AppSpace.gutter,
          AppSpace.l,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Icon(kindIcon(item), size: 20, color: AppColors.ash),
            ),
            const SizedBox(width: AppSpace.m),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (title != null)
                    _Highlighted(
                      title,
                      query: highlight,
                      style: AppType.title,
                      maxLines: 2,
                    ),
                  if (title != null && preview.isNotEmpty)
                    const SizedBox(height: AppSpace.xs),
                  if (preview.isNotEmpty)
                    _Highlighted(
                      _squash(preview),
                      query: highlight,
                      style: title == null
                          ? AppType.preview.copyWith(color: AppColors.paper)
                          : AppType.preview,
                      maxLines: previewLines,
                    ),
                  if (item.userNote != null) ...[
                    const SizedBox(height: AppSpace.s),
                    Text(
                      item.userNote!,
                      style: AppType.preview.copyWith(
                        fontStyle: FontStyle.italic,
                        color: AppColors.smoke,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const SizedBox(height: AppSpace.s),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          meta,
                          style: AppType.meta,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (item.pinned)
                        const Icon(
                          AppIcons.bookmarkSimpleFill,
                          size: 14,
                          color: AppColors.smoke,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            if (image != null) ...[
              const SizedBox(width: AppSpace.m),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.file(
                  File(image.absolutePath),
                  width: 64,
                  height: 64,
                  fit: BoxFit.cover,
                  cacheWidth: 192,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            ],
          ],
        ),
      ),
    );

    // The one orchestrated motion moment: a freshly saved item settles in.
    final isNew = ref.watch(lastCreatedProvider) == item.id;
    if (isNew && !AppMotion.reduced(context)) {
      row = row
          .animate(
            onComplete: (_) => ref.read(lastCreatedProvider.notifier).set(null),
          )
          .fadeIn(duration: AppMotion.slow, curve: AppMotion.curve)
          .slideY(
            begin: -0.25,
            end: 0,
            duration: AppMotion.slow,
            curve: AppMotion.curve,
          )
          .then()
          .tint(color: AppColors.graphite, end: 0, duration: AppMotion.slow);
    }
    return row;
  }

  /// Collapses blank lines so 5 preview lines carry 5 lines of content.
  static String _squash(String s) =>
      s.replaceAll(RegExp(r'\n\s*\n+'), '\n').replaceAll('\t', ' ');
}

/// Text with case-insensitive matches of [query] marked.
class _Highlighted extends StatelessWidget {
  const _Highlighted(
    this.text, {
    required this.style,
    required this.maxLines,
    this.query,
  });

  final String text;
  final String? query;
  final TextStyle style;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final q = query?.trim().toLowerCase() ?? '';
    if (q.isEmpty) {
      return Text(
        text,
        style: style,
        maxLines: maxLines,
        overflow: TextOverflow.ellipsis,
      );
    }
    // Start the preview near the first match so it is visible.
    var source = text;
    final first = source.toLowerCase().indexOf(q);
    if (first > 80) source = '…${source.substring(first - 40)}';
    final lower = source.toLowerCase();
    final spans = <TextSpan>[];
    var i = 0;
    while (true) {
      final j = lower.indexOf(q, i);
      if (j < 0) {
        spans.add(TextSpan(text: source.substring(i)));
        break;
      }
      if (j > i) spans.add(TextSpan(text: source.substring(i, j)));
      spans.add(
        TextSpan(
          text: source.substring(j, j + q.length),
          style: const TextStyle(
            color: AppColors.white,
            backgroundColor: AppColors.highlight,
          ),
        ),
      );
      i = j + q.length;
    }
    return Text.rich(
      TextSpan(children: spans),
      style: style,
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
    );
  }
}
