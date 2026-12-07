import 'dart:async';
import 'dart:developer';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/rate_limiter.dart';
import '../../downloaders/instagram.dart';
import '../../downloaders/page_fetcher.dart';
import '../../downloaders/video_downloader.dart';
import '../../pipeline/enrich.dart';
import '../../pipeline/enrich_queue.dart';
import '../../pipeline/fact_check.dart';
import '../../pipeline/fetch.dart';
import '../../pipeline/research.dart';
import '../../pipeline/transcribe.dart';
import '../../providers/feeds/feed_reader.dart';
import '../../providers/gemini/gemini_llm.dart';
import '../../providers/groq/groq_transcriber.dart';
import '../../providers/llm.dart';
import '../../providers/secrets.dart';
import '../../providers/transcriber.dart';
import '../../providers/web/web_search.dart';
import '../../vault/item.dart';
import '../settings/settings_state.dart';
import 'providers.dart';

/// Device-local counters: daily request counts and retry attempts.
final counterStoreProvider = FutureProvider<CounterStore>(
  (ref) async => PrefsCounterStore(await ref.watch(sharedPrefsProvider.future)),
);

/// One limiter for the whole app, with daily counts kept across restarts.
final rateLimiterProvider = FutureProvider<RateLimiter>((ref) async {
  return RateLimiter({
    for (final m in GeminiModel.values) m.limiterKey: m.limit,
    'groq.whisper-large-v3-turbo': GroqTranscriber.limit,
    ...webSearchLimits,
    ...feedLimits,
  }, store: await ref.watch(counterStoreProvider.future));
});

final geminiModelProvider = FutureProvider<GeminiModel>(
  (ref) async =>
      GeminiModel.byId((await ref.watch(settingsProvider.future)).geminiModel),
);

final llmProvider = FutureProvider<Llm>((ref) async {
  final store = ref.watch(secretStoreProvider);
  return GeminiLlm(
    apiKey: () => store.read(ApiService.gemini),
    limiter: await ref.watch(rateLimiterProvider.future),
    gemini: await ref.watch(geminiModelProvider.future),
  );
});

/// What background AI processing is doing right now.
sealed class PipelineStatus {
  const PipelineStatus();
}

final class PipelineIdle extends PipelineStatus {
  const PipelineIdle();
}

final class PipelineRunning extends PipelineStatus {
  const PipelineRunning();
}

final class PipelinePaused extends PipelineStatus {
  const PipelinePaused();
}

final class PipelineNeedsKey extends PipelineStatus {
  const PipelineNeedsKey();
}

final class PipelineKeyRejected extends PipelineStatus {
  const PipelineKeyRejected(this.message);

  final String message;
}

final class PipelineWaitingQuota extends PipelineStatus {
  const PipelineWaitingQuota(this.until);

  final DateTime until;
}

final class PipelineOffline extends PipelineStatus {
  const PipelineOffline();
}

final pipelineProvider = NotifierProvider<PipelineNotifier, PipelineStatus>(
  PipelineNotifier.new,
);

/// Pages and articles, in Dart.
final pageFetcherProvider = Provider<PageFetcher>((ref) => PageFetcher());

/// yt-dlp: bundled in the Android app only.
final videoDownloaderProvider = Provider<VideoDownloader>(
  (ref) =>
      Platform.isAndroid ? AndroidVideoDownloader() : const NoVideoDownloader(),
);

final transcriberProvider = FutureProvider<Transcriber>((ref) async {
  final store = ref.watch(secretStoreProvider);
  return GroqTranscriber(
    apiKey: () => store.read(ApiService.groq),
    limiter: await ref.watch(rateLimiterProvider.future),
  );
});

/// Downloads land here (app cache) before the vault moves them into the
/// item folder.
final stagingDirProvider = FutureProvider<Directory>((ref) async {
  final tmp = await getTemporaryDirectory();
  return Directory(p.join(tmp.path, 'fetch'));
});

final videoModeProvider = FutureProvider<VideoMode>(
  (ref) async =>
      VideoMode.byName((await ref.watch(settingsProvider.future)).videoMode),
);

/// Download progress (0–100) per item id, while `fetch` or `transcribe`
/// downloads something.
final downloadProgressProvider =
    NotifierProvider<DownloadProgress, Map<String, double>>(
      DownloadProgress.new,
    );

class DownloadProgress extends Notifier<Map<String, double>> {
  @override
  Map<String, double> build() => const {};

  void set(String id, double percent) => state = {...state, id: percent};

  void clear(String id) {
    if (state.containsKey(id)) state = {...state}..remove(id);
  }
}

/// True while videos wait for Wi-Fi (Settings → Videos: Wi-Fi only).
final meteredProvider = NotifierProvider<MeteredNotifier, bool>(
  MeteredNotifier.new,
);

class MeteredNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void set({required bool metered}) => state = metered;
}

/// Runs the pipeline while the app is open: `fetch`, `transcribe` and
/// `enrich` each in its own lane, so a long video download does not hold
/// back summaries of other items. Lanes start on app start, on resume,
/// after a save and after a key or setting change; a finished download
/// wakes the lanes after it. Background work (WorkManager) comes later.
class PipelineNotifier extends Notifier<PipelineStatus> {
  final _busy = <String>{};
  final _again = <String>{};
  final _timers = <String, Timer>{};

  /// Items to download now even on mobile data.
  final _forced = <String>{};

  static const offlineRetry = Duration(minutes: 2);
  static const lanes = ['fetch', 'transcribe', 'enrich'];

  @override
  PipelineStatus build() {
    ref
      ..onDispose(() {
        for (final t in _timers.values) {
          t.cancel();
        }
      })
      ..listen(apiKeysProvider, (_, _) => kick())
      ..listen(geminiModelProvider, (_, _) => unawaited(_lane('enrich')))
      ..listen(videoModeProvider, (_, _) => unawaited(_lane('fetch')));
    return const PipelineIdle();
  }

  /// Starts every lane, or queues one more pass of a lane that is running.
  Future<void> kick({bool force = false}) async {
    await Future.wait([for (final l in lanes) _lane(l, force: force)]);
  }

  Future<void> _lane(String step, {bool force = false}) async {
    if (_busy.contains(step)) {
      _again.add(step);
      return;
    }
    _busy.add(step);
    _timers.remove(step)?.cancel();
    try {
      do {
        _again.remove(step);
        await _runOnce(step, force: force);
      } while (_again.contains(step) && ref.mounted);
    } finally {
      _busy.remove(step);
    }
  }

  Future<StepQueue> _queue(String step) async {
    final vault = await ref.read(vaultProvider.future);
    final retries = await ref.read(counterStoreProvider.future);
    final progress = ref.read(downloadProgressProvider.notifier);
    void reload() => unawaited(ref.read(itemsProvider.notifier).reload());
    void onProgress(String id, double pct) {
      if (ref.mounted) progress.set(id, pct);
    }

    void done(String id) {
      if (!ref.mounted) return;
      progress.clear(id);
      reload();
      // New content: the next steps may be able to run now.
      for (final next in lanes.skip(lanes.indexOf(step) + 1)) {
        unawaited(_lane(next));
      }
    }

    final StepRunner runner;
    switch (step) {
      case 'fetch':
        runner = FetchRunner(
          vault: vault,
          pages: ref.read(pageFetcherProvider),
          videos: ref.read(videoDownloaderProvider),
          staging: await ref.read(stagingDirProvider.future),
          videoMode: await ref.read(videoModeProvider.future),
          forced: Set.of(_forced),
          instagramCookies: await ref
              .read(cookieStoreProvider)
              .read(Account.instagram),
          onProgress: onProgress,
        );
      case 'transcribe':
        final store = ref.read(secretStoreProvider);
        runner = TranscribeRunner(
          vault: vault,
          transcriber: await ref.read(transcriberProvider.future),
          videos: ref.read(videoDownloaderProvider),
          staging: await ref.read(stagingDirProvider.future),
          hasKey: () async =>
              (await store.read(ApiService.groq))?.isNotEmpty ?? false,
          onProgress: onProgress,
        );
      default:
        runner = EnrichRunner(
          vault,
          EnrichStep(await ref.read(llmProvider.future)),
        );
    }
    return StepQueue(
      vault: vault,
      runner: runner,
      retries: retries,
      onItemStart: (_) => reload(),
      onItemDone: done,
    );
  }

  Future<void> _runOnce(String step, {required bool force}) async {
    final settings = await ref.read(settingsProvider.future);
    final ai = step != 'fetch';
    if (ai && !settings.aiAuto && !force) {
      if (step == 'enrich') state = const PipelinePaused();
      return;
    }
    if (step == 'enrich') state = const PipelineRunning();
    final QueueOutcome outcome;
    try {
      final queue = await _queue(step);
      outcome = await queue.run();
      final runner = queue.runner;
      if (runner is FetchRunner && ref.mounted) {
        ref.read(meteredProvider.notifier).set(metered: runner.metered);
      }
    } on Object catch (e, st) {
      // Unexpected (e.g. the archive folder became unreadable): log and stop;
      // the next kick retries.
      log('Pipeline $step run failed', error: e, stackTrace: st);
      if (!ref.mounted) return;
      if (step == 'enrich') state = const PipelineIdle();
      _timers[step]?.cancel();
      _timers[step] = Timer(offlineRetry, () => unawaited(_lane(step)));
      return;
    }
    if (!ref.mounted) return;
    if (step == 'enrich') {
      state = switch (outcome) {
        QueueDone() => const PipelineIdle(),
        QueueNeedsKey() => const PipelineNeedsKey(),
        QueueKeyRejected(:final message) => PipelineKeyRejected(message),
        QueueWaitingQuota(:final retryAt) => PipelineWaitingQuota(retryAt),
        QueueOffline() => const PipelineOffline(),
      };
      if (outcome.processed > 0) ref.invalidate(usageTodayProvider);
    }
    final wait = switch (outcome) {
      QueueWaitingQuota(:final retryAt) => retryAt.difference(
        DateTime.now().toUtc(),
      ),
      QueueOffline() => offlineRetry,
      QueueDone(:final nextRetryAt?) => nextRetryAt.difference(
        DateTime.now().toUtc(),
      ),
      _ => null,
    };
    if (wait != null) {
      _timers[step]?.cancel();
      _timers[step] = Timer(
        wait.isNegative ? Duration.zero : wait + const Duration(seconds: 1),
        () => unawaited(_lane(step)),
      );
    }
  }

