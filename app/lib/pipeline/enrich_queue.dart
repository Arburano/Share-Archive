import '../vault/item.dart';
import '../vault/vault.dart';
import 'enrich.dart';
import 'step_queue.dart';

export 'step_queue.dart';

/// `enrich` for [StepQueue]: waits until the content is downloaded and
/// transcribed, skips private topics.
class EnrichRunner extends StepRunner {
  EnrichRunner(this.vault, this.enrich);

  final Vault vault;
  final EnrichStep enrich;

  @override
  String get step => 'enrich';

  @override
  bool get skipsPrivate => true;

  @override
  StepPlan plan(ItemEntry entry) => switch (EnrichStep.readiness(entry)) {
    EnrichReadiness.ready => const RunStep(),
    EnrichReadiness.noSpeech => const SkipStep(noSpeech),
    _ => const WaitStep(),
  };

  /// `errors.enrich` of silent videos (music, sounds) with no description;
  /// the Summarize button still runs them on request.
  static const noSpeech = 'No speech or text to summarize';

  @override
  Future<void> run(ItemEntry entry) async {
    final ai = await enrich.run(entry);
    await vault.setStep(entry.item.id, 'enrich', 'done', changes: {'ai': ai});
  }
}

/// The `enrich` queue (see [StepQueue]).
class EnrichQueue extends StepQueue {
  EnrichQueue({
    required super.vault,
    required EnrichStep step,
    super.onItemDone,
    super.retries,
    super.clock,
  }) : super(runner: EnrichRunner(vault, step));

  static const retryDelays = StepQueue.retryDelays;

  static String retryKey(String id) => StepQueue.retryKey('enrich', id);
}
