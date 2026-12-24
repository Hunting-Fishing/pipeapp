import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../core/config/public_release_config.dart';
import 'marketplace_navigation.dart';
import 'pipebuyer_release_updates.dart';

/// Canonical iOS grouped-card design tokens matching Pipe Buyer's `More` drawer.
class PipeBuyerIosTokens {
  PipeBuyerIosTokens._();

  static const Color canvas = Color(0xFFF4F7FA);
  static const Color card = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFD8E6F2);
  static const Color divider = Color(0xFFE8EFF6);
  static const Color navy = Color(0xFF0A2136);
  static const Color slate = Color(0xFF5A6B7C);
  static const Color orange = Color(0xFFC74A00);
  static const Color orangeSoft = Color(0xFFFFF4EC);
  static const Color orangeBorder = Color(0xFFF5D0B5);
  static const Color blue = Color(0xFF1D4ED8);
  static const Color blueSoft = Color(0xFFEFF6FF);
  static const Color blueBorder = Color(0xFFBFDBFE);
  static const Color green = Color(0xFF15803D);
  static const Color greenSoft = Color(0xFFECFDF5);
  static const Color greenBorder = Color(0xFFBBF7D0);
  static const Color purple = Color(0xFF6D28D9);
  static const Color purpleSoft = Color(0xFFF5F3FF);
  static const Color purpleBorder = Color(0xFFDDD6FE);
  static const Color red = Color(0xFFB91C1C);
  static const Color redSoft = Color(0xFFFEF2F2);
  static const Color redBorder = Color(0xFFFECACA);
  static const Color slateSoft = Color(0xFFEEF4FA);
  static const Color neutralSoft = Color(0xFFF1F5F9);

  static const double cardRadius = 16;
  static const double controlRadius = 12;
  static const double tileRadius = 10;
  static const double pillRadius = 999;

  static BoxDecoration groupedCardDecoration({Color? color, Color? borderColor}) =>
      BoxDecoration(
        color: color ?? card,
        borderRadius: BorderRadius.circular(cardRadius),
        border: Border.all(color: borderColor ?? border),
      );
}

/// 16 custom minimalist vector SVG icons unified across Admin & Customer screens.
/// Each SVG uses `currentColor` stroke replaced cleanly at render time so icons
/// stay razor-sharp at every pixel density across iPhone, iPad, Android, and Web.
class PipeBuyerIosIcons {
  PipeBuyerIosIcons._();

  static const String pipeTubing = '''
<svg viewBox="0 0 24 24" fill="none" stroke="CURRENT" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">
  <circle cx="8" cy="15.5" r="3.5"/><circle cx="16" cy="15.5" r="3.5"/><circle cx="12" cy="9" r="3.5"/>
  <circle cx="8" cy="15.5" r="1.2"/><circle cx="16" cy="15.5" r="1.2"/><circle cx="12" cy="9" r="1.2"/>
</svg>''';

  static const String materialsOthers = '''
<svg viewBox="0 0 24 24" fill="none" stroke="CURRENT" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">
  <path d="M4 6h10M4 18h10M9 6v12M5 6l-1 1M13 6l1 1M5 18l-1-1M13 18l1-1"/>
  <rect x="14.5" y="10" width="6" height="8" rx="1"/><path d="M14.5 14h6M17.5 10v8"/>
</svg>''';

  static const String storeTools = '''
<svg viewBox="0 0 24 24" fill="none" stroke="CURRENT" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">
  <path d="M14.7 6.3a3.5 3.5 0 0 1-4.8 4.8L5 16l2.5 2.5 4.9-4.9a3.5 3.5 0 0 1 4.8-4.8l-2 2-1.5-1.5 2-2Z"/>
  <path d="M14 14h5l.8 6H13.2L14 14Z"/><path d="M15.2 14v-1a1.3 1.3 0 0 1 2.6 0v1"/>
</svg>''';

  static const String vendorApps = '''
<svg viewBox="0 0 24 24" fill="none" stroke="CURRENT" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">
  <path d="M12 3 4 7v5c0 5 3.4 8.3 8 9.5 4.6-1.2 8-4.5 8-9.5V7l-8-4Z"/>
  <path d="m8 12.2 2.2 2.2 2-2 1.8 1.8 2.2-2.2M10.2 10l1.8-1.5L13.8 10"/>
</svg>''';

