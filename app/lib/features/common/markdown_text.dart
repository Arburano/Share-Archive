import 'package:material_ui/material_ui.dart';

import '../../core/design/tokens.dart';

/// Renders the light Markdown that `fetch` writes: `#`/`##`/`###`
/// headings, `- ` list items, `> ` quotes and paragraphs.
class MarkdownText extends StatelessWidget {
  const MarkdownText(this.markdown, {this.maxBlocks, super.key});

  final String markdown;

  /// Show only the first blocks (folded view).
  final int? maxBlocks;

  static List<String> blocks(String markdown) => markdown
      .replaceAll('\r\n', '\n')
      .split('\n')
      .map((l) => l.trimRight())
      .where((l) => l.trim().isNotEmpty)
      .toList();

  @override
  Widget build(BuildContext context) {
    var lines = blocks(markdown);
    if (maxBlocks != null && lines.length > maxBlocks!) {
      lines = lines.take(maxBlocks!).toList();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [for (final l in lines) _block(l)],
    );
  }

  Widget _block(String line) {
    final heading = RegExp(r'^(#{1,4})\s+(.*)$').firstMatch(line);
    if (heading != null) {
      final level = heading.group(1)!.length;
      return Padding(
        padding: const EdgeInsets.only(top: AppSpace.l, bottom: AppSpace.s),
        child: Text(
          heading.group(2)!,
          style: level <= 1 ? AppType.headline : AppType.title,
        ),
      );
    }
    if (line.startsWith('- ') || line.startsWith('* ')) {
      return Padding(
        padding: const EdgeInsets.only(bottom: AppSpace.xs, left: AppSpace.xs),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('•  ', style: AppType.body),
            Expanded(child: Text(line.substring(2), style: AppType.body)),
          ],
        ),
      );
    }
    if (line.startsWith('>')) {
      return Container(
        margin: const EdgeInsets.only(bottom: AppSpace.m),
        padding: const EdgeInsets.only(left: AppSpace.m),
        decoration: const BoxDecoration(
          border: Border(left: BorderSide(color: AppColors.ash, width: 2)),
        ),
        child: Text(
          line.replaceFirst(RegExp(r'^>\s?'), ''),
          style: AppType.body.copyWith(color: AppColors.smoke),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.m),
      child: Text(line, style: AppType.body),
    );
  }
}
