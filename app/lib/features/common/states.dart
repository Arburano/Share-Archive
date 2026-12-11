import 'package:material_ui/material_ui.dart';

import '../../core/design/tokens.dart';
import 'l10n.dart';
import '../../core/design/icons.dart';

/// Empty screen that tells what to do next.
class EmptyState extends StatelessWidget {
  const EmptyState({
    required this.icon,
    required this.title,
    required this.body,
    this.action,
    super.key,
  });

  final IconData icon;
  final String title;
  final String body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.xxxl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 40, color: AppColors.ash),
              const SizedBox(height: AppSpace.l),
              Text(title, style: AppType.headline),
              const SizedBox(height: AppSpace.s),
              Text(body, style: AppType.preview),
              if (action != null) ...[
                const SizedBox(height: AppSpace.xxl),
                action!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class ErrorState extends StatelessWidget {
  const ErrorState({required this.message, this.onRetry, super.key});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => EmptyState(
    icon: AppIcons.warningCircleLight,
    title: context.l10n.somethingWentWrong,
    body: message,
    action: onRetry == null
        ? null
        : OutlinedButton(
            onPressed: onRetry,
            child: Text(context.l10n.tryAgain),
          ),
  );
}

class LoadingState extends StatelessWidget {
  const LoadingState({super.key});

  @override
  Widget build(BuildContext context) => const Center(
    child: SizedBox(width: 120, child: LinearProgressIndicator(minHeight: 2)),
  );
}
