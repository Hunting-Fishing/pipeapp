import 'package:flutter/foundation.dart';

/// Release metadata is published only after the corresponding store build is live.
/// An unavailable manifest is never interpreted as "up to date".
enum AppReleaseState { unknown, current, behind, required, ahead }

@immutable
class AppReleaseNoteEntry {
  const AppReleaseNoteEntry({
    required this.version,
    required this.build,
    required this.dateLabel,
    required this.title,
    required this.summary,
    required this.highlights,
    this.screenshotAsset,
    this.screenshotUrl,
    this.screenshotCaption,
    this.tagLabel,
  });

  final String version;
  final int build;
  final String dateLabel;
  final String title;
  final String summary;
  final List<String> highlights;
  final String? screenshotAsset;
  final Uri? screenshotUrl;
  final String? screenshotCaption;
  final String? tagLabel;

  String get versionWithBuild => '$version ($build)';

  static AppReleaseNoteEntry? tryFromMap(Map<String, dynamic>? raw) {
    if (raw == null) return null;
    final version = '${raw['version'] ?? ''}'.trim();
    final rawBuild = raw['build'];
    final build = rawBuild is int
        ? rawBuild
        : int.tryParse('${raw['build'] ?? ''}'.trim());
    final title = '${raw['title'] ?? ''}'.trim();
    if (version.isEmpty || build == null || build <= 0 || title.isEmpty) {
      return null;
    }
    final dateLabel = '${raw['dateLabel'] ?? raw['date'] ?? 'Release'}'.trim();
    final summary = '${raw['summary'] ?? ''}'.trim();
    final rawHighlights = raw['highlights'] ?? raw['whatsNew'];
    final highlights = rawHighlights is Iterable
        ? rawHighlights
            .map((item) => '$item'.trim())
            .where((item) => item.isNotEmpty)
            .toList(growable: false)
        : const <String>[];
    Uri? screenshotUrl;
    final rawShot = raw['screenshotUrl'];
    if (rawShot is String && rawShot.trim().isNotEmpty) {
      final candidate = Uri.tryParse(rawShot.trim());
      if (candidate != null && candidate.scheme == 'https') {
        screenshotUrl = candidate;
      }
    }
    final screenshotAsset = '${raw['screenshotAsset'] ?? ''}'.trim();
    final screenshotCaption = '${raw['screenshotCaption'] ?? ''}'.trim();
    final tagLabel = '${raw['tagLabel'] ?? ''}'.trim();

    return AppReleaseNoteEntry(
      version: version,
      build: build,
      dateLabel: dateLabel,
      title: title,
      summary: summary,
      highlights: highlights,
      screenshotAsset: screenshotAsset.isEmpty ? null : screenshotAsset,
      screenshotUrl: screenshotUrl,
      screenshotCaption: screenshotCaption.isEmpty ? null : screenshotCaption,
      tagLabel: tagLabel.isEmpty ? null : tagLabel,
    );
  }
}

