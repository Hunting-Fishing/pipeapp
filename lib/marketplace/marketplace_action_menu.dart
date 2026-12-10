import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class MarketplaceMenuAction {
  const MarketplaceMenuAction({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.asset,
    this.trailing,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  final String? asset;
  final Widget? trailing;
}

class MarketplaceActionMenu extends StatefulWidget {
  const MarketplaceActionMenu({
    super.key,
    required this.primaryActions,
    required this.gridActions,
    required this.moreActions,
    required this.footer,
  });

  final List<MarketplaceMenuAction> primaryActions;
  final List<MarketplaceMenuAction> gridActions;
  final List<Widget> moreActions;
  final List<Widget> footer;

  @override
  State<MarketplaceActionMenu> createState() => _MarketplaceActionMenuState();
}

class _MarketplaceActionMenuState extends State<MarketplaceActionMenu> {
  static const _speech = MethodChannel('pipebuyer/menu_speech');

  bool get _supportsSpeech =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.android);

  Future<void> _readMenu() async {
    final actions = [...widget.primaryActions, ...widget.gridActions];
    try {
      await _speech.invokeMethod<void>(
        'speak',
        actions.map((action) => action.label).join('. '),
      );
    } on PlatformException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Menu audio is unavailable.')),
        );
      }
    }
  }

  @override
  void dispose() {
    if (_supportsSpeech) {
      _speech.invokeMethod<void>('stop').ignore();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Drawer(
    width: MediaQuery.sizeOf(context).width.clamp(0.0, 440.0).toDouble(),
    backgroundColor: Colors.white,
    child: SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Row(
              children: [
                Expanded(
                  child: Image.asset(
                    'assets/images/pipe_buyer_logo_transparent.png',
                    height: 40,
                    alignment: Alignment.centerLeft,
                    semanticLabel: 'Pipe Buyer',
                  ),
                ),
                if (_supportsSpeech)
                  TextButton.icon(
                    onPressed: _readMenu,
                    icon: const Icon(
                      Icons.volume_up,
                      color: MarketplaceActionTile.orange,
                    ),
                    label: const Text('Read menu'),
                  ),
                IconButton(
                  tooltip: 'Close menu',
                  onPressed: () => Scaffold.of(context).closeDrawer(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              children: [
                Image.asset(
                  'assets/images/marketplace_home_hero_mobile.webp',
                  height: 84,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  excludeFromSemantics: true,
                ),
                ColoredBox(
                  color: MarketplaceActionTile.navy,
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final action in widget.primaryActions)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: MarketplaceActionTile(action: action),
                          ),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final minimumWidth =
                                95 *
                                MediaQuery.textScalerOf(context).scale(14) /
                                14;
                            final columns =
                                (constraints.maxWidth / minimumWidth)
                                    .floor()
                                    .clamp(1, 3);
                            final tileWidth =
                                (constraints.maxWidth - 8 * (columns - 1)) /
                                columns;
                            return Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final action in widget.gridActions)
                                  SizedBox(
                                    width: tileWidth,
                                    child: MarketplaceActionTile(
                                      action: action,
                                      primary: false,
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                ...widget.moreActions,
                const Divider(),
                ...widget.footer,
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// Picture-led navigation shared by the mobile action menu and Account.
class MarketplaceActionTile extends StatelessWidget {
  const MarketplaceActionTile({
    super.key,
    required this.action,
    this.primary = true,
    this.leading,
    this.compact = false,
  });

  static const navy = Color(0xFF0A2136);
  static const orange = Color(0xFFB94800);

  final MarketplaceMenuAction action;
  final bool primary;
  final Widget? leading;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final icon = Icon(
      action.icon,
      size: compact ? 23 : 38,
      color: MarketplaceActionTile.orange,
    );
    final asset = action.asset;
    final artwork = IconTheme.merge(
      data: const IconThemeData(color: orange),
      child:
          leading ??
          ExcludeSemantics(
            child: asset == null
                ? icon
                : Image.asset(
                    'assets/images/$asset',
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => icon,
                  ),
          ),
    );
    final label = Text(
      action.label,
      textAlign: primary ? TextAlign.start : TextAlign.center,
      style: TextStyle(
        fontSize: primary && !compact ? 20 : 14,
        fontWeight: FontWeight.w800,
        color: MarketplaceActionTile.navy,
      ),
    );
    final border = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: action.selected
          ? const BorderSide(color: MarketplaceActionTile.orange, width: 2)
          : BorderSide.none,
    );

    return Semantics(
      button: true,
      selected: action.selected,
      child: Material(
        color: action.selected ? const Color(0xFFFFF0E4) : Colors.white,
        shape: border,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: action.onTap,
          child: Container(
            constraints: BoxConstraints(
              minHeight: compact ? 48 : (primary ? 70 : 112),
            ),
            padding: const EdgeInsets.all(8),
            child: primary
                ? Row(
                    children: [
                      SizedBox(
                        width: compact ? 28 : 76,
                        height: compact ? 28 : 52,
                        child: artwork,
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: label),
                      Icon(
                        Icons.arrow_forward,
                        size: compact ? 16 : 24,
                        color: MarketplaceActionTile.orange,
                      ),
                    ],
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(width: 56, height: 44, child: artwork),
                      const SizedBox(height: 5),
                      label,
                      if (action.trailing != null) action.trailing!,
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
