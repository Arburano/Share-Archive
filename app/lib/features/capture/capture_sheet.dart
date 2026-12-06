import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/tokens.dart';
import '../../vault/vault.dart';
import 'capture_composer.dart';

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
            Text('Save to archive', style: AppType.screen),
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
      content: Text(switch (result) {
        Created() => 'Saved',
        Duplicate() => 'Already saved',
      }),
      action: SnackBarAction(
        label: 'Open',
        onPressed: () => context.push('/item/$id'),
      ),
    ),
  );
}
