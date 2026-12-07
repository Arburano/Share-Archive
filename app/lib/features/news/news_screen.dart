import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/dates.dart';
import '../../core/design/icons.dart';
import '../../core/design/tokens.dart';
import '../../pipeline/digest.dart';
import '../../providers/feeds/feed_reader.dart';
import '../../vault/source.dart';
import '../../vault/vault.dart';
import '../common/day_feed.dart';
import '../common/l10n.dart';
import 'reader_screen.dart';
import '../common/providers.dart';
import '../common/states.dart';
import '../research/ai_error.dart';
import 'news_state.dart';
import 'sources_screen.dart';

/// News from the user's sources with an AI digest per period (like
/// ClawFeed): 4 hours, a day, a week, a month.
class NewsScreen extends ConsumerStatefulWidget {
  const NewsScreen({super.key});

  @override
  ConsumerState<NewsScreen> createState() => _NewsScreenState();
}

class _NewsScreenState extends ConsumerState<NewsScreen> {
  DigestPeriod _period = DigestPeriod.day;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => unawaited(ref.read(newsProvider.notifier).refreshIfStale()),
    );
  }

  Future<void> _digest() async {
    try {
      await ref
          .read(newsProvider.notifier)
          .makeDigest(_period, language: context.lang);
    } on Object catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(aiErrorText(context, e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final sourcesAsync = ref.watch(sourcesProvider);
    final newsAsync = ref.watch(newsProvider);
    if (sourcesAsync.isLoading && !sourcesAsync.hasValue ||
        newsAsync.isLoading && !newsAsync.hasValue) {
      return const Scaffold(body: SizedBox.shrink());
    }
    final sources = sourcesAsync.value ?? const <Source>[];
    final news = newsAsync.value ?? const NewsState();
    final names = {for (final s in sources) s.id: s};
    final now = DateTime.now().toUtc();
    final entries = news.within(_period, now);
    final digest = news.digests[_period];
    final failed = [
      for (final id in news.errors.keys)
        if (names[id]?.enabled ?? false) names[id]!.name,
    ];

    final header = SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.gutter,
          AppSpace.m,
          AppSpace.s,
          0,
        ),
        child: Row(
          children: [
            Expanded(child: Text(l10n.newsTitle, style: AppType.title)),
            IconButton(
              tooltip: l10n.refresh,
              onPressed: news.refreshing
                  ? null
                  : () => ref.read(newsProvider.notifier).refresh(),
              icon: news.refreshing
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(AppIcons.arrowsClockwise),
            ),
            IconButton(
              tooltip: l10n.sources,
              onPressed: () => context.push('/news/sources'),
              icon: const Icon(AppIcons.rss),
            ),
          ],
        ),
      ),
    );

    if (sources.isEmpty) {
      return Scaffold(
        body: SafeArea(
          child: CustomScrollView(
            slivers: [
              header,
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 300,
                  child: EmptyState(
                    icon: AppIcons.newspaperLight,
                    title: l10n.newsEmptyTitle,
                    body: l10n.newsEmptyBody,
                  ),
                ),
              ),
              const SliverToBoxAdapter(child: PresetSources()),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => ref.read(newsProvider.notifier).refresh(),
          child: CustomScrollView(
            slivers: [
              header,
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.gutter,
                    AppSpace.m,
                    AppSpace.gutter,
                    0,
                  ),
                  child: _PeriodChips(
                    value: _period,
                    onChanged: (p) => setState(() => _period = p),
                  ),
                ),
              ),
              if (news.fetchedAt != null || failed.isNotEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpace.gutter,
                      AppSpace.s,
                      AppSpace.gutter,
                      0,
                    ),
                    child: Text(
                      [
                        if (news.fetchedAt != null)
                          l10n.updatedAt(
                            _when(context, news.fetchedAt!.toLocal()),
                          ),
                        if (failed.isNotEmpty)
                          l10n.sourcesFailed(failed.join(', ')),
                      ].join(' · '),
                      style: AppType.meta,
                    ),
                  ),
                ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.gutter,
                    AppSpace.l,
                    AppSpace.gutter,
                    0,
                  ),
                  child: _DigestCard(
                    digest: digest,
                    entryCount: entries.length,
                    making: news.digesting == _period,
                    onMake: entries.isEmpty || news.digesting != null
                        ? null
                        : _digest,
                  ),
                ),
              ),
              if (entries.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpace.gutter),
                    child: Text(l10n.noEntriesInPeriod, style: AppType.preview),
                  ),
                )
              else
                ..._entrySlivers(entries, names),
              const SliverPadding(
                padding: EdgeInsets.only(bottom: AppSpace.huge),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _entrySlivers(
    List<FeedEntry> entries,
    Map<String, Source> sources,
  ) {
    final byDay = <DateTime, List<FeedEntry>>{};
    for (final e in entries) {
      byDay.putIfAbsent(dayOf(e.publishedAt!.toLocal()), () => []).add(e);
    }
    return [
      for (final MapEntry(key: day, value: list) in byDay.entries) ...[
        SliverToBoxAdapter(
          child: DayHeader(day: day, count: list.length),
        ),
        SliverList.separated(
          itemCount: list.length,
          separatorBuilder: (_, _) => const Divider(indent: 64),
          itemBuilder: (_, i) =>
              NewsRow(entry: list[i], source: sources[list[i].sourceId]),
        ),
      ],
    ];
  }

  static String _when(BuildContext context, DateTime local) {
    final time = timeLabel(local);
    return dayOf(local) == dayOf(DateTime.now())
        ? time
        : '${context.dateLabelOf(dayOf(local))}, $time';
  }
}

