import 'dart:async';
import 'dart:developer';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/rate_limiter.dart';
import '../../pipeline/enrich.dart';
import '../../pipeline/enrich_queue.dart';
import '../../providers/gemini/gemini_llm.dart';
import '../../pipeline/fact_check.dart';
import '../../pipeline/research.dart';
import '../../providers/feeds/feed_reader.dart';
import '../../providers/llm.dart';
import '../../providers/web/web_search.dart';
import '../../providers/secrets.dart';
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

/// Runs [EnrichQueue] while the app is open: on start, on resume, after a
/// save and after a key change. Background work (WorkManager) comes later.
class PipelineNotifier extends Notifier<PipelineStatus> {
  Timer? _retry;
  bool _busy = false;
  bool _again = false;

  static const offlineRetry = Duration(minutes: 2);

  @override
  PipelineStatus build() {
    ref
      ..onDispose(() => _retry?.cancel())
      ..listen(apiKeysProvider, (_, _) => kick())
      ..listen(geminiModelProvider, (_, _) => kick());
    return const PipelineIdle();
  }

  /// Starts a run, or queues one more if a run is in progress.
  Future<void> kick({bool force = false}) async {
    if (_busy) {
      _again = true;
      return;
    }
    _busy = true;
    _retry?.cancel();
    try {
      do {
        _again = false;
        await _runOnce(force: force);
      } while (_again);
    } finally {
      _busy = false;
    }
  }

  Future<void> _runOnce({required bool force}) async {
    final settings = await ref.read(settingsProvider.future);
    if (!settings.aiAuto && !force) {
      state = const PipelinePaused();
      return;
    }
    state = const PipelineRunning();
    final QueueOutcome outcome;
    try {
      final queue = EnrichQueue(
        vault: await ref.read(vaultProvider.future),
        step: EnrichStep(await ref.read(llmProvider.future)),
        onItemDone: (_) => unawaited(ref.read(itemsProvider.notifier).reload()),
        retries: await ref.read(counterStoreProvider.future),
      );
      outcome = await queue.run();
    } on Object catch (e, st) {
      // Unexpected (e.g. the archive folder became unreadable): log and stop;
      // the next kick retries.
      log('Pipeline run failed', error: e, stackTrace: st);
      if (ref.mounted) state = const PipelineIdle();
      return;
    }
    if (!ref.mounted) return;
    state = switch (outcome) {
      QueueDone() => const PipelineIdle(),
      QueueNeedsKey() => const PipelineNeedsKey(),
      QueueKeyRejected(:final message) => PipelineKeyRejected(message),
      QueueWaitingQuota(:final retryAt) => PipelineWaitingQuota(retryAt),
      QueueOffline() => const PipelineOffline(),
    };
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
      _retry = Timer(
        wait.isNegative ? Duration.zero : wait + const Duration(seconds: 1),
        () => unawaited(kick()),
      );
    }
    if (outcome.processed > 0) ref.invalidate(usageTodayProvider);
  }

  /// Sends a failed item back to the queue.
  Future<void> retry(String itemId) async {
    final vault = await ref.read(vaultProvider.future);
    (await ref.read(
      counterStoreProvider.future,
    )).write(EnrichQueue.retryKey(itemId), 0);
    await vault.setStep(itemId, 'enrich', 'pending');
    await ref.read(itemsProvider.notifier).reload();
    await kick(force: true);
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
