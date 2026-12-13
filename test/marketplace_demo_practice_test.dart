import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_app/marketplace/marketplace_demo_conversation.dart';
import 'package:pipe_app/marketplace/marketplace_reporting.dart';

void main() {
  testWidgets('demo messaging and blocking work without a signed-in account', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showMarketplaceDemoConversation(context),
              child: const Text('Open demo'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open demo'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Can I see the tally?');
    await tester.tap(find.byTooltip('Send practice reply'));
    await tester.pumpAndSettle();
    expect(find.text('Can I see the tally?'), findsOneWidget);

    await tester.tap(find.byTooltip('Conversation options'));
    await tester.pumpAndSettle();
    expect(find.text('Report conversation'), findsOneWidget);
    await tester.tap(find.text('Block member'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Block member'));
    await tester.pumpAndSettle();
    expect(find.text('Member blocked. Replies are off.'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);

    await tester.tap(find.byTooltip('Conversation options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Unblock member'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Unblock member'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a practice report completes without Firebase or file uploads', (
    tester,
  ) async {
    bool? completed;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                completed = await showMarketplaceReportDialog(
                  context,
                  reportedUid: '',
                  targetType: 'listing',
                  practice: true,
                );
              },
              child: const Text('Open practice report'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open practice report'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Practice a report'), findsOneWidget);
    expect(find.text('Attach screenshots or photos (optional)'), findsNothing);
    await tester.tap(find.text('Duplicate listing'));
    await tester.pump();
    final details = find.byType(TextField);
    await tester.scrollUntilVisible(details, 260);
    await tester.enterText(details, 'A fictional duplicate for the demo.');
    await tester.tap(find.text('Submit practice report'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.text('Yes, submit practice report'));
    await tester.pumpAndSettle();

    expect(completed, isTrue);
    expect(find.text('Practice a report'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