/// Official bundled release history so users can inspect every Pipe Buyer
/// update, visual screenshot preview, and changelog offline or online.
const List<AppReleaseNoteEntry> kPipeBuyerReleaseHistory =
    <AppReleaseNoteEntry>[
  AppReleaseNoteEntry(
    version: '1.0.15',
    build: 26,
    dateLabel: 'December 2026',
    tagLabel: 'IOS REDESIGN BATCH 4 & POLISH',
    title:
        'Account Sub-Tabs, Light Directory Bar & Admin Portal Polish',
    summary:
        'Completes Batch 4 iOS grouped-card upgrades across Account, Payouts, Credentials, Dispatch Membership, and Support, plus light iOS polish on Services Directory and Admin Portal.',
    screenshotAsset: 'assets/images/marketplace_demo_listing_showcase.jpg',
    screenshotCaption:
        'Light iOS Services Directory 6-tile filter bar, soft-purple Admin Portal card in Account, and visible back arrows across Admin Portal.',
    highlights: <String>[
      'Unified Account Hub non-Settings tabs (Overview, Profile, Listings, Wanted Matches, Notifications, Watch Keywords, Trust & Safety) with Material-backed 16px iOS cards.',
      'Replaced the dark purple Admin Portal banner in Account with a soft purple iOS card and updated Payouts, Dispatch Credentials, Membership, and Support cards.',
      'Switched the Services Directory 6-tile filter bar from dark navy to light #F4F7FA with crisp contrast and an orange active Grid/Lines toggle.',
      'Converted the mobile Admin Portal header to buildIosAppBar() with a visible dark-navy back arrow and light View What Everyone Else Sees card.',
    ],
  ),
  AppReleaseNoteEntry(
    version: '1.0.14',
    build: 25,
    dateLabel: 'December 2026',
    tagLabel: 'IOS REDESIGN BATCHES 1-3',
    title:
        'Compact Marketplace Cards, Batch 1-3 iOS Rebuilds & Header Icon Fix',
    summary:
        'Follow-up iOS redesign release covering compact mobile listing cards, Batch 1-3 inner layout rebuilds across marketplace and admin sub-portals, and crisp dark-navy back arrows across white headers.',
    screenshotAsset: 'assets/images/marketplace_demo_listing_showcase.jpg',
    screenshotCaption:
        'Compact Pipe & Tubing / Materials & Others Browse cards, segmented hubs, and redesigned iOS admin sub-portals.',
    highlights: <String>[
      'Compacted mobile marketplace listing cards with inline price-drop chips, top color-band stripes, and a dedicated Pipe & Tubing / Materials & Others switcher.',
      'Rebuilt Batch 1 inner layouts across Dispatch, Timed Auctions, Messages, and Seller Profiles.',
      'Added the compact Browse / Get Rates / My Apps segmented bar on Insurance Hub and iOS card polish across List Services, Vendor Apply, Directory, Shop, and Real Estate Hub.',
      'Updated Directory Admin, Insurance Admin (2x2 mobile KPI grid), Tax Compliance Admin (3-KPI summary), Moderation & Reporting tabs, Roles, and Scoped Staff views.',
      'Fixed white-on-white back arrows across light iOS AppBars and added white checkmarks on active orange filter pills.',
    ],
  ),
  AppReleaseNoteEntry(
    version: '1.0.13',
    build: 24,
    dateLabel: 'December 2026',
    tagLabel: 'IOS REDESIGN & REAL ESTATE HUB',
    title:
        'iOS Redesign, 3D Navigation Icons & Real Estate Brokerage Hub',
    summary:
        'Merged the full mobile iOS redesign, 12 custom 3D navigation icons, Hybrid More menu, Store Admin & Account polish, and the 0%-commission Real Estate & Brokerage Hub.',
    screenshotAsset: 'assets/images/marketplace_demo_listing_showcase.jpg',
    screenshotCaption:
        'Updated iOS-styled hubs with 3D navigation icons, compact filters, Pipe Buyer wordmark headers, and Real Estate & Brokerage Hub.',
    highlights: <String>[
      'Added the Real Estate & Brokerage Hub (/real-estate) with 0%-commission flat-fee plans, MLS sample listings, and brokerage intake.',
      'Rolled out the unified light iOS design system across Store Admin, Partner With Us, Account Settings, Directory, Insurance, Shop, and admin sub-portals.',
      'Bundled 12 studio 3D navigation icons across Home Quick Actions, the Hybrid More menu (compact 2×2 Quick Access), and the mobile footer.',
      'Updated compact mobile headers with the Pipe Buyer wordmark logo, live running version footer, © 2026 Pipe Buyer™ · 366 Industries Group LLC copyright line, and sign-in update checks.',
    ],
  ),
  AppReleaseNoteEntry(
    version: '1.0.12',
    build: 23,
    dateLabel: 'December 2026',
    tagLabel: 'MARKETPLACE UX & COLOR BANDS',
    title:
        'Separated Pipe & Materials, Category Filter Tables & Store Update Alerts',
    summary:
        'Dedicated Browse areas for Pipe & Tubing vs. Materials & Others, tailored filter and spec tables for every category, full 5-color Pipe Band coordination, and in-app store update alerts.',
    screenshotAsset: 'assets/images/marketplace_demo_listing_showcase.jpg',
    screenshotCaption:
        'Browse Pipe & Tubing with 5-color band coordination (White, Yellow, Blue, Green, Red) & dedicated Category Filter Tables.',
    highlights: <String>[
      'Split Pipe, Tubing & Materials into dedicated Pipe & Tubing and Materials & Others Browse areas.',
      'Built custom Category Filter Tables & Spec Tables for all 11 Browse categories — replacing the overloaded 26-condition dropdown with concise, category-accurate filters.',
      'Full 5-color Pipe Band coordination (White, Yellow, Blue, Green, Red) across Pipe & Tubing cards, top band stripes, swatches, and quick filters.',
      'Added in-app Store Update pop-ups with visual screenshot previews, direct Google Play & iOS App Store links, and this full App Release History timeline.',
    ],
  ),
  AppReleaseNoteEntry(
    version: '1.0.11',
    build: 22,
    dateLabel: 'December 2026',
    tagLabel: 'TUBULAR SWATCHES & SHOP TOOLS',
    title: 'Pipe Inspection Swatches, iOS Listing Detail & Shop Tools Redesign',
    summary:
        'Added painted tubular color-band swatches, upgraded Listing Detail & Make Offer screens, and redesigned Shop Tools & Gear for mobile.',
    screenshotAsset: 'assets/images/mobile_home_pipes.webp',
    screenshotCaption:
        'Miniature dark-steel painted pipe band swatches, EMI/MTR badges, and upgraded mobile listing details.',
    highlights: <String>[
      'Introduced Alberta OCTG & API drill pipe inspection band presets and interactive Color Band Guide.',
      'Upgraded mobile Listing Detail, Make Offer, and grouped More drawer menu with clean high-contrast cards.',
      'Redesigned Shop Tools & Gear mobile storefront and resolved iOS foreground location warnings.',
    ],
  ),
  AppReleaseNoteEntry(
    version: '1.0.10',
    build: 20,
    dateLabel: 'December 2026',
    tagLabel: 'BROWSE & ACCOUNT',
    title: 'Phone-First Browse Controls & Account Hub Styling',
    summary:
        'Unified mobile Browse action tiles and Account Hub cards for faster one-handed navigation in the yard.',
    screenshotAsset: 'assets/images/marketplace_home_hero_mobile.webp',
    screenshotCaption:
        'High-contrast navy & safety-orange action grid across Browse and Account.',
    highlights: <String>[
      'Redesigned mobile Account Hub with compact high-contrast action cards.',
      'Improved Browse header controls, Spec Table toggle, and mobile grid density.',
    ],
  ),
  AppReleaseNoteEntry(
    version: '1.0.9',
    build: 18,
    dateLabel: 'December 2026',
    tagLabel: 'ACCESSIBILITY & NAVIGATION',
    title: 'Picture-Led Mobile Action Menu & Read-Aloud Support',
    summary:
        'Added spoken menu accessibility and large touch-friendly navigation tiles for field operators.',
    screenshotAsset: 'assets/images/mobile_home_truck.webp',
    screenshotCaption:
        'Accessible mobile action drawer with optional voice readout and field-gloved tap targets.',
    highlights: <String>[
      'Added Read Menu spoken audio option in the mobile navigation drawer.',
      'Expanded minimum touch targets and high-visibility focus indicators.',
    ],
  ),
  AppReleaseNoteEntry(
    version: '1.0.8',
    build: 17,
    dateLabel: 'December 2026',
    tagLabel: 'MOBILE REDESIGN',
    title: 'Photorealistic Mobile Home, Browse & Guided Seller Workflow',
    summary:
        'Rebuilt the phone experience across Home, Browse, and Sell with step-by-step listing creation.',
    screenshotAsset: 'assets/images/mobile_home_excavator.webp',
    screenshotCaption:
        'Phone-first Pipe Buyer workspace connecting live inventory, 63,000+ directory companies, and Dispatch.',
    highlights: <String>[
      'Launched phone-first Home workspace with quick Pipe, Heavy Equipment, and Oil & Gas shortcuts.',
      'Streamlined Create Listing into guided mobile steps with instant serial/VIN decoding.',
    ],
  ),
  AppReleaseNoteEntry(
    version: '1.0.7',
    build: 16,
    dateLabel: 'December 2026',
    tagLabel: 'TRUST & DIAGNOSTICS',
    title: 'Mobile Welcome Sign-In & Live Version Diagnostics',
    summary:
        'Redesigned iOS & Android sign-in flow and added verified Firebase release status checks.',
    screenshotAsset: 'assets/images/pipe_buyer_auth_oilfield.jpg',
    screenshotCaption:
        'Streamlined mobile authentication and transparent build verification.',
    highlights: <String>[
      'Redesigned Welcome and Sign-In screens for iOS and Android.',
      'Added live server-verified build status line and one-tap support diagnostics.',
    ],
  ),
];