  static const String affiliateTags = '''
<svg viewBox="0 0 24 24" fill="none" stroke="CURRENT" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">
  <path d="M4 12.6V6a2 2 0 0 1 2-2h6.6l7.2 7.2a2 2 0 0 1 0 2.8l-5.8 5.8a2 2 0 0 1-2.8 0L4 12.6Z"/>
  <circle cx="8.5" cy="8.5" r="1.2"/><path d="m11 15 4-4"/>
</svg>''';

  static const String rolesAccess = '''
<svg viewBox="0 0 24 24" fill="none" stroke="CURRENT" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">
  <path d="M12 3 4.5 6v5.8c0 4.6 3.2 8 7.5 9.2 4.3-1.2 7.5-4.6 7.5-9.2V6L12 3Z"/>
  <path d="m8.8 12.2 2.2 2.2 4.5-4.6"/>
</svg>''';

  static const String directoryAdmin = '''
<svg viewBox="0 0 24 24" fill="none" stroke="CURRENT" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">
  <rect x="4" y="4" width="12" height="16" rx="2"/><circle cx="10" cy="9.5" r="2"/>
  <path d="M7 15.5c.8-1.4 2-2 3-2s2.2.6 3 2"/>
  <circle cx="17.5" cy="15.5" r="2.5"/><path d="m19.5 17.5 2 2"/>
</svg>''';

  static const String insuranceHub = '''
<svg viewBox="0 0 24 24" fill="none" stroke="CURRENT" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">
  <path d="M12 3 4.5 6v5.5c0 4.6 3.2 8.1 7.5 9.5 4.3-1.4 7.5-4.9 7.5-9.5V6L12 3Z"/>
  <path d="M12 8.5v7M8.5 12h7"/>
</svg>''';

  static const String partnerDeals = '''
<svg viewBox="0 0 24 24" fill="none" stroke="CURRENT" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">
  <rect x="4" y="7" width="16" height="11" rx="2"/>
  <path d="M9 7V5a1.5 1.5 0 0 1 1.5-1.5h3A1.5 1.5 0 0 1 15 5v2"/>
  <circle cx="12" cy="12.5" r="2"/><path d="m10.5 14.2-.8 4.3 2.3-1.2 2.3 1.2-.8-4.3"/>
</svg>''';

  static const String activeDevices = '''
<svg viewBox="0 0 24 24" fill="none" stroke="CURRENT" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">
  <rect x="3" y="9" width="7" height="11" rx="1.4"/><path d="M6.5 17.2h.01"/>
  <path d="M9.5 6.5h10a1.5 1.5 0 0 1 1.5 1.5v8.5H10"/><path d="M11 19h10.5"/>
</svg>''';

  static const String taxCompliance = '''
<svg viewBox="0 0 24 24" fill="none" stroke="CURRENT" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">
  <path d="M6 3.5h8l4 4v13H6v-17Z"/><path d="M14 3.5v4h4"/><path d="M9 11h5M9 14.5h2"/>
  <circle cx="15.5" cy="15.5" r="3.5"/><path d="m14.2 16.8 2.6-2.6"/>
</svg>''';

  static const String weightCatalog = '''
<svg viewBox="0 0 24 24" fill="none" stroke="CURRENT" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">
  <path d="M12 4v16M7 20h10M5 7h14"/>
  <path d="M5 7 3 13h4L5 7ZM19 7l-2 6h4l-2-6Z"/><path d="M3 13a2 2 0 0 0 4 0M17 13a2 2 0 0 0 4 0"/>
</svg>''';

  static const String auctions = '''
<svg viewBox="0 0 24 24" fill="none" stroke="CURRENT" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">
  <path d="m13 5 6 6M9.5 8.5l6 6M11 6.5l2.5-2.5 5 5-2.5 2.5M4.5 19.5l6.5-6.5M3 21h9"/>
  <circle cx="17.5" cy="6.5" r="0.4"/>
</svg>''';

