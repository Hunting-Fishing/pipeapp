import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_app/marketplace/marketplace_grid_density.dart';

void main() {
  group('MarketplaceGridDensityBar', () {
    test('mobile modes retain their columns with sparse result pages', () {
      expect(MarketplaceGridDensityBar.mobileColumns(362, 16, 0), 2);
      expect(MarketplaceGridDensityBar.mobileColumns(362, 32, 0), 1);
      expect(MarketplaceGridDensityBar.mobileColumns(292, 16, 2), 2);
      expect(MarketplaceGridDensityBar.mobileColumns(292, 16, 4), 4);
      expect(MarketplaceGridDensityBar.paddedItemCount(1, 2), 2);
      expect(MarketplaceGridDensityBar.paddedItemCount(2, 4), 4);
      expect(MarketplaceGridDensityBar.paddedItemCount(4, 4), 4);
      expect(MarketplaceGridDensityBar.paddedItemCount(5, 4), 8);
      expect(MarketplaceGridDensityBar.paddedItemCount(0, 4), 0);
    });

    testWidgets('4 across can be picked on a narrow phone', (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 680));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      var selected = 0;
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: StatefulBuilder(
        builder: (_, setState) => MarketplaceGridDensityBar(
          mobileBrowse: true,
          selectedColumns: selected,
          onChanged: (value) => setState(() => selected = value),
        ),
      ))));
      await tester.tap(find.text('4 across'));
      await tester.pumpAndSettle();
      expect(selected, 4);
      expect(tester.takeException(), isNull);
    });

    test('resolves compact, medium, expanded, and wide automatic layouts', () {
      expect(MarketplaceGridDensityBar.resolveColumns(1400, 0), 4);
      expect(MarketplaceGridDensityBar.resolveColumns(1200, 0), 4);
      expect(MarketplaceGridDensityBar.resolveColumns(1199, 0), 3);
      expect(MarketplaceGridDensityBar.resolveColumns(900, 0), 3);
      expect(MarketplaceGridDensityBar.resolveColumns(899, 0), 2);
      expect(MarketplaceGridDensityBar.resolveColumns(600, 0), 2);
      expect(MarketplaceGridDensityBar.resolveColumns(599, 0), 1);
      expect(MarketplaceGridDensityBar.resolveColumns(390, 0), 1);
    });

    test('clamps explicit preferences to readable card widths', () {
      expect(MarketplaceGridDensityBar.resolveColumns(1400, 1), 1);
      expect(MarketplaceGridDensityBar.resolveColumns(1400, 2), 2);
      expect(MarketplaceGridDensityBar.resolveColumns(1400, 3), 3);
      expect(MarketplaceGridDensityBar.resolveColumns(1400, 4), 4);
      expect(MarketplaceGridDensityBar.resolveColumns(1000, 4), 3);
      expect(MarketplaceGridDensityBar.resolveColumns(700, 4), 2);
      expect(MarketplaceGridDensityBar.resolveColumns(390, 4), 1);
    });

    test('fails safely for invalid available widths', () {
      expect(MarketplaceGridDensityBar.resolveColumns(0, 4), 1);
      expect(MarketplaceGridDensityBar.resolveColumns(-100, 4), 1);
      expect(MarketplaceGridDensityBar.resolveColumns(double.nan, 4), 1);
      expect(MarketplaceGridDensityBar.resolveColumns(double.infinity, 4), 1);
    });

    testWidgets('exposes accessible density labels and selection state',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      var selected = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => MarketplaceGridDensityBar(
                selectedColumns: selected,
                onChanged: (value) => setState(() => selected = value),
              ),
            ),
          ),
        ),
      );

      final grid = find.byType(MarketplaceGridDensityBar);
      final semanticsWidgets = find.descendant(
        of: grid,
        matching: find.byType(Semantics),
      );

      Semantics option(String label) => tester
          .widgetList<Semantics>(semanticsWidgets)
          .singleWhere((widget) => widget.properties.label == label);

      expect(option('Automatic responsive grid density').properties.button,
          isTrue);
      expect(option('Automatic responsive grid density').properties.selected,
          isTrue);
      expect(option('1 column').properties.button, isTrue);
      expect(option('2 columns').properties.button, isTrue);
      expect(option('3 columns').properties.button, isTrue);
      expect(option('4 columns').properties.button, isTrue);

      await tester.tap(find.byTooltip('2 columns'));
      await tester.pumpAndSettle();

      expect(option('Automatic responsive grid density').properties.selected,
          isFalse);
      expect(option('2 columns').properties.selected, isTrue);
    });
  });
}
