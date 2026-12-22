import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'marketplace_scoped_staff_dashboard.dart';
import 'pipebuyer_contact_center_dashboard.dart';
import 'pipebuyer_insurance_admin_page.dart';
import 'pipebuyer_insurance_hub_page.dart';
import 'pipebuyer_real_estate_hub_page.dart';
import 'pipebuyer_insurance_provider_apply_page.dart';
import 'pipebuyer_list_services_page.dart';
import 'pipebuyer_partner_admin_page.dart';
import 'pipebuyer_partner_with_us_page.dart';
import 'pipebuyer_shop_admin_page.dart';
import 'pipebuyer_shop_store_page.dart';
import 'pipebuyer_shop_vendor_apply_page.dart';
import 'pipebuyer_yellow_pages_directory_page.dart';

@immutable
class MarketplaceDestinationRequest {
  const MarketplaceDestinationRequest(this.pageIndex);

  final int pageIndex;
}

enum PipeBuyerGlobalHub {
  home,
  browse,
  sell,
  shopStore,
  shopVendorApply,
  servicesDirectory,
  listServices,
  insurance,
  partnerWithUs,
  dispatch,
}

/// Coordinates top-level marketplace navigation from pages pushed above the
/// tab scaffold and from simple Home intent actions.
class MarketplaceNavigation {
  MarketplaceNavigation._();

  static final ValueNotifier<int> homeRequests = ValueNotifier<int>(0);
  static final ValueNotifier<MarketplaceDestinationRequest?>
      destinationRequests = ValueNotifier<MarketplaceDestinationRequest?>(null);
  static final ValueNotifier<int> wantedRequests = ValueNotifier<int>(0);
  static final ValueNotifier<int?> accountSubTabRequests = ValueNotifier<int?>(
    null,
  );
  static final ValueNotifier<String?> browseSearchRequests =
      ValueNotifier<String?>(null);

  static void _popToRootOrGoHome(BuildContext context) {
    final nav = Navigator.of(context);
    if (nav.canPop()) {
      nav.popUntil((route) => route.isFirst);
      return;
    }
    GoRouter.maybeOf(context)?.go('/');
  }

  static Future<T?> _pushOrReplace<T extends Object?>(
    BuildContext context,
    Widget page, {
    required bool replaceCurrent,
  }) {
    final nav = Navigator.of(context);
    final route = MaterialPageRoute<T>(builder: (_) => page);
    if (replaceCurrent && nav.canPop()) {
      return nav.pushReplacement<T, Object?>(route);
    }
    return nav.push<T>(route);
  }

  static void goHome(BuildContext context) {
    homeRequests.value++;
    _popToRootOrGoHome(context);
  }

  static void goToDestination(BuildContext context, int pageIndex) {
    destinationRequests.value = MarketplaceDestinationRequest(pageIndex);
    _popToRootOrGoHome(context);
  }

  static void goToAccount(BuildContext context, {int? subTabIndex}) {
    if (subTabIndex != null) {
      accountSubTabRequests.value = subTabIndex;
    }
    goToDestination(context, 5);
  }

  /// Opens the Account section directly on the Verification & Security tab.
  static void openVerificationAndSecurity(BuildContext context) =>
      goToAccount(context, subTabIndex: 2);

  static void goToBrowse(BuildContext context) => goToDestination(context, 1);

  static void goToBrowseWithSearch(BuildContext context, String query) {
    browseSearchRequests.value = query.trim();
    goToDestination(context, 1);
  }

  static void goToSell(BuildContext context) => goToDestination(context, 2);

  static void goToDispatch(BuildContext context) => goToDestination(context, 7);

  static void goToWanted(BuildContext context) {
    wantedRequests.value++;
    _popToRootOrGoHome(context);
  }

