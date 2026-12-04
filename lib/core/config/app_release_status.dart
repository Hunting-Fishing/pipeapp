/// Release metadata is published only after the corresponding store build is live.
/// An unavailable manifest is never interpreted as "up to date".
enum AppReleaseState { unknown, current, behind, required, ahead }

class AppReleaseStatus {
  const AppReleaseStatus({
    this.state = AppReleaseState.unknown,
    this.updatesBehind = 0,
    this.latestVersion,
    this.latestBuild,
    this.minimumSupportedBuild,
    this.storeUrl,
  });

  final AppReleaseState state;
  final int updatesBehind;
  final String? latestVersion;
  final int? latestBuild;
  final int? minimumSupportedBuild;
  final Uri? storeUrl;

  static int? buildNumberFromVersion(String version) {
    final parts = version.trim().split('+');
    if (parts.length != 2 || parts.last.isEmpty) return null;
    final build = int.tryParse(parts.last);
    return build != null && build > 0 ? build : null;
  }

  /// A single fixed Firestore document per platform avoids collection queries
  /// and composite indexes. Only published production builds belong here.
  static AppReleaseStatus fromManifest(
    Map<String, dynamic>? manifest, {
    required int installedBuild,
  }) {
    if (manifest == null || installedBuild <= 0) {
      return const AppReleaseStatus();
    }

    final latestBuild = manifest['latestBuild'];
    final latestVersion = manifest['latestVersion'];
    final published = manifest['publishedBuilds'];
    final minimum = manifest['minimumSupportedBuild'];
    if (latestBuild is! int ||
        latestBuild <= 0 ||
        latestVersion is! String ||
        latestVersion.trim().isEmpty ||
        published is! List ||
        published.isEmpty ||
        (minimum != null && (minimum is! int || minimum < 1))) {
      return const AppReleaseStatus();
    }

    final builds = <int>{};
    for (final value in published) {
      if (value is! int || value <= 0 || !builds.add(value)) {
        return const AppReleaseStatus();
      }
    }
    if (!builds.contains(latestBuild) ||
        builds.any((build) => build > latestBuild) ||
        (minimum is int && minimum > latestBuild)) {
      return const AppReleaseStatus();
    }

    Uri? storeUrl;
    final rawUrl = manifest['storeUrl'];
    if (rawUrl is String) {
      final candidate = Uri.tryParse(rawUrl.trim());
      if (candidate != null &&
          candidate.scheme == 'https' &&
          (candidate.host == 'apps.apple.com' ||
              candidate.host == 'play.google.com')) {
        storeUrl = candidate;
      }
    }

    final newer = builds.where((build) => build > installedBuild).length;
    if (installedBuild < latestBuild && newer == 0) {
      return const AppReleaseStatus();
    }

    final state = installedBuild > latestBuild
        ? AppReleaseState.ahead
        : installedBuild == latestBuild
            ? AppReleaseState.current
            : (minimum is int && installedBuild < minimum)
                ? AppReleaseState.required
                : AppReleaseState.behind;

    return AppReleaseStatus(
      state: state,
      updatesBehind: newer,
      latestVersion: latestVersion.trim(),
      latestBuild: latestBuild,
      minimumSupportedBuild: minimum is int ? minimum : null,
      storeUrl: storeUrl,
    );
  }

  String get compactLabel => switch (state) {
        AppReleaseState.current => 'Up to date',
        AppReleaseState.behind =>
          updatesBehind.toString() + ' update' +
          (updatesBehind == 1 ? '' : 's') + ' behind',
        AppReleaseState.required => 'Update required',
        AppReleaseState.ahead => 'Preview build',
        AppReleaseState.unknown => 'Status unavailable',
      };

  String get supportLabel {
    if (state == AppReleaseState.unknown) {
      return 'Release status unavailable';
    }
    final latest = latestVersion == null || latestBuild == null
        ? ''
        : ' (latest: $latestVersion, build $latestBuild)';
    return '$compactLabel$latest';
  }
}