class AppReleaseStatus {
  const AppReleaseStatus({
    this.state = AppReleaseState.unknown,
    this.updatesBehind = 0,
    this.latestVersion,
    this.latestBuild,
    this.minimumSupportedBuild,
    this.storeUrl,
    this.releaseTitle,
    this.highlights = const <String>[],
    this.screenshotUrl,
    this.remoteHistory = const <AppReleaseNoteEntry>[],
  });

  static const String defaultGooglePlayUrl =
      'https://play.google.com/store/apps/details?id=com.pipebuyer.app';
  static const String defaultAppleAppStoreUrl =
      'https://apps.apple.com/us/search?term=Pipe%20Buyer';

  final AppReleaseState state;
  final int updatesBehind;
  final String? latestVersion;
  final int? latestBuild;
  final int? minimumSupportedBuild;
  final Uri? storeUrl;
  final String? releaseTitle;
  final List<String> highlights;
  final Uri? screenshotUrl;
  final List<AppReleaseNoteEntry> remoteHistory;

  bool get hasAvailableUpdate =>
      state == AppReleaseState.behind || state == AppReleaseState.required;

  bool get isMandatoryUpdate => state == AppReleaseState.required;

  Uri resolvedStoreUrlForPlatform(TargetPlatform platform) {
    if (storeUrl != null) return storeUrl!;
    if (platform == TargetPlatform.iOS || platform == TargetPlatform.macOS) {
      return Uri.parse(defaultAppleAppStoreUrl);
    }
    return Uri.parse(defaultGooglePlayUrl);
  }

