import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'pipebuyer_ios_kit.dart';

class MarketplaceMenuAction {
  const MarketplaceMenuAction({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.asset,
    this.subtitle,
    this.trailing,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  final String? asset;
  final String? subtitle;
  final Widget? trailing;
}

class MarketplaceMenuSection {
  const MarketplaceMenuSection({
    required this.title,
    required this.actions,
  });

  final String title;
  final List<MarketplaceMenuAction> actions;
}

class MarketplaceActionMenu extends StatefulWidget {
  const MarketplaceActionMenu({
    super.key,
    this.primaryActions = const [],
    this.gridActions = const [],
    this.quickGridActions = const [],
    this.sections = const [],
    this.moreActions = const [],
    this.footer = const [],
  });

  final List<MarketplaceMenuAction> primaryActions;
  final List<MarketplaceMenuAction> gridActions;
  final List<MarketplaceMenuAction> quickGridActions;
  final List<MarketplaceMenuSection> sections;
  final List<Widget> moreActions;
  final List<Widget> footer;

  @override
  State<MarketplaceActionMenu> createState() => _MarketplaceActionMenuState();
}

class _MarketplaceActionMenuState extends State<MarketplaceActionMenu> {
  static const _speech = MethodChannel('pipebuyer/menu_speech');
  static const _iosCanvas = Color(0xFFF4F7FA);
  static const _iosBorder = Color(0xFFD8E6F2);
  static const _iosNavy = Color(0xFF0A2136);
  static const _iosOrange = Color(0xFFC74A00);

  bool get _supportsSpeech =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.android);

  Future<void> _readMenu() async {
    final actions = [
      ...widget.primaryActions,
      ...widget.gridActions,
      ...widget.quickGridActions,
      for (final section in widget.sections) ...section.actions,
    ];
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
  Widget build(BuildContext context) {
    final grouped = widget.sections.isNotEmpty;
    if (grouped) {
      return _buildGroupedMenu(context);
    }
    return Drawer(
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

  Widget _buildGroupedMenu(BuildContext context) {
    final visibleSections = widget.sections
        .where((section) => section.actions.isNotEmpty)
        .toList(growable: false);

    return Drawer(
      width: MediaQuery.sizeOf(context).width.clamp(0.0, 420.0).toDouble(),
      backgroundColor: _iosCanvas,
      surfaceTintColor: Colors.transparent,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DecoratedBox(
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(
                  bottom: BorderSide(color: _iosBorder),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 8, 8, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: const Text(
                          'More',
                          style: TextStyle(
                            color: _iosNavy,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ),
                    ),
                    if (_supportsSpeech)
                      Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: TextButton.icon(
                          onPressed: _readMenu,
                          style: TextButton.styleFrom(
                            backgroundColor: const Color(0xFFFFF4EC),
                            foregroundColor: _iosNavy,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 8,
                            ),
                            minimumSize: const Size(48, 40),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(999),
                              side: const BorderSide(color: Color(0xFFF5D0B5)),
                            ),
                            textStyle: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          icon: const Icon(
                            Icons.volume_up_rounded,
                            size: 17,
                            color: _iosOrange,
                          ),
                          label: const Text('Read menu'),
                        ),
                      ),
                    IconButton(
                      tooltip: 'Close menu',
                      onPressed: () => Scaffold.of(context).closeDrawer(),
                      icon: const Icon(Icons.close_rounded, color: _iosNavy),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
                children: [
                  if (widget.quickGridActions.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(6, 0, 6, 7),
                      child: Semantics(
                        header: true,
                        child: const Text(
                          'QUICK ACCESS',
                          style: TextStyle(
                            color: Color(0xFF5A6B7C),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.7,
                          ),
                        ),
                      ),
                    ),
                    _MarketplaceQuickAccessGrid(
                      actions: widget.quickGridActions,
                    ),
                    const SizedBox(height: 10),
                  ],
                  for (final section in visibleSections) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(6, 2, 6, 7),
                      child: Semantics(
                        header: true,
                        child: Text(
                          section.title.toUpperCase(),
                          style: const TextStyle(
                            color: Color(0xFF5A6B7C),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.7,
                          ),
                        ),
                      ),
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: _iosBorder),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (var i = 0;
                                i < section.actions.length;
                                i++) ...[
                              if (i > 0)
                                const Divider(
                                  height: 1,
                                  thickness: 1,
                                  indent: 56,
                                  color: Color(0xFFE8EFF6),
                                ),
                              _MarketplaceGroupedMenuRow(
                                action: section.actions[i],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  if (widget.moreActions.isNotEmpty) ...[
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: _iosBorder),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Column(children: widget.moreActions),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  if (widget.footer.isNotEmpty) ...[
                    const Divider(color: _iosBorder, height: 18),
                    ...widget.footer,
                  ],
                  const SizedBox(height: 6),
                  const Center(child: IosVersionFooter()),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MarketplaceQuickAccessGrid extends StatelessWidget {
  const _MarketplaceQuickAccessGrid({required this.actions});

  final List<MarketplaceMenuAction> actions;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < actions.length; i += 2) {
      if (i > 0) rows.add(const SizedBox(height: 6));
      rows.add(
        Row(
          children: [
            Expanded(child: _QuickAccessCard(action: actions[i])),
            const SizedBox(width: 6),
            Expanded(
              child: i + 1 < actions.length
                  ? _QuickAccessCard(action: actions[i + 1])
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      );
    }
    return Column(children: rows);
  }
}

class _QuickAccessCard extends StatelessWidget {
  const _QuickAccessCard({required this.action});

  final MarketplaceMenuAction action;

  @override
  Widget build(BuildContext context) {
    const navy = Color(0xFF0A2136);
    const orange = Color(0xFFC74A00);
    return Semantics(
      button: true,
      selected: action.selected,
      child: Material(
        color: action.selected ? const Color(0xFFFFF5EE) : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(13),
          side: BorderSide(
            color: action.selected
                ? const Color(0xFFF5D0B5)
                : const Color(0xFFD8E6F2),
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(13),
          onTap: action.onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 50),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
              child: Row(
                children: [
                  ExcludeSemantics(
                    child: Container(
                      width: 34,
                      height: 34,
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF4F7FA),
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(
                          color: action.selected
                              ? const Color(0xFFF5D0B5)
                              : const Color(0xFFE2E8F0),
                        ),
                      ),
                      child: action.asset != null
                          ? Image.asset(
                              action.asset!,
                              width: 34,
                              height: 34,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Icon(
                                action.icon,
                                size: 18,
                                color: action.selected ? orange : navy,
                              ),
                            )
                          : Icon(
                              action.icon,
                              size: 18,
                              color: action.selected ? orange : navy,
                            ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          action.label,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: navy,
                            fontSize: 11.8,
                            fontWeight: FontWeight.w800,
                            height: 1.12,
                          ),
                        ),
                        if (action.subtitle != null &&
                            action.subtitle!.isNotEmpty)
                          Text(
                            action.subtitle!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFF5A6B7C),
                              fontSize: 10.2,
                              fontWeight: FontWeight.w500,
                              height: 1.2,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MarketplaceGroupedMenuRow extends StatelessWidget {
  const _MarketplaceGroupedMenuRow({required this.action});

  final MarketplaceMenuAction action;

  @override
  Widget build(BuildContext context) {
    const navy = Color(0xFF0A2136);
    const orange = Color(0xFFC74A00);
    const ink = Color(0xFF102033);

    return Semantics(
      button: true,
      selected: action.selected,
      child: Material(
        color: action.selected ? const Color(0xFFFFF5EE) : Colors.white,
        child: InkWell(
          onTap: action.onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              child: Row(
                children: [
                  ExcludeSemantics(
                    child: Container(
                      width: 38,
                      height: 38,
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: action.selected
                            ? const Color(0xFFFFE5D3)
                            : const Color(0xFFF4F7FA),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: action.selected
                              ? const Color(0xFFF5D0B5)
                              : const Color(0xFFD8E6F2),
                        ),
                      ),
                      child: action.asset != null
                          ? Image.asset(
                              action.asset!,
                              width: 38,
                              height: 38,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Icon(
                                action.icon,
                                size: 19,
                                color: action.selected ? orange : navy,
                              ),
                            )
                          : Icon(
                              action.icon,
                              size: 19,
                              color: action.selected ? orange : navy,
                            ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          action.label,
                          style: TextStyle(
                            color: action.selected ? navy : ink,
                            fontSize: 14.5,
                            fontWeight: action.selected
                                ? FontWeight.w800
                                : FontWeight.w700,
                          ),
                        ),
                        if (action.subtitle != null &&
                            action.subtitle!.isNotEmpty) ...[
                          const SizedBox(height: 1),
                          Text(
                            action.subtitle!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFF5A6B7C),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (action.trailing != null) ...[
                    const SizedBox(width: 6),
                    action.trailing!,
                  ],
                  const SizedBox(width: 4),
                  ExcludeSemantics(
                    child: Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color:
                          action.selected ? orange : const Color(0xFF94A3B8),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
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
        fontSize: compact ? (primary ? 14 : 13) : (primary ? 20 : 14),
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
            padding: compact && !primary
                ? const EdgeInsets.symmetric(horizontal: 5, vertical: 6)
                : const EdgeInsets.all(8),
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
                      SizedBox(
                        width: compact ? 24 : 56,
                        height: compact ? 24 : 44,
                        child: artwork,
                      ),
                      SizedBox(height: compact ? 3 : 5),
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
