import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_archive/core/design/icons.dart';
import 'package:share_archive/core/design/theme.dart';
import 'package:share_archive/features/common/l10n.dart';
import 'package:share_archive/features/topics/moodboard.dart';
import 'package:share_archive/vault/board.dart';

void main() {
  testWidgets('dragging a tile on the canvas moves it into a group', (
    tester,
  ) async {
    var board = const Board(
      topicId: 't',
      groups: [BoardGroup(id: 'g', name: 'Stage', x: 0, y: 0)],
      tiles: {'i/v.mp4': TilePos(0, 600)},
    );
    final tile = MoodTile(
      key: 'i/v.mp4',
      itemId: 'i',
      createdAt: DateTime.utc(2026),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => BoardCanvas(
              board: board,
              tiles: [tile],
              onChanged: (b) => setState(() => board = b),
            ),
          ),
        ),
      ),
    );
    expect(find.text('Stage'), findsOneWidget);
    expect(board.groupAt(board.tiles['i/v.mp4']!), isNull);

    // Canvas scale is 0.55: move the tile up by ~500 canvas px.
    final from = tester.getCenter(
      find
          .ancestor(
            of: find.byIcon(AppIcons.playFill),
            matching: find.byType(Listener),
          )
          .first,
    );
    final gesture = await tester.startGesture(from);
    for (var i = 0; i < 10; i++) {
      await gesture.moveBy(const Offset(0, -28));
      await tester.pump();
    }
    await gesture.up();
    await tester.pump();
    final pos = board.tiles['i/v.mp4']!;
    expect(pos.y, lessThan(200), reason: 'moved to ${pos.x}, ${pos.y}');
    expect(board.groupAt(pos)?.name, 'Stage');
    expect(tester.takeException(), isNull);
  });
}