  static Future<void> openSearchServices(
    BuildContext context, {
    String initialQuery = '',
    String initialCategoryCode = '',
    String initialCountryCode = '',
    bool replaceCurrent = false,
  }) {
    return _pushOrReplace<void>(
      context,
      PipeBuyerYellowPagesDirectoryPage(
        initialQuery: initialQuery,
        initialCategoryCode: initialCategoryCode,
        initialCountryCode: initialCountryCode,
      ),
      replaceCurrent: replaceCurrent,
    );
  }

  static Future<bool?> openListServices(
    BuildContext context, {
    bool replaceCurrent = false,
  }) {
    return _pushOrReplace<bool>(
      context,
      const PipeBuyerListServicesPage(),
      replaceCurrent: replaceCurrent,
    );
  }

  static Future<void> openYellowPagesAdmin(
    BuildContext context, {
    String initialSearchQuery = '',
  }) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => PipeBuyerContactCenterDashboard(
          initialSearchQuery: initialSearchQuery,
        ),
      ),
    );
  }

  static Future<void> openPartnerWithUs(
    BuildContext context, {
    PartnerPageSection initialSection = PartnerPageSection.overview,
    String initialCategoryFilter = '',
    bool replaceCurrent = false,
  }) {
    return _pushOrReplace<void>(
      context,
      PipeBuyerPartnerWithUsPage(
        initialSection: initialSection,
        initialCategoryFilter: initialCategoryFilter,
      ),
      replaceCurrent: replaceCurrent,
    );
  }

  static Future<void> openPartnerAdmin(BuildContext context) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => const PipeBuyerPartnerAdminPage(),
      ),
    );
  }

  static Future<void> openInsuranceHub(
    BuildContext context, {
    InsuranceHubTab initialTab = InsuranceHubTab.browseProviders,
    String initialQuery = '',
    String initialCoverageLine = '',
    String initialCountryCode = '',
    bool replaceCurrent = false,
  }) {
    return _pushOrReplace<void>(
      context,
      PipeBuyerInsuranceHubPage(
        initialTab: initialTab,
        initialQuery: initialQuery,
        initialCoverageLine: initialCoverageLine,
        initialCountryCode: initialCountryCode,
      ),
      replaceCurrent: replaceCurrent,
    );
  }

  static Future<bool?> openInsuranceProviderApply(
    BuildContext context, {
    bool replaceCurrent = false,
  }) {
    return _pushOrReplace<bool>(
      context,
      const PipeBuyerInsuranceProviderApplyPage(),
      replaceCurrent: replaceCurrent,
    );
  }

  static Future<void> openRealEstateHub(
    BuildContext context, {
    int initialTab = 0,
    bool replaceCurrent = false,
  }) {
    return _pushOrReplace<void>(
      context,
      PipeBuyerRealEstateHubPage(initialTab: initialTab),
      replaceCurrent: replaceCurrent,
    );
  }

  static Future<void> openInsuranceAdmin(BuildContext context) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => const PipeBuyerInsuranceAdminPage(),
      ),
    );
  }

  /// Opens the Account section directly on the Admin Portal tab (index 7).
  static void openAdminPortalTab(BuildContext context) =>
      goToAccount(context, subTabIndex: 7);

  static Future<void> openShopStore(
    BuildContext context, {
    String initialQuery = '',
    String initialCategoryCode = '',
    String initialBrand = '',
    String initialSourceCode = '',
    bool replaceCurrent = false,
  }) {
    return _pushOrReplace<void>(
      context,
      PipeBuyerShopStorePage(
        initialQuery: initialQuery,
        initialCategoryCode: initialCategoryCode,
        initialBrand: initialBrand,
        initialSourceCode: initialSourceCode,
      ),
      replaceCurrent: replaceCurrent,
    );
  }

  static Future<bool?> openShopVendorApply(
    BuildContext context, {
    String initialTrack = 'industrial_distributor',
    String initialBrand = '',
    bool replaceCurrent = false,
  }) {
    return _pushOrReplace<bool>(
      context,
      PipeBuyerShopVendorApplyPage(
        initialTrack: initialTrack,
        initialBrand: initialBrand,
      ),
      replaceCurrent: replaceCurrent,
    );
  }

  static Future<void> openShopAdmin(
    BuildContext context, {
    int initialTabIndex = 0,
    String initialSection = '',
  }) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => PipeBuyerShopAdminPage(
          initialTabIndex: initialTabIndex,
          initialSection: initialSection,
        ),
      ),
    );
  }

  static Future<void> openScopedStaffAdmin(
    BuildContext context, {
    int initialShopTabIndex = 1,
  }) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => MarketplaceScopedStaffDashboard(
          initialShopTabIndex: initialShopTabIndex,
        ),
      ),
    );
  }
}