  static const String dispatch = '''
<svg viewBox="0 0 24 24" fill="none" stroke="CURRENT" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">
  <path d="M2.5 15.5V9h10v6.5M12.5 10.5h4.2l2.8 3.2v1.8h-7"/>
  <circle cx="6.5" cy="16.5" r="2"/><circle cx="16.5" cy="16.5" r="2"/>
  <path d="M8.5 16.5h6M3.5 7h8"/>
</svg>''';

  static const String releaseHistory = '''
<svg viewBox="0 0 24 24" fill="none" stroke="CURRENT" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">
  <path d="M4.5 12a7.5 7.5 0 1 1 2.2 5.3"/><path d="M4.5 17.5V12h5.5"/>
  <path d="M12 8v4.5l3 1.8"/>
</svg>''';

  static const String security = '''
<svg viewBox="0 0 24 24" fill="none" stroke="CURRENT" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">
  <path d="M12 3 4.5 6v5.8c0 4.6 3.2 8 7.5 9.2 4.3-1.2 7.5-4.6 7.5-9.2V6L12 3Z"/>
  <rect x="9.2" y="11" width="5.6" height="4.8" rx="1"/><path d="M10.4 11V9.6a1.6 1.6 0 0 1 3.2 0V11"/>
</svg>''';

  static SvgPicture svg(
    String rawSvg, {
    required Color color,
    double size = 19,
  }) {
    final hex = '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
    return SvgPicture.string(
      rawSvg.replaceAll('CURRENT', hex),
      width: size,
      height: size,
      excludeFromSemantics: true,
    );
  }
}

/// Soft-tinted 34×34 rounded-square icon tile used across every grouped list row.
class IosIconTile extends StatelessWidget {
  const IosIconTile({
    super.key,
    this.icon,
    this.svgIcon,
    this.color = PipeBuyerIosTokens.navy,
    this.background = PipeBuyerIosTokens.slateSoft,
    this.borderColor,
    this.size = 34,
    this.iconSize = 18,
  }) : assert(icon != null || svgIcon != null);

  final IconData? icon;
  final String? svgIcon;
  final Color color;
  final Color background;
  final Color? borderColor;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(PipeBuyerIosTokens.tileRadius),
        border: Border.all(
          color: borderColor ?? color.withValues(alpha: 0.14),
        ),
      ),
      child: svgIcon != null
          ? PipeBuyerIosIcons.svg(svgIcon!, color: color, size: iconSize)
          : Icon(icon, color: color, size: iconSize),
    );
  }
}

/// Uppercase muted section label with optional right-aligned compact action.
class IosSectionHeader extends StatelessWidget {
  const IosSectionHeader({
    super.key,
    required this.title,
    this.trailing,
    this.subtitle,
    this.padding = const EdgeInsets.fromLTRB(6, 4, 6, 7),
  });

  final String title;
  final Widget? trailing;
  final String? subtitle;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    title.toUpperCase(),
                    style: const TextStyle(
                      color: PipeBuyerIosTokens.slate,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.65,
                    ),
                  ),
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
          if (subtitle != null && subtitle!.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              subtitle!,
              style: const TextStyle(
                color: PipeBuyerIosTokens.slate,
                fontSize: 11.5,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// White rounded card (`16px` radius, `1px #D8E6F2` border) with hairline inner dividers.
class IosGroupedCard extends StatelessWidget {
  const IosGroupedCard({
    super.key,
    required this.child,
    this.padding,
    this.color,
    this.borderColor,
    this.margin,
  });

  factory IosGroupedCard.divided({
    Key? key,
    required List<Widget> children,
    double dividerIndent = 60,
    Color? color,
    Color? borderColor,
    EdgeInsetsGeometry? margin,
  }) {
    final items = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) {
        items.add(
          Divider(
            height: 1,
            thickness: 1,
            indent: dividerIndent,
            color: PipeBuyerIosTokens.divider,
          ),
        );
      }
      items.add(children[i]);
    }
    return IosGroupedCard(
      key: key,
      color: color,
      borderColor: borderColor,
      margin: margin,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: items,
      ),
    );
  }

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Color? color;
  final Color? borderColor;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    Widget body = ClipRRect(
      borderRadius: BorderRadius.circular(PipeBuyerIosTokens.cardRadius),
      child: padding != null ? Padding(padding: padding!, child: child) : child,
    );
    body = DecoratedBox(
      decoration: PipeBuyerIosTokens.groupedCardDecoration(
        color: color,
        borderColor: borderColor,
      ),
      child: body,
    );
    if (margin != null) {
      return Padding(padding: margin!, child: body);
    }
    return body;
  }
}

