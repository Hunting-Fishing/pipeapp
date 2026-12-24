import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../core/accessibility/pipe_status_feedback.dart';
import 'marketplace_admin_access.dart';
import 'marketplace_admin_role_manager.dart';
import 'marketplace_admin_transaction_portal.dart';
import 'marketplace_admin_user_permissions_panel.dart';
import 'marketplace_exp_realty.dart';
import 'marketplace_navigation.dart';
import 'marketplace_payment_readiness.dart';
import 'marketplace_profile_tags.dart';
import 'marketplace_reporting.dart';
import 'marketplace_tax_compliance_admin_page.dart';
import 'pipebuyer_ios_kit.dart';

class MarketplaceAdminDashboard extends StatefulWidget {
  const MarketplaceAdminDashboard({
    super.key,
    this.initialTabIndex = 0,
    this.embedded = false,
  });

  final int initialTabIndex;
  final bool embedded;

  @override
  State<MarketplaceAdminDashboard> createState() =>
      _MarketplaceAdminDashboardState();
}

class _AdminSectionMeta {
  const _AdminSectionMeta({
    required this.index,
    required this.shortLabel,
    required this.fullLabel,
    required this.subtitle,
    required this.icon,
  });

  final int index;
  final String shortLabel;
  final String fullLabel;
  final String subtitle;
  final IconData icon;
}

