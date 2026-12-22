import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/config/app_release_status.dart';
import '../core/config/public_release_config.dart';
import 'pipebuyer_release_updates.dart';

/// One compact line under the mobile drawer account card.
/// It never claims a build is current if Firebase cannot verify the manifest.
class PipeBuyerVersionStatusLine extends StatefulWidget {
  const PipeBuyerVersionStatusLine({
    super.key,
    this.loadStatus,
  });

  /// Injection point for widget tests; production reads the Firebase document.
  final Future<AppReleaseStatus> Function()? loadStatus;

  @override
  State<PipeBuyerVersionStatusLine> createState() =>
      _PipeBuyerVersionStatusLineState();
}

class _PipeBuyerVersionStatusLineState
    extends State<PipeBuyerVersionStatusLine> {
  late Future<AppReleaseStatus> _statusFuture;

  String get _platform {
    if (kIsWeb) return 'web';
    return switch (defaultTargetPlatform) {
      TargetPlatform.iOS => 'ios',
      TargetPlatform.android => 'android',
      _ => defaultTargetPlatform.name.toLowerCase(),
    };
  }

  String get _version => PublicReleaseConfiguration.appVersion;

  String get _versionLabel {
    final parts = _version.split('+');
    if (parts.length != 2) return 'Version $_version';
    return 'Version ${parts.first} (${parts.last})';
  }

  @override
  void initState() {
    super.initState();
    _statusFuture = widget.loadStatus?.call() ?? _loadStatus();
  }

  Future<AppReleaseStatus> _loadStatus() async {
    final platform = _platform;
    final build = AppReleaseStatus.buildNumberFromVersion(_version);
    if ((platform != 'ios' && platform != 'android') || build == null) {
      return const AppReleaseStatus();
    }

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('app_release_status')
          .doc('${platform}_production')
          .get(const GetOptions(source: Source.server));
      if (snapshot.metadata.isFromCache) {
        return const AppReleaseStatus();
      }
      return AppReleaseStatus.fromManifest(
        snapshot.data(),
        installedBuild: build,
      );
    } catch (_) {
      // Offline, missing document and permission failures are all neutral.
      return const AppReleaseStatus();
    }
  }

  Color _statusColor(BuildContext context, AppReleaseState state) =>
      switch (state) {
        AppReleaseState.current => const Color(0xFF238636),
        AppReleaseState.behind => const Color(0xFFD28B00),
        AppReleaseState.required => const Color(0xFFC62828),
        AppReleaseState.ahead => const Color(0xFF1769AA),
        AppReleaseState.unknown =>
          Theme.of(context).colorScheme.onSurface.withValues(alpha: .50),
      };

  Future<void> _showDetails(AppReleaseStatus status) async {
    final revision = PublicReleaseConfiguration.releaseSha;
    final diagnostic = <String>[
      'Pipe Buyer',
      'Platform: $_platform',
      'Installed: $_version',
      'Release revision: $revision',
      'Update status: ${status.supportLabel}',
    ].join('\n');

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('App information'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_versionLabel),
            const SizedBox(height: 8),
            Text('Platform: ${_platform.toUpperCase()}'),
            const SizedBox(height: 8),
            Text('Update status: ${status.supportLabel}'),
            const SizedBox(height: 8),
            Text('Release revision: $revision',
                maxLines: 2, overflow: TextOverflow.ellipsis),
            if (status.state == AppReleaseState.unknown) ...[
              const SizedBox(height: 12),
              const Text(
                'Unable to verify updates right now. Your installed version '
                'is still shown above.',
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      PipeBuyerReleaseHistoryPage(initialStatus: status),
                ),
              );
            },
            child: const Text("What's New & History"),
          ),
          TextButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: diagnostic));
              if (!dialogContext.mounted) return;
              Navigator.of(dialogContext).pop();
              if (mounted) {
                ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                  const SnackBar(content: Text('App information copied')),
                );
              }
            },
            child: const Text('Copy support info'),
          ),
          if (status.storeUrl != null || status.hasAvailableUpdate)
            TextButton(
              onPressed: () {
                if (status.storeUrl != null) {
                  launchUrl(
                    status.storeUrl!,
                    mode: LaunchMode.externalApplication,
                  );
                } else {
                  launchPipeBuyerStoreUpdate(context, status: status);
                }
              },
              child: Text(
                status.storeUrl != null
                    ? 'Open app store'
                    : status.storeActionLabelForPlatform(
                        Theme.of(context).platform,
                      ),
              ),
            ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
        child: FutureBuilder<AppReleaseStatus>(
          future: _statusFuture,
          builder: (context, snapshot) {
            final status = snapshot.data ?? const AppReleaseStatus();
            final checking =
                snapshot.connectionState != ConnectionState.done;
            final state = status.state;
            final label = checking ? 'Checking updates' : status.compactLabel;
            final color = _statusColor(context, state);
            return Semantics(
              label: '$_versionLabel, $label. App information',
              button: true,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => _showDetails(status),
                  child: SizedBox(
                    height: 30,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text(
                            _versionLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFF64748B),
                              fontSize: 11,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text('·',
                            style: TextStyle(color: Color(0xFF94A3B8))),
                        const SizedBox(width: 8),
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: color,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      );
}
