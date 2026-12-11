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
import '../research/fact_check_view.dart';
import '../research/research_view.dart';
import '../common/pipeline.dart';
import '../news/news_state.dart';
import 'local_search.dart';
import '../../core/design/icons.dart';

enum SearchMode { find, ask, research, factCheck }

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

  /// Item picked for a fact check; replaces the typed claim.
  ItemEntry? _picked;

  @override
  void initState() {
    super.initState();
    _query.addListener(() => setState(() {}));
    // A request sent before this tab was first built.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final r = ref.read(searchRequestProvider);
      if (r != null && mounted) _apply(r);
    });
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _submit(String text) {
    FocusScope.of(context).unfocus();
    setState(() {
      _asked = text;
      _picked = null;
    });
  }

  Future<void> _pick(List<ItemEntry> entries) async {
    final picked = await pickItemToCheck(
      context,
      entries,
      ref.read(privateTopicIdsProvider),
    );
    if (picked != null) {
      setState(() {
        _picked = picked;
        _asked = '';
      });
    }
  }

  void _apply(SearchRequest r) {
    final mode = SearchMode.values.asNameMap()[r.mode] ?? SearchMode.find;
    _query.text = r.text;
    setState(() {
      _mode = mode;
      _asked = mode == SearchMode.find ? '' : r.text;
      _picked = null;
    });
    ref.read(searchRequestProvider.notifier).clear();
  }

  @override
  Widget build(BuildContext context) {
    final entries = ref.watch(itemsProvider).value ?? const <ItemEntry>[];
    final q = _query.text.trim();
    ref.listen(searchRequestProvider, (_, r) {
      if (r != null) _apply(r);
    });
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
                SearchMode.research =>
                  _asked.isEmpty
                      ? EmptyState(
                          icon: AppIcons.compassLight,
                          title: l10n.researchEmptyTitle,
                          body: l10n.researchEmptyBody,
                        )
                      : ResearchView(question: _asked, entries: entries),
                SearchMode.factCheck => _FactCheckPane(
                  claim: _asked,
                  picked: _picked,
                  onPick: () => _pick(entries),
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
                        _picked = null;
                      }),
                    ),
                    const SizedBox(height: AppSpace.s),
                    TextField(
                      controller: _query,
                      style: AppType.body,
                      textInputAction: _mode == SearchMode.find
                          ? TextInputAction.search
                          : TextInputAction.send,
                      onSubmitted: (v) => _submit(v.trim()),
                      decoration: InputDecoration(
                        hintText: switch (_mode) {
                          SearchMode.find => l10n.findHint,
                          SearchMode.ask => l10n.askHint,
                          SearchMode.research => l10n.researchHint,
                          SearchMode.factCheck => l10n.factCheckHint,
                        },
                        prefixIcon: Icon(
                          switch (_mode) {
                            SearchMode.find => AppIcons.magnifyingGlass,
                            SearchMode.ask => AppIcons.chatCircleText,
                            SearchMode.research => AppIcons.compass,
                            SearchMode.factCheck => AppIcons.sealCheck,
                          },
                          color: AppColors.ash,
                          size: 20,
                        ),
                        suffixIcon: _mode != SearchMode.find && q.isNotEmpty
                            ? IconButton(
                                tooltip: l10n.ask,
                                icon: const Icon(
                                  AppIcons.arrowUpFill,
                                  size: 20,
                                ),
                                color: AppColors.white,
                                onPressed: () => _submit(q),
                              )
                            : q.isEmpty
                            ? null
                            : IconButton(
                                tooltip: l10n.clear,
                                icon: const Icon(AppIcons.x, size: 18),
                                color: AppColors.ash,
                                onPressed: () {
                                  _query.clear();
                                  setState(() {
                                    _asked = '';
                                    _picked = null;
                                  });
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

/// Segmented toggle: Find | Ask | Research | Fact check. The active
/// segment is a graphite pill with bright text; it slides between segments.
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
    final segments = [
      (SearchMode.find, AppIcons.magnifyingGlass, l10n.find),
      (SearchMode.ask, AppIcons.sparkle, l10n.ask),
      (SearchMode.research, AppIcons.compass, l10n.research),
      (SearchMode.factCheck, AppIcons.sealCheck, l10n.factCheck),
    ];
    final index = segments.indexWhere((s) => s.$1 == mode);
    Widget segment(SearchMode m, IconData icon, String label) => Expanded(
      child: Semantics(
        selected: mode == m,
        button: true,
        label: label,
        excludeSemantics: true,
        child: GestureDetector(
          onTap: () => onChanged(m),
          behavior: HitTestBehavior.opaque,
          child: SizedBox(
            height: 40,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.xs),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      icon,
                      size: 16,
                      color: mode == m ? AppColors.white : AppColors.ash,
                    ),
                    const SizedBox(width: AppSpace.xs),
                    AnimatedDefaultTextStyle(
                      duration: duration,
                      style: AppType.label.copyWith(
                        fontSize: 13,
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
            alignment: Alignment(-1 + 2 * index / (segments.length - 1), 0),
            child: FractionallySizedBox(
              widthFactor: 1 / segments.length,
              child: Container(
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.graphite,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
            ),
          ),
          Row(children: [for (final s in segments) segment(s.$1, s.$2, s.$3)]),
        ],
      ),
    );
  }
}

/// Fact check of a typed claim or a picked item.
class _FactCheckPane extends StatelessWidget {
  const _FactCheckPane({
    required this.claim,
    required this.picked,
    required this.onPick,
  });

  final String claim;
  final ItemEntry? picked;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final pickButton = OutlinedButton.icon(
      onPressed: onPick,
      icon: const Icon(AppIcons.tray, size: 18),
      label: Text(l10n.pickFromArchive),
    );
    final e = picked;
    if (e == null && claim.isEmpty) {
      return ListView(
        children: [
          SizedBox(
            height: 360,
            child: EmptyState(
              icon: AppIcons.sealCheckLight,
              title: l10n.factCheckEmptyTitle,
              body: l10n.factCheckEmptyBody,
            ),
          ),
          Center(child: pickButton),
        ],
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.gutter,
        AppSpace.l,
        AppSpace.gutter,
        AppSpace.huge,
      ),
      children: [
        Text(
          e == null ? claim : (e.title ?? e.preview.split('\n').first),
          style: AppType.headline,
        ),
        const SizedBox(height: AppSpace.l),
        if (e == null)
          FactCheckRunner(text: claim)
        else
          FactCheckRunner(text: factCheckText(e), itemId: e.item.id),
        const SizedBox(height: AppSpace.xl),
        Align(alignment: Alignment.centerLeft, child: pickButton),
      ],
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
