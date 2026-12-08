import 'package:pipe_app/marketplace/pipebuyer_site_footer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_app/marketplace/marketplace_mobile_home.dart';

void main() {
  testWidgets('mobile Home footer uses reachable partner and deals tiles',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 680));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final destinations = <String>[];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: PipeBuyerSiteFooter(
            mobileGrid: true,
            onOpenPartnerWithUs: () => destinations.add('partner'),
            onOpenPartnerShowcase: () => destinations.add('deals'),
          ),
        ),
      ),
    ));
    for (final label in ['Partner With Us', 'View Oilfield Deals']) {
      final tile = find.widgetWithText(MobileHomeTile, label).first;
      await tester.ensureVisible(tile);
      await tester.tap(tile);
      await tester.pumpAndSettle();
    }
    expect(destinations, ['partner', 'deals']);
    expect(tester.takeException(), isNull);
  });

  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('mobile home fits and routes on $platform at $scale text',
          (tester) async {
        await tester.binding.setSurfaceSize(const Size(320, 680));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final actions = <String>[];
        await tester.pumpWidget(MaterialApp(
          theme: ThemeData(platform: platform),
          builder: (_, child) => MediaQuery(
            data: MediaQueryData(
                size: const Size(320, 680),
                textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: Scaffold(
            body: SingleChildScrollView(
              child: MarketplaceMobileHome(
                marketplaceEnabled: true,
                dispatchEnabled: true,
                onBrowse: () => actions.add('browse'),
                onList: () => actions.add('sell'),
                onDispatch: () => actions.add('dispatch'),
                onCategory: actions.add,
              ),
            ),
          ),
        ));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
            find.byWidgetPredicate((widget) =>
                widget is Scrollable &&
                widget.restorationId != "editable" &&
                (widget.axisDirection == AxisDirection.left ||
                    widget.axisDirection == AxisDirection.right)),
            findsNothing);

        for (final label in [
          'Browse Inventory',
          'Sell an Item',
          'Browse Now →',
          'Heavy Equipment',
          'Oil & Gas Equipment',
          'Dispatch',
        ]) {
          final action = find.text(label);
          await tester.ensureVisible(action);
          await tester.tap(action);
          await tester.pumpAndSettle();
        }
        expect(actions, [
          'browse',
          'sell',
          'Pipe, Tubing & Materials',
          'Heavy Equipment',
          'Oil & Gas Equipment',
          'dispatch',
        ]);
      });
    }
  }
}
