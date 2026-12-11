import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/tokens.dart';
import '../../vault/vault.dart';
import 'capture_composer.dart';
import '../common/l10n.dart';

/// Opens the "+" sheet: link field, Paste, Attach files.
Future<void> showCaptureSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpace.gutter,
        0,
        AppSpace.gutter,
        AppSpace.gutter + MediaQuery.viewInsetsOf(sheetContext).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(context.l10n.saveToArchive, style: AppType.screen),
            const SizedBox(height: AppSpace.l),
            CaptureComposer(
              autofocus: true,
              onSaved: (result) {
                Navigator.of(sheetContext).pop();
                showSaveResult(context, result);
              },
            ),
          ],
        ),
      ),
    ),
  );
}

/// "Saved" or "Already saved" with a way to open the item.
void showSaveResult(BuildContext context, CreateResult result) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  final id = result.item.id;
  messenger.showSnackBar(
    SnackBar(
      // A bar with an action stays until closed unless told otherwise.
      persist: false,
      duration: const Duration(seconds: 4),
      content: Text(switch (result) {
        Created() => context.l10n.saved,
        Duplicate() => context.l10n.alreadySaved,
      }),
      action: SnackBarAction(
        label: context.l10n.open,
        onPressed: () => context.push('/item/$id'),
      ),
    ),
  );
}