  String storeActionLabelForPlatform(TargetPlatform platform) {
    if (platform == TargetPlatform.iOS || platform == TargetPlatform.macOS) {
      return 'Update on App Store';
    }
    return 'Update on Google Play';
  }

  String storeNameForPlatform(TargetPlatform platform) {
    if (platform == TargetPlatform.iOS || platform == TargetPlatform.macOS) {
      return 'Apple App Store';
    }
    return 'Google Play Store';
  }

  AppReleaseNoteEntry effectiveLatestReleaseNote() {
    final matchedLocal = kPipeBuyerReleaseHistory.where((entry) {
      if (latestBuild != null && entry.build == latestBuild) return true;
      if (latestVersion != null && entry.version == latestVersion) return true;
      return false;
    }).firstOrNull;

    final matchedRemote = remoteHistory.where((entry) {
      if (latestBuild != null && entry.build == latestBuild) return true;
      if (latestVersion != null && entry.version == latestVersion) return true;
      return false;
    }).firstOrNull;

    final fallback = matchedRemote ?? matchedLocal ?? kPipeBuyerReleaseHistory.first;
    return AppReleaseNoteEntry(
      version: latestVersion ?? fallback.version,
      build: latestBuild ?? fallback.build,
      dateLabel: matchedRemote?.dateLabel ?? fallback.dateLabel,
      title: (releaseTitle != null && releaseTitle!.trim().isNotEmpty)
          ? releaseTitle!.trim()
          : fallback.title,
      summary: matchedRemote?.summary.isNotEmpty == true
          ? matchedRemote!.summary
          : fallback.summary,
      highlights: highlights.isNotEmpty
          ? highlights
          : (matchedRemote != null && matchedRemote.highlights.isNotEmpty
              ? matchedRemote.highlights
              : fallback.highlights),
      screenshotAsset:
          matchedRemote?.screenshotAsset ?? fallback.screenshotAsset,
      screenshotUrl:
          screenshotUrl ?? matchedRemote?.screenshotUrl ?? fallback.screenshotUrl,
      screenshotCaption:
          matchedRemote?.screenshotCaption ?? fallback.screenshotCaption,
      tagLabel: matchedRemote?.tagLabel ?? fallback.tagLabel,
    );
  }

