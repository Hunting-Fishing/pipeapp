import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_app/marketplace/marketplace_pipe_bands.dart';

void main() {
  test('resolvePipeBandPreset maps Alberta OCTG and API drill pipe band colors',
      () {
    expect(resolvePipeBandPreset(null), isNull);
    expect(resolvePipeBandPreset('No band / unknown'), isNull);

    final white = resolvePipeBandPreset('White band')!;
    expect(white.family, PipeBandFamily.white);
    expect(white.stripeCount, 1);
    expect(white.typicalWallLoss, contains('0%–12.5%'));

    final doubleWhite = resolvePipeBandPreset('Double white band')!;
    expect(doubleWhite.family, PipeBandFamily.white);
    expect(doubleWhite.stripeCount, 2);

    final yellow = resolvePipeBandPreset('Yellow band')!;
    expect(yellow.family, PipeBandFamily.yellow);
    expect(yellow.shortBadgeLabel, 'YELLOW BAND');

    final doubleYellow = resolvePipeBandPreset('2 yellow stripes - ERW')!;
    expect(doubleYellow.family, PipeBandFamily.yellow);
    expect(doubleYellow.stripeCount, 2);

    final blue = resolvePipeBandPreset('Blue band')!;
    expect(blue.family, PipeBandFamily.blue);
    expect(blue.typicalWallLoss, contains('16%–30%'));

    final green = resolvePipeBandPreset('Green band')!;
    expect(green.family, PipeBandFamily.green);
    expect(green.typicalWallLoss, contains('31%–50%'));

    final red = resolvePipeBandPreset('Red band / structural')!;
    expect(red.family, PipeBandFamily.red);
    expect(red.shortBadgeLabel, 'RED BAND');
    expect(red.typicalWallLoss, contains('>50%'));

    final custom = resolvePipeBandPreset('Pink operator coupling stencil')!;
    expect(custom.family, PipeBandFamily.custom);
  });

  test('matchesPipeBandFilter matches single and double stripe variants', () {
    expect(
      matchesPipeBandFilter(
        listingPipeBand: 'Double yellow band',
        filterPipeBand: 'Yellow band',
      ),
      isTrue,
    );
    expect(
      matchesPipeBandFilter(
        listingPipeBand: 'Red band / structural',
        filterPipeBand: 'Red band',
      ),
      isTrue,
    );
    expect(
      matchesPipeBandFilter(
        listingPipeBand: 'Blue band',
        filterPipeBand: 'Green band',
      ),
      isFalse,
    );
    expect(
      matchesPipeBandFilter(
        listingPipeBand: 'No band / unknown',
        filterPipeBand: 'White band',
      ),
      isFalse,
    );
  });

  test('isVerifiedOrCompletedPipeInspection distinguishes inspected tubulars',
      () {
    expect(
      isVerifiedOrCompletedPipeInspection(
        'EMI / UT / Drift inspected — report available',
      ),
      isTrue,
    );
    expect(
      compactPipeInspectionBadgeLabel(
        'EMI / UT / Drift inspected — report available',
      ),
      'EMI INSPECTED',
    );
    expect(
      isVerifiedOrCompletedPipeInspection('Yard inspected & color-banded'),
      isTrue,
    );
    expect(
      compactPipeInspectionBadgeLabel('Mill Test Report (MTR) available'),
      'MTR CERTIFIED',
    );
    expect(
      compactPipeInspectionBadgeLabel(
        'Third-party inspected — report available',
      ),
      'INSPECTED • CERT',
    );
    expect(
      compactPipeInspectionBadgeLabel(
        'Third-party inspected — no report available',
      ),
      'INSPECTED',
    );
    expect(
      isVerifiedOrCompletedPipeInspection('Not inspected / unknown'),
      isFalse,
    );
    expect(
      isVerifiedOrCompletedPipeInspection('Seller visual inspection only'),
      isFalse,
    );
    expect(
      isVerifiedOrCompletedPipeInspection(
        'Inspection / recertification required',
      ),
      isFalse,
    );
  });

  testWidgets(
      'PipeColorBandFormCard selects band colors, suggests matching condition, and renders legend',
      (tester) async {
    var selectedBand = 'No band / unknown';
    String? selectedCondition;
    final customController = TextEditingController();
    addTearDown(customController.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => SingleChildScrollView(
              child: Column(
                children: [
                  PipeColorBandFormCard(
                    selectedBand: selectedBand,
                    selectedCondition: selectedCondition,
                    availableConditions: const <String>[
                      'New / never used',
                      'Used — Premium class',
                      'Used — Class 2',
                      'Used — structural / farm use only',
                    ],
                    customBandController: customController,
                    onBandChanged: (next) =>
                        setState(() => selectedBand = next),
                    onApplySuggestedCondition: (cond) =>
                        setState(() => selectedCondition = cond),
                  ),
                  PipeInspectionAndBandDetailCard(
                    rawPipeBand: selectedBand,
                    inspectionStatus:
                        'EMI / UT / Drift inspected — report available',
                    inspectionDetails: 'Alberta yard tally report #AB-4412',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(
      find.byKey(const ValueKey('pipe-band-chip-Red band / structural')),
    );
    await tester.pumpAndSettle();

    expect(selectedBand, 'Red band / structural');
    expect(find.textContaining('RED BAND'), findsWidgets);
    expect(find.text('EMI INSPECTED'), findsOneWidget);
    expect(
      find.text('Match condition: Used — structural / farm use only'),
      findsOneWidget,
    );

    await tester.tap(
      find.text('Match condition: Used — structural / farm use only'),
    );
    await tester.pumpAndSettle();
    expect(selectedCondition, 'Used — structural / farm use only');
  });

  test('normalizeMarketplaceCategory splits legacy Pipe, Tubing & Materials cleanly',
      () {
    expect(
      normalizeMarketplaceCategory(
        'Pipe, Tubing & Materials',
        productType: 'Tubing',
      ),
      'Pipe & Tubing',
    );
    expect(
      normalizeMarketplaceCategory(
        'Pipe, Tubing & Materials',
        productType: 'Steel Plate',
      ),
      'Materials & Others',
    );
    expect(
      normalizeMarketplaceCategory(
        'Pipe, Tubing & Materials',
        productType: 'Fittings',
      ),
      'Materials & Others',
    );
    expect(
      isPipeOrTubularListing(
        category: 'Materials & Others',
        productType: 'Steel Plate',
      ),
      isFalse,
    );
    expect(
      isPipeOrTubularListing(
        category: 'Pipe & Tubing',
        productType: 'Casing',
      ),
      isTrue,
    );
  });

  test('resolvePipeColorCoordination coordinates White, Yellow, Blue, Green, Red tiers',
      () {
    final white = resolvePipeColorCoordination(
      category: 'Pipe & Tubing',
      productType: 'Tubing',
      rawPipeBand: '',
      condition: 'New surplus',
    )!;
    expect(white.preset.family, PipeBandFamily.white);
    expect(white.isExplicitPaintedBand, isFalse);

    final green = resolvePipeColorCoordination(
      category: 'Pipe & Tubing',
      productType: 'Tubing',
      rawPipeBand: 'No band / unknown',
      condition: 'Used — serviceable, class unknown',
    )!;
    expect(green.preset.family, PipeBandFamily.green);

    final red = resolvePipeColorCoordination(
      category: 'Pipe & Tubing',
      productType: 'Casing',
      rawPipeBand: 'Red band / structural',
      condition: 'New',
    )!;
    expect(red.preset.family, PipeBandFamily.red);
    expect(red.isExplicitPaintedBand, isTrue);

    expect(
      resolvePipeColorCoordination(
        category: 'Materials & Others',
        productType: 'Steel Plate',
        rawPipeBand: '',
        condition: 'New surplus',
      ),
      isNull,
    );
  });
}
