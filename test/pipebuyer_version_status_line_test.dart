import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_app/core/config/app_release_status.dart';
import 'package:pipe_app/core/config/public_release_config.dart';
import 'package:pipe_app/marketplace/pipebuyer_version_status_line.dart';

void main() {
  testWidgets('drawer line shows version and exact update count', (tester) async {
    final update = AppReleaseStatus.fromManifest(
      {
        'latestBuild': 16,
        'latestVersion': '1.0.7',
        'minimumSupportedBuild': 14,
        'publishedBuilds': [14, 15, 16],
      },
      installedBuild: 14,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PipeBuyerVersionStatusLine(
            loadStatus: () async => update,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Version 1.0.5 (14)'),
      findsOneWidget,
    );
    expect(find.text('2 updates behind'), findsOneWidget);

    await tester.tap(find.text('2 updates behind'));
    await tester.pumpAndSettle();
    expect(find.text('App information'), findsOneWidget);
    expect(find.textContaining('latest: 1.0.7, build 16'), findsOneWidget);
    expect(find.text('Copy support info'), findsOneWidget);
  });

  testWidgets('an unknown Firebase status does not claim up to date',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PipeBuyerVersionStatusLine(
            loadStatus: () async => const AppReleaseStatus(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Status unavailable'), findsOneWidget);
    expect(find.text('Up to date'), findsNothing);
    expect(PublicReleaseConfiguration.appVersion, isNotEmpty);
  });
}