/// Crisp iOS settings-style list row with rounded icon tile, optional badge, and chevron.
class IosGroupedRow extends StatelessWidget {
  const IosGroupedRow({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.svgIcon,
    this.iconColor = PipeBuyerIosTokens.navy,
    this.iconBackground = PipeBuyerIosTokens.slateSoft,
    this.titleColor,
    this.badge,
    this.trailing,
    this.showChevron = true,
    this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final String? svgIcon;
  final Color iconColor;
  final Color iconBackground;
  final Color? titleColor;
  final Widget? badge;
  final Widget? trailing;
  final bool showChevron;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final content = Padding(
      padding: padding,
      child: Row(
        children: [
          if (icon != null || svgIcon != null) ...[
            IosIconTile(
              icon: icon,
              svgIcon: svgIcon,
              color: iconColor,
              background: iconBackground,
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        title,
                        style: TextStyle(
                          color: titleColor ?? PipeBuyerIosTokens.navy,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (badge != null) ...[
                      const SizedBox(width: 7),
                      badge!,
                    ],
                  ],
                ),
                if (subtitle != null && subtitle!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: const TextStyle(
                      color: PipeBuyerIosTokens.slate,
                      fontSize: 12,
                      height: 1.28,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 8),
            trailing!,
          ],
          if (showChevron && onTap != null) ...[
            const SizedBox(width: 4),
            const Icon(
              Icons.chevron_right_rounded,
              color: Color(0xFF94A3B8),
              size: 20,
            ),
          ],
        ],
      ),
    );
    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: content,
      ),
    );
  }
}

/// Compact rounded pill status badge (`PENDING`, `ADMIN`, `This device`, `v1.0.12`).
class IosStatusPill extends StatelessWidget {
  const IosStatusPill({
    super.key,
    required this.label,
    this.background = PipeBuyerIosTokens.orangeSoft,
    this.foreground = PipeBuyerIosTokens.orange,
    this.borderColor,
    this.icon,
    this.fontSize = 10.5,
  });

  final String label;
  final Color background;
  final Color foreground;
  final Color? borderColor;
  final IconData? icon;
  final double fontSize;

  factory IosStatusPill.forStatus(String status) {
    final normalized = status.trim().toLowerCase();
    if (normalized == 'approved' ||
        normalized == 'active' ||
        normalized == 'verified' ||
        normalized == 'published') {
      return IosStatusPill(
        label: status.replaceAll('_', ' ').toUpperCase(),
        background: PipeBuyerIosTokens.greenSoft,
        foreground: PipeBuyerIosTokens.green,
        borderColor: PipeBuyerIosTokens.greenBorder,
      );
    }
    if (normalized == 'declined' ||
        normalized == 'rejected' ||
        normalized == 'flagged' ||
        normalized == 'restricted') {
      return IosStatusPill(
        label: status.replaceAll('_', ' ').toUpperCase(),
        background: PipeBuyerIosTokens.redSoft,
        foreground: PipeBuyerIosTokens.red,
        borderColor: PipeBuyerIosTokens.redBorder,
      );
    }
    if (normalized == 'under_review' ||
        normalized == 'in_review' ||
        normalized == 'in review') {
      return IosStatusPill(
        label: status.replaceAll('_', ' ').toUpperCase(),
        background: PipeBuyerIosTokens.blueSoft,
        foreground: PipeBuyerIosTokens.blue,
        borderColor: PipeBuyerIosTokens.blueBorder,
      );
    }
    if (normalized == 'waitlisted') {
      return IosStatusPill(
        label: status.replaceAll('_', ' ').toUpperCase(),
        background: PipeBuyerIosTokens.purpleSoft,
        foreground: PipeBuyerIosTokens.purple,
        borderColor: PipeBuyerIosTokens.purpleBorder,
      );
    }
    return IosStatusPill(
      label: status.replaceAll('_', ' ').toUpperCase(),
      background: PipeBuyerIosTokens.orangeSoft,
      foreground: PipeBuyerIosTokens.orange,
      borderColor: PipeBuyerIosTokens.orangeBorder,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(PipeBuyerIosTokens.pillRadius),
        border: borderColor != null ? Border.all(color: borderColor!) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: fontSize + 1.5, color: foreground),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              color: foreground,
              fontSize: fontSize,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}

/// Option descriptor for [IosSectionPickerCard] and [showIosSectionPickerSheet].
class IosSectionOption {
  const IosSectionOption({
    required this.index,
    required this.label,
    required this.icon,
    this.svgIcon,
    this.subtitle,
    this.badgeText,
  });