class _PeriodChips extends StatelessWidget {
  const _PeriodChips({required this.value, required this.onChanged});

  final DigestPeriod value;
  final ValueChanged<DigestPeriod> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final labels = {
      DigestPeriod.hours4: l10n.period4h,
      DigestPeriod.day: l10n.periodDay,
      DigestPeriod.week: l10n.periodWeek,
      DigestPeriod.month: l10n.periodMonth,
    };
    return Wrap(
      spacing: AppSpace.s,
      children: [
        for (final MapEntry(key: p, value: label) in labels.entries)
          ChoiceChip(
            label: Text(label),
            selected: p == value,
            showCheckmark: false,
            onSelected: (_) => onChanged(p),
            labelStyle: AppType.label.copyWith(
              fontSize: 14,
              color: p == value ? AppColors.black : AppColors.smoke,
            ),
            backgroundColor: AppColors.graphite,
            selectedColor: AppColors.paper,
            side: BorderSide.none,
            shape: const StadiumBorder(),
          ),
      ],
    );
  }
}

class _DigestCard extends StatelessWidget {
  const _DigestCard({
    required this.digest,
    required this.entryCount,
    required this.making,
    required this.onMake,
  });

  final Digest? digest;
  final int entryCount;
  final bool making;
  final VoidCallback? onMake;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final d = digest;
    return Container(
      padding: const EdgeInsets.all(AppSpace.l),
      decoration: BoxDecoration(
        color: AppColors.coal,
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(AppIcons.sparkle, size: 18, color: AppColors.paper),
              const SizedBox(width: AppSpace.s),
              Expanded(child: Text(l10n.digest, style: AppType.title)),
              if (d != null)
                Text(
                  l10n.digestMadeAt(timeLabel(d.generatedAt.toLocal())),
                  style: AppType.meta,
                ),
            ],
          ),
          const SizedBox(height: AppSpace.s),
          if (making)
            Row(
              children: [
                const SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: AppSpace.m),
                Text(l10n.digestMaking(entryCount), style: AppType.meta),
              ],
            )
          else if (d == null)
            Text(
              l10n.digestNote,
              style: AppType.meta.copyWith(color: AppColors.smoke),
            )
          else ...[
            if (d.headline.isNotEmpty)
              Text(d.headline, style: AppType.body.copyWith(fontSize: 16)),
            for (final s in d.sections) ...[
              const SizedBox(height: AppSpace.l),
              Text(
                s.title.toUpperCase(),
                style: AppType.meta.copyWith(
                  letterSpacing: 0.8,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppSpace.xs),
              for (final pt in s.points)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpace.s),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('•  ', style: AppType.body.copyWith(fontSize: 15)),
                      Expanded(
                        child: Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              pt.text,
                              style: AppType.body.copyWith(fontSize: 15),
                            ),
                            for (final r in pt.refs)
                              InkWell(
                                onTap: () => openReader(
                                  context,
                                  url: d.entryUrls[r - 1],
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 3,
                                    vertical: 2,
                                  ),
                                  child: Text('[$r]', style: AppType.meta),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ],
          if (!making) ...[
            const SizedBox(height: AppSpace.m),
            OutlinedButton.icon(
              onPressed: onMake,
              icon: const Icon(AppIcons.sparkle, size: 16),
              label: Text(d == null ? l10n.makeDigest : l10n.remakeDigest),
            ),
          ],
        ],
      ),
    );
  }
}

