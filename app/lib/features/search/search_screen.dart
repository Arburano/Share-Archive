import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/tokens.dart';
import '../../vault/item.dart';
import '../common/day_feed.dart';
import '../common/kind_icon.dart';
import '../common/l10n.dart';
import '../common/providers.dart';
import '../common/states.dart';
import 'local_search.dart';
import '../../core/design/icons.dart';

enum SearchMode { find, ask }

/// Find items by words, or ask a question about what was saved.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _query = TextEditingController();
  SearchMode _mode = SearchMode.find;
  String _asked = '';

  @override
  void initState() {
    super.initState();
    _query.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final entries = ref.watch(itemsProvider).value ?? const <ItemEntry>[];
    final q = _query.text.trim();
    final l10n = context.l10n;

    // Results on top, the query bar at the bottom within thumb reach;
    // it rides above the keyboard.
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: switch (_mode) {
                SearchMode.find => _FindResults(entries: entries, query: q),
                SearchMode.ask => _AskResults(
                  entries: entries,
                  question: _asked,
                ),
              },
            ),
            DecoratedBox(
              decoration: const BoxDecoration(
                color: AppColors.black,
                border: Border(
                  top: BorderSide(color: AppColors.line, width: 0.5),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.l,
                  AppSpace.m,
                  AppSpace.l,
                  AppSpace.m,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _ModeSwitch(
                      mode: _mode,
                      onChanged: (m) => setState(() {
                        _mode = m;
                        _asked = '';
                      }),
                    ),
                    const SizedBox(height: AppSpace.s),
                    TextField(
                      controller: _query,
                      style: AppType.body,
                      textInputAction: _mode == SearchMode.find
                          ? TextInputAction.search
                          : TextInputAction.send,
                      onSubmitted: (v) => setState(() => _asked = v.trim()),
                      decoration: InputDecoration(
                        hintText: _mode == SearchMode.find
                            ? l10n.findHint
                            : l10n.askHint,
                        prefixIcon: Icon(
                          _mode == SearchMode.find
                              ? AppIcons.magnifyingGlass
                              : AppIcons.chatCircleText,
                          color: AppColors.ash,
                          size: 20,
                        ),
                        suffixIcon: _mode == SearchMode.ask && q.isNotEmpty
                            ? IconButton(
                                tooltip: l10n.ask,
                                icon: const Icon(
                                  AppIcons.arrowUpFill,
                                  size: 20,
                                ),
                                color: AppColors.white,
                                onPressed: () => setState(() => _asked = q),
                              )
                            : q.isEmpty
                            ? null
                            : IconButton(
                                tooltip: l10n.clear,
                                icon: const Icon(AppIcons.x, size: 18),
                                color: AppColors.ash,
                                onPressed: () {
                                  _query.clear();
                                  setState(() => _asked = '');
                                },
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Segmented toggle: Find | Ask. The active half is a graphite pill with
/// bright text; it slides between halves.
class _ModeSwitch extends StatelessWidget {
  const _ModeSwitch({required this.mode, required this.onChanged});

  final SearchMode mode;
  final ValueChanged<SearchMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final duration = AppMotion.reduced(context)
        ? Duration.zero
        : AppMotion.base;
    Widget half(SearchMode m, IconData icon, String label) => Expanded(
      child: Semantics(
        selected: mode == m,
        button: true,
        child: GestureDetector(
          onTap: () => onChanged(m),
          behavior: HitTestBehavior.opaque,
          child: SizedBox(
            height: 40,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 18,
                  color: mode == m ? AppColors.white : AppColors.ash,
                ),
                const SizedBox(width: AppSpace.s),
                AnimatedDefaultTextStyle(
                  duration: duration,
                  style: AppType.label.copyWith(
                    fontWeight: FontWeight.w600,
                    color: mode == m ? AppColors.paper : AppColors.ash,
                  ),
                  child: Text(label),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.coal,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            duration: duration,
            curve: AppMotion.curve,
            alignment: mode == SearchMode.find
                ? Alignment.centerLeft
                : Alignment.centerRight,
            child: FractionallySizedBox(
              widthFactor: 0.5,
              child: Container(
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.graphite,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
            ),
          ),
          Row(
            children: [
              half(SearchMode.find, AppIcons.magnifyingGlass, l10n.find),
              half(SearchMode.ask, AppIcons.sparkle, l10n.ask),
            ],
          ),
        ],
      ),
    );
  }
}

class _FindResults extends StatelessWidget {
  const _FindResults({required this.entries, required this.query});

  final List<ItemEntry> entries;
  final String query;

  @override
  Widget build(BuildContext context) {
    if (query.isEmpty) {
      return EmptyState(
        icon: AppIcons.magnifyingGlassLight,
        title: context.l10n.findEmptyTitle,
        body: context.l10n.findEmptyBody,
      );
    }
    final found = findItems(entries, query);
    if (found.isEmpty) {
      return EmptyState(
        icon: AppIcons.magnifyingGlassLight,
        title: context.l10n.noMatchesTitle,
        body: context.l10n.noMatchesBody(query),
      );
    }
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.gutter,
            AppSpace.l,
            AppSpace.gutter,
            0,
          ),
          sliver: SliverToBoxAdapter(
            child: Text(
              context.l10n.itemsCount(found.length),
              style: AppType.meta,
            ),
          ),
        ),
        ...dayFeedSlivers(found, highlight: query),
        const SliverPadding(padding: EdgeInsets.only(bottom: AppSpace.huge)),
      ],
    );
  }
}

class _AskResults extends StatelessWidget {
  const _AskResults({required this.entries, required this.question});

  final List<ItemEntry> entries;
  final String question;

  @override
  Widget build(BuildContext context) {
    if (question.isEmpty) {
      return EmptyState(
        icon: AppIcons.chatCircleTextLight,
        title: context.l10n.askEmptyTitle,
        body: context.l10n.askEmptyBody,
      );
    }
    final passages = passagesFor(entries, question);
    if (passages.isEmpty) {
      return EmptyState(
        icon: AppIcons.chatCircleTextLight,
        title: context.l10n.askNothingTitle,
        body: context.l10n.askNothingBody(question),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.gutter,
        AppSpace.xl,
        AppSpace.gutter,
        AppSpace.huge,
      ),
      children: [
        Text(context.l10n.askPassagesNote, style: AppType.meta),
        const SizedBox(height: AppSpace.l),
        for (final (i, p) in passages.indexed) ...[
          _PassageTile(index: i + 1, passage: p),
          const SizedBox(height: AppSpace.m),
        ],
      ],
    );
  }
}

class _PassageTile extends StatelessWidget {
  const _PassageTile({required this.index, required this.passage});

  final int index;
  final Passage passage;

  @override
  Widget build(BuildContext context) {
    final e = passage.entry;
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.control),
      onTap: () => context.push('/item/${e.item.id}'),
      child: Container(
        padding: const EdgeInsets.all(AppSpace.l),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.line),
          borderRadius: BorderRadius.circular(AppRadius.control),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(passage.text, style: AppType.body.copyWith(fontSize: 15)),
            const SizedBox(height: AppSpace.m),
            Row(
              children: [
                Text('[$index]', style: AppType.meta),
                const SizedBox(width: AppSpace.s),
                Icon(kindIcon(e.item), size: 14, color: AppColors.ash),
                const SizedBox(width: AppSpace.xs),
                Expanded(
                  child: Text(
                    e.title ?? e.preview.split('\n').first,
                    style: AppType.meta.copyWith(color: AppColors.smoke),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
