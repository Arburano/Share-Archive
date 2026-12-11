import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/tokens.dart';
import '../../platform/share_bridge.dart';
import '../../vault/vault.dart';
import '../common/providers.dart';
import 'capture_composer.dart';
import '../../core/design/icons.dart';
import '../common/l10n.dart';

/// What another app shared, ready to save in one tap.
class ShareScreen extends ConsumerWidget {
  const ShareScreen({required this.payload, super.key});

  final SharePayload payload;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = payload.text ?? payload.subject;
    final files = [
      for (final f in payload.files)
        PendingFile(
          CaptureFile(path: f.path, name: f.name, mime: f.mime),
          f.size ?? 0,
        ),
    ];

    Future<void> close() async {
      await ref.read(shareBridgeProvider).finish();
      if (context.mounted) context.go('/inbox');
    }

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: context.l10n.cancel,
          icon: const Icon(AppIcons.x),
          onPressed: close,
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.gutter,
            AppSpace.s,
            AppSpace.gutter,
            AppSpace.gutter,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(context.l10n.saveToArchive, style: AppType.screen),
              const SizedBox(height: AppSpace.l),
              CaptureComposer(
                initialText: text,
                initialFiles: files,
                onSaved: (result) async {
                  final messenger = ScaffoldMessenger.of(context);
                  messenger.showSnackBar(
                    SnackBar(
                      duration: const Duration(milliseconds: 900),
                      content: Text(switch (result) {
                        Created() => context.l10n.saved,
                        Duplicate() => context.l10n.alreadySaved,
                      }),
                    ),
                  );
                  await Future<void>.delayed(const Duration(milliseconds: 500));
                  await close();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