class _MarketplaceAdminDashboardState extends State<MarketplaceAdminDashboard>
    with SingleTickerProviderStateMixin {
  static const Color _iosCanvas = Color(0xFFF4F7FA);
  static const Color _iosBorder = Color(0xFFD8E6F2);
  static const Color _iosDivider = Color(0xFFE8EFF6);
  static const Color _iosNavy = Color(0xFF0A2136);
  static const Color _iosSlate = Color(0xFF5A6B7C);
  static const Color _iosOrange = Color(0xFFC74A00);
  static const Color _iosOrangeSoft = Color(0xFFFFF4EC);
  static const Color _iosOrangeBorder = Color(0xFFF5D0B5);

  static const List<_AdminSectionMeta> _sections = <_AdminSectionMeta>[
    _AdminSectionMeta(
      index: 0,
      shortLabel: 'Intelligence',
      fullLabel: 'Marketplace Intelligence',
      subtitle: 'Volume, global basins & category breakdown',
      icon: Icons.analytics_outlined,
    ),
    _AdminSectionMeta(
      index: 1,
      shortLabel: 'Auctions',
      fullLabel: 'Auctions Engine & Control Board',
      subtitle: 'Live timed auctions, bids & overrides',
      icon: Icons.gavel_outlined,
    ),
    _AdminSectionMeta(
      index: 2,
      shortLabel: 'Records',
      fullLabel: 'Transaction Records',
      subtitle: 'Read-only lifecycle & deal records',
      icon: Icons.receipt_long_outlined,
    ),
    _AdminSectionMeta(
      index: 3,
      shortLabel: 'Billing',
      fullLabel: 'Billing & Provider Readiness',
      subtitle: 'Stripe, payouts & fee schedules',
      icon: Icons.account_balance_outlined,
    ),
    _AdminSectionMeta(
      index: 4,
      shortLabel: 'Users',
      fullLabel: 'Users, Permissions & Restrictions',
      subtitle: 'Roles, affiliate access & suspensions',
      icon: Icons.people_outline_rounded,
    ),
    _AdminSectionMeta(
      index: 5,
      shortLabel: 'Safety',
      fullLabel: 'Moderation & Safety',
      subtitle: 'Reports, tags & verification queues',
      icon: Icons.fact_check_outlined,
    ),
    _AdminSectionMeta(
      index: 6,
      shortLabel: 'Dispatch',
      fullLabel: 'Freight & Dispatch',
      subtitle: 'Active haul jobs & BOL monitoring',
      icon: Icons.local_shipping_outlined,
    ),
    _AdminSectionMeta(
      index: 7,
      shortLabel: 'Settings',
      fullLabel: 'Admin Settings',
      subtitle: 'Specialized portals, flags & eXp Realty',
      icon: Icons.settings_outlined,
    ),
  ];

  late final TabController _tabController;
  int _activeTabIndex = 0;

  // Analytics time granularity and filter states
  String _selectedGranularity =
      'Month (Month-by-Month)'; // Day, Week, Month, Quarter
  String _selectedCategoryFilter = 'All Categories';

  // Auctions Tab filter states
  String _auctionGranularity = 'Month (Month-by-Month)';
  String _auctionCategoryFilter = 'All Categories';

  bool _isAuthorized = false;
  bool _isLoadingAuth = true;

  // System feature flags state (platform_configuration/phase1_features)
  bool _auctionsEnabled = true;
  bool _wantedMatchingEnabled = true;
  bool _offersEnabled = true;
  bool _dispatchEnabled = true;
  bool _paidFeaturesEnabled = true;
  bool _regulatedListingsEnabled = true;
  bool _maintenanceMode = false;

  @override
  void initState() {
    super.initState();
    _activeTabIndex = widget.initialTabIndex.clamp(0, 7);
    _tabController = TabController(
      length: _sections.length,
      initialIndex: _activeTabIndex,
      vsync: this,
    );
    _tabController.addListener(_syncActiveTab);
    _checkAdminAuth();
    _loadFeatureFlags();
  }

  void _syncActiveTab() {
    if (!mounted || _activeTabIndex == _tabController.index) return;
    setState(() => _activeTabIndex = _tabController.index);
  }

  @override
  void dispose() {
    _tabController.removeListener(_syncActiveTab);
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _openSectionPicker() async {
    final chosen = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: _iosCanvas,
      showDragHandle: true,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(6, 0, 6, 10),
                child: Text(
                  'Admin Sections',
                  style: TextStyle(
                    color: _iosNavy,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: _iosBorder),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var i = 0; i < _sections.length; i++) ...[
                            if (i > 0)
                              const Divider(
                                height: 1,
                                thickness: 1,
                                indent: 56,
                                color: _iosDivider,
                              ),
                            _buildPickerRow(sheetCtx, _sections[i]),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (chosen != null && mounted) {
      _tabController.animateTo(chosen);
    }
  }

  Widget _buildPickerRow(BuildContext sheetCtx, _AdminSectionMeta section) {
    final selected = section.index == _activeTabIndex;
    return Material(
      color: selected ? _iosOrangeSoft : Colors.white,
      child: InkWell(
        onTap: () => Navigator.of(sheetCtx).pop(section.index),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: selected ? const Color(0xFFFFE5D3) : _iosCanvas,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  section.icon,
                  size: 19,
                  color: selected ? _iosOrange : _iosNavy,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      section.fullLabel,
                      style: TextStyle(
                        color: selected ? _iosNavy : const Color(0xFF102033),
                        fontSize: 14,
                        fontWeight:
                            selected ? FontWeight.w900 : FontWeight.w700,
                      ),
                    ),
                    Text(
                      section.subtitle,
                      style: const TextStyle(
                        color: _iosSlate,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              if (selected)
                const Icon(
                  Icons.check_circle_rounded,
                  size: 20,
                  color: _iosOrange,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _checkAdminAuth() async {
    final auth = await marketplaceAdministratorAccess();
    if (mounted) {
      setState(() {
        _isAuthorized = auth;
        _isLoadingAuth = false;
      });
    }
  }

  Future<void> _loadFeatureFlags() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('platform_configuration')
          .doc('phase1_features')
          .get();
      if (doc.exists && doc.data() != null) {
        final data = doc.data()!;
        setState(() {
          final marketplaceActive = data['marketplace'] as bool? ?? true;
          _maintenanceMode = !marketplaceActive;
          _wantedMatchingEnabled = data['wantedAds'] as bool? ?? true;
          _offersEnabled = data['offers'] as bool? ?? true;
          _auctionsEnabled = data['auctions'] as bool? ?? true;
          _dispatchEnabled = data['dispatch'] as bool? ?? true;
          _paidFeaturesEnabled = data['paidFeatures'] as bool? ?? false;
          _regulatedListingsEnabled =
              data['regulatedListings'] as bool? ?? true;
        });
      }
    } catch (_) {}
  }

  Future<void> _saveFeatureFlags() async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null || uid.isEmpty) {
        throw StateError('Signed-in administrator required.');
      }
      final docRef = FirebaseFirestore.instance
          .collection('platform_configuration')
          .doc('phase1_features');
      await FirebaseFirestore.instance.runTransaction((tx) async {
        final snapshot = await tx.get(docRef);
        final currentRevision =
            (snapshot.data()?['revision'] as num?)?.toInt() ?? 0;
        final nextPayload = <String, dynamic>{
          'marketplace': !_maintenanceMode,
          'wantedAds': _wantedMatchingEnabled,
          'offers': _offersEnabled,
          'auctions': _auctionsEnabled,
          'dispatch': _dispatchEnabled,
          'paidFeatures': _paidFeaturesEnabled,
          'regulatedListings': _regulatedListingsEnabled,
          'revision': snapshot.exists ? currentRevision + 1 : 1,
          'updatedAt': FieldValue.serverTimestamp(),
          'updatedByUid': uid,
        };
        tx.set(docRef, nextPayload);
      });

      if (mounted) {
        PipeFeedback.show(
          context,
          message: 'System Feature Flags updated!',
          tone: PipeStatusTone.success,
        );
      }
    } catch (e) {
      if (mounted) {
        PipeFeedback.show(
          context,
          message: 'Save flags failed: $e',
          tone: PipeStatusTone.error,
        );
      }
    }
  }

  void _switchToRegularUserView() {
    setMarketplaceAdminViewAsUserMode(true);
    final nav = Navigator.of(context);
    if (nav.canPop()) {
      nav.pop();
    } else {
      MarketplaceNavigation.goHome(context);
    }
    PipeFeedback.show(
      context,
      message:
          'Viewing what everyone else sees. Open your account menu anytime to switch back to Admin.',
      tone: PipeStatusTone.info,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingAuth) {
      if (widget.embedded) {
        return const Center(child: CircularProgressIndicator());
      }
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (!_isAuthorized) {
      final unauthorizedBody = Center(
        child: Container(
          padding: const EdgeInsets.all(24),
          constraints: const BoxConstraints(maxWidth: 460),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.shield_outlined, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              const Text(
                'Administrator Privileges Required',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                'This account does not have the administrator role required for this workspace. Sign in with an approved administrator account and complete multi-factor authentication.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey),
              ),
            ],
          ),
        ),
      );
      if (widget.embedded) {
        return unauthorizedBody;
      }
      return Scaffold(
        backgroundColor: PipeBuyerIosTokens.canvas,
        appBar: buildIosAppBar(title: 'Admin Portal Access'),
        body: unauthorizedBody,
      );
    }

    final Stream<QuerySnapshot<Map<String, dynamic>>>? pendingAppsStream =
        Firebase.apps.isNotEmpty
            ? FirebaseFirestore.instance
                .collection('shop_vendor_applications')
                .where(
                  'status',
                  whereIn: const <String>['pending', 'under_review'],
                )
                .limit(50)
                .snapshots()
            : null;

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: pendingAppsStream,
      builder: (context, pendingSnap) {
        final pendingVendorApps = pendingSnap.data?.docs.length ?? 0;
        final isWide = MediaQuery.sizeOf(context).width >= 1100;
        final activeSection = _sections[_activeTabIndex.clamp(0, 7)];

        final labeledShortcuts = <Widget>[
          _AdminShortcutPill(
            icon: Icons.visibility_outlined,
            label: isWide ? 'View What Everyone Else Sees' : 'User View',
            onTap: _switchToRegularUserView,
          ),
          _AdminShortcutPill(
            icon: Icons.shopping_bag_outlined,
            label: isWide ? 'Store & Affiliate Admin' : 'Store',
            badgeCount: pendingVendorApps,
            onTap: () => MarketplaceNavigation.openShopAdmin(
              context,
              initialSection: pendingVendorApps > 0 ? 'applications' : '',
            ),
          ),
          _AdminShortcutPill(
            icon: Icons.handshake_outlined,
            label: isWide ? 'Partner With Us Queue' : 'Partners',
            onTap: () => MarketplaceNavigation.openPartnerAdmin(context),
          ),
          _AdminShortcutPill(
            icon: Icons.shield_outlined,
            label: isWide ? 'Commercial Insurance Admin' : 'Insurance',
            onTap: () => MarketplaceNavigation.openInsuranceAdmin(context),
          ),
          _AdminShortcutPill(
            icon: Icons.menu_book_outlined,
            label: isWide ? 'Oilfield Directory Admin & Flagged' : 'Directory',
            highlighted: true,
            onTap: () => MarketplaceNavigation.openYellowPagesAdmin(context),
          ),
        ];

        final sectionNav = isWide
            ? SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: Row(
                  children: [
                    for (final section in _sections) ...[
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: _AdminTabChip(
                          icon: section.icon,
                          label: section.shortLabel,
                          selected: section.index == _activeTabIndex,
                          onTap: () => _tabController.animateTo(section.index),
                        ),
                      ),
                    ],
                  ],
                ),
              )
            : Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Material(
                        color: _iosOrange,
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          key: const Key('admin_section_picker_button'),
                          borderRadius: BorderRadius.circular(12),
                          onTap: _openSectionPicker,
                          child: Container(
                            height: 44,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Row(
                              children: [
                                Icon(
                                  activeSection.icon,
                                  size: 18,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    activeSection.fullLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                const Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Material(
                      color: _activeTabIndex == 7 ? _iosNavy : Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: _activeTabIndex == 7 ? _iosNavy : _iosBorder,
                        ),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => _tabController.animateTo(7),
                        child: Container(
                          height: 44,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.settings_outlined,
                                size: 17,
                                color: _activeTabIndex == 7
                                    ? Colors.white
                                    : _iosNavy,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                'Settings',
                                style: TextStyle(
                                  color: _activeTabIndex == 7
                                      ? Colors.white
                                      : _iosNavy,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );

        final headerBlock = Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(bottom: BorderSide(color: _iosBorder)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                child: Row(
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: _iosNavy,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.admin_panel_settings_rounded,
                        color: Colors.white,
                        size: 17,
                      ),
                    ),
                    const SizedBox(width: 9),
                    const Expanded(
                      child: Text(
                        'Admin Portal',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: _iosNavy,
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: _iosOrangeSoft,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: _iosOrangeBorder),
                      ),
                      child: const Text(
                        'ADMIN',
                        style: TextStyle(
                          color: _iosOrange,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 38,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
                  itemCount: labeledShortcuts.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 7),
                  itemBuilder: (_, idx) => labeledShortcuts[idx],
                ),
              ),
              const SizedBox(height: 2),
              sectionNav,
            ],
          ),
        );

        final portalBody = ColoredBox(
          color: _iosCanvas,
          child: Column(
            children: [
              if (pendingVendorApps > 0)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 2),
                  child: Material(
                    color: const Color(0xFFEFF6FF),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: const BorderSide(color: Color(0xFFBFDBFE)),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => MarketplaceNavigation.openShopAdmin(
                        context,
                        initialSection: 'applications',
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.notifications_active_rounded,
                              color: Color(0xFF1D4ED8),
                              size: 17,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '$pendingVendorApps Vendor Request${pendingVendorApps == 1 ? '' : 's'} awaiting review',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12.5,
                                  color: _iosNavy,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: _iosOrange,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: const Text(
                                'Review',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildAnalyticsTab(),
                    _buildAuctionsTab(),
                    _buildTransactionsTab(),
                    _buildBankingGatewaysTab(),
                    _buildUsersTab(),
                    _buildModerationTab(),
                    _buildDispatchTab(),
                    _buildSystemConfigTab(),
                  ],
                ),
              ),
            ],
          ),
        );

        if (widget.embedded) {
          return Material(
            color: _iosCanvas,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                headerBlock,
                Expanded(child: portalBody),
              ],
            ),
          );
        }

        // Responsive iPad / Tablet / Desktop Master-Detail Split View
        if (MediaQuery.sizeOf(context).width >= 960) {
          return Scaffold(
            backgroundColor: _iosCanvas,
            body: SafeArea(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: 280,
                    child: Container(
                      decoration: const BoxDecoration(
                        color: _iosCanvas,
                        border: Border(right: BorderSide(color: _iosBorder)),
                      ),
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
                        children: [
                          Row(
                            children: [
                              const IosIconTile(
                                svgIcon: PipeBuyerIosIcons.rolesAccess,
                                color: _iosOrange,
                                background: _iosOrangeSoft,
                                size: 38,
                                iconSize: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Pipe Buyer Admin',
                                      style: TextStyle(
                                        color: _iosNavy,
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    InkWell(
                                      borderRadius: BorderRadius.circular(999),
                                      onTap: () {
                                        marketplaceAdminViewAsUserMode.value =
                                            true;
                                        if (Navigator.of(context).canPop()) {
                                          Navigator.of(context).pop();
                                        }
                                      },
                                      child: const IosStatusPill(
                                        label: 'User View',
                                        background:
                                            PipeBuyerIosTokens.neutralSoft,
                                        foreground: _iosSlate,
                                        borderColor: _iosBorder,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (Navigator.of(context).canPop())
                                IosHeaderIconButton(
                                  icon: Icons.close_rounded,
                                  tooltip: 'Close Admin Portal',
                                  onPressed: () => Navigator.of(context).pop(),
                                ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          const IosSectionHeader(title: 'Core Admin'),
                          IosGroupedCard.divided(
                            dividerIndent: 56,
                            children: _sections.map((section) {
                              final selected = section.index == _activeTabIndex;
                              return IosGroupedRow(
                                icon: section.icon,
                                iconColor: selected ? _iosOrange : _iosNavy,
                                iconBackground: selected
                                    ? _iosOrangeSoft
                                    : PipeBuyerIosTokens.slateSoft,
                                title: section.shortLabel,
                                titleColor: selected ? _iosOrange : _iosNavy,
                                showChevron: false,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                                onTap: () =>
                                    _tabController.animateTo(section.index),
                              );
                            }).toList(growable: false),
                          ),
                          const SizedBox(height: 16),
                          const IosSectionHeader(title: 'Sub-Portals'),
                          IosGroupedCard.divided(
                            dividerIndent: 56,
                            children: [
                              IosGroupedRow(
                                svgIcon: PipeBuyerIosIcons.storeTools,
                                iconColor: _iosOrange,
                                iconBackground: _iosOrangeSoft,
                                title: 'Store & Vendors',
                                badge: pendingVendorApps > 0
                                    ? IosStatusPill(
                                        label: '$pendingVendorApps',
                                        background: _iosOrangeSoft,
                                        foreground: _iosOrange,
                                      )
                                    : null,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                                onTap: () =>
                                    MarketplaceNavigation.openShopAdmin(
                                  context,
                                  initialSection: pendingVendorApps > 0
                                      ? 'applications'
                                      : '',
                                ),
                              ),
                              IosGroupedRow(
                                svgIcon: PipeBuyerIosIcons.directoryAdmin,
                                iconColor: _iosNavy,
                                iconBackground: PipeBuyerIosTokens.slateSoft,
                                title: 'Directory Admin',
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                                onTap: () =>
                                    MarketplaceNavigation.openYellowPagesAdmin(
                                        context),
                              ),
                              IosGroupedRow(
                                svgIcon: PipeBuyerIosIcons.insuranceHub,
                                iconColor: PipeBuyerIosTokens.green,
                                iconBackground: PipeBuyerIosTokens.greenSoft,
                                title: 'Insurance Admin',
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                                onTap: () =>
                                    MarketplaceNavigation.openInsuranceAdmin(
                                        context),
                              ),
                              IosGroupedRow(
                                svgIcon: PipeBuyerIosIcons.partnerDeals,
                                iconColor: _iosOrange,
                                iconBackground: _iosOrangeSoft,
                                title: 'Partner Admin',
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                                onTap: () =>
                                    MarketplaceNavigation.openPartnerAdmin(
                                  context,
                                ),
                              ),
                              IosGroupedRow(
                                svgIcon: PipeBuyerIosIcons.taxCompliance,
                                iconColor: _iosNavy,
                                iconBackground: PipeBuyerIosTokens.slateSoft,
                                title: 'Tax & Weight',
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        const MarketplaceAdminTransactionPortal(),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 14,
                          ),
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            border: Border(
                              bottom: BorderSide(color: _iosBorder),
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  activeSection.fullLabel,
                                  style: const TextStyle(
                                    color: _iosNavy,
                                    fontSize: 19,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                              Text(
                                activeSection.subtitle,
                                style: const TextStyle(
                                  color: _iosSlate,
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(child: portalBody),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        return Scaffold(
          backgroundColor: _iosCanvas,
          appBar: buildIosAppBar(
            title: 'Admin Portal',
            actions: [
              TextButton.icon(
                onPressed: _openSectionPicker,
                icon: const Icon(Icons.grid_view_rounded, size: 17),
                label: const Text(
                  'Sections',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                style: TextButton.styleFrom(foregroundColor: _iosOrange),
              ),
              const SizedBox(width: 4),
            ],
          ),
          body: SafeArea(
            top: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(bottom: BorderSide(color: _iosBorder)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        height: 38,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
                          itemCount: labeledShortcuts.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 7),
                          itemBuilder: (_, idx) => labeledShortcuts[idx],
                        ),
                      ),
                      const SizedBox(height: 2),
                      sectionNav,
                    ],
                  ),
                ),
                Expanded(child: portalBody),
              ],
            ),
          ),
        );
      },
    );
  }

  // 1. GLOBAL MARKETPLACE INTELLIGENCE & AUTO-DYNAMIC COUNTRY WATCHBOARD
  Widget _buildAnalyticsTab() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('marketplace_transactions')
          .snapshots(),
      builder: (context, snapshot) {
        final isLoading = snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData;
        final transactions = snapshot.data?.docs ?? [];

        double totalVolume = 0.0;

        // Auto-Dynamic Global Energy Markets Country Map
        final Map<String, Map<String, dynamic>> dynamicCountryMarkets = {
          'USA': {
            'deals': 0,
            'volume': 0.0,
            'flag': '🇺🇸',
            'region': 'Permian/Bakken/Gulf',
          },
          'Canada': {
            'deals': 0,
            'volume': 0.0,
            'flag': '🇨🇦',
            'region': 'WCSB Alberta/SK',
          },
          'Saudi Arabia': {
            'deals': 0,
            'volume': 0.0,
            'flag': '🇸🇦',
            'region': 'Ghawar / Aramco',
          },
          'UAE': {
            'deals': 0,
            'volume': 0.0,
            'flag': '🇦🇪',
            'region': 'Abu Dhabi / ADNOC',
          },
          'Qatar': {
            'deals': 0,
            'volume': 0.0,
            'flag': '🇶🇦',
            'region': 'North Field LNG',
          },
          'Kuwait': {
            'deals': 0,
            'volume': 0.0,
            'flag': '🇰🇼',
            'region': 'Burgan Field',
          },
          'Norway': {
            'deals': 0,
            'volume': 0.0,
            'flag': '🇳🇴',
            'region': 'North Sea Equinor',
          },
          'United Kingdom': {
            'deals': 0,
            'volume': 0.0,
            'flag': '🇬🇧',
            'region': 'UKCS / Aberdeen',
          },
          'Russia': {
            'deals': 0,
            'volume': 0.0,
            'flag': '🇷🇺',
            'region': 'Yamal / W. Siberia',
          },
          'Mexico': {
            'deals': 0,
            'volume': 0.0,
            'flag': '🇲🇽',
            'region': 'Pemex Gulf Basins',
          },
          'Brazil': {
            'deals': 0,
            'volume': 0.0,
            'flag': '🇧🇷',
            'region': 'Santos Pre-Salt',
          },
          'Australia': {
            'deals': 0,
            'volume': 0.0,
            'flag': '🇦🇺',
            'region': 'Queensland LNG',
          },
          'China': {
            'deals': 0,
            'volume': 0.0,
            'flag': '🇨🇳',
            'region': 'Tarim / Sichuan',
          },
          'Nigeria': {
            'deals': 0,
            'volume': 0.0,
            'flag': '🇳🇬',
            'region': 'Niger Delta',
          },
        };

        // Categorized Collapsible Item Types (Default Collapsed First)
        final Map<String, Map<String, dynamic>> categoryItemTypes = {
          'OCTG Casing & Tubing': {
            'icon': Icons.line_weight,
            'soldPieces': 0,
            'volume': 0.0,
            'items': <String, int>{
              '2 3/8" Tubing': 0,
              '2 7/8" Tubing': 0,
              '3 1/2" Casing': 0,
              '4 1/2" Casing': 0,
              '5 1/2" Casing': 0,
              '7" Casing': 0,
              '9 5/8" Casing': 0,
              '13 3/8" Casing': 0,
            },
          },
          'Line Pipe & Pipeline Equipment': {
            'icon': Icons.route,
            'soldPieces': 0,
            'volume': 0.0,
            'items': <String, int>{
              'ERW Line Pipe': 0,
              'DSAW Large OD Pipeline': 0,
              'Seamless High-Pressure Line Pipe': 0,
              'Poly-Lined Pipeline Jointing': 0,
            },
          },
          'Structural Pipe & Piling': {
            'icon': Icons.foundation,
            'soldPieces': 0,
            'volume': 0.0,
            'items': <String, int>{
              'Structural Road Crossing Casing': 0,
              'Foundation Piling Pipe': 0,
              'Surplus Steel Culverts': 0,
            },
          },
          'Drill Pipe & Heavy Collars': {
            'icon': Icons.build_circle,
            'soldPieces': 0,
            'volume': 0.0,
            'items': <String, int>{
              'API Drill Pipe Joints': 0,
              'Spiral Drill Collars': 0,
              'Heavy Weight Drill Pipe (HWDP)': 0,
            },
          },
          'Wellhead Valves & Pressure Control': {
            'icon': Icons.settings_input_component,
            'soldPieces': 0,
            'volume': 0.0,
            'items': <String, int>{
              'API 10K Gate Valves': 0,
              'Christmas Tree Assemblies': 0,
              'BOP Stack Ram Components': 0,
              'Choke & Kill Manifolds': 0,
            },
          },
          'Tanks, Vessels & Production Units': {
            'icon': Icons.propane_tank,
            'soldPieces': 0,
            'volume': 0.0,
            'items': <String, int>{
              '500 BBL Mobile Frac Tanks': 0,
              '3-Phase Test Separators': 0,
              'Glycol Dehydration Towers': 0,
            },
          },
          'Rigs & Heavy Drilling Equipment': {
            'icon': Icons.precision_manufacturing,
            'soldPieces': 0,
            'volume': 0.0,
            'items': <String, int>{
              '1500 HP AC Drawworks': 0,
              'Top Drive Motors': 0,
              'Triplex Mud Pumps': 0,
            },
          },
          'Hauling Trailers & Freight Logistics': {
            'icon': Icons.local_shipping,
            'soldPieces': 0,
            'volume': 0.0,
            'items': <String, int>{
              '48ft Pipe Bunk Flatbeds': 0,
              'Hotshot Rig Hauling Jobs': 0,
            },
          },
        };

        final Map<String, double> granularTimelineVolume = {};

        for (final doc in transactions) {
          final data = doc.data();
          final subtotal = (data['offeredTotal'] as num?)?.toDouble() ??
              ((data['offeredUnitPrice'] as num?)?.toDouble() ?? 0.0) *
                  ((data['requestedQuantity'] as num?)?.toInt() ?? 1);
          totalVolume += subtotal;

          final rawCountry =
              '${data['country'] ?? data['region'] ?? data['location'] ?? 'USA'}';
          String matchedCountry = 'USA';
          String flag = '🌐';

          final lower = rawCountry.toLowerCase();
          if (lower.contains('saudi')) {
            matchedCountry = 'Saudi Arabia';
            flag = '🇸🇦';
          } else if (lower.contains('uae') || lower.contains('emirates')) {
            matchedCountry = 'UAE';
            flag = '🇦🇪';
          } else if (lower.contains('qatar')) {
            matchedCountry = 'Qatar';
            flag = '🇶🇦';
          } else if (lower.contains('kuwait')) {
            matchedCountry = 'Kuwait';
            flag = '🇰🇼';
          } else if (lower.contains('norway')) {
            matchedCountry = 'Norway';
            flag = '🇳🇴';
          } else if (lower.contains('uk') ||
              lower.contains('united kingdom') ||
              lower.contains('britain')) {
            matchedCountry = 'United Kingdom';
            flag = '🇬🇧';
          } else if (lower.contains('russia')) {
            matchedCountry = 'Russia';
            flag = '🇷🇺';
          } else if (lower.contains('canada')) {
            matchedCountry = 'Canada';
            flag = '🇨🇦';
          } else if (lower.contains('mexico')) {
            matchedCountry = 'Mexico';
            flag = '🇲🇽';
          } else if (lower.contains('brazil')) {
            matchedCountry = 'Brazil';
            flag = '🇧🇷';
          } else if (lower.contains('australia')) {
            matchedCountry = 'Australia';
            flag = '🇦🇺';
          } else if (lower.contains('china')) {
            matchedCountry = 'China';
            flag = '🇨🇳';
          } else if (lower.contains('nigeria')) {
            matchedCountry = 'Nigeria';
            flag = '🇳🇬';
          } else if (rawCountry.isNotEmpty) {
            matchedCountry = rawCountry;
            flag = '🌐';
          }

          if (!dynamicCountryMarkets.containsKey(matchedCountry)) {
            dynamicCountryMarkets[matchedCountry] = {
              'deals': 0,
              'volume': 0.0,
              'flag': flag,
              'region': 'Global Energy Basin',
            };
          }

          dynamicCountryMarkets[matchedCountry]!['deals'] =
              (dynamicCountryMarkets[matchedCountry]!['deals'] as int) + 1;
          dynamicCountryMarkets[matchedCountry]!['volume'] =
              (dynamicCountryMarkets[matchedCountry]!['volume'] as double) +
                  subtotal;

          final title = '${data['listingTitle'] ?? data['category'] ?? ''}';
          final titleLower = title.toLowerCase();
          final qty = (data['requestedQuantity'] as num?)?.toInt() ?? 1;

          var octg = categoryItemTypes['OCTG Casing & Tubing']!;
          octg['soldPieces'] = (octg['soldPieces'] as int) + qty;
          octg['volume'] = (octg['volume'] as double) + subtotal;
          final Map<String, int> octgItems = octg['items'];

          if (titleLower.contains('2 3/8') || titleLower.contains('2.375')) {
            octgItems['2 3/8" Tubing'] =
                (octgItems['2 3/8" Tubing'] ?? 0) + qty;
          } else if (titleLower.contains('2 7/8') ||
              titleLower.contains('2.875')) {
            octgItems['2 7/8" Tubing'] =
                (octgItems['2 7/8" Tubing'] ?? 0) + qty;
          } else if (titleLower.contains('3 1/2') ||
              titleLower.contains('3.5')) {
            octgItems['3 1/2" Casing'] =
                (octgItems['3 1/2" Casing'] ?? 0) + qty;
          } else if (titleLower.contains('4 1/2') ||
              titleLower.contains('4.5')) {
            octgItems['4 1/2" Casing'] =
                (octgItems['4 1/2" Casing'] ?? 0) + qty;
          } else if (titleLower.contains('5 1/2') ||
              titleLower.contains('5.5')) {
            octgItems['5 1/2" Casing'] =
                (octgItems['5 1/2" Casing'] ?? 0) + qty;
          } else if (titleLower.contains('7"') || titleLower.contains('7 in')) {
            octgItems['7" Casing'] = (octgItems['7" Casing'] ?? 0) + qty;
          } else if (titleLower.contains('9 5/8') ||
              titleLower.contains('9.625')) {
            octgItems['9 5/8" Casing'] =
                (octgItems['9 5/8" Casing'] ?? 0) + qty;
          } else if (titleLower.contains('13 3/8')) {
            octgItems['13 3/8" Casing'] =
                (octgItems['13 3/8" Casing'] ?? 0) + qty;
          }

          final ts =
              (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();
          String bucketKey = '2026-08 (Month)';
          if (_selectedGranularity.startsWith('Day')) {
            bucketKey =
                '${ts.year}-${ts.month.toString().padLeft(2, '0')}-${ts.day.toString().padLeft(2, '0')}';
          } else if (_selectedGranularity.startsWith('Week')) {
            bucketKey = 'Week ${(ts.day / 7).ceil()} of ${ts.month}/${ts.year}';
          } else if (_selectedGranularity.startsWith('Quarter')) {
            bucketKey = 'Q${(ts.month / 3).ceil()} ${ts.year}';
          } else {
            bucketKey =
                '${ts.year}-${ts.month.toString().padLeft(2, '0')} (Month)';
          }

          granularTimelineVolume[bucketKey] =
              (granularTimelineVolume[bucketKey] ?? 0.0) + subtotal;
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _explanationBanner(
                title: 'Global Energy & Mining Intelligence Watchboard',
                explanation:
                    'Monitors gross marketplace lifecycle volume, signup countries, item categories, and time-based activity. Payment revenue and provider settlement remain inactive until the separately approved payment release.',
              ),
              if (isLoading) const LinearProgressIndicator(),
              const SizedBox(height: 12),
              _buildFilterBar(
                granularityLabel: 'Time Granularity',
                granularityValue: _selectedGranularity,
                onGranularityChanged: (val) => setState(
                  () => _selectedGranularity = val ?? 'Month (Month-by-Month)',
                ),
                categoryLabel: 'Product Filter',
                categoryValue: _selectedCategoryFilter,
                categoryItems: const [
                  'All Categories',
                  'OCTG Casing & Tubing',
                  'Line Pipe',
                  'Structural Pipe',
                  'Valves & Wellheads',
                  'Rig & Drilling Equipment',
                ],
                onCategoryChanged: (val) => setState(
                  () => _selectedCategoryFilter = val ?? 'All Categories',
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'PLATFORM FINANCIAL PERFORMANCE',
                style: _sectionTitleStyle,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _metricCard(
                    'GROSS MARKETPLACE VOLUME',
                    '\$${totalVolume.toStringAsFixed(2)}',
                    Icons.trending_up,
                    const Color(0xFF0F52BA),
                  ),
                  const SizedBox(width: 8),
                  _metricCard(
                    'PAYMENT REVENUE',
                    'Not active',
                    Icons.account_balance_wallet_outlined,
                    _iosSlate,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _metricCard(
                    'COMMISSION SCHEDULE',
                    'Draft only',
                    Icons.percent_outlined,
                    _iosSlate,
                  ),
                  const SizedBox(width: 8),
                  _metricCard(
                    'PROVIDER SETTLEMENT',
                    'Not connected',
                    Icons.account_balance_outlined,
                    _iosSlate,
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  const Text(
                    'GLOBAL REGIONAL ENERGY SALES',
                    style: _sectionTitleStyle,
                  ),
                  _compactStatusPill(
                    icon: Icons.public,
                    label: '${dynamicCountryMarkets.length} Markets',
                    color: const Color(0xFF0F52BA),
                    background: const Color(0xFFEFF6FF),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                'Auto-detects member signup countries and global energy transactions.',
                style: TextStyle(fontSize: 11.5, color: _iosSlate),
              ),
              const SizedBox(height: 10),
              LayoutBuilder(
                builder: (context, constraints) {
                  final cols = constraints.maxWidth >= 900
                      ? 4
                      : constraints.maxWidth >= 560
                          ? 3
                          : 2;
                  const gap = 8.0;
                  final tileW =
                      (constraints.maxWidth - gap * (cols - 1)) / cols;
                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: dynamicCountryMarkets.entries.map((entry) {
                      final countryName = entry.key;
                      final info = entry.value;
                      final deals = info['deals'] as int;
                      final vol = info['volume'] as double;
                      final flag = info['flag'] as String;
                      final reg = info['region'] as String;

                      return SizedBox(
                        width: tileW,
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: deals > 0
                                  ? const Color(0xFF93C5FD)
                                  : _iosBorder,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    flag,
                                    style: const TextStyle(fontSize: 15),
                                  ),
                                  const SizedBox(width: 5),
                                  Expanded(
                                    child: Text(
                                      countryName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 12,
                                        color: _iosNavy,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                reg,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: _iosSlate,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '\$${vol.toStringAsFixed(0)}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 13,
                                        color: _iosNavy,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: deals > 0
                                          ? const Color(0xFFDCFCE7)
                                          : _iosCanvas,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      '$deals',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w800,
                                        color: deals > 0
                                            ? const Color(0xFF166534)
                                            : _iosSlate,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
              const SizedBox(height: 22),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  const Text(
                    'ITEM TYPES & PIECES SOLD',
                    style: _sectionTitleStyle,
                  ),
                  _compactStatusPill(
                    icon: Icons.unfold_more_rounded,
                    label: 'Collapsed',
                    color: _iosSlate,
                    background: Colors.white,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                'Tap any category to expand its sold-pieces breakdown.',
                style: TextStyle(fontSize: 11.5, color: _iosSlate),
              ),
              const SizedBox(height: 10),
              ...categoryItemTypes.entries.map((catEntry) {
                final catTitle = catEntry.key;
                final catData = catEntry.value;
                final IconData catIcon = catData['icon'] as IconData;
                final int totalSold = catData['soldPieces'] as int;
                final double totalVol = catData['volume'] as double;
                final Map<String, int> itemBreakdown =
                    catData['items'] as Map<String, int>;

                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  elevation: 1,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                    side: BorderSide(color: Colors.grey.shade300),
                  ),
                  child: ExpansionTile(
                    initiallyExpanded: false, // COLLAPSED FIRST BY DEFAULT
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        catIcon,
                        color: Colors.blue.shade800,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      catTitle.toUpperCase(),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade100,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        '# $totalSold Sold • \$${totalVol.toStringAsFixed(0)}',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 12,
                          color: Colors.blue.shade900,
                        ),
                      ),
                    ),
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        child: Column(
                          children: [
                            const Divider(),
                            ...itemBreakdown.entries.map((item) {
                              return Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 4,
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.circle,
                                      size: 8,
                                      color: Colors.blue,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        item.key,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '${item.value} Pieces Sold',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.black87,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }),
              const SizedBox(height: 28),
              Text(
                'TIMELINE BREAKDOWN ($_selectedGranularity)',
                style: _sectionTitleStyle,
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: granularTimelineVolume.isEmpty
                        ? [
                            const Text(
                              'No timeline transactions recorded yet. Live sales activity will populate here.',
                              style: TextStyle(
                                color: Colors.grey,
                                fontSize: 12,
                              ),
                            ),
                          ]
                        : granularTimelineVolume.entries.map((tEntry) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.calendar_today,
                                    size: 14,
                                    color: Colors.purple,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      tEntry.key,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '\$${tEntry.value.toStringAsFixed(2)} Sales Volume',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.green,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // 2. DEDICATED AUCTIONS MONITOR & MIRRORED ANALYTICS CONTROL TAB
  Widget _buildAuctionsTab() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('public_listings')
          .where('transactionType', isEqualTo: 'Auction')
          .limit(100)
          .snapshots(),
      builder: (context, snapshot) {
        final isLoading = snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData;
        final docs = snapshot.data?.docs ?? [];

        double grossAuctionVolume = 0.0;
        int reserveMetCount = 0;

        final Map<String, Map<String, dynamic>> auctionCountryMarkets = {
          'USA': {
            'bids': 0,
            'volume': 0.0,
            'flag': '🇺🇸',
            'region': 'Permian/Bakken/Gulf',
          },
          'Canada': {
            'bids': 0,
            'volume': 0.0,
            'flag': '🇨🇦',
            'region': 'WCSB Alberta/SK',
          },
          'Saudi Arabia': {
            'bids': 0,
            'volume': 0.0,
            'flag': '🇸🇦',
            'region': 'Ghawar / Aramco',
          },
          'UAE': {
            'bids': 0,
            'volume': 0.0,
            'flag': '🇦🇪',
            'region': 'Abu Dhabi / ADNOC',
          },
          'Norway': {
            'bids': 0,
            'volume': 0.0,
            'flag': '🇳🇴',
            'region': 'North Sea Equinor',
          },
          'United Kingdom': {
            'bids': 0,
            'volume': 0.0,
            'flag': '🇬🇧',
            'region': 'UKCS / Aberdeen',
          },
          'Mexico': {
            'bids': 0,
            'volume': 0.0,
            'flag': '🇲🇽',
            'region': 'Pemex Gulf Basins',
          },
          'Australia': {
            'bids': 0,
            'volume': 0.0,
            'flag': '🇦🇺',
            'region': 'Queensland LNG',
          },
        };

        final Map<String, Map<String, dynamic>> auctionCategories = {
          'OCTG Casing & Tubing Auctions': {
            'icon': Icons.gavel,
            'lots': 0,
            'volume': 0.0,
          },
          'Line Pipe & Pipeline Auctions': {
            'icon': Icons.route,
            'lots': 0,
            'volume': 0.0,
          },
          'Drill Pipe & Collar Auctions': {
            'icon': Icons.build_circle,
            'lots': 0,
            'volume': 0.0,
          },
          'Wellhead & Valve Equipment Auctions': {
            'icon': Icons.settings_input_component,
            'lots': 0,
            'volume': 0.0,
          },
          'Rigs & Heavy Machinery Auctions': {
            'icon': Icons.precision_manufacturing,
            'lots': 0,
            'volume': 0.0,
          },
        };

        for (final doc in docs) {
          final data = doc.data();
          final bid = (data['highestBid'] as num?)?.toDouble() ??
              ((data['unitPrice'] as num?)?.toDouble() ?? 0.0);
          grossAuctionVolume += bid;
          if (data['reserveMet'] == true) reserveMetCount++;

          final rawCountry = '${data['country'] ?? data['location'] ?? 'USA'}';
          String matchedCountry = 'USA';
          String flag = '🌐';

          final lower = rawCountry.toLowerCase();
          if (lower.contains('saudi')) {
            matchedCountry = 'Saudi Arabia';
            flag = '🇸🇦';
          } else if (lower.contains('uae')) {
            matchedCountry = 'UAE';
            flag = '🇦🇪';
          } else if (lower.contains('norway')) {
            matchedCountry = 'Norway';
            flag = '🇳🇴';
          } else if (lower.contains('uk') || lower.contains('britain')) {
            matchedCountry = 'United Kingdom';
            flag = '🇬🇧';
          } else if (lower.contains('canada')) {
            matchedCountry = 'Canada';
            flag = '🇨🇦';
          } else if (lower.contains('mexico')) {
            matchedCountry = 'Mexico';
            flag = '🇲🇽';
          } else if (lower.contains('australia')) {
            matchedCountry = 'Australia';
            flag = '🇦🇺';
          }

          if (!auctionCountryMarkets.containsKey(matchedCountry)) {
            auctionCountryMarkets[matchedCountry] = {
              'bids': 0,
              'volume': 0.0,
              'flag': flag,
              'region': 'Global Energy Basin',
            };
          }
          auctionCountryMarkets[matchedCountry]!['bids'] =
              (auctionCountryMarkets[matchedCountry]!['bids'] as int) + 1;
          auctionCountryMarkets[matchedCountry]!['volume'] =
              (auctionCountryMarkets[matchedCountry]!['volume'] as double) +
                  bid;
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
          children: [
            _explanationBanner(
              title: 'Timed Auctions Intelligence & Master Control Board',
              explanation:
                  'Monitors live timed auctions, highest bid activity, global auction distribution, and lifecycle controls. Auction payment fees remain inactive until the separately approved payment release.',
            ),
            if (isLoading) const LinearProgressIndicator(),
            const SizedBox(height: 12),
            _buildFilterBar(
              granularityLabel: 'Auction Granularity',
              granularityValue: _auctionGranularity,
              onGranularityChanged: (val) => setState(
                () => _auctionGranularity = val ?? 'Month (Month-by-Month)',
              ),
              categoryLabel: 'Auction Category',
              categoryValue: _auctionCategoryFilter,
              categoryItems: const [
                'All Categories',
                'OCTG Casing & Tubing',
                'Line Pipe',
                'Structural Pipe',
                'Valves & Wellheads',
                'Rig Equipment',
              ],
              onCategoryChanged: (val) => setState(
                () => _auctionCategoryFilter = val ?? 'All Categories',
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'AUCTIONS FINANCIAL PERFORMANCE',
              style: _sectionTitleStyle,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                _metricCard(
                  'GROSS AUCTION BID VOLUME',
                  '\$${grossAuctionVolume.toStringAsFixed(2)}',
                  Icons.gavel_outlined,
                  _iosOrange,
                ),
                const SizedBox(width: 8),
                _metricCard(
                  'AUCTION PAYMENT FEES',
                  'Not active',
                  Icons.account_balance_wallet_outlined,
                  _iosSlate,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                _metricCard(
                  'TOTAL TIMED AUCTIONS',
                  '${docs.length} Lots',
                  Icons.inventory_2_outlined,
                  const Color(0xFF0F52BA),
                ),
                const SizedBox(width: 8),
                _metricCard(
                  'RESERVE MET RATE',
                  '${docs.isEmpty ? 0 : ((reserveMetCount / docs.length) * 100).toStringAsFixed(0)}%',
                  Icons.check_circle_outline,
                  const Color(0xFF15803D),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              alignment: WrapAlignment.spaceBetween,
              children: [
                const Text(
                  'GLOBAL AUCTION DISTRIBUTION',
                  style: _sectionTitleStyle,
                ),
                _compactStatusPill(
                  icon: Icons.public,
                  label: '${auctionCountryMarkets.length} Markets',
                  color: _iosOrange,
                  background: _iosOrangeSoft,
                ),
              ],
            ),
            const SizedBox(height: 10),
            LayoutBuilder(
              builder: (context, constraints) {
                final cols = constraints.maxWidth >= 900
                    ? 4
                    : constraints.maxWidth >= 560
                        ? 3
                        : 2;
                const gap = 8.0;
                final tileW = (constraints.maxWidth - gap * (cols - 1)) / cols;
                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: auctionCountryMarkets.entries.map((entry) {
                    final country = entry.key;
                    final info = entry.value;
                    final bids = info['bids'] as int;
                    final vol = info['volume'] as double;
                    final flag = info['flag'] as String;

                    return SizedBox(
                      width: tileW,
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: bids > 0 ? _iosOrangeBorder : _iosBorder,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(flag,
                                    style: const TextStyle(fontSize: 15)),
                                const SizedBox(width: 5),
                                Expanded(
                                  child: Text(
                                    country,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12,
                                      color: _iosNavy,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '\$${vol.toStringAsFixed(0)}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 13,
                                      color: _iosNavy,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color:
                                        bids > 0 ? _iosOrangeSoft : _iosCanvas,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    '$bids',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      color: bids > 0 ? _iosOrange : _iosSlate,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
            const SizedBox(height: 22),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              alignment: WrapAlignment.spaceBetween,
              children: [
                const Text(
                  'AUCTION ITEM CATEGORIES',
                  style: _sectionTitleStyle,
                ),
                _compactStatusPill(
                  icon: Icons.unfold_more_rounded,
                  label: 'Collapsed',
                  color: _iosSlate,
                  background: Colors.white,
                ),
              ],
            ),
            const SizedBox(height: 10),
            ...auctionCategories.entries.map((catEntry) {
              final title = catEntry.key;
              final info = catEntry.value;
              final IconData icon = info['icon'] as IconData;
              final int lots = info['lots'] as int;
              final double vol = info['volume'] as double;

              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: BorderSide(color: Colors.grey.shade300),
                ),
                child: ExpansionTile(
                  initiallyExpanded: false, // COLLAPSED FIRST BY DEFAULT
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.deepOrange.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      icon,
                      color: Colors.deepOrange.shade800,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    title.toUpperCase(),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.deepOrange.shade100,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      '# $lots Lots • \$${vol.toStringAsFixed(0)}',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 12,
                        color: Colors.deepOrange.shade900,
                      ),
                    ),
                  ),
                  children: const [
                    Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'Live lot bidding details expand here during active timed auctions.',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ),
                  ],
                ),
              );
            }),

            const SizedBox(height: 28),

            // LIVE TIMED AUCTIONS MONITOR & MASTER ADMIN OVERRIDES
            const Text(
              'LIVE TIMED AUCTIONS CONTROL BOARD',
              style: _sectionTitleStyle,
            ),
            const SizedBox(height: 12),

            if (docs.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    children: [
                      Icon(
                        Icons.gavel_outlined,
                        size: 48,
                        color: Colors.grey.shade400,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'No Timed Auctions Currently Active',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Sellers can launch timed pipe auctions anytime. Active auctions will appear here with live bidding controls.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                ),
              )
            else
              ...docs.map((doc) {
                final data = doc.data();
                final listingId = doc.id;
                final title = '${data['title'] ?? 'Pipe Auction'}';
                final currentBid = (data['highestBid'] as num?)?.toDouble() ??
                    ((data['unitPrice'] as num?)?.toDouble() ?? 0.0);
                final reserveMet = data['reserveMet'] == true;
                final sellerEmail =
                    '${data['sellerEmail'] ?? data['sellerUid'] ?? 'Seller'}';

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                            Chip(
                              avatar: Icon(
                                reserveMet
                                    ? Icons.check_circle
                                    : Icons.error_outline,
                                size: 14,
                                color:
                                    reserveMet ? Colors.green : Colors.orange,
                              ),
                              label: Text(
                                reserveMet ? 'RESERVE MET' : 'RESERVE NOT MET',
                              ),
                              backgroundColor: reserveMet
                                  ? Colors.green.shade50
                                  : Colors.orange.shade50,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Current Highest Bid: \$${currentBid.toStringAsFixed(2)} • Seller: $sellerEmail',
                          style: const TextStyle(color: Colors.grey),
                        ),
                        const Divider(height: 18, color: _iosDivider),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.end,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () =>
                                  _adminAuctionAction(listingId, 'force_end'),
                              icon: const Icon(
                                Icons.gavel,
                                size: 17,
                                color: _iosNavy,
                              ),
                              label: const Text('Force End & Settle'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () =>
                                  _adminAuctionAction(listingId, 'extend_24h'),
                              icon: const Icon(
                                Icons.more_time,
                                size: 17,
                                color: Color(0xFF0F52BA),
                              ),
                              label: const Text('Extend +24 Hours'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () =>
                                  _adminAuctionAction(listingId, 'cancel'),
                              icon: const Icon(
                                Icons.cancel_outlined,
                                size: 17,
                                color: Color(0xFFDC2626),
                              ),
                              label: const Text('Cancel Auction'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }),
          ],
        );
      },
    );
  }

  Future<void> _adminAuctionAction(String listingId, String action) async {
    try {
      if (action == 'force_end') {
        await FirebaseFirestore.instance
            .collection('public_listings')
            .doc(listingId)
            .set({
          'status': 'Ended',
          'auctionEndedAt': FieldValue.serverTimestamp(),
          'endedByAdmin': FirebaseAuth.instance.currentUser?.email ?? 'admin',
        }, SetOptions(merge: true));
      } else if (action == 'extend_24h') {
        await FirebaseFirestore.instance
            .collection('public_listings')
            .doc(listingId)
            .set({
          'auctionExtendedCount': FieldValue.increment(1),
          'extendedByAdminAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } else if (action == 'cancel') {
        await FirebaseFirestore.instance
            .collection('public_listings')
            .doc(listingId)
            .set({
          'status': 'Cancelled',
          'cancelledByAdminAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }

      if (mounted) {
        PipeFeedback.show(
          context,
          message: 'Auction action executed: ${action.replaceAll('_', ' ')}',
          tone: PipeStatusTone.success,
        );
      }
    } catch (e) {
      if (mounted) {
        PipeFeedback.show(
          context,
          message: 'Auction action failed: $e',
          tone: PipeStatusTone.error,
        );
      }
    }
  }

  // 3. Read-only transaction lifecycle records
  Widget _buildTransactionsTab() => const MarketplaceTransactionRecordsPanel();

  // 4. Provider readiness and non-secret billing architecture
  Widget _buildBankingGatewaysTab() => const MarketplacePaymentReadinessPanel();

  // 5. Users, Permissions, Affiliate Access & Restrictions Tab
  Widget _buildUsersTab() => const MarketplaceAdminUserPermissionsPanel();

  // 6. Moderation & Trust Safety Tab
  Widget _buildModerationTab() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('trust_reports')
          .limit(50)
          .snapshots(),
      builder: (context, snapshot) {
        final isLoading = snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData;
        final reports = snapshot.data?.docs ?? [];
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _iosBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: _iosOrangeSoft,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.menu_book_outlined,
                          color: _iosOrange,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Oilfield Directory Control',
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 14.5,
                                color: _iosNavy,
                              ),
                            ),
                            SizedBox(height: 3),
                            Text(
                              'Search any company or phone, toggle public visibility ON/OFF, flag prohibited businesses, and manage the blocked list.',
                              style: TextStyle(
                                fontSize: 12,
                                color: _iosSlate,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: _iosNavy,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () =>
                          MarketplaceNavigation.openYellowPagesAdmin(context),
                      icon: const Icon(Icons.manage_search_rounded, size: 17),
                      label: const Text('Open Directory Control'),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _iosBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.shopping_bag_outlined,
                          color: Color(0xFF0F52BA),
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Shopping Store & Affiliates',
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 14.5,
                                color: _iosNavy,
                              ),
                            ),
                            SizedBox(height: 3),
                            Text(
                              'Configure Amazon, AliExpress, Lazada, Shopee & partner tags, manage catalog categories, and review vendor applications.',
                              style: TextStyle(
                                fontSize: 12,
                                color: _iosSlate,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: _iosOrange,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () =>
                          MarketplaceNavigation.openShopAdmin(context),
                      icon: const Icon(Icons.tune_rounded, size: 17),
                      label: const Text('Open Store Control'),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _iosBorder),
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.verified_user_outlined,
                      color: Color(0xFF0878E8),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Verification, Reports & Support',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 14,
                            color: _iosNavy,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Review seller verifications, carrier credentials, and tickets.',
                          style: TextStyle(fontSize: 11.5, color: _iosSlate),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.tonal(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => Scaffold(
                          backgroundColor: PipeBuyerIosTokens.canvas,
                          appBar: buildIosAppBar(
                            title: 'Moderation, Verification & Support Queues',
                          ),
                          body: const AdminModerationDashboard(),
                        ),
                      ),
                    ),
                    child: const Text('Open'),
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(bottom: 14),
              child: MarketplaceTagModerationPanel(),
            ),
            _explanationBanner(
              title: 'Trust & Safety Moderation Intake',
              explanation:
                  'Review user reports, flagged listing photos, duplicate listings, or vulgar messages. Maintain marketplace trust and compliance.',
            ),
            if (isLoading) const LinearProgressIndicator(),
            const SizedBox(height: 12),
            if (reports.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Text(
                    'No active moderation reports queued. System clean ✓',
                  ),
                ),
              )
            else
              ...reports.map((r) {
                final data = r.data();
                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.flag, color: Colors.orange),
                    title: Text('${data['reason'] ?? 'Reported Content'}'),
                    subtitle: Text(
                      'Target: ${data['targetId'] ?? data['targetType']}',
                    ),
                  ),
                );
              }),
          ],
        );
      },
    );
  }

  // 7. Carrier Dispatch Logistics Tab
  Widget _buildDispatchTab() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('dispatch_jobs')
          .limit(50)
          .snapshots(),
      builder: (context, snapshot) {
        final isLoading = snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData;
        final jobs = snapshot.data?.docs ?? [];
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _explanationBanner(
              title: 'Freight Dispatch & Logistics Board',
              explanation:
                  'Monitor all active hotshot trucking jobs, carrier per-mile freight quotes, and digital Bill of Lading (BOL) driver signatures.',
            ),
            if (isLoading) const LinearProgressIndicator(),
            const SizedBox(height: 12),
            if (jobs.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Text('No freight dispatch jobs active currently.'),
                ),
              )
            else
              ...jobs.map((j) {
                final data = j.data();
                return Card(
                  child: ListTile(
                    leading: const Icon(
                      Icons.local_shipping,
                      color: Color(0xFF0878E8),
                    ),
                    title: Text(
                      '${data['cargoDescription'] ?? 'Pipe Haul Job'}',
                    ),
                    subtitle: Text('Status: ${data['status'] ?? 'open'}'),
                  ),
                );
              }),
          ],
        );
      },
    );
  }

  // 8. Full Admin Settings & Platform Control Center Tab
  Widget _buildSystemConfigTab() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _explanationBanner(
          title: 'Admin Settings — Master Platform Command Center',
          explanation:
              'Full administrative control over live Marketplace modules, Real Estate & Business listings, eXp Realty & Licensed Realtor integration, Stripe & payout readiness, directories, and administrator roles.',
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: PipeBuyerIosTokens.card,
            borderRadius: BorderRadius.circular(PipeBuyerIosTokens.cardRadius),
            border: Border.all(color: PipeBuyerIosTokens.border),
          ),
          child: Wrap(
            spacing: 12,
            runSpacing: 10,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IosIconTile(
                      icon: Icons.visibility_outlined,
                      color: PipeBuyerIosTokens.orange,
                      background: PipeBuyerIosTokens.orangeSoft,
                      size: 38,
                      iconSize: 20,
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'View What Everyone Else Sees',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 15,
                              color: PipeBuyerIosTokens.navy,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Preview the exact regular Pipe Buyer app anytime. All admin tools remain protected inside this portal.',
                            style: TextStyle(
                              fontSize: 12,
                              color: PipeBuyerIosTokens.slate,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: _iosOrange,
                  foregroundColor: Colors.white,
                ),
                onPressed: _switchToRegularUserView,
                icon: const Icon(Icons.visibility_outlined, size: 17),
                label: const Text('View What Everyone Else Sees'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Card(
          elevation: 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: Text(
                    'Administration & Specialized Portals',
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                  ),
                ),
                ListTile(
                  leading: const Icon(
                    Icons.manage_accounts_outlined,
                    color: Colors.deepPurple,
                  ),
                  title: const Text(
                    'User Permissions, Affiliate Access & Restrictions',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: const Text(
                    'Grant permissions to Google Sign-in & email users (Amazon, AliExpress, Lazada, Shopee & global affiliate uploads), assign roles, or restrict/suspend accounts.',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _tabController.animateTo(4),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.shopping_bag_outlined,
                    color: Color(0xFFFF6A00),
                  ),
                  title: const Text(
                    'Store & Passive-Income Affiliate Platforms Hub',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: const Text(
                    'Manage Amazon, AliExpress, Lazada, Shopee, Involve Asia, eBay, VEVOR & partner tracking IDs, products, and CSV imports.',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => MarketplaceNavigation.openShopAdmin(context),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.admin_panel_settings_outlined,
                    color: Colors.purple,
                  ),
                  title: const Text(
                    'Administrator access management',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: const Text(
                    'Primary administrator control. Manage active administrator accounts and roles.',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const MarketplaceAdminRoleManager(),
                    ),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.account_balance_outlined,
                    color: Color(0xFF0878E8),
                  ),
                  title: const Text(
                    'Billing, Stripe, Affiliates & Tax Readiness',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: const Text(
                    'Configure Stripe Checkout, Connect payouts, fee settlement, affiliate payouts, and tax deferral.',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _tabController.animateTo(3),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.receipt_long_outlined,
                    color: Colors.teal,
                  ),
                  title: const Text(
                    'Transaction & Escrow Operations Portal',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: const Text(
                    'Inspect live marketplace deals, fee invoices, disputes, and financial resolutions.',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const MarketplaceAdminTransactionPortal(),
                    ),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.menu_book_outlined,
                    color: Color(0xFFFF6A00),
                  ),
                  title: const Text(
                    'Oilfield Directory Admin & Flagged Businesses',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: const Text(
                    'Control public directory visibility, review company requests, and manage blocked phone numbers.',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () =>
                      MarketplaceNavigation.openYellowPagesAdmin(context),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.shield_outlined,
                    color: Colors.indigo,
                  ),
                  title: const Text(
                    'Commercial & Oilfield Insurance Admin',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: const Text(
                    'Approve verified insurance carriers and inspect commercial rate applications.',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () =>
                      MarketplaceNavigation.openInsuranceAdmin(context),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.handshake_outlined,
                    color: Colors.green,
                  ),
                  title: const Text(
                    'Partner With Us & OEM Showcases Queue',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: const Text(
                    'Review brand partnerships, featured OEM showcases, and deal leads.',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => MarketplaceNavigation.openPartnerAdmin(context),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.gavel_outlined,
                    color: Colors.deepOrange,
                  ),
                  title: const Text(
                    'Tax & Exemption Compliance Admin',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: const Text(
                    'Review seller tax registrations, exemption claims, and recovery holds.',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const MarketplaceTaxComplianceAdminPage(),
                    ),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.verified_user_outlined,
                    color: Color(0xFF0878E8),
                  ),
                  title: const Text(
                    'Verification, Dispatch & Support Queues',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: const Text(
                    'Review account verifications, carrier credentials, reports, and support cases.',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => Scaffold(
                        backgroundColor: PipeBuyerIosTokens.canvas,
                        appBar: buildIosAppBar(
                          title: 'Moderation, Verification & Support Queues',
                        ),
                        body: const AdminModerationDashboard(),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          elevation: 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Live Marketplace Feature Switches',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Toggle live customer-facing Marketplace workflows in real time (platform_configuration/phase1_features).',
                  style: TextStyle(fontSize: 12.5, color: Colors.black54),
                ),
                const Divider(height: 20),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _regulatedListingsEnabled,
                  onChanged: (val) =>
                      setState(() => _regulatedListingsEnabled = val),
                  title: const Text(
                    'Real Estate, Land, Lots & Businesses (Site & Property)',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: const Text(
                    'Allow users to list and browse lots, land, real estate, commercial/industrial properties, and businesses for sale',
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _paidFeaturesEnabled,
                  onChanged: (val) =>
                      setState(() => _paidFeaturesEnabled = val),
                  title: const Text(
                    'Paid Listing Boosts & Featured Upgrades',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: const Text(
                    'Allow sellers to purchase optional paid listing boosts during listing creation and management',
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _auctionsEnabled,
                  onChanged: (val) => setState(() => _auctionsEnabled = val),
                  title: const Text(
                    'Timed Auctions Engine Active',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: const Text(
                    'Allow sellers to launch timed auctions with reserve prices',
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _offersEnabled,
                  onChanged: (val) => setState(() => _offersEnabled = val),
                  title: const Text(
                    'Buyer Offers & Counter-Offers Active',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: const Text(
                    'Allow buyers and sellers to negotiate structured offers on listings',
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _dispatchEnabled,
                  onChanged: (val) => setState(() => _dispatchEnabled = val),
                  title: const Text(
                    'Heavy Haul & Dispatch Board Active',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: const Text(
                    'Allow shippers and verified carriers to post and bid on transport loads',
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _wantedMatchingEnabled,
                  onChanged: (val) =>
                      setState(() => _wantedMatchingEnabled = val),
                  title: const Text(
                    'Wanted Request Radar Matching Active',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: const Text(
                    'Pair buyer request ads with newly posted seller inventory',
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _maintenanceMode,
                  onChanged: (val) => setState(() => _maintenanceMode = val),
                  title: const Text(
                    'Platform Maintenance Mode',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.red,
                    ),
                  ),
                  subtitle: const Text(
                    'Temporarily pause new listing creation for maintenance',
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _saveFeatureFlags,
                  icon: const Icon(Icons.save),
                  label: const Text('Save System Feature Flags'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        const ExpRealtyAdminControlPanel(),
      ],
    );
  }

  Widget _buildFilterBar({
    required String granularityLabel,
    required String granularityValue,
    required ValueChanged<String?> onGranularityChanged,
    required String categoryLabel,
    required String categoryValue,
    required List<String> categoryItems,
    required ValueChanged<String?> onCategoryChanged,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _iosBorder),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 620;
          final granularityField = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                granularityLabel.toUpperCase(),
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.6,
                  color: _iosSlate,
                ),
              ),
              const SizedBox(height: 4),
              DropdownButtonFormField<String>(
                initialValue: granularityValue,
                isExpanded: true,
                decoration: InputDecoration(
                  isDense: true,
                  filled: true,
                  fillColor: _iosCanvas,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 9,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: _iosBorder),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: _iosBorder),
                  ),
                ),
                onChanged: onGranularityChanged,
                items: const [
                  'Day (Daily Breakdown)',
                  'Week (Weekly Breakdown)',
                  'Month (Month-by-Month)',
                  'Quarter (Quarterly Breakdown)',
                ]
                    .map(
                      (t) => DropdownMenuItem(
                        value: t,
                        child: Text(
                          t,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: _iosNavy,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
          );
          final categoryField = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                categoryLabel.toUpperCase(),
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.6,
                  color: _iosSlate,
                ),
              ),
              const SizedBox(height: 4),
              DropdownButtonFormField<String>(
                initialValue: categoryValue,
                isExpanded: true,
                decoration: InputDecoration(
                  isDense: true,
                  filled: true,
                  fillColor: _iosCanvas,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 9,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: _iosBorder),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: _iosBorder),
                  ),
                ),
                onChanged: onCategoryChanged,
                items: categoryItems
                    .map(
                      (c) => DropdownMenuItem(
                        value: c,
                        child: Text(
                          c,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: _iosNavy,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
          );
          if (wide) {
            return Row(
              children: [
                Expanded(child: granularityField),
                const SizedBox(width: 12),
                Expanded(child: categoryField),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              granularityField,
              const SizedBox(height: 10),
              categoryField,
            ],
          );
        },
      ),
    );
  }

  Widget _compactStatusPill({
    required IconData icon,
    required String label,
    required Color color,
    required Color background,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: _iosBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _metricCard(String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _iosBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: color, size: 16),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: _iosSlate,
                      height: 1.15,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: color == _iosSlate ? _iosNavy : color,
                letterSpacing: -0.3,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _explanationBanner({
    required String title,
    required String explanation,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _iosBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: _iosOrangeSoft,
              borderRadius: BorderRadius.circular(9),
            ),
            child: const Icon(
              Icons.info_outline_rounded,
              color: _iosOrange,
              size: 18,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 13.5,
                    color: _iosNavy,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  explanation,
                  style: const TextStyle(
                    fontSize: 12,
                    color: _iosSlate,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static const TextStyle _sectionTitleStyle = TextStyle(
    fontSize: 11.5,
    fontWeight: FontWeight.w900,
    color: _iosSlate,
    letterSpacing: 0.7,
  );
}

class _AdminShortcutPill extends StatelessWidget {
  const _AdminShortcutPill({
    required this.icon,
    required this.label,
    required this.onTap,
    this.badgeCount = 0,
    this.highlighted = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final int badgeCount;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final bg = highlighted ? const Color(0xFF0A2136) : const Color(0xFFF4F7FA);
    final fg = highlighted ? Colors.white : const Color(0xFF0A2136);
    final iconColor = highlighted ? Colors.white : const Color(0xFFC74A00);
    return Material(
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(999),
        side: BorderSide(
          color:
              highlighted ? const Color(0xFF0A2136) : const Color(0xFFD8E6F2),
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: iconColor),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: fg,
                ),
              ),
              if (badgeCount > 0) ...[
                const SizedBox(width: 5),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5.5,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFC74A00),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$badgeCount',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _AdminTabChip extends StatelessWidget {
  const _AdminTabChip({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? const Color(0xFFC74A00) : const Color(0xFFF4F7FA),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(
          color: selected ? const Color(0xFFC74A00) : const Color(0xFFD8E6F2),
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? Colors.white : const Color(0xFF0A2136),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: selected ? Colors.white : const Color(0xFF0A2136),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
