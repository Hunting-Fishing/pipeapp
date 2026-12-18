import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_app/core/accessibility/pipe_accessibility_theme.dart';
import 'package:pipe_app/core/config/phase1_feature_flags.dart';
import 'package:pipe_app/core/design/pipe_buyer_theme.dart';
import 'package:pipe_app/marketplace/marketplace_location.dart';
import 'package:pipe_app/marketplace/oil_gas_marketplace.dart';

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 450));
}

MarketplaceListing _samplePipeListing() => const MarketplaceListing(
      documentId: 'pipe-octg-l80-550',
      title: '5-1/2" L80 BTC OCTG Casing — 420 Joints',
      category: 'Pipe, Tubing & Materials',
      productType: 'OCTG Casing',
      location: 'Midland, TX',
      price: '\$68.50 / joint',
      numericPrice: 68.50,
      priceBasis: 'Per joint',
      quantity: 420,
      condition: 'Inspected Used',
      icon: Icons.architecture_rounded,
      sellerUid: 'seller-permian-001',
      sellerName: 'Permian Tubular Supply LLC',
      sellerVerified: true,
      locationVisibility: LocationVisibility.hidden,
      description:
          'EMI & drift inspected 5-1/2" 20.0 lb/ft L80 BTC Range 3 casing stored on racks with full MTR package.',
      details: <String, dynamic>{
        'productType': 'OCTG Casing',
        'pipeSize': '5-1/2"',
        'pipeSchedule': '20.0 lb/ft',
        'pipeGrade': 'L-80',
        'pipeConnection': 'BTC (Buttress)',
        'pipeLengthRange': 'Range 3 (34–48 ft)',
        'pipeBand': 'Yellow Band',
        'inspectionStatus': 'EMI + Full-Length Drift Passed',
        'serialNumber': 'LOT-PB-2026-884',
      },
    );

void main() {
  testWidgets(
      'pushed iOS Listing Details page preserves all specs, overflow actions, and sticky CTAs',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final listing = _samplePipeListing();

    await tester.pumpWidget(
      MaterialApp(
        theme: PipeBuyerTheme.forPhone(PipeBuyerTheme.light()),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: FilledButton(
                onPressed: () => openMarketplaceListingDetails(
                  context,
                  listing,
                ),
                child: const Text('Open listing'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open listing'));
    await _settle(tester);

    expect(find.byType(MarketplaceListingDetailsPage), findsOneWidget);
    expect(find.text('Listing Details'), findsOneWidget);
    expect(find.text('Browse'), findsOneWidget);
    expect(find.byTooltip('Copy shareable listing link'), findsOneWidget);
    expect(find.byTooltip('Listing messages'), findsOneWidget);
    expect(find.byTooltip('More listing actions'), findsOneWidget);

    // Sticky CTA bar is pinned and immediately hit-testable without scrolling
    expect(find.text('Message seller').hitTestable(), findsOneWidget);
    expect(find.text('Make offer').hitTestable(), findsOneWidget);

    // Overflow menu houses Report listing without crowding primary purchase actions
    await tester.tap(find.byTooltip('More listing actions'));
    await _settle(tester);
    expect(find.text('Report listing'), findsOneWidget);
    expect(find.text('Copy shareable listing link'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await _settle(tester);

    // All structured pipe specs, description, seller, and privacy location card remain intact
    final detailsScrollable = find.byType(Scrollable).first;
    for (final expected in [
      '5-1/2" L80 BTC OCTG Casing — 420 Joints',
      '\$68.50 / joint',
      'Permian Tubular Supply LLC',
      'OCTG Casing',
      '20.0 lb/ft',
      'L-80',
      'BTC (Buttress)',
      'Range 3 (34–48 ft)',
      'Yellow Band',
      'EMI + Full-Length Drift Passed',
      'LOT-PB-2026-884',
      'Location hidden for site security',
      'Follow seller',
    ]) {
      await tester.scrollUntilVisible(
        find.textContaining(expected),
        180,
        scrollable: detailsScrollable,
      );
      expect(find.textContaining(expected), findsWidgets);
    }

    // Follow seller & alerts toggle work cleanly offline
    final followButton = find.text('Follow seller');
    await tester.ensureVisible(followButton);
    await _settle(tester);
    await tester.tap(followButton);
    await _settle(tester);
    expect(find.text('Following seller'), findsOneWidget);

    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Make Offer iOS bottom sheet explains missing requirements and updates live as Trucking Plan changes',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: PipeBuyerTheme.forPhone(PipeBuyerTheme.light()),
        home: MarketplaceListingDetailsPage(
          listing: _samplePipeListing(),
          featureFlagsOverride: Phase1FeatureFlags.safeDefaults,
        ),
      ),
    );
    await _settle(tester);

    await tester.tap(find.text('Make offer').first);
    await _settle(tester);

    expect(find.text('Make an offer'), findsOneWidget);
    expect(find.textContaining('Seller asks \$68.50 / joint'), findsOneWidget);
    expect(find.text('420 joints available'), findsOneWidget);

    // Explicit helper text explains why Submit offer is disabled before Trucking Plan is picked
    final helperFinder = find.byKey(const Key('make-offer-missing-requirement'));
    expect(helperFinder, findsOneWidget);
    expect(find.text('Select a trucking plan to submit'), findsOneWidget);

    // Quantity stepper updates requested quantity
    await tester.tap(find.byTooltip('Decrease quantity'));
    await _settle(tester);

    // Selecting Dispatch updates the helper text to prompt for delivery location
    final dispatchOption = find.text('Request quotes through Dispatch');
    await tester.ensureVisible(dispatchOption);
    await _settle(tester);
    await tester.tap(dispatchOption);
    await _settle(tester);
    expect(
      find.text('Select a delivery location for Dispatch to submit'),
      findsOneWidget,
    );

    // Selecting Buyer arranged trucking satisfies all requirements and clears the helper message
    final buyerArranged = find.text('I have trucking arranged');
    await tester.ensureVisible(buyerArranged);
    await _settle(tester);
    await tester.tap(buyerArranged);
    await _settle(tester);
    expect(helperFinder, findsNothing);

    await tester.tap(find.byTooltip('Close offer sheet'));
    await _settle(tester);
    expect(find.text('Make an offer'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Listing Details page remains accessible without overflow at 200% text on 320x568',
      (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: PipeAccessibilityTheme.apply(
          PipeBuyerTheme.forPhone(PipeBuyerTheme.light()),
        ),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: const TextScaler.linear(2),
          ),
          child: PipeAccessibilityRoot(
            child: child ?? const SizedBox.shrink(),
          ),
        ),
        home: MarketplaceListingDetailsPage(
          listing: _samplePipeListing(),
          featureFlagsOverride: Phase1FeatureFlags.safeDefaults,
        ),
      ),
    );
    await _settle(tester);

    expect(find.text('Listing Details'), findsOneWidget);
    expect(find.text('Message seller'), findsWidgets);
    expect(find.text('Make offer'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
