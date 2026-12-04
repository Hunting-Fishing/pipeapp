import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_app/core/config/app_release_status.dart';

void main() {
  Map<String, dynamic> manifest({
    int latestBuild = 16,
    int minimumSupportedBuild = 12,
    List<int> publishedBuilds = const [14, 15, 16],
  }) =>
      <String, dynamic>{
        'latestBuild': latestBuild,
        'latestVersion': '1.0.7',
        'minimumSupportedBuild': minimumSupportedBuild,
        'publishedBuilds': publishedBuilds,
        'storeUrl': 'https://apps.apple.com/app/id123456789',
      };

  test('parses build number from release contract', () {
    expect(AppReleaseStatus.buildNumberFromVersion('1.0.5+14'), 14);
    expect(AppReleaseStatus.buildNumberFromVersion('1.0.5'), isNull);
    expect(AppReleaseStatus.buildNumberFromVersion('1.0.5+abc'), isNull);
  });

  test('counts published releases, not arithmetic build gaps', () {
    final status = AppReleaseStatus.fromManifest(
      manifest(publishedBuilds: [14, 16], latestBuild: 16),
      installedBuild: 14,
    );
    expect(status.state, AppReleaseState.behind);
    expect(status.updatesBehind, 1);
    expect(status.compactLabel, '1 update behind');
    expect(status.storeUrl!.host, 'apps.apple.com');
  });

  test('current, mandatory update, and preview builds are distinct', () {
    final current =
        AppReleaseStatus.fromManifest(manifest(), installedBuild: 16);
    expect(current.state, AppReleaseState.current);
    expect(current.compactLabel, 'Up to date');

    final required = AppReleaseStatus.fromManifest(
      manifest(minimumSupportedBuild: 15),
      installedBuild: 14,
    );
    expect(required.state, AppReleaseState.required);
    expect(required.updatesBehind, 2);

    final preview =
        AppReleaseStatus.fromManifest(manifest(), installedBuild: 17);
    expect(preview.state, AppReleaseState.ahead);
  });

  test('missing and contradictory data never show green', () {
    expect(
      AppReleaseStatus.fromManifest(null, installedBuild: 14).state,
      AppReleaseState.unknown,
    );
    expect(
      AppReleaseStatus.fromManifest(
        manifest(publishedBuilds: [14, 15]),
        installedBuild: 14,
      ).state,
      AppReleaseState.unknown,
    );
    expect(
      AppReleaseStatus.fromManifest(
        manifest(publishedBuilds: [14, 15, 15, 16]),
        installedBuild: 14,
      ).state,
      AppReleaseState.unknown,
    );
    expect(
      AppReleaseStatus.fromManifest(
        manifest(publishedBuilds: [16], minimumSupportedBuild: 17),
        installedBuild: 14,
      ).state,
      AppReleaseState.unknown,
    );
    expect(
      AppReleaseStatus.fromManifest(
        manifest()..['storeUrl'] = 'https://example.com/phishing',
        installedBuild: 14,
      ).storeUrl,
      isNull,
    );
  });
}
