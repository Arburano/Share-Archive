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
  const QueueDone(super.processed);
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
class EnrichQueue {
  EnrichQueue({required this.vault, required this.step, this.onItemDone});

  final Vault vault;
  final EnrichStep step;

  /// Called after each item is written, so the UI can refresh.
  final void Function(String id)? onItemDone;

  static const _waiting = {'pending', 'waiting_quota', 'running'};

  Future<QueueOutcome> run() async {
    final localOnly = {
      for (final p in await vault.listProjects())
        if (p.localOnly) p.id,
    };
    var processed = 0;
    for (final entry in await vault.listItems()) {
      final item = entry.item;
      if (!_waiting.contains(item.status['enrich'] ?? 'pending')) continue;

      if (item.projectIds.any(localOnly.contains)) {
        await vault.setStep(item.id, 'enrich', 'skipped');
        processed++;
        onItemDone?.call(item.id);
        continue;
      }
      if (EnrichStep.readiness(entry) != EnrichReadiness.ready) continue;

      try {
        final ai = await step.run(entry);
        await vault.setStep(item.id, 'enrich', 'done', changes: {'ai': ai});
      } on QuotaExceeded catch (e) {
        await vault.setStep(item.id, 'enrich', 'waiting_quota');
        onItemDone?.call(item.id);
        return QueueWaitingQuota(processed, e.retryAt);
      } on MissingKey {
        return QueueNeedsKey(processed);
      } on InvalidKey catch (e) {
        return QueueKeyRejected(processed, e.message);
      } on NetworkError catch (e) {
        return QueueOffline(processed, e.message);
      } on ProviderError catch (e) {
        // ContentBlocked / BadResponse: this item fails, the rest go on.
        await vault.setStep(item.id, 'enrich', 'failed', error: e.message);
      }
      processed++;
      onItemDone?.call(item.id);
    }
    return QueueDone(processed);
  }
}
