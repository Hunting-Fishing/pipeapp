import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/config/app_release_status.dart';
import '../core/config/public_release_config.dart';
import '../core/design/pipe_buyer_theme.dart';
import 'marketplace_pipe_bands.dart';

const String _kDismissedUpdateBuildPrefKey =
    'pipebuyer_dismissed_update_prompt_build';

Future<AppReleaseStatus> fetchLiveAppReleaseStatus({
  TargetPlatform? platformOverride,
}) async {
  if (kIsWeb || Firebase.apps.isEmpty) return const AppReleaseStatus();
  final target = platformOverride ?? defaultTargetPlatform;
  final platformDoc = switch (target) {
    TargetPlatform.iOS => 'ios',
    TargetPlatform.android => 'android',
    _ => null,
  };
  final installedBuild = AppReleaseStatus.buildNumberFromVersion(
    PublicReleaseConfiguration.appVersion,
  );
  if (platformDoc == null || installedBuild == null) {
    return const AppReleaseStatus();
  }
  try {
    final snapshot = await FirebaseFirestore.instance
        .collection('app_release_status')
        .doc('${platformDoc}_production')
        .get(const GetOptions(source: Source.server));
    if (snapshot.metadata.isFromCache) {
      return const AppReleaseStatus();
    }
    return AppReleaseStatus.fromManifest(
      snapshot.data(),
      installedBuild: installedBuild,
    );
  } catch (_) {
    return const AppReleaseStatus();
  }
}

Future<void> launchPipeBuyerStoreUpdate(
  BuildContext context, {
  required AppReleaseStatus status,
}) async {
  final platform = Theme.of(context).platform;
  final webStoreUri = status.resolvedStoreUrlForPlatform(platform);

  // On Android devices, try native Google Play Store deep link first when
  // pointing at com.pipebuyer.app, then fall back to HTTPS Play Store URL.
  if (!kIsWeb &&
      platform == TargetPlatform.android &&
      webStoreUri.host == 'play.google.com' &&
      (webStoreUri.queryParameters['id'] ?? '').isNotEmpty) {
    final pkgId = webStoreUri.queryParameters['id']!;
    final marketUri = Uri.parse('market://details?id=$pkgId');
    try {
      if (await canLaunchUrl(marketUri)) {
        final openedMarket = await launchUrl(
          marketUri,
          mode: LaunchMode.externalApplication,
        );
        if (openedMarket) return;
      }
    } catch (_) {
      // Fall back to HTTPS store URL below.
    }
  }

  final launched = await launchUrl(
    webStoreUri,
    mode: LaunchMode.externalApplication,
  );
  if (!launched && context.mounted) {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
        content: Text(
          'Could not open ${status.storeNameForPlatform(platform)}: $webStoreUri',
        ),
      ),
    );
  }
}

/// Automatically checks the live Firestore release manifest once per session on
/// iOS and Android and displays the rich Store Update pop-up when a newer store
/// build is published.
class PipeBuyerReleaseUpdateWatcher extends StatefulWidget {
  const PipeBuyerReleaseUpdateWatcher({
    super.key,
    required this.child,
    this.loadStatus,
  });

  final Widget child;
  final Future<AppReleaseStatus> Function()? loadStatus;

  @override
  State<PipeBuyerReleaseUpdateWatcher> createState() =>
      _PipeBuyerReleaseUpdateWatcherState();
}

