import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:share_archive/app.dart';

void main() {
  testWidgets('shows the empty inbox home screen', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: ShareArchiveApp()));
    await tester.pumpAndSettle();

    expect(find.text('Share Archive'), findsOneWidget);
    expect(
      find.text('Inbox is empty. Share something to get started.'),
      findsOneWidget,
    );
  });
}
