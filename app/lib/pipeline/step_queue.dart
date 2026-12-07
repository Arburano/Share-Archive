import '../core/rate_limiter.dart';
import '../downloaders/video_downloader.dart';
import '../providers/llm.dart';
import '../vault/item.dart';
import '../vault/vault.dart';

/// Why a queue run ended.
sealed class QueueOutcome {
  const QueueOutcome(this.processed);

  /// Items whose step status changed in this run.
  final int processed;
}

/// Nothing left that can run now.
final class QueueDone extends QueueOutcome {
  const QueueDone(super.processed, {this.nextRetryAt});

  /// When the earliest waiting or failed item is due again.
  final DateTime? nextRetryAt;
}

/// Free-tier quota used up until [retryAt].
final class QueueWaitingQuota extends QueueOutcome {
  const QueueWaitingQuota(super.processed, this.retryAt);

  final DateTime retryAt;
}

/// No key for the provider in Settings.
final class QueueNeedsKey extends QueueOutcome {
  const QueueNeedsKey(super.processed);
}

/// The provider rejected the key.
final class QueueKeyRejected extends QueueOutcome {
  const QueueKeyRejected(super.processed, this.message);

  final String message;
}

/// Offline or the provider is down; retry later.
final class QueueOffline extends QueueOutcome {
  const QueueOffline(super.processed, this.message);

  final String message;
}

/// What to do with an item now.
sealed class StepPlan {
  const StepPlan();
}

/// Run the step.
final class RunStep extends StepPlan {
  const RunStep();
}

/// The step does not apply: mark it `skipped` (with an optional reason).
final class SkipStep extends StepPlan {
  const SkipStep([this.reason]);

  final String? reason;
}

/// Not yet (waiting for another step, for Wi-Fi…); look again [until].
final class WaitStep extends StepPlan {
  const WaitStep([this.until]);

  final DateTime? until;
}

/// One pipeline step for [StepQueue]. Writes its result through the vault
/// itself (setting the step `done`); errors are [ProviderError]s.
abstract class StepRunner {
  /// `fetch`, `transcribe`, `enrich`…
  String get step;

  /// Items of private topics are `skipped` (nothing goes to AI APIs).
  bool get skipsPrivate;

  /// Shows the step as `running` in `item.json` while it works (long steps).
  bool get marksRunning => false;

  /// Loads what [plan] needs (keys, settings) before a run.
  Future<void> prepare() async {}

  StepPlan plan(ItemEntry entry);

  Future<void> run(ItemEntry entry);
}

/// Runs one step over every item that waits for it, newest first.
///
/// State lives only in `item.json` (`status.<step>`, `errors.<step>`), so the
/// queue can be rebuilt from files at any time (AGENTS.md, invariant 1).
/// Failed items are retried automatically after [retryDelays]; the attempt
/// count is device-local scheduling state in [retries].
class StepQueue {
  StepQueue({
    required this.vault,
    required this.runner,
    this.onItemDone,
    this.onItemStart,
    CounterStore? retries,
    DateTime Function()? clock,
  }) : retries = retries ?? MemoryCounterStore(),
       _clock = clock ?? DateTime.now;

  final Vault vault;
  final StepRunner runner;
  final CounterStore retries;
  final DateTime Function() _clock;

  /// Called after each item is written, so the UI can refresh.
  final void Function(String id)? onItemDone;

  /// Called before a step starts working on an item.
  final void Function(String id)? onItemStart;

  /// Pause before automatic retry number 1, 2, …; after the last one the
  /// item stays `failed` until the user taps Retry.
  static const retryDelays = [
    Duration(minutes: 2),
    Duration(minutes: 10),
    Duration(hours: 1),
    Duration(hours: 6),
    Duration(hours: 24),
  ];

  static String retryKey(String step, String id) => 'retry.$step.$id';

  static const _waiting = {'pending', 'waiting_quota', 'running'};

  String get step => runner.step;