class _PipeBuyerReleaseUpdateWatcherState
    extends State<PipeBuyerReleaseUpdateWatcher> {
  bool _checkedThisSession = false;
  bool _dialogVisible = false;
  String? _lastPromptedUid;
  StreamSubscription<User?>? _authSub;

  @override
  void initState() {
    super.initState();
    // Re-check for newer store versions automatically right when a user signs in.
    if (widget.loadStatus == null && Firebase.apps.isNotEmpty) {
      _lastPromptedUid = FirebaseAuth.instance.currentUser?.uid;
      _authSub = FirebaseAuth.instance.authStateChanges().listen((user) {
        if (!mounted) return;
        final nextUid = user?.uid;
        if (nextUid != null && nextUid != _lastPromptedUid) {
          _lastPromptedUid = nextUid;
          unawaited(_checkAndPromptIfBehind());
        } else if (nextUid == null) {
          _lastPromptedUid = null;
        }
      });
    }
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_checkedThisSession) {
      _checkedThisSession = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(_checkAndPromptIfBehind());
      });
    }
  }

  Future<void> _checkAndPromptIfBehind() async {
    if (!mounted || _dialogVisible) return;
    final platform = Theme.of(context).platform;
    final isMobile = !kIsWeb &&
        (platform == TargetPlatform.iOS || platform == TargetPlatform.android);
    if (!isMobile && widget.loadStatus == null) return;

    final status =
        await (widget.loadStatus?.call() ?? fetchLiveAppReleaseStatus());
    if (!mounted || !status.hasAvailableUpdate || _dialogVisible) return;

    if (!status.isMandatoryUpdate && status.latestBuild != null) {
      try {
        final prefs = await SharedPreferences.getInstance();
        final dismissedBuild = prefs.getInt(_kDismissedUpdateBuildPrefKey);
        if (dismissedBuild != null && dismissedBuild >= status.latestBuild!) {
          return;
        }
      } catch (_) {
        // Proceed with showing prompt if preferences are unavailable.
      }
    }

    if (!mounted || _dialogVisible) return;
    _dialogVisible = true;
    try {
      await showPipeBuyerUpdatePromptDialog(context, status: status);
    } finally {
      _dialogVisible = false;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

Future<void> showPipeBuyerUpdatePromptDialog(
  BuildContext context, {
  required AppReleaseStatus status,
  bool isPreview = false,
}) {
  final mandatory = status.isMandatoryUpdate && !isPreview;
  return showDialog<void>(
    context: context,
    barrierDismissible: !mandatory,
    builder: (dialogContext) => PipeBuyerUpdatePromptDialog(
      status: status,
      isPreview: isPreview,
    ),
  );
}

class PipeBuyerUpdatePromptDialog extends StatelessWidget {
  const PipeBuyerUpdatePromptDialog({
    super.key,
    required this.status,
    this.isPreview = false,
  });

  final AppReleaseStatus status;
  final bool isPreview;

  String get _installedVersionLabel {
    final parts = PublicReleaseConfiguration.appVersion.split('+');
    if (parts.length != 2) return PublicReleaseConfiguration.appVersion;
    return '${parts.first} (${parts.last})';
  }

  @override
  Widget build(BuildContext context) {
    final platform = Theme.of(context).platform;
    final isIos =
        platform == TargetPlatform.iOS || platform == TargetPlatform.macOS;
    final note = status.effectiveLatestReleaseNote();
    final mandatory = status.isMandatoryUpdate && !isPreview;
    final storeLabel = status.storeActionLabelForPlatform(platform);

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Top Header Banner
              Container(
                padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: <Color>[Color(0xFF0A2136), Color(0xFF153758)],
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: mandatory
                                ? const Color(0xFFDC2626)
                                : const Color(0xFFC74A00),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                mandatory
                                    ? Icons.security_update_warning_rounded
                                    : Icons.system_update_rounded,
                                size: 13,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                isPreview
                                    ? 'STORE UPDATE POP-UP PREVIEW'
                                    : mandatory
                                        ? 'REQUIRED APP UPDATE'
                                        : 'NEW UPDATE AVAILABLE',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.55,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        if (!mandatory)
                          IconButton(
                            tooltip: 'Dismiss',
                            visualDensity: VisualDensity.compact,
                            onPressed: () =>
                                _dismiss(context, status.latestBuild),
                            icon: const Icon(
                              Icons.close_rounded,
                              color: Colors.white70,
                              size: 20,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Pipe Buyer ${note.version} (${note.build})',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Installed on this device: $_installedVersionLabel • Ready on ${status.storeNameForPlatform(platform)}',
                      style: const TextStyle(
                        color: Color(0xFFCBD5E1),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),

              // Visual Screenshot Preview Card
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: _ReleaseScreenshotShowcaseCard(
                  entry: note,
                  showFeatureOverlay: note.build >= 22,
                ),
              ),

              // What's New Highlights
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      note.title,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w900,
                        color: PipeBuyerColors.ink,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      "WHAT'S IN THIS UPDATE",
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.6,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 7),
                    for (final item in note.highlights.take(4))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 7),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(top: 2),
                              child: Icon(
                                Icons.check_circle_rounded,
                                size: 16,
                                color: Color(0xFF16A34A),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                item,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  height: 1.35,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF1E293B),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 12),

                    // Direct Store Update CTA
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        key: const Key('store_update_now_btn'),
                        onPressed: () =>
                            launchPipeBuyerStoreUpdate(context, status: status),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFC74A00),
                          foregroundColor: Colors.white,
                          minimumSize: const Size(0, 50),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                        icon: Icon(
                          isIos ? Icons.apple : Icons.shop_rounded,
                          size: 20,
                        ),
                        label: Text(
                          storeLabel,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            key: const Key('update_prompt_view_history_btn'),
                            onPressed: () {
                              Navigator.of(context).pop();
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => PipeBuyerReleaseHistoryPage(
                                    initialStatus: status,
                                  ),
                                ),
                              );
                            },
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 44),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            icon: const Icon(Icons.history_rounded, size: 17),
                            label: const Text(
                              'App History',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                        if (!mandatory) ...[
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextButton(
                              key: const Key('update_prompt_later_btn'),
                              onPressed: () =>
                                  _dismiss(context, status.latestBuild),
                              style: TextButton.styleFrom(
                                minimumSize: const Size(0, 44),
                              ),
                              child: Text(
                                isPreview ? 'Close Preview' : 'Remind Me Later',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF475569),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _dismiss(BuildContext context, int? latestBuild) async {
    if (!isPreview && latestBuild != null) {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt(_kDismissedUpdateBuildPrefKey, latestBuild);
      } catch (_) {}
    }
    if (context.mounted) Navigator.of(context).pop();
  }
}

/// Visual screenshot preview card used in both the Store Update Pop-up and the
/// in-app Release History timeline. Supports remote `screenshotUrl`, bundled
/// photographic screenshot assets, and full-screen zoom preview on tap.
class _ReleaseScreenshotShowcaseCard extends StatelessWidget {
  const _ReleaseScreenshotShowcaseCard({
    required this.entry,
    this.showFeatureOverlay = false,
  });

  final AppReleaseNoteEntry entry;
  final bool showFeatureOverlay;

  void _openFullScreenPreview(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: const Color(0xFF0A2136),
        insetPadding: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Pipe Buyer ${entry.versionWithBuild} Preview',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                  ),
                ],
              ),
            ),
            AspectRatio(
              aspectRatio: 16 / 10,
              child: _buildImage(),
            ),
            if (entry.screenshotCaption != null)
              Padding(
                padding: const EdgeInsets.all(14),
                child: Text(
                  entry.screenshotCaption!,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12.5,
                    height: 1.38,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildImage() {
    if (entry.screenshotUrl != null) {
      return CachedNetworkImage(
        imageUrl: entry.screenshotUrl.toString(),
        fit: BoxFit.cover,
        placeholder: (_, __) => _buildBundledOrFallback(),
        errorWidget: (_, __, ___) => _buildBundledOrFallback(),
      );
    }
    return _buildBundledOrFallback();
  }

  Widget _buildBundledOrFallback() {
    final asset =
        entry.screenshotAsset ?? 'assets/images/mobile_home_pipes.webp';
    return Image.asset(
      asset,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => Container(
        color: const Color(0xFF0A2136),
        alignment: Alignment.center,
        child: const Icon(
          Icons.phone_iphone_rounded,
          color: Colors.white54,
          size: 42,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sampleBands = <PipeBandFamily>[
      PipeBandFamily.white,
      PipeBandFamily.yellow,
      PipeBandFamily.blue,
      PipeBandFamily.green,
      PipeBandFamily.red,
    ]
        .map(
          (f) => kPipeBandFilterOptions.firstWhere((opt) => opt.family == f),
        )
        .toList(growable: false);

    return Material(
      color: const Color(0xFF0F172A),
      borderRadius: BorderRadius.circular(15),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openFullScreenPreview(context),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: const Color(0xFFCBD5E1)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 138,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _buildImage(),
                    Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: <Color>[
                            Color(0x26000000),
                            Color(0xB80A2136),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xCC0F172A),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: Colors.white24),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.zoom_in_rounded,
                              size: 13,
                              color: Colors.white,
                            ),
                            SizedBox(width: 4),
                            Text(
                              'Screenshot',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (showFeatureOverlay)
                      Positioned(
                        left: 10,
                        right: 10,
                        bottom: 9,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'LIVE UI PREVIEW • PIPE COLOR COORDINATION & TABLES',
                              style: TextStyle(
                                color: Color(0xFFFFA45E),
                                fontSize: 9.5,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.45,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Wrap(
                              spacing: 5,
                              runSpacing: 4,
                              children: [
                                for (final band in sampleBands)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: band.badgeBackground,
                                      borderRadius: BorderRadius.circular(6),
                                      border:
                                          Border.all(color: band.badgeBorder),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        PipeBandSwatch(
                                          preset: band,
                                          width: 15,
                                          height: 9.5,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          band.family.name.toUpperCase(),
                                          style: TextStyle(
                                            fontSize: 9,
                                            fontWeight: FontWeight.w900,
                                            color: band.badgeForeground,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              if (entry.screenshotCaption != null)
                Container(
                  color: const Color(0xFFF8FAFC),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                  child: Text(
                    entry.screenshotCaption!,
                    style: const TextStyle(
                      fontSize: 11,
                      height: 1.3,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF334155),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Full-screen In-App Release History & What's New page showing every Pipe
/// Buyer release, screenshots, direct App Store / Google Play links, and a
/// one-tap Store Update Pop-up Preview.
class PipeBuyerReleaseHistoryPage extends StatefulWidget {
  const PipeBuyerReleaseHistoryPage({
    super.key,
    this.initialStatus,
    this.loadStatus,
  });

  final AppReleaseStatus? initialStatus;
  final Future<AppReleaseStatus> Function()? loadStatus;

  @override
  State<PipeBuyerReleaseHistoryPage> createState() =>
      _PipeBuyerReleaseHistoryPageState();
}

class _PipeBuyerReleaseHistoryPageState
    extends State<PipeBuyerReleaseHistoryPage> {
  late Future<AppReleaseStatus> _statusFuture;

  int? get _installedBuild => AppReleaseStatus.buildNumberFromVersion(
        PublicReleaseConfiguration.appVersion,
      );

  String get _installedVersionDisplay {
    final parts = PublicReleaseConfiguration.appVersion.split('+');
    if (parts.length != 2) return PublicReleaseConfiguration.appVersion;
    return 'v${parts.first} (Build ${parts.last})';
  }

  @override
  void initState() {
    super.initState();
    _statusFuture = widget.initialStatus != null
        ? Future<AppReleaseStatus>.value(widget.initialStatus!)
        : (widget.loadStatus?.call() ?? fetchLiveAppReleaseStatus());
  }

  void _previewStoreUpdateDialog(AppReleaseStatus liveStatus) {
    final latestNote = kPipeBuyerReleaseHistory.first;
    final previewStatus = liveStatus.hasAvailableUpdate
        ? liveStatus
        : AppReleaseStatus(
            state: AppReleaseState.behind,
            updatesBehind: 1,
            latestVersion: latestNote.version,
            latestBuild: latestNote.build,
            storeUrl: liveStatus.storeUrl,
            releaseTitle: latestNote.title,
            highlights: latestNote.highlights,
          );
    showPipeBuyerUpdatePromptDialog(
      context,
      status: previewStatus,
      isPreview: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final platform = Theme.of(context).platform;
    final isIos =
        platform == TargetPlatform.iOS || platform == TargetPlatform.macOS;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FA),
      appBar: AppBar(
        title: const Text("What's New & App History"),
      ),
      body: SafeArea(
        child: FutureBuilder<AppReleaseStatus>(
          future: _statusFuture,
          builder: (context, snapshot) {
            final status = snapshot.data ?? const AppReleaseStatus();
            final history = status.mergedReleaseHistory();
            final storeLabel = status.storeActionLabelForPlatform(platform);

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 820),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                  children: [
                    // Installed Build & Store Update Action Header Card
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: <Color>[
                            Color(0xFF0A2136),
                            Color(0xFF153758),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: status.hasAvailableUpdate
                                      ? const Color(0xFFC74A00)
                                      : const Color(0xFF16A34A),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  status.hasAvailableUpdate
                                      ? status.compactLabel.toUpperCase()
                                      : 'INSTALLED RELEASE',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.55,
                                  ),
                                ),
                              ),
                              Text(
                                _installedVersionDisplay,
                                style: const TextStyle(
                                  color: Color(0xFFFFA45E),
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'Pipe Buyer Release History & Store Updates',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 19,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            status.hasAvailableUpdate
                                ? 'Version ${status.latestVersion} (Build ${status.latestBuild}) is ready on ${status.storeNameForPlatform(platform)}.'
                                : 'Review every visual upgrade, marketplace feature, and direct store update link below.',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12.5,
                              height: 1.38,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 10,
                            runSpacing: 8,
                            children: [
                              FilledButton.icon(
                                key: const Key('history_open_store_btn'),
                                onPressed: () => launchPipeBuyerStoreUpdate(
                                  context,
                                  status: status,
                                ),
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFFC74A00),
                                  foregroundColor: Colors.white,
                                ),
                                icon: Icon(
                                  isIos ? Icons.apple : Icons.shop_rounded,
                                  size: 18,
                                ),
                                label: Text(
                                  status.hasAvailableUpdate
                                      ? storeLabel
                                      : (isIos
                                          ? 'Open App Store'
                                          : 'Open Google Play'),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                              OutlinedButton.icon(
                                key: const Key('history_preview_popup_btn'),
                                onPressed: () =>
                                    _previewStoreUpdateDialog(status),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  side: const BorderSide(color: Colors.white38),
                                ),
                                icon: const Icon(
                                  Icons.notifications_active_outlined,
                                  size: 17,
                                ),
                                label: const Text(
                                  'Preview Update Pop-up',
                                  style: TextStyle(fontWeight: FontWeight.w800),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4),
                      child: Text(
                        'VERSION & CHANGELOG TIMELINE',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.65,
                          color: Color(0xFF475569),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    for (final entry in history)
                      _ReleaseHistoryTimelineCard(
                        entry: entry,
                        isInstalled: _installedBuild == entry.build,
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _ReleaseHistoryTimelineCard extends StatelessWidget {
  const _ReleaseHistoryTimelineCard({
    required this.entry,
    required this.isInstalled,
  });

  final AppReleaseNoteEntry entry;
  final bool isInstalled;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color:
              isInstalled ? const Color(0xFFC74A00) : const Color(0xFFD8E6F2),
          width: isInstalled ? 1.8 : 1,
        ),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x0A0F172A),
            blurRadius: 12,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF0A2136),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'v${entry.version} (${entry.build})',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              if (isInstalled)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF1E8),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: const Color(0xFFC74A00)),
                  ),
                  child: const Text(
                    'CURRENT BUILD',
                    style: TextStyle(
                      color: Color(0xFF9A3412),
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
              if (entry.tagLabel != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    entry.tagLabel!,
                    style: const TextStyle(
                      color: Color(0xFF334155),
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.35,
                    ),
                  ),
                ),
              Text(
                entry.dateLabel,
                style: const TextStyle(
                  color: Color(0xFF64748B),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            entry.title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: PipeBuyerColors.ink,
              height: 1.25,
            ),
          ),
          if (entry.summary.isNotEmpty) ...[
            const SizedBox(height: 5),
            Text(
              entry.summary,
              style: const TextStyle(
                fontSize: 12.5,
                height: 1.38,
                color: Color(0xFF475569),
              ),
            ),
          ],
          if (entry.screenshotAsset != null || entry.screenshotUrl != null) ...[
            const SizedBox(height: 12),
            _ReleaseScreenshotShowcaseCard(
              entry: entry,
              showFeatureOverlay: entry.build == 23,
            ),
          ],
          if (entry.highlights.isNotEmpty) ...[
            const SizedBox(height: 12),
            for (final bullet in entry.highlights)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 2),
                      child: Icon(
                        Icons.check_circle_outline_rounded,
                        size: 15.5,
                        color: Color(0xFF059669),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        bullet,
                        style: const TextStyle(
                          fontSize: 12.5,
                          height: 1.35,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}
