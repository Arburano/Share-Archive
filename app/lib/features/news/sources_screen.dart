import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/icons.dart';
import '../../core/design/tokens.dart';
import '../../vault/source.dart';
import '../common/l10n.dart';
import 'news_state.dart';

IconData sourceTypeIcon(String? type) => switch (type) {
  'youtube_channel' => AppIcons.youtubeLogo,
  'subreddit' => AppIcons.redditLogo,
  'hackernews' => AppIcons.newspaperClipping,
  'tg_channel' => AppIcons.telegramLogo,
  _ => AppIcons.rss,
};

/// The source types News can read, in the order offered.
const _types = [
  'rss',
  'youtube_channel',
  'subreddit',
  'hackernews',
  'tg_channel',
];

/// Lists sources; add, turn off, delete.
class SourcesScreen extends ConsumerWidget {
  const SourcesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final sources = ref.watch(sourcesProvider).value ?? const <Source>[];
    final errors = ref.watch(newsProvider).value?.errors ?? const {};
    return Scaffold(
      appBar: AppBar(title: Text(l10n.sources)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showAddSourceSheet(context, ref),
        icon: const Icon(AppIcons.plus),
        label: Text(l10n.addSource),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: AppSpace.huge * 2),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.gutter,
              0,
              AppSpace.gutter,
              AppSpace.m,
            ),
            child: Text(
              l10n.sourcesHelp,
              style: AppType.meta.copyWith(color: AppColors.smoke),
            ),
          ),
          for (final s in sources)
            Dismissible(
              key: ValueKey(s.id),
              direction: DismissDirection.endToStart,
              background: Container(
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: AppSpace.gutter),
                color: AppColors.graphite,
                child: const Icon(AppIcons.trash),
              ),
              onDismissed: (_) =>
                  ref.read(sourcesProvider.notifier).remove(s.id),
              child: SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.gutter,
                ),
                secondary: Icon(sourceTypeIcon(s.type), color: AppColors.paper),
                value: s.enabled,
                onChanged: (on) =>
                    ref.read(sourcesProvider.notifier).setEnabled(s.id, on: on),
                title: Text(s.name, style: AppType.title),
                subtitle: Text(
                  errors[s.id] ?? (s.about.isNotEmpty ? s.about : s.handle),
                  style: AppType.meta.copyWith(color: AppColors.smoke),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          const SizedBox(height: AppSpace.xl),
          const PresetSources(showAdd: false),
        ],
      ),
    );
  }
}

/// Popular sources not added yet, one tap to add.
class PresetSources extends ConsumerWidget {
  const PresetSources({this.showAdd = true, super.key});

  /// Also offers «Add source» (off where a FAB does it).
  final bool showAdd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final have = {
      for (final s in ref.watch(sourcesProvider).value ?? const <Source>[])
        '${s.type}|${s.handle}',
    };
    final left = [
      for (final p in sourcePresets)
        if (!have.contains('${p.type}|${p.handle}')) p,
    ];
    if (left.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.l10n.suggestedSources, style: AppType.title),
          const SizedBox(height: AppSpace.m),
          Wrap(
            spacing: AppSpace.s,
            runSpacing: AppSpace.s,
            children: [
              for (final p in left)
                ActionChip(
                  avatar: Icon(sourceTypeIcon(p.type), size: 16),
                  label: Text(p.name),
                  labelStyle: AppType.label.copyWith(fontSize: 14),
                  backgroundColor: AppColors.black,
                  side: const BorderSide(color: AppColors.line),
                  shape: const StadiumBorder(),
                  onPressed: () => ref
                      .read(sourcesProvider.notifier)
                      .add(type: p.type, handle: p.handle, name: p.name),
                ),
            ],
          ),
          if (showAdd) ...[
            const SizedBox(height: AppSpace.l),
            OutlinedButton.icon(
              onPressed: () => showAddSourceSheet(context, ref),
              icon: const Icon(AppIcons.plus, size: 18),
              label: Text(context.l10n.addSource),
            ),
          ],
        ],
      ),
    );
  }
}

Future<void> showAddSourceSheet(BuildContext context, WidgetRef ref) {
  final handle = TextEditingController();
  final name = TextEditingController();
  final about = TextEditingController();
  final type = ValueNotifier('rss');
  final l10n = context.l10n;
  String label(String t) => switch (t) {
    'youtube_channel' => l10n.typeYoutube,
    'subreddit' => l10n.typeSubreddit,
    'hackernews' => l10n.typeHackernews,
    'tg_channel' => l10n.typeTelegram,
    _ => l10n.typeRss,
  };
  String hint(String t) => switch (t) {
    'youtube_channel' => l10n.hintYoutube,
    'subreddit' => l10n.hintSubreddit,
    'tg_channel' => l10n.hintTelegram,
    _ => l10n.hintRss,
  };
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpace.gutter,
        AppSpace.l,
        AppSpace.gutter,
        MediaQuery.viewInsetsOf(ctx).bottom + AppSpace.l,
      ),
      child: ValueListenableBuilder(
        valueListenable: type,
        builder: (ctx, t, _) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.addSource, style: AppType.headline),
            const SizedBox(height: AppSpace.l),
            Wrap(
              spacing: AppSpace.s,
              runSpacing: AppSpace.s,
              children: [
                for (final option in _types)
                  ChoiceChip(
                    avatar: Icon(
                      sourceTypeIcon(option),
                      size: 16,
                      color: option == t ? AppColors.black : AppColors.smoke,
                    ),
                    label: Text(label(option)),
                    selected: option == t,
                    showCheckmark: false,
                    onSelected: (_) => type.value = option,
                    labelStyle: AppType.label.copyWith(
                      fontSize: 14,
                      color: option == t ? AppColors.black : AppColors.smoke,
                    ),
                    backgroundColor: AppColors.graphite,
                    selectedColor: AppColors.paper,
                    side: BorderSide.none,
                    shape: const StadiumBorder(),
                  ),
              ],
            ),
            const SizedBox(height: AppSpace.l),
            if (t != 'hackernews') ...[
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: handle,
                      autofocus: true,
                      style: AppType.body,
                      keyboardType: t == 'rss' || t == 'youtube_channel'
                          ? TextInputType.url
                          : TextInputType.text,
                      decoration: InputDecoration(hintText: hint(t)),
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.paste,
                    icon: const Icon(AppIcons.clipboardText),
                    onPressed: () async {
                      final data = await Clipboard.getData('text/plain');
                      if (data?.text != null) handle.text = data!.text!.trim();
                    },
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.m),
            ],
            TextField(
              controller: name,
              style: AppType.body,
              decoration: InputDecoration(hintText: l10n.sourceNameHint),
            ),
            const SizedBox(height: AppSpace.m),
            TextField(
              controller: about,
              style: AppType.body,
              decoration: InputDecoration(hintText: l10n.sourceAboutHint),
            ),
            const SizedBox(height: AppSpace.l),
            ListenableBuilder(
              listenable: handle,
              builder: (_, _) => FilledButton(
                onPressed: t != 'hackernews' && handle.text.trim().isEmpty
                    ? null
                    : () {
                        ref
                            .read(sourcesProvider.notifier)
                            .add(
                              type: t,
                              handle: t == 'hackernews'
                                  ? 'front_page'
                                  : handle.text,
                              name: name.text,
                              about: about.text,
                            );
                        Navigator.pop(ctx);
                      },
                child: Text(l10n.add),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
