import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_app/core/config/app_release_status.dart';
import 'package:pipe_app/marketplace/pipebuyer_release_updates.dart';

void main() {
  test('AppReleaseStatus parses optional whatsNew, title, and store labels', () {
    final status = AppReleaseStatus.fromManifest(
      <String, dynamic>{
        'latestBuild': 25,
        'latestVersion': '1.0.14',
        'minimumSupportedBuild': 20,
        'publishedBuilds': <int>[23, 24, 25],
        'storeUrl': 'https://play.google.com/store/apps/details?id=com.pipebuyer.app',
        'releaseTitle': 'Faster Yard Filtering & Color Bands',
        'whatsNew': <String>[
          'Separated Pipe & Tubing from Materials & Others.',
          'Added dedicated per-category filter tables.',
        ],
      },
      installedBuild: 23,
    );

    expect(status.hasAvailableUpdate, isTrue);
    expect(status.isMandatoryUpdate, isFalse);
    expect(status.updatesBehind, 2);
    expect(
      status.storeActionLabelForPlatform(TargetPlatform.android),
      'Update on Google Play',
    );
    expect(
      status.storeActionLabelForPlatform(TargetPlatform.iOS),
      'Update on App Store',
    );
    final note = status.effectiveLatestReleaseNote();
    expect(note.title, 'Faster Yard Filtering & Color Bands');
    expect(note.highlights, hasLength(2));
  });

  testWidgets(
      'PipeBuyerUpdatePromptDialog renders update highlights, screenshot preview, and platform store CTA',
      (tester) async {
    final status = AppReleaseStatus.fromManifest(
      <String, dynamic>{
        'latestBuild': 30,
        'latestVersion': '1.1.0',
        'minimumSupportedBuild': 22,
        'publishedBuilds': <int>[23, 30],
        'releaseTitle': 'Pipe Color Coordination & Category Filter Tables',
        'whatsNew': <String>[
          'Dedicated Pipe & Tubing vs. Materials & Others Browse areas.',
          'Direct App Store and Google Play update shortcuts.',
        ],
      },
      installedBuild: 23,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.android),
        home: Scaffold(
          body: PipeBuyerUpdatePromptDialog(status: status),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('NEW UPDATE AVAILABLE'), findsOneWidget);
    expect(find.text('Pipe Buyer 1.1.0 (30)'), findsOneWidget);
    expect(
      find.text('Pipe Color Coordination & Category Filter Tables'),
      findsOneWidget,
    );
    expect(find.text('Update on Google Play'), findsOneWidget);
    expect(find.text('App History'), findsOneWidget);
    expect(find.text('Remind Me Later'), findsOneWidget);
  });

  testWidgets(
      'PipeBuyerReleaseHistoryPage displays timeline, screenshots, and opens update pop-up preview',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.iOS),
        home: PipeBuyerReleaseHistoryPage(
          loadStatus: () async => const AppReleaseStatus(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text("What's New & App History"), findsOneWidget);
    expect(find.text('CURRENT BUILD'), findsOneWidget);
    expect(find.text('Open App Store'), findsOneWidget);
    expect(find.text('Preview Update Pop-up'), findsOneWidget);

    await tester.tap(find.byKey(const Key('history_preview_popup_btn')));
    await tester.pumpAndSettle();

    expect(find.text('STORE UPDATE POP-UP PREVIEW'), findsOneWidget);
    expect(find.text('Update on App Store'), findsOneWidget);
  });
}