  Future<QueueOutcome> run() async {
    await runner.prepare();
    final localOnly = {
      for (final p in await vault.listProjects())
        if (p.localOnly) p.id,
    };
    final now = _clock().toUtc();
    DateTime? nextRetry;
    void noteRetry(DateTime at) {
      if (nextRetry == null || at.isBefore(nextRetry!)) nextRetry = at;
    }

    var processed = 0;
    for (final entry in await vault.listItems()) {
      final item = entry.item;
      final state = item.status[step] ?? 'pending';
      final private =
          runner.skipsPrivate && item.projectIds.any(localOnly.contains);

      if (state == 'failed') {
        final due = _retryDue(item.id, item.json);
        if (due == null) continue;
        if (now.isBefore(due)) {
          noteRetry(due);
          continue;
        }
      } else if (state == 'skipped') {
        // Skipped for a reason that may have gone (privacy, a missing key).
        if (private) continue;
      } else if (!_waiting.contains(state)) {
        continue;
      }

      if (private) {
        await vault.setStep(item.id, step, 'skipped');
        processed++;
        onItemDone?.call(item.id);
        continue;
      }
      switch (runner.plan(entry)) {
        case WaitStep(:final until):
          if (until != null) noteRetry(until);
          continue;
        case SkipStep(:final reason):
          if (state == 'skipped' && item.errors[step] == reason) continue;
          await vault.setStep(item.id, step, 'skipped', error: reason);
          processed++;
          onItemDone?.call(item.id);
          continue;
        case RunStep():
          break;
      }

      try {
        onItemStart?.call(item.id);
        if (runner.marksRunning && state != 'running') {
          await vault.setStep(item.id, step, 'running');
        }
        await runner.run(entry);
        retries.write(retryKey(step, item.id), 0);
      } on QuotaExceeded catch (e) {
        if (state != 'failed') {
          await vault.setStep(item.id, step, 'waiting_quota');
          onItemDone?.call(item.id);
        }
        return QueueWaitingQuota(processed, e.retryAt);
      } on MeteredNetwork {
        // Back to waiting until an unmetered network.
        await vault.setStep(item.id, step, 'pending');
        noteRetry(now.add(const Duration(minutes: 15)));
        onItemDone?.call(item.id);
        continue;
      } on MissingKey {
        if (runner.marksRunning) await vault.setStep(item.id, step, 'pending');
        return QueueNeedsKey(processed);
      } on InvalidKey catch (e) {
        if (runner.marksRunning) await vault.setStep(item.id, step, 'pending');
        return QueueKeyRejected(processed, e.message);
      } on NetworkError catch (e) {
        if (runner.marksRunning) await vault.setStep(item.id, step, 'pending');
        return QueueOffline(processed, e.message);
      } on Object catch (e) {
        // Blocked content, a broken page, an unsupported link, or a bug:
        // this item fails with a reason the user can see, the rest go on.
        final message = e is ProviderError ? e.message : '$e';
        final key = retryKey(step, item.id);
        final attempts = retries.read(key) + 1;
        retries.write(key, attempts);
        await vault.setStep(item.id, step, 'failed', error: message);
        if (attempts <= retryDelays.length) {
          noteRetry(now.add(retryDelays[attempts - 1]));
        }
      }
      processed++;
      onItemDone?.call(item.id);
    }
    return QueueDone(processed, nextRetryAt: nextRetry);
  }

  /// When a failed item may run again, or null when retries are used up.
  DateTime? _retryDue(String id, Map<String, Object?> json) {
    // Failures recorded before automatic retries count as one attempt.
    final attempts = retries.read(retryKey(step, id)).clamp(1, 1 << 20);
    if (attempts > retryDelays.length) return null;
    final stamp = (json['fields'] as Map?)?['status'] as String?;
    final failedAt = stamp == null ? null : DateTime.tryParse(stamp);
    if (failedAt == null) return _clock().toUtc();
    return failedAt.toUtc().add(retryDelays[attempts - 1]);
  }
}