/// Persistent cross-hub navigation strip displayed in the AppBar of secondary
/// hubs (Services Directory, List Services, Commercial Insurance, Partner With Us)
/// so users always retain one-click access to every core Pipe Buyer surface.
class PipeBuyerGlobalHubBar extends StatelessWidget
    implements PreferredSizeWidget {
  const PipeBuyerGlobalHubBar({super.key, required this.currentHub});

  final PipeBuyerGlobalHub currentHub;

  @override
  Size get preferredSize => const Size.fromHeight(48);

  @override
  Widget build(BuildContext context) {
    const items = <({PipeBuyerGlobalHub hub, String label, IconData icon})>[
      (hub: PipeBuyerGlobalHub.home, label: 'Home', icon: Icons.home_outlined),
      (
        hub: PipeBuyerGlobalHub.browse,
        label: 'Browse Inventory',
        icon: Icons.storefront_outlined,
      ),
      (
        hub: PipeBuyerGlobalHub.sell,
        label: 'Sell / RFQ',
        icon: Icons.add_box_outlined,
      ),
      (
        hub: PipeBuyerGlobalHub.shopStore,
        label: 'Shop Store',
        icon: Icons.shopping_bag_outlined,
      ),
      (
        hub: PipeBuyerGlobalHub.shopVendorApply,
        label: 'Vendor Portal',
        icon: Icons.store_mall_directory_outlined,
      ),
      (
        hub: PipeBuyerGlobalHub.servicesDirectory,
        label: 'Services Directory',
        icon: Icons.manage_search_rounded,
      ),
      (
        hub: PipeBuyerGlobalHub.listServices,
        label: 'List Services',
        icon: Icons.workspace_premium_outlined,
      ),
      (
        hub: PipeBuyerGlobalHub.insurance,
        label: 'Commercial Insurance',
        icon: Icons.shield_outlined,
      ),
      (
        hub: PipeBuyerGlobalHub.partnerWithUs,
        label: 'Partner With Us',
        icon: Icons.handshake_outlined,
      ),
      (
        hub: PipeBuyerGlobalHub.dispatch,
        label: 'Dispatch',
        icon: Icons.local_shipping_outlined,
      ),
    ];

    if (MediaQuery.sizeOf(context).width < 720) {
      final colors = Theme.of(context).colorScheme;
      final quickActions = [
        (
          label: 'Home',
          icon: Icons.home_outlined,
          hub: PipeBuyerGlobalHub.home,
        ),
        (
          label: 'Market',
          icon: Icons.storefront_outlined,
          hub: PipeBuyerGlobalHub.browse,
        ),
        (
          label: 'Dispatch',
          icon: Icons.local_shipping_outlined,
          hub: PipeBuyerGlobalHub.dispatch,
        ),
        (
          label: 'Directory',
          icon: Icons.manage_search_rounded,
          hub: PipeBuyerGlobalHub.servicesDirectory,
        ),
      ];
      return Material(
        color: colors.surface,
        child: Row(
          children: [
            for (final action in quickActions)
              Expanded(
                child: _CompactHubDestination(
                  label: action.label,
                  icon: action.icon,
                  selected: currentHub == action.hub,
                  onTap: () => _handleHubTap(context, action.hub),
                ),
              ),
            Expanded(
              child: _CompactHubDestination(
                label: 'More',
                icon: Icons.apps_rounded,
                selected: !quickActions.any((item) => item.hub == currentHub),
                onTap: () async {
                  final destination =
                      await showModalBottomSheet<PipeBuyerGlobalHub>(
                        context: context,
                        useSafeArea: true,
                        showDragHandle: true,
                        builder: (sheetContext) => SafeArea(
                          top: false,
                          child: ListView(
                            shrinkWrap: true,
                            children: [
                              ListTile(
                                title: const Text('More destinations'),
                                trailing: IconButton(
                                  tooltip: 'Close',
                                  icon: const Icon(Icons.close),
                                  onPressed: () => Navigator.of(sheetContext).pop(),
                                ),
                              ),
                              for (final item in items)
                                ListTile(
                                  leading: Icon(item.icon),
                                  title: Text(item.label),
                                  selected: currentHub == item.hub,
                                  trailing: currentHub == item.hub
                                      ? const Icon(Icons.check)
                                      : null,
                                  onTap: () =>
                                      Navigator.of(sheetContext).pop(item.hub),
                                ),
                            ],
                          ),
                        ),
                      );
                  if (context.mounted && destination != null) {
                    _handleHubTap(context, destination);
                  }
                },
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      height: 48,
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Color(0xFFFFFFFF),
        border: Border(
          top: BorderSide(color: Color(0xFFE8EFF6)),
          bottom: BorderSide(color: Color(0xFFD8E6F2)),
        ),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0) const SizedBox(width: 6),
              _GlobalHubPill(
                label: items[i].label,
                icon: items[i].icon,
                selected: items[i].hub == currentHub,
                onTap: () => _handleHubTap(context, items[i].hub),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _handleHubTap(BuildContext context, PipeBuyerGlobalHub target) {
    if (target == currentHub) return;
    switch (target) {
      case PipeBuyerGlobalHub.home:
        MarketplaceNavigation.goHome(context);
      case PipeBuyerGlobalHub.browse:
        MarketplaceNavigation.goToBrowse(context);
      case PipeBuyerGlobalHub.sell:
        MarketplaceNavigation.goToSell(context);
      case PipeBuyerGlobalHub.shopStore:
        MarketplaceNavigation.openShopStore(context, replaceCurrent: true);
      case PipeBuyerGlobalHub.shopVendorApply:
        MarketplaceNavigation.openShopVendorApply(
          context,
          replaceCurrent: true,
        );
      case PipeBuyerGlobalHub.dispatch:
        MarketplaceNavigation.goToDispatch(context);
      case PipeBuyerGlobalHub.servicesDirectory:
        MarketplaceNavigation.openSearchServices(context, replaceCurrent: true);
      case PipeBuyerGlobalHub.listServices:
        MarketplaceNavigation.openListServices(context, replaceCurrent: true);
      case PipeBuyerGlobalHub.insurance:
        MarketplaceNavigation.openInsuranceHub(context, replaceCurrent: true);
      case PipeBuyerGlobalHub.partnerWithUs:
        MarketplaceNavigation.openPartnerWithUs(context, replaceCurrent: true);
    }
  }
}

class _CompactHubDestination extends StatelessWidget {
  const _CompactHubDestination({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final color = selected ? colors.primary : colors.onSurface;
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 48,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 19, color: color),
              const SizedBox(height: 1),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: color,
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

class _GlobalHubPill extends StatelessWidget {
  const _GlobalHubPill({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? const Color(0xFFFFF4EC) : const Color(0xFFF4F7FA),
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? const Color(0xFFC74A00) : const Color(0xFFD8E6F2),
        ),
      ),
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 13.5,
                color: selected
                    ? const Color(0xFFC74A00)
                    : const Color(0xFF5A6B7C),
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  color: selected
                      ? const Color(0xFFC74A00)
                      : const Color(0xFF0A2136),
                  fontSize: 11.2,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum PipeBuyerOnboardingTrack {
  partnerSponsorship,
  storeVendorCatalog,
  oilfieldDirectoryListing,
  insuranceCarrierOnboarding,
}

/// Shared B2B onboarding track switcher displayed at the top of Pipe Buyer's
/// 4 commercial onboarding surfaces so OEMs, brands, service providers, and
/// insurance carriers can switch tracks in 1 click without hunting menus.
class PipeBuyerOnboardingTrackBar extends StatelessWidget {
  const PipeBuyerOnboardingTrackBar({
    super.key,
    required this.currentTrack,
  });

  final PipeBuyerOnboardingTrack currentTrack;

  @override
  Widget build(BuildContext context) {
    const tracks = <({
      PipeBuyerOnboardingTrack track,
      String label,
      IconData icon,
    })>[
      (
        track: PipeBuyerOnboardingTrack.partnerSponsorship,
        label: 'OEM & Brand Sponsorships',
        icon: Icons.handshake_outlined,
      ),
      (
        track: PipeBuyerOnboardingTrack.storeVendorCatalog,
        label: 'Store Vendor & Brand Catalog',
        icon: Icons.store_mall_directory_outlined,
      ),
      (
        track: PipeBuyerOnboardingTrack.oilfieldDirectoryListing,
        label: 'Oilfield Directory Listing',
        icon: Icons.workspace_premium_outlined,
      ),
      (
        track: PipeBuyerOnboardingTrack.insuranceCarrierOnboarding,
        label: 'Insurance Carrier Onboarding',
        icon: Icons.domain_add_outlined,
      ),
    ];

    final isCompact = MediaQuery.sizeOf(context).width < 680;

    final trackChips = <Widget>[
      for (final item in tracks)
        ActionChip(
          avatar: Icon(
            item.icon,
            size: 14,
            color: item.track == currentTrack
                ? const Color(0xFFC74A00)
                : const Color(0xFF5A6B7C),
          ),
          label: Text(
            item.label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: item.track == currentTrack
                  ? FontWeight.w800
                  : FontWeight.w600,
              color: item.track == currentTrack
                  ? const Color(0xFFC74A00)
                  : const Color(0xFF0A2136),
            ),
          ),
          backgroundColor: item.track == currentTrack
              ? const Color(0xFFFFF4EC)
              : const Color(0xFFF4F7FA),
          side: BorderSide(
            color: item.track == currentTrack
                ? const Color(0xFFC74A00)
                : const Color(0xFFD8E6F2),
          ),
          shape: const StadiumBorder(),
          visualDensity: VisualDensity.compact,
          onPressed: () {
                if (item.track == currentTrack) return;
                switch (item.track) {
                  case PipeBuyerOnboardingTrack.partnerSponsorship:
                    MarketplaceNavigation.openPartnerWithUs(
                      context,
                      initialSection: PartnerPageSection.apply,
                      replaceCurrent: true,
                    );
                  case PipeBuyerOnboardingTrack.storeVendorCatalog:
                    MarketplaceNavigation.openShopVendorApply(
                      context,
                      replaceCurrent: true,
                    );
                  case PipeBuyerOnboardingTrack.oilfieldDirectoryListing:
                    MarketplaceNavigation.openListServices(
                      context,
                      replaceCurrent: true,
                    );
                  case PipeBuyerOnboardingTrack.insuranceCarrierOnboarding:
                    MarketplaceNavigation.openInsuranceProviderApply(
                      context,
                      replaceCurrent: true,
                    );
                }
        },
      ),
    ];

    if (isCompact) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFD8E6F2)),
        ),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              const Icon(
                Icons.alt_route_rounded,
                size: 15,
                color: Color(0xFFC74A00),
              ),
              const SizedBox(width: 6),
              for (var i = 0; i < trackChips.length; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                trackChips[i],
              ],
            ],
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFD8E6F2)),
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.alt_route_rounded,
                size: 16,
                color: Color(0xFFC74A00),
              ),
              SizedBox(width: 6),
              Text(
                'B2B ONBOARDING TRACK:',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.6,
                  color: Color(0xFF5A6B7C),
                ),
              ),
            ],
          ),
          ...trackChips,
        ],
      ),
    );
  }
}
