import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_app/marketplace/marketplace_action_menu.dart';

void main() {
  testWidgets('shows primary actions in order and reads the visible choices', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    const channel = MethodChannel('pipebuyer/menu_speech');
    final calls = <MethodCall>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    final scaffold = GlobalKey<ScaffoldState>();
    String? selected;
    MarketplaceMenuAction action(String label) => MarketplaceMenuAction(
      label: label,
      icon: Icons.storefront,
      selected: false,
      onTap: () => selected = label,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          key: scaffold,
          drawer: MarketplaceActionMenu(
            primaryActions: [
              action('Browse'),
              action('Sell'),
              action('List a Service'),
            ],
            gridActions: [action('Ask for a Price')],
            moreActions: const [],
            footer: const [],
          ),
        ),
      ),
    );
    scaffold.currentState!.openDrawer();
    await tester.pumpAndSettle();

    final browse = find.text('Browse');
    final sell = find.text('Sell');
    final service = find.text('List a Service');
    expect(tester.getTopLeft(browse).dy, lessThan(tester.getTopLeft(sell).dy));
    expect(tester.getTopLeft(sell).dy, lessThan(tester.getTopLeft(service).dy));

    await tester.tap(find.text('Read menu'));
    await tester.tap(service);
    expect(calls.single.method, 'speak');
    expect(
      calls.single.arguments,
      'Browse. Sell. List a Service. Ask for a Price',
    );
    expect(selected, 'List a Service');

    await tester.tap(find.byTooltip('Close menu'));
    await tester.pumpAndSettle();
    expect(scaffold.currentState!.isDrawerOpen, isFalse);
    expect(calls.last.method, 'stop');
  });
}