/// One news entry: tap opens it; Save adds it to the archive.
class NewsRow extends ConsumerStatefulWidget {
  const NewsRow({required this.entry, this.source, super.key});

  final FeedEntry entry;
  final Source? source;

  @override
  ConsumerState<NewsRow> createState() => _NewsRowState();
}

class _NewsRowState extends ConsumerState<NewsRow> {
  bool _saved = false;

  FeedEntry get e => widget.entry;

  Future<void> _save() async {
    final l10n = context.l10n;
    await ref
        .read(itemsProvider.notifier)
        .create(
          CaptureInput(
            text: [
              e.title,
              if (e.summary.isNotEmpty) e.summary,
              e.url,
            ].join('\n\n'),
            note: widget.source == null
                ? null
                : l10n.fromSource(widget.source!.name),
          ),
        );
    if (!mounted) return;
    setState(() => _saved = true);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(l10n.savedToArchive)));
  }

  void _research() {
    ref.read(searchRequestProvider.notifier).send('research', e.title);
    context.go('/search');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final source = widget.source;
    return InkWell(
      onTap: () => openReader(
        context,
        url: e.url,
        title: e.title,
        summary: e.summary,
        note: widget.source == null
            ? null
            : context.l10n.fromSource(widget.source!.name),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.gutter,
          AppSpace.m,
          AppSpace.xs,
          AppSpace.m,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(
                sourceTypeIcon(source?.type),
                size: 20,
                color: AppColors.ash,
              ),
            ),
            const SizedBox(width: AppSpace.l),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    e.title,
                    style: AppType.title.copyWith(fontSize: 16),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (e.summary.isNotEmpty && e.summary != e.title) ...[
                    const SizedBox(height: AppSpace.xs),
                    Text(
                      e.summary,
                      style: AppType.preview.copyWith(fontSize: 14),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const SizedBox(height: AppSpace.xs),
                  Text(
                    [
                      timeLabel(e.publishedAt!.toLocal()),
                      if (source != null) source.name,
                    ].join('  '),
                    style: AppType.meta,
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: l10n.saveToArchive,
              onPressed: _saved ? null : _save,
              icon: Icon(
                _saved ? AppIcons.checkCircleFill : AppIcons.trayArrowDown,
                size: 20,
                color: _saved ? AppColors.white : AppColors.ash,
              ),
            ),
            PopupMenuButton<void>(
              icon: const Icon(
                AppIcons.dotsThreeVertical,
                size: 20,
                color: AppColors.ash,
              ),
              itemBuilder: (_) => [
                PopupMenuItem(onTap: _research, child: Text(l10n.researchThis)),
                PopupMenuItem(
                  onTap: () => launchUrl(
                    Uri.parse(e.url),
                    mode: LaunchMode.externalApplication,
                  ),
                  child: Text(l10n.openLink),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