  List<AppReleaseNoteEntry> mergedReleaseHistory() {
    final byBuild = <int, AppReleaseNoteEntry>{
      for (final entry in kPipeBuyerReleaseHistory) entry.build: entry,
    };
    for (final remote in remoteHistory) {
      final local = byBuild[remote.build];
      byBuild[remote.build] = AppReleaseNoteEntry(
        version: remote.version,
        build: remote.build,
        dateLabel: remote.dateLabel,
        title: remote.title,
        summary: remote.summary.isNotEmpty
            ? remote.summary
            : (local?.summary ?? ''),
        highlights: remote.highlights.isNotEmpty
            ? remote.highlights
            : (local?.highlights ?? const <String>[]),
        screenshotAsset: remote.screenshotAsset ?? local?.screenshotAsset,
        screenshotUrl: remote.screenshotUrl ?? local?.screenshotUrl,
        screenshotCaption:
            remote.screenshotCaption ?? local?.screenshotCaption,
        tagLabel: remote.tagLabel ?? local?.tagLabel,
      );
    }
    final list = byBuild.values.toList()
      ..sort((a, b) => b.build.compareTo(a.build));
    return list;
  }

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

    final rawTitle = manifest['releaseTitle'] ?? manifest['whatsNewTitle'];
    final releaseTitle =
        rawTitle is String && rawTitle.trim().isNotEmpty ? rawTitle.trim() : null;

    final rawHighlights = manifest['whatsNew'] ?? manifest['highlights'];
    final highlights = rawHighlights is Iterable
        ? rawHighlights
            .map((e) => '$e'.trim())
            .where((e) => e.isNotEmpty)
            .take(8)
            .toList(growable: false)
        : const <String>[];

    Uri? screenshotUrl;
    final rawScreenshot = manifest['screenshotUrl'];
    if (rawScreenshot is String && rawScreenshot.trim().isNotEmpty) {
      final candidate = Uri.tryParse(rawScreenshot.trim());
      if (candidate != null && candidate.scheme == 'https') {
        screenshotUrl = candidate;
      }
    }

    final remoteHistory = <AppReleaseNoteEntry>[];
    final rawHistory = manifest['releaseHistory'];
    if (rawHistory is Iterable) {
      for (final item in rawHistory) {
        if (item is Map) {
          final parsed = AppReleaseNoteEntry.tryFromMap(
            Map<String, dynamic>.from(item),
          );
          if (parsed != null) remoteHistory.add(parsed);
        }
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
      releaseTitle: releaseTitle,
      highlights: highlights,
      screenshotUrl: screenshotUrl,
      remoteHistory: remoteHistory,
    );
  }

  String get compactLabel => switch (state) {
        AppReleaseState.current => 'Up to date',
        AppReleaseState.behind =>
          '$updatesBehind update${updatesBehind == 1 ? '' : 's'} behind',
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
