import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_archive/app.dart';
import 'package:share_archive/features/common/providers.dart';
import 'package:share_archive/vault/vault.dart';

/// Lets real file IO of the vault finish, then settles the frames.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 100; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump();
    if (find.byType(LinearProgressIndicator).evaluate().isEmpty) break;
  }
  await tester.pumpAndSettle();
}

void main() {
  late Directory root;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('app_test');
  });

  tearDown(() => root.delete(recursive: true));

  Widget app() => ProviderScope(
    overrides: [inboxDirProvider.overrideWith((ref) async => root)],
    child: const ShareArchiveApp(),
  );

  testWidgets('empty inbox invites to save a link', (tester) async {
    await tester.pumpWidget(app());
    await settle(tester);

    expect(find.text('Nothing saved yet'), findsOneWidget);
    expect(find.text('Inbox'), findsOneWidget);
    expect(find.text('Search'), findsOneWidget);
    expect(find.text('Topics'), findsOneWidget);
  });

  testWidgets('items saved today appear under Today', (tester) async {
    await tester.runAsync(() async {
      await Vault(root).createItem(
        const CaptureInput(text: 'Blind auction: bid without seeing the lot'),
      );
    });
    await tester.pumpWidget(app());
    await settle(tester);

    expect(find.text('Today'), findsOneWidget);
    expect(find.textContaining('Blind auction'), findsOneWidget);
  });

  testWidgets('paste button fills the capture field', (tester) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async => call.method == 'Clipboard.getData'
          ? <String, Object?>{'text': 'https://example.com/post'}
          : null,
    );
    await tester.pumpWidget(app());
    await settle(tester);

    await tester.tap(find.byTooltip('Save a link, text or file'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Paste'));
    await tester.pumpAndSettle();

    expect(find.text('https://example.com/post'), findsOneWidget);
  });
}
