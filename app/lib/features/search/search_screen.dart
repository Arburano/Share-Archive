import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/tokens.dart';
import '../../vault/item.dart';
import '../common/day_feed.dart';
import '../common/kind_icon.dart';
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

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.gutter,
                AppSpace.l,
                AppSpace.gutter,
                AppSpace.m,
              ),
              child: _ModeSwitch(
                mode: _mode,
                onChanged: (m) => setState(() {
                  _mode = m;
                  _asked = '';
                }),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
              child: TextField(
                controller: _query,
                style: AppType.body,
                textInputAction: _mode == SearchMode.find
                    ? TextInputAction.search
                    : TextInputAction.send,
                onSubmitted: (v) => setState(() => _asked = v.trim()),
                decoration: InputDecoration(
                  hintText: _mode == SearchMode.find
                      ? 'Words from a title, text or link'
                      : 'Ask about what you saved',
                  prefixIcon: Icon(
                    _mode == SearchMode.find
                        ? AppIcons.magnifyingGlass
                        : AppIcons.chatCircleText,
                    color: AppColors.ash,
                    size: 20,
                  ),
                  suffixIcon: q.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear',
                          icon: const Icon(AppIcons.x, size: 18),
                          color: AppColors.ash,
                          onPressed: () {
                            _query.clear();
                            setState(() => _asked = '');
                          },
                        ),
                ),
              ),
            ),
            Expanded(
              child: switch (_mode) {
                SearchMode.find => _FindResults(entries: entries, query: q),
                SearchMode.ask => _AskResults(
                  entries: entries,
                  question: _asked,
                ),
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Two text tabs; the active one is bright, the other is ash.
class _ModeSwitch extends StatelessWidget {
  const _ModeSwitch({required this.mode, required this.onChanged});

  final SearchMode mode;
  final ValueChanged<SearchMode> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget tab(SearchMode m, String label) => Semantics(
      selected: mode == m,
      button: true,
      child: GestureDetector(
        onTap: () => onChanged(m),
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.only(right: AppSpace.xl),
          child: AnimatedDefaultTextStyle(
            duration: AppMotion.fast,
            style: AppType.screen.copyWith(
              color: mode == m ? AppColors.paper : AppColors.ash,
            ),
            child: Text(label),
          ),
        ),
      ),
    );
    return Row(
      children: [tab(SearchMode.find, 'Find'), tab(SearchMode.ask, 'Ask')],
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
      return const EmptyState(
        icon: AppIcons.magnifyingGlassLight,
        title: 'Search everything you saved',
        body: 'Titles, text, notes, links and file names are searched.',
      );
    }
    final found = findItems(entries, query);
    if (found.isEmpty) {
      return EmptyState(
        icon: AppIcons.magnifyingGlassLight,
        title: 'No matches',
        body: 'Nothing contains “$query”. Try fewer or shorter words.',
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
              found.length == 1 ? '1 item' : '${found.length} items',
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
      return const EmptyState(
        icon: AppIcons.chatCircleTextLight,
        title: 'Ask your archive',
        body:
            'For example: “what did I save about auctions?” '
            'You get the passages from your items that answer it best.',
      );
    }
    final passages = passagesFor(entries, question);
    if (passages.isEmpty) {
      return EmptyState(
        icon: AppIcons.chatCircleTextLight,
        title: 'Nothing in the archive covers this',
        body: 'No saved item mentions the words of “$question”.',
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
        Text(
          'Passages that match best. Written answers with citations '
          'will appear here once AI search is set up.',
          style: AppType.meta,
        ),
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