  final int index;
  final String label;
  final IconData icon;
  final String? svgIcon;
  final String? subtitle;
  final String? badgeText;
}

/// Replaces clipped horizontal `TabBar`s with a crisp grouped iOS picker card
/// that opens a clean modal bottom sheet listing every section with checkmarks.
class IosSectionPickerCard extends StatelessWidget {
  const IosSectionPickerCard({
    super.key,
    required this.options,
    required this.selectedIndex,
    required this.onSelected,
    required this.sheetTitle,
    this.helperCaption,
    this.tileColor = PipeBuyerIosTokens.orange,
    this.tileBackground = PipeBuyerIosTokens.orangeSoft,
  });

  final List<IosSectionOption> options;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final String sheetTitle;
  final String? helperCaption;
  final Color tileColor;
  final Color tileBackground;

  Future<void> _openSheet(BuildContext context) async {
    final chosen = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      backgroundColor: PipeBuyerIosTokens.canvas,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      sheetTitle,
                      style: const TextStyle(
                        color: PipeBuyerIosTokens.navy,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: PipeBuyerIosTokens.navy,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Flexible(
                child: SingleChildScrollView(
                  child: IosGroupedCard.divided(
                    children: options.map((opt) {
                      final active = opt.index == selectedIndex;
                      return IosGroupedRow(
                        title: opt.label,
                        subtitle: opt.subtitle,
                        icon: opt.icon,
                        svgIcon: opt.svgIcon,
                        iconColor: active
                            ? tileColor
                            : PipeBuyerIosTokens.navy,
                        iconBackground: active
                            ? tileBackground
                            : PipeBuyerIosTokens.slateSoft,
                        badge: opt.badgeText != null
                            ? IosStatusPill(
                                label: opt.badgeText!,
                                background: active
                                    ? PipeBuyerIosTokens.orangeSoft
                                    : PipeBuyerIosTokens.neutralSoft,
                                foreground: active
                                    ? PipeBuyerIosTokens.orange
                                    : PipeBuyerIosTokens.slate,
                              )
                            : null,
                        showChevron: false,
                        trailing: active
                            ? Icon(
                                Icons.check_circle_rounded,
                                color: tileColor,
                                size: 21,
                              )
                            : null,
                        onTap: () => Navigator.of(sheetContext).pop(opt.index),
                      );
                    }).toList(growable: false),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (chosen != null && chosen != selectedIndex) {
      onSelected(chosen);
    }
  }

  @override
  Widget build(BuildContext context) {
    final safeIdx = selectedIndex.clamp(0, options.length - 1);
    final current = options[safeIdx];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        IosGroupedCard(
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => _openSheet(context),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                child: Row(
                  children: [
                    IosIconTile(
                      icon: current.icon,
                      svgIcon: current.svgIcon,
                      color: tileColor,
                      background: tileBackground,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            current.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: PipeBuyerIosTokens.navy,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${safeIdx + 1} of ${options.length} sections · Tap to switch',
                            style: const TextStyle(
                              color: PipeBuyerIosTokens.slate,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: PipeBuyerIosTokens.slate,
                      size: 24,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (helperCaption != null && helperCaption!.isNotEmpty) ...[
          const SizedBox(height: 5),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text(
              helperCaption!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: PipeBuyerIosTokens.slate,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Crisp single-row horizontally scrollable filter pills (replaces stacked Wrap chips).
class IosFilterPillBar extends StatelessWidget {
  const IosFilterPillBar({
    super.key,
    required this.items,
    required this.selectedKey,
    required this.onSelected,
    this.padding = EdgeInsets.zero,
  });

  final List<({String key, String label})> items;
  final String selectedKey;
  final ValueChanged<String> onSelected;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: padding,
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(width: 7),
            _IosFilterPill(
              label: items[i].label,
              selected: items[i].key == selectedKey,
              onTap: () => onSelected(items[i].key),
            ),
          ],
        ],
      ),
    );
  }
}

class _IosFilterPill extends StatelessWidget {
  const _IosFilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? PipeBuyerIosTokens.orangeSoft
          : PipeBuyerIosTokens.card,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected
              ? PipeBuyerIosTokens.orange
              : PipeBuyerIosTokens.border,
        ),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Text(
            label,
            style: TextStyle(
              color: selected
                  ? PipeBuyerIosTokens.orange
                  : PipeBuyerIosTokens.navy,
              fontSize: 12,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact inline disclosure row keeping 100% of secondary links/notes/sessions
/// one tap away while cutting long vertical scrolling.
class IosDisclosureRow extends StatefulWidget {
  const IosDisclosureRow({
    super.key,
    required this.label,
    required this.child,
    this.icon,
    this.initiallyExpanded = false,
    this.collapsedBackground = const Color(0xFFF8FAFC),
    this.trailingLabel,
  });

  final String label;
  final Widget child;
  final IconData? icon;
  final bool initiallyExpanded;
  final Color collapsedBackground;
  final String? trailingLabel;

  @override
  State<IosDisclosureRow> createState() => _IosDisclosureRowState();
}

class _IosDisclosureRowState extends State<IosDisclosureRow> {
  late bool _expanded;

  @override
  void initState() {
    super.initState();
    _expanded = widget.initiallyExpanded;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: widget.collapsedBackground,
          child: InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              child: Row(
                children: [
                  if (widget.icon != null) ...[
                    Icon(
                      widget.icon,
                      size: 18,
                      color: PipeBuyerIosTokens.slate,
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: Text(
                      widget.label,
                      style: const TextStyle(
                        color: PipeBuyerIosTokens.navy,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (widget.trailingLabel != null && !_expanded) ...[
                    Text(
                      widget.trailingLabel!,
                      style: const TextStyle(
                        color: PipeBuyerIosTokens.slate,
                        fontSize: 11.5,
                      ),
                    ),
                    const SizedBox(width: 4),
                  ],
                  Icon(
                    _expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: PipeBuyerIosTokens.slate,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (_expanded) ...[
          const Divider(
            height: 1,
            thickness: 1,
            color: PipeBuyerIosTokens.divider,
          ),
          widget.child,
        ],
      ],
    );
  }
}

/// Compact rounded square refresh button matching the approved iOS Store Admin header.
class IosHeaderIconButton extends StatelessWidget {
  const IosHeaderIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: PipeBuyerIosTokens.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: PipeBuyerIosTokens.border),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onPressed,
          child: SizedBox(
            width: 34,
            height: 34,
            child: Icon(
              icon,
              size: 18,
              color: onPressed == null
                  ? PipeBuyerIosTokens.slate.withValues(alpha: 0.45)
                  : PipeBuyerIosTokens.navy,
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact orange pill CTA designed for tight iOS mobile headers without title truncation.
class IosHeaderPrimaryPill extends StatelessWidget {
  const IosHeaderPrimaryPill({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon = Icons.add_rounded,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: PipeBuyerIosTokens.orange,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: Colors.white),
              const SizedBox(width: 4),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Builds a crisp light iOS AppBar with hairline bottom divider and never-truncated title.
PreferredSizeWidget buildIosAppBar({
  String title = '',
  Widget? titleWidget,
  double? titleSpacing,
  List<Widget>? actions,
  Widget? leading,
  PreferredSizeWidget? bottom,
}) {
  return AppBar(
    backgroundColor: PipeBuyerIosTokens.card,
    foregroundColor: PipeBuyerIosTokens.navy,
    iconTheme: const IconThemeData(color: PipeBuyerIosTokens.navy),
    actionsIconTheme: const IconThemeData(color: PipeBuyerIosTokens.navy),
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    scrolledUnderElevation: 0,
    leading: leading,
    titleSpacing: titleSpacing ?? (leading == null ? 16 : 4),
    title: titleWidget ??
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: PipeBuyerIosTokens.navy,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
    actions: actions,
    bottom: PreferredSize(
      preferredSize: Size.fromHeight((bottom?.preferredSize.height ?? 0) + 1),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (bottom != null) bottom,
          const Divider(
            height: 1,
            thickness: 1,
            color: PipeBuyerIosTokens.border,
          ),
        ],
      ),
    ),
  );
}

/// Single source of truth for Pipe Buyer trademark/copyright footer text.
/// Registered Wyoming entity: 366 Industries Group LLC (per wyomingagents.com).
const String kPipeBuyerCopyrightLine =
    '© 2026 Pipe Buyer™ · 366 Industries Group LLC';

/// Formats the running app version cleanly (`v1.0.13 (24)`).
String formatPipeBuyerRunningVersion() {
  final raw = PublicReleaseConfiguration.appVersion.trim();
  if (raw.isEmpty) return 'v1.0';
  final parts = raw.split('+');
  return parts.length == 2 ? 'v${parts.first} (${parts.last})' : 'v$raw';
}

/// Compact iOS footer line displaying the running version and linking to release history.
class IosVersionFooter extends StatelessWidget {
  const IosVersionFooter({
    super.key,
    this.dark = false,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
  });

  final bool dark;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final version = formatPipeBuyerRunningVersion();
    final fg = dark ? Colors.white70 : PipeBuyerIosTokens.slate;
    final accent = dark ? const Color(0xFFFFA05C) : PipeBuyerIosTokens.orange;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => Navigator.of(context).push<void>(
          MaterialPageRoute<void>(
            builder: (_) => const PipeBuyerReleaseHistoryPage(),
          ),
        ),
        child: Padding(
          padding: padding,
          child: Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 4,
            runSpacing: 2,
            children: [
              Icon(Icons.verified_outlined, size: 13, color: accent),
              Text(
                'Pipe Buyer $version',
                style: TextStyle(
                  color: fg,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                '· History',
                style: TextStyle(
                  color: accent,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Persistent compact iOS bottom navigation + running version bar for standalone
/// admin/sub-portal screens so users are never stranded without navigation or footer.
class IosQuickNavBar extends StatelessWidget {
  const IosQuickNavBar({
    super.key,
    this.activeRoute = '',
  });

  final String activeRoute;

  @override
  Widget build(BuildContext context) {
    final items = <({
      String key,
      String label,
      IconData icon,
      VoidCallback onTap,
    })>[
      (
        key: 'home',
        label: 'Home',
        icon: Icons.home_outlined,
        onTap: () => MarketplaceNavigation.goHome(context),
      ),
      (
        key: 'browse',
        label: 'Browse',
        icon: Icons.search_rounded,
        onTap: () => MarketplaceNavigation.goToBrowse(context),
      ),
      (
        key: 'shop',
        label: 'Shop',
        icon: Icons.shopping_bag_outlined,
        onTap: () => MarketplaceNavigation.openShopStore(context),
      ),
      (
        key: 'account',
        label: 'Account',
        icon: Icons.person_outline_rounded,
        onTap: () => MarketplaceNavigation.goToAccount(context),
      ),
    ];

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: PipeBuyerIosTokens.card,
        border: Border(top: BorderSide(color: PipeBuyerIosTokens.border)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 8, 2),
              child: Row(
                children: [
                  for (final item in items)
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: item.onTap,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                item.icon,
                                size: 20,
                                color: item.key == activeRoute
                                    ? PipeBuyerIosTokens.orange
                                    : PipeBuyerIosTokens.slate,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                item.label,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: item.key == activeRoute
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                  color: item.key == activeRoute
                                      ? PipeBuyerIosTokens.orange
                                      : PipeBuyerIosTokens.slate,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const Divider(
              height: 1,
              thickness: 1,
              color: PipeBuyerIosTokens.divider,
            ),
            const Center(
              child: IosVersionFooter(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
