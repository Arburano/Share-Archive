import 'package:material_ui/material_ui.dart';

import '../../core/dates.dart';
import '../../providers/llm.dart';
import '../common/l10n.dart';

/// What to tell the user when an AI request fails.
String aiErrorText(BuildContext context, Object error) {
  final l10n = context.l10n;
  return switch (error) {
    MissingKey() => l10n.aiNeedsKey,
    InvalidKey() => l10n.aiKeyRejected,
    QuotaExceeded(:final retryAt) => l10n.aiQuota(timeLabel(retryAt.toLocal())),
    NetworkError() => l10n.aiOffline,
    ProviderError(:final message) => l10n.aiFailed(message),
    _ => l10n.aiFailed('$error'),
  };
}
