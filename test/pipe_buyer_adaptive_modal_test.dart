import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_app/core/design/pipe_buyer_modern_cards.dart';

void main() {
  for (final width in [420.0, 1000.0]) {
    testWidgets('adaptive modal opens and returns a selection at $width px',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 900);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      String? selection;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                selection = await PipeBuyerAdaptiveModal.show<String>(
                  context: context,
                  title: 'Listing categories',
                  builder: (modalContext) => TextButton(
                    onPressed: () =>
                        Navigator.of(modalContext).pop('Pipe and tubing'),
                    child: const Text('Pipe and tubing'),
                  ),
                );
              },
              child: const Text('All categories'),
            ),
          ),
        ),
      ));

      await tester.tap(find.text('All categories'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Listing categories'), findsOneWidget);

      await tester.tap(find.text('Pipe and tubing'));
      await tester.pumpAndSettle();
      expect(selection, 'Pipe and tubing');
      expect(find.text('Listing categories'), findsNothing);
    });
  }
}
