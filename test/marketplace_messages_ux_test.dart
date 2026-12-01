import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_app/core/data/bounded_firestore_query.dart';
import 'package:pipe_app/marketplace/marketplace_adaptive_layout.dart';
import 'package:pipe_app/marketplace/marketplace_messages_page.dart';

void main() {
  group('marketplace conversation context', () {
    test('selects the other participant for buyers and sellers', () {
      const conversation = <String, dynamic>{
        'sellerUid': 'seller-1',
        'sellerName': 'Steel Supply Co.',
        'buyerDisplayName': 'Jordan Buyer',
        'requesterDisplayName': 'Fallback Buyer',
      };

      expect(
        marketplaceConversationParticipantName(conversation, 'seller-1'),
        'Jordan Buyer',
      );
      expect(
        marketplaceConversationParticipantName(conversation, 'buyer-1'),
        'Steel Supply Co.',
      );
      expect(
        marketplaceConversationParticipantName(
          const <String, dynamic>{'sellerUid': 'seller-1'},
          'buyer-1',
        ),
        'Marketplace seller',
      );
    });

    testWidgets('formats current-day and older timestamps compactly', (
      tester,
    ) async {
      final now = DateTime(2026, 11, 23, 14, 30);

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Column(
              children: [
                Text(
                  marketplaceMessageTimestamp(
                    context,
                    DateTime(2026, 11, 23, 9, 5),
                    now: now,
                  ),
                  key: const Key('today'),
                ),
                Text(
                  marketplaceMessageTimestamp(
                    context,
                    DateTime(2026, 11, 22, 18, 15),
                    now: now,
                    includeTimeOnOlderDays: false,
                  ),
                  key: const Key('older'),
                ),
              ],
            ),
          ),
        ),
      );

      expect(
          tester.widget<Text>(find.byKey(const Key('today'))).data, '9:05 AM');
      final older = tester.widget<Text>(find.byKey(const Key('older'))).data!;
      expect(older, contains('2026'));
      expect(older, isNot(contains('6:15')));
    });
  });

  testWidgets(
      'conversation tile keeps participant, listing, and unread context', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MarketplaceConversationTile(
            participantName: 'Jordan Buyer',
            listingTitle: '24-inch carbon steel pipe',
            lastMessage: 'Can we schedule pickup Friday?',
            timestamp: '2:15 PM',
            unread: 3,
            avatar: const CircleAvatar(child: Text('J')),
            onTap: () {},
          ),
        ),
      ),
    );

    expect(find.text('Jordan Buyer'), findsOneWidget);
    expect(find.text('24-inch carbon steel pipe'), findsOneWidget);
    expect(find.text('Can we schedule pickup Friday?'), findsOneWidget);
    expect(find.text('2:15 PM'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
  });

  testWidgets('report and block have visible phone-sized buttons', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var wasReported = false;
    var blocked = false;
    var busy = false;
    late StateSetter setActions;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(1.4),
            ),
            child: Scaffold(
              body: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: StatefulBuilder(
                  builder: (context, setState) {
                    setActions = setState;
                    return MarketplaceConversationSafetyActions(
                      blockedByViewer: blocked,
                      onReport: () => wasReported = true,
                      onToggleBlock: busy
                          ? null
                          : () => setState(() => blocked = !blocked),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );

    final report = find.widgetWithText(FilledButton, 'Report chat');
    final block = find.widgetWithText(FilledButton, 'Block member');
    expect(tester.getSize(report).height, greaterThanOrEqualTo(48));
    expect(tester.getSize(block).height, greaterThanOrEqualTo(48));
    await tester.tap(report);
    await tester.tap(block);
    await tester.pumpAndSettle();
    expect(wasReported, isTrue);
    expect(blocked, isTrue);

    final unblock = find.widgetWithText(FilledButton, 'Unblock member');
    setActions(() => busy = true);
    await tester.pump();
    expect(tester.widget<FilledButton>(unblock).onPressed, isNull);
    setActions(() => busy = false);
    await tester.pump();
    await tester.tap(unblock);
    await tester.pumpAndSettle();
    expect(blocked, isFalse);
    expect(find.byIcon(Icons.block_outlined), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('landscape chat keeps the message history and composer usable', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(680, 340);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var blockTapped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: AppBar(title: const Text('Messages')),
          body: MarketplaceScrollableHeaderLayout(
            hideHeaderWhenTyping: true,
            header: Column(
              children: [
                const SizedBox(height: 180, child: Text('Listing and offer')),
                MarketplaceConversationSafetyActions(
                  blockedByViewer: false,
                  onReport: () {},
                  onToggleBlock: () => blockTapped = true,
                ),
              ],
            ),
            body: const ColoredBox(
              key: Key('message-history'),
              color: Colors.white,
            ),
            footer: const SizedBox(
              height: 80,
              child:
                  TextField(decoration: InputDecoration(hintText: 'Message')),
            ),
          ),
        ),
      ),
    );

    final timeline = find.byKey(const Key('message-history'));
    final composer = find.byType(TextField);
    expect(tester.getSize(timeline).height, greaterThan(40));
    expect(composer.hitTestable(), findsOneWidget);
    await tester.drag(
        find.byType(SingleChildScrollView), const Offset(0, -150));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Block member'));
    expect(blockTapped, isTrue);
    expect(composer.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('chat bubbles adapt their maximum width to the viewport', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(size: Size(400, 600)),
          child: Scaffold(
            body: MarketplaceChatBubble(
              text: 'The delivery window works for me.',
              isMine: true,
              hiddenByModeration: false,
              timestamp: '10:12 AM',
            ),
          ),
        ),
      ),
    );

    expect(find.text('The delivery window works for me.'), findsOneWidget);
    expect(find.text('10:12 AM'), findsOneWidget);
    final narrowBubble = tester.widget<Container>(
      find
          .ancestor(
            of: find.text('The delivery window works for me.'),
            matching: find.byType(Container),
          )
          .first,
    );
    expect(narrowBubble.constraints?.maxWidth, closeTo(312, 0.01));

    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(size: Size(1000, 700)),
          child: Scaffold(
            body: MarketplaceChatBubble(
              text: 'The delivery window works for me.',
              isMine: true,
              hiddenByModeration: false,
              timestamp: '10:12 AM',
            ),
          ),
        ),
      ),
    );

    final wideBubble = tester.widget<Container>(
      find
          .ancestor(
            of: find.text('The delivery window works for me.'),
            matching: find.byType(Container),
          )
          .first,
    );
    expect(wideBubble.constraints?.maxWidth, 520);
  });

  test('retrying the conversation timeline replaces the failed subscription',
      () {
    final source = File(
      'lib/marketplace/marketplace_messages_page.dart',
    ).readAsStringSync();
    final timeline = source.substring(
      source.indexOf('class _MarketplaceMessageTimelineState'),
      source.indexOf('class MarketplaceChatPage'),
    );

    expect(timeline, contains('onRetry: () => setState(_listenToMessages)'));
    expect(
      timeline,
      contains(
          '_messagesStream = _messageQuery.limit(_messageLimit).snapshots()'),
    );
    expect(
      timeline,
      contains('snapshot.connectionState != ConnectionState.waiting'),
    );
  });

  test('messaging history and composer retain bounded safety guards', () {
    expect(maximumActivityHistoryLimit, 500);

    final source = File(
      'lib/marketplace/marketplace_messages_page.dart',
    ).readAsStringSync();
    expect(source, contains("const Text('Unread')"));
    expect(source, contains("child: const Text('Load earlier')"));
    expect(
      source,
      contains(
        'if (_sending || _uploading || _blockedByMe || _blockedMe) return;',
      ),
    );
    expect(source, contains('ValueListenableBuilder<TextEditingValue>'));
    expect(source, contains('maxLength: 4000'));
    expect(source, contains('participantUid: buyerUid'));
    expect(
      source,
      contains("offer['buyerDisplayName'] ?? 'Marketplace buyer'"),
    );
  });
}