  /// Sends a failed item back to the queue of [step].
  Future<void> retry(String itemId, {String step = 'enrich'}) async {
    final vault = await ref.read(vaultProvider.future);
    (await ref.read(
      counterStoreProvider.future,
    )).write(StepQueue.retryKey(step, itemId), 0);
    await vault.setStep(itemId, step, 'pending');
    await ref.read(itemsProvider.notifier).reload();
    await _lane(step, force: true);
  }

  /// Summarizes [itemId] now, whatever the automatic setting and queue
  /// say (also silent videos). Throws [ProviderError] for the UI.
  Future<void> summarize(String itemId) async {
    final vault = await ref.read(vaultProvider.future);
    final entry = await vault.readEntry(itemId);
    if (entry == null) return;
    final ai = await EnrichStep(await ref.read(llmProvider.future)).run(entry);
    await vault.setStep(itemId, 'enrich', 'done', changes: {'ai': ai});
    (await ref.read(
      counterStoreProvider.future,
    )).write(StepQueue.retryKey('enrich', itemId), 0);
    if (!ref.mounted) return;
    ref.invalidate(usageTodayProvider);
    await ref.read(itemsProvider.notifier).reload();
  }

  /// Downloads the video of [itemId] now, even on mobile data.
  Future<void> downloadNow(String itemId) async {
    _forced.add(itemId);
    await retry(itemId, step: 'fetch');
  }

  /// After signing in to Instagram: downloads again the Instagram items
  /// that failed or came back empty. Returns how many.
  Future<int> retryInstagram() async {
    final vault = await ref.read(vaultProvider.future);
    final counters = await ref.read(counterStoreProvider.future);
    final entries = ref.read(itemsProvider).value ?? const <ItemEntry>[];
    var n = 0;
    for (final e in entries) {
      final url = Uri.tryParse(e.item.url ?? '');
      if (url == null || !Instagram.isInstagram(url)) continue;
      final fetch = e.item.status['fetch'];
      final redo =
          fetch == 'failed' ||
          (fetch == 'done' || fetch == 'skipped') && FetchRunner.gotNothing(e);
      if (!redo) continue;
      counters.write(StepQueue.retryKey('fetch', e.item.id), 0);
      await vault.setStep(e.item.id, 'fetch', 'pending');
      n++;
    }
    if (n > 0) {
      await ref.read(itemsProvider.notifier).reload();
      await _lane('fetch', force: true);
    }
    return n;
  }
}

/// Gemini requests sent today with the current model.
final usageTodayProvider = FutureProvider<(int, int)>((ref) async {
  final limiter = await ref.watch(rateLimiterProvider.future);
  final model = await ref.watch(geminiModelProvider.future);
  return (limiter.usedToday(model.limiterKey), model.limit.perDay);
});

/// Free public search used by Research and Fact check.
final webSearchesProvider = FutureProvider<List<WebSearch>>((ref) async {
  final limiter = await ref.watch(rateLimiterProvider.future);
  return [
    WikipediaSearch(limiter: limiter),
    HackerNewsSearch(limiter: limiter),
    RedditSearch(limiter: limiter),
  ];
});

final researcherProvider = FutureProvider<Researcher>(
  (ref) async => Researcher(
    llm: await ref.watch(llmProvider.future),
    searches: await ref.watch(webSearchesProvider.future),
  ),
);

final factCheckerProvider = FutureProvider<FactChecker>(
  (ref) async => FactChecker(
    llm: await ref.watch(llmProvider.future),
    searches: await ref.watch(webSearchesProvider.future),
  ),
);

/// Ids of private topics: their items are never sent to AI.
final privateTopicIdsProvider = Provider<Set<String>>((ref) {
  final projects = ref.watch(projectsProvider).value ?? const [];
  return {
    for (final p in projects)
      if (p.localOnly) p.id,
  };
});
