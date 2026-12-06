import '../core/rate_limiter.dart';
import '../providers/llm.dart';
import '../vault/vault.dart';
import 'enrich.dart';

/// Why a queue run ended.
sealed class QueueOutcome {
  const QueueOutcome(this.processed);

  /// Items whose `enrich` status changed in this run.
  final int processed;
}

/// Nothing left that can run now.
final class QueueDone extends QueueOutcome {
  const QueueDone(super.processed, {this.nextRetryAt});

  /// When the earliest failed item is due for an automatic retry.
  final DateTime? nextRetryAt;
}

/// Free-tier quota used up until [retryAt].
final class QueueWaitingQuota extends QueueOutcome {
  const QueueWaitingQuota(super.processed, this.retryAt);

  final DateTime retryAt;
}

/// No Gemini key in Settings.
final class QueueNeedsKey extends QueueOutcome {
  const QueueNeedsKey(super.processed);
}

/// Gemini rejected the key.
final class QueueKeyRejected extends QueueOutcome {
  const QueueKeyRejected(super.processed, this.message);

  final String message;
}

/// Offline or the provider is down; retry later.
final class QueueOffline extends QueueOutcome {
  const QueueOffline(super.processed, this.message);

  final String message;
}

/// Runs `enrich` over every item that waits for it, newest first.
///
/// State lives only in `item.json` (`status.enrich`, `errors.enrich`), so the
/// queue can be rebuilt from files at any time (AGENTS.md, invariant 1).
/// Failed items are retried automatically after [retryDelays]; the attempt
/// count is device-local scheduling state in [retries].
class EnrichQueue {
  EnrichQueue({
    required this.vault,
    required this.step,
    this.onItemDone,
    CounterStore? retries,
    DateTime Function()? clock,
  }) : retries = retries ?? MemoryCounterStore(),
       _clock = clock ?? DateTime.now;

  final Vault vault;
  final EnrichStep step;
  final CounterStore retries;
  final DateTime Function() _clock;

  /// Called after each item is written, so the UI can refresh.
  final void Function(String id)? onItemDone;

  /// Pause before automatic retry number 1, 2, …; after the last one the
  /// item stays `failed` until the user taps Retry.
  static const retryDelays = [
    Duration(minutes: 2),
    Duration(minutes: 10),
    Duration(hours: 1),
    Duration(hours: 6),
    Duration(hours: 24),
  ];

  static String retryKey(String id) => 'retry.enrich.$id';

  static const _waiting = {'pending', 'waiting_quota', 'running'};

  Future<QueueOutcome> run() async {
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
      final state = item.status['enrich'] ?? 'pending';
      final private = item.projectIds.any(localOnly.contains);

      if (state == 'failed') {
        final due = _retryDue(item.id, item.json);
        if (due == null) continue;
        if (now.isBefore(due)) {
          noteRetry(due);
          continue;
        }
      } else if (state == 'skipped') {
        // Skipped only for privacy: retry once the topic is no longer private.
        if (private) continue;
      } else if (!_waiting.contains(state)) {
        continue;
      }

      if (private) {
        await vault.setStep(item.id, 'enrich', 'skipped');
        processed++;
        onItemDone?.call(item.id);
        continue;
      }
      if (EnrichStep.readiness(entry) != EnrichReadiness.ready) continue;

      try {
        final ai = await step.run(entry);
        await vault.setStep(item.id, 'enrich', 'done', changes: {'ai': ai});
        retries.write(retryKey(item.id), 0);
      } on QuotaExceeded catch (e) {
        if (state != 'failed') {
          await vault.setStep(item.id, 'enrich', 'waiting_quota');
          onItemDone?.call(item.id);
        }
        return QueueWaitingQuota(processed, e.retryAt);
      } on MissingKey {
        return QueueNeedsKey(processed);
      } on InvalidKey catch (e) {
        return QueueKeyRejected(processed, e.message);
      } on NetworkError catch (e) {
        return QueueOffline(processed, e.message);
      } on ProviderError catch (e) {
        // ContentBlocked / BadResponse: this item fails, the rest go on.
        final attempts = retries.read(retryKey(item.id)) + 1;
        retries.write(retryKey(item.id), attempts);
        await vault.setStep(item.id, 'enrich', 'failed', error: e.message);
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
    final attempts = retries.read(retryKey(id)).clamp(1, 1 << 20);
    if (attempts > retryDelays.length) return null;
    final stamp = (json['fields'] as Map?)?['status'] as String?;
    final failedAt = stamp == null ? null : DateTime.tryParse(stamp);
    if (failedAt == null) return _clock().toUtc();
    return failedAt.toUtc().add(retryDelays[attempts - 1]);
  }
}
