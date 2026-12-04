import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_app/core/config/app_release_status.dart';
import 'package:pipe_app/core/config/public_release_config.dart';
import 'package:pipe_app/marketplace/pipebuyer_version_status_line.dart';

void main() {
  testWidgets('drawer line shows version and exact update count', (tester) async {
    final installed = AppReleaseStatus.buildNumberFromVersion(
      PublicReleaseConfiguration.appVersion,
    )!;
    final update = AppReleaseStatus.fromManifest(
      {
        'latestBuild': installed + 2,
        'latestVersion': '1.0.99',
        'minimumSupportedBuild': installed,
        'publishedBuilds': [installed, installed + 1, installed + 2],
      },
      installedBuild: installed,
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
      find.text(
        'Version ${PublicReleaseConfiguration.appVersion.replaceAll('+', ' (')})',
      ),
      findsOneWidget,
    );
    expect(find.text('2 updates behind'), findsOneWidget);

    await tester.tap(find.text('2 updates behind'));
    await tester.pumpAndSettle();
    expect(find.text('App information'), findsOneWidget);
    expect(
      find.textContaining('latest: 1.0.99, build ${installed + 2}'),
      findsOneWidget,
    );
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

  testWidgets('failed server fetch shows neutral unavailable status',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PipeBuyerVersionStatusLine(
            loadStatus: () async => throw StateError('offline'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Status unavailable'), findsOneWidget);
    expect(find.text('Up to date'), findsNothing);
  });

  test('manifest loader requires server fetch and rejects cached snapshots',
      () {
    final source = File('lib/marketplace/pipebuyer_version_status_line.dart')
        .readAsStringSync();
    expect(source, contains('GetOptions(source: Source.server)'));
    expect(source, contains('snapshot.metadata.isFromCache'));
  });
}
