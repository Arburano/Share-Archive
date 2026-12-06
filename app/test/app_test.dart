import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_archive/app.dart';
import 'package:share_archive/features/common/providers.dart';
import 'package:share_archive/features/settings/settings_state.dart';
import 'package:share_archive/providers/secrets.dart';
import 'package:shared_preferences/shared_preferences.dart';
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
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() => root.delete(recursive: true));

  Widget app() => ProviderScope(
    overrides: [
      inboxDirProvider.overrideWith((ref) async => root),
      secretStoreProvider.overrideWithValue(MemorySecretStore()),
    ],
    child: const ShareArchiveApp(),
  );

  testWidgets('empty inbox invites to save a link', (tester) async {
    await tester.pumpWidget(app());
    await settle(tester);

    expect(find.text('Nothing saved yet'), findsOneWidget);
    expect(find.text('Inbox'), findsWidgets);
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

  testWidgets('Ukrainian language setting translates the feed', (tester) async {
    SharedPreferences.setMockInitialValues({'settings.language': 'uk'});
    await tester.runAsync(() async {
      await Vault(root).createItem(const CaptureInput(text: 'Привіт'));
    });
    await tester.pumpWidget(app());
    await settle(tester);

    expect(find.text('Сьогодні'), findsOneWidget);
    expect(find.text('Вхідні'), findsWidgets);
    expect(find.text('Пошук'), findsOneWidget);
  });

  testWidgets('calendar narrows the feed to one day', (tester) async {
    await tester.runAsync(() async {
      final now = DateTime.now().toUtc();
      await Vault(
        root,
        clock: () => now.subtract(const Duration(days: 2)),
      ).createItem(const CaptureInput(text: 'older note'));
      await Vault(root).createItem(const CaptureInput(text: 'fresh note'));
    });
    await tester.pumpWidget(app());
    await settle(tester);
    expect(find.text('older note'), findsOneWidget);

    await tester.tap(find.byTooltip('Pick a date'));
    await tester.pumpAndSettle();
    final today = DateTime.now();
    await tester.tap(find.text('${today.day}').last);
    await tester.pumpAndSettle();

    expect(find.text('fresh note'), findsOneWidget);
    expect(find.text('older note'), findsNothing);

    await tester.tap(find.text('Show all days'));
    await tester.pumpAndSettle();
    expect(find.text('older note'), findsOneWidget);
  });

  testWidgets('search bar sits at the bottom with Find and Ask', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await settle(tester);
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();

    final field = tester.getCenter(find.byType(TextField));
    final ask = tester.getCenter(find.text('Ask'));
    final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
    expect(field.dy, greaterThan(screen.height / 2));
    expect(ask.dy, lessThan(field.dy));

    await tester.tap(find.text('Ask'));
    await tester.pumpAndSettle();
    expect(find.text('Ask your archive'), findsOneWidget);
  });
}
