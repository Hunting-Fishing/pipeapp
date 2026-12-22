import 'package:flutter/material.dart';

import '../core/design/pipe_buyer_theme.dart';
import 'marketplace_about_page.dart';
import 'marketplace_navigation.dart';
import 'marketplace_mobile_home.dart';
import 'marketplace_public_information.dart';
import 'pipebuyer_ios_kit.dart';
import 'pipebuyer_partner_with_us_page.dart';

enum PipeBuyerFooterSurface {
  home,
  directory,
  partner,
  insurance,
  about,
  publicInfo,
}

/// Shared responsive site footer for Pipe Buyer pages.
///
/// Highlights the "Partner With Us" corporate program (OEM vehicles & crew
/// trucks, brand promotions, site advertising, product showcases, and oilfield
/// discounts) alongside Marketplace, Oilfield Directory, and Trust/Legal links.
class PipeBuyerSiteFooter extends StatelessWidget {
  const PipeBuyerSiteFooter({
    super.key,
    this.currentSurface = PipeBuyerFooterSurface.home,
    this.onOpenPartnerWithUs,
    this.onOpenPartnerShowcase,
    this.mobileGrid = false,
  });

  final bool mobileGrid;
  final PipeBuyerFooterSurface currentSurface;
  final VoidCallback? onOpenPartnerWithUs;
  final VoidCallback? onOpenPartnerShowcase;

  void _openPartner(
    BuildContext context, {
    PartnerPageSection section = PartnerPageSection.overview,
    String categoryFilter = '',
  }) {
    if (section == PartnerPageSection.showcase &&
        onOpenPartnerShowcase != null) {
      onOpenPartnerShowcase!();
      return;
    }
    if (onOpenPartnerWithUs != null && section != PartnerPageSection.showcase) {
      onOpenPartnerWithUs!();
      return;
    }
    MarketplaceNavigation.openPartnerWithUs(
      context,
      initialSection: section,
      initialCategoryFilter: categoryFilter,
    );
  }

  void _openPublicInfo(
    BuildContext context,
    MarketplacePublicInformationKind kind,
  ) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => MarketplacePublicInformationPage(kind: kind),
      ),
    );
  }

  void _openAbout(BuildContext context) {
    if (currentSurface == PipeBuyerFooterSurface.about) return;
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => const MarketplaceAboutPage(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (mobileGrid) {
      return _buildIosMobileFooter(context);
    }
    return Semantics(
      container: true,
      label: 'Pipe Buyer site footer',
      child: Container(
        key: const Key('pipebuyer-site-footer'),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              PipeBuyerColors.ink,
              PipeBuyerColors.charcoal,
              PipeBuyerColors.graphite,
            ],
          ),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: PipeBuyerColors.orange.withValues(alpha: 0.36),
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x22000000),
              blurRadius: 24,
              offset: Offset(0, 10),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 3,
              color: PipeBuyerColors.orange,
            ),
            if (mobileGrid)
              Padding(
                padding: const EdgeInsets.all(12),
                child: MarketplaceMobileHome.tileGrid(context, [
                  MobileHomeTile(
                      label: 'Partner With Us',
                      leading: const Icon(Icons.handshake_outlined),
                      onTap: () => _openPartner(context,
                          section: PartnerPageSection.apply)),
                  MobileHomeTile(
                      label: 'View Oilfield Deals',
                      leading: const Icon(Icons.local_offer_outlined),
                      onTap: () => _openPartner(context,
                          section: PartnerPageSection.showcase)),
                ]),
              )
            else if (currentSurface != PipeBuyerFooterSurface.partner)
              _PartnerSpotlightBanner(
                onPartnerWithUs: () => _openPartner(
                  context,
                  section: PartnerPageSection.apply,
                ),
                onExploreDeals: () => _openPartner(
                  context,
                  section: PartnerPageSection.showcase,
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 820;
                  final medium = constraints.maxWidth >= 520;

                  final brandBlock = _FooterBrandColumn(
                    onPartnerTap: () => _openPartner(context),
                  );

                  final marketplaceCol = _FooterLinkColumn(
                    mobileGrid: mobileGrid,
                    heading: 'MARKETPLACE & DIRECTORY',
                    links: [
                      _FooterLinkItem(
                        label: 'Browse Marketplace',
                        icon: Icons.storefront_outlined,
                        onTap: () => MarketplaceNavigation.goToBrowse(context),
                      ),
                      _FooterLinkItem(
                        key: const Key('footer-link-shop-store'),
                        label: 'Shop Tools & Gear',
                        icon: Icons.shopping_bag_outlined,
                        highlight: true,
                        onTap: () =>
                            MarketplaceNavigation.openShopStore(context),
                      ),
                      _FooterLinkItem(
                        label: 'Oilfield Directory',
                        icon: Icons.manage_search_rounded,
                        onTap: () =>
                            MarketplaceNavigation.openSearchServices(context),
                      ),
                      _FooterLinkItem(
                        label: 'List Services',
                        icon: Icons.workspace_premium_outlined,
                        onTap: () =>
                            MarketplaceNavigation.openListServices(context),
                      ),
                      _FooterLinkItem(
                        key: const Key('footer-link-commercial-insurance'),
                        label: 'Commercial Insurance',
                        icon: Icons.shield_outlined,
                        onTap: () =>
                            MarketplaceNavigation.openInsuranceHub(context),
                      ),
                      _FooterLinkItem(
                        label: 'Dispatch & Hauling',
                        icon: Icons.local_shipping_outlined,
                        onTap: () =>
                            MarketplaceNavigation.goToDispatch(context),
                      ),
                    ],
                  );

                  final partnerCol = _FooterLinkColumn(
                    mobileGrid: mobileGrid,
                    heading: 'PARTNER WITH US',
                    links: [
                      _FooterLinkItem(
                        key: const Key('footer-link-partner-with-us'),
                        label: 'Partner With Us',
                        icon: Icons.handshake_outlined,
                        highlight: true,
                        onTap: () => _openPartner(context),
                      ),
                      _FooterLinkItem(
                        label: 'OEM Fleet & Crew Trucks',
                        icon: Icons.directions_car_filled_outlined,
                        onTap: () => _openPartner(
                          context,
                          section: PartnerPageSection.showcase,
                          categoryFilter: 'oem_fleet_crew_trucks',
                        ),
                      ),
                      _FooterLinkItem(
                        label: 'Oilfield Deals & Discounts',
                        icon: Icons.local_offer_outlined,
                        onTap: () => _openPartner(
                          context,
                          section: PartnerPageSection.showcase,
                        ),
                      ),
                      _FooterLinkItem(
                        label: 'Advertise & Sell Products',
                        icon: Icons.campaign_outlined,
                        onTap: () => _openPartner(
                          context,
                          section: PartnerPageSection.apply,
                        ),
                      ),
                      _FooterLinkItem(
                        key: const Key('footer-link-shop-vendor-apply'),
                        label: 'Store Vendor & Brand Portal',
                        icon: Icons.store_mall_directory_outlined,
                        onTap: () =>
                            MarketplaceNavigation.openShopVendorApply(context),
                      ),
                      _FooterLinkItem(
                        key: const Key('footer-link-insurance-carrier-apply'),
                        label: 'Insurance Carrier Onboarding',
                        icon: Icons.domain_add_outlined,
                        onTap: () =>
                            MarketplaceNavigation.openInsuranceProviderApply(
                          context,
                        ),
                      ),
                    ],
                  );

                  final companyCol = _FooterLinkColumn(
                    mobileGrid: mobileGrid,
                    heading: 'COMPANY & TRUST',
                    links: [
                      if (currentSurface != PipeBuyerFooterSurface.about)
                        _FooterLinkItem(
                          label: 'About',
                          icon: Icons.info_outline_rounded,
                          onTap: () => _openAbout(context),
                        ),
                      _FooterLinkItem(
                        label: 'Privacy',
                        icon: Icons.privacy_tip_outlined,
                        onTap: () => _openPublicInfo(
                          context,
                          MarketplacePublicInformationKind.privacy,
                        ),
                      ),
                      _FooterLinkItem(
                        label: 'Terms',
                        icon: Icons.description_outlined,
                        onTap: () => _openPublicInfo(
                          context,
                          MarketplacePublicInformationKind.terms,
                        ),
                      ),
                      _FooterLinkItem(
                        label: 'Help & Support',
                        icon: Icons.support_agent_outlined,
                        onTap: () => _openPublicInfo(
                          context,
                          MarketplacePublicInformationKind.support,
                        ),
                      ),
                    ],
                  );

                  if (wide) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 13, child: brandBlock),
                        const SizedBox(width: 24),
                        Expanded(flex: 9, child: marketplaceCol),
                        const SizedBox(width: 20),
                        Expanded(flex: 10, child: partnerCol),
                        const SizedBox(width: 20),
                        Expanded(flex: 8, child: companyCol),
                      ],
                    );
                  }

                  if (medium) {
                    final colWidth = (constraints.maxWidth - 20) / 2;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        brandBlock,
                        const SizedBox(height: 20),
                        Wrap(
                          spacing: 20,
                          runSpacing: 20,
                          children: [
                            SizedBox(width: colWidth, child: partnerCol),
                            SizedBox(width: colWidth, child: marketplaceCol),
                            SizedBox(width: colWidth, child: companyCol),
                          ],
                        ),
                      ],
                    );
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      brandBlock,
                      const SizedBox(height: 18),
                      partnerCol,
                      const SizedBox(height: 16),
                      marketplaceCol,
                      const SizedBox(height: 16),
                      companyCol,
                    ],
                  );
                },
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.26),
                border: Border(
                  top: BorderSide(color: Colors.white.withValues(alpha: 0.10)),
                ),
              ),
              child: Wrap(
                spacing: 12,
                runSpacing: 6,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text(
                    kPipeBuyerCopyrightLine,
                    style: TextStyle(
                      color: Colors.white60,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const IosVersionFooter(
                    dark: true,
                    padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  ),
                  InkWell(
                    onTap: () => _openPartner(context),
                    borderRadius: BorderRadius.circular(8),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      child: Text(
                        'OEMs, Brands & Dealers: Partner With Us →',
                        style: TextStyle(
                          color: PipeBuyerColors.orange,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
  Widget _buildIosMobileFooter(BuildContext context) {
    Widget navRow({
      Key? key,
      required String label,
      required IconData icon,
      String? asset,
      Color iconColor = PipeBuyerIosTokens.navy,
      Color iconBg = PipeBuyerIosTokens.slateSoft,
      required VoidCallback onTap,
    }) {
      return Semantics(
        button: true,
        child: Material(
          key: key,
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    clipBehavior: Clip.antiAlias,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: iconBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: PipeBuyerIosTokens.border),
                    ),
                    child: asset != null
                        ? Image.asset(
                            asset,
                            width: 34,
                            height: 34,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                Icon(icon, size: 18, color: iconColor),
                          )
                        : Icon(icon, size: 18, color: iconColor),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Text(
                      label,
                      style: const TextStyle(
                        color: PipeBuyerIosTokens.navy,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 19,
                    color: Color(0xFF94A3B8),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Semantics(
      container: true,
      label: 'Pipe Buyer site footer',
      child: Container(
        key: const Key('pipebuyer-site-footer'),
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
        color: PipeBuyerIosTokens.canvas,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MarketplaceMobileHome.tileGrid(context, [
              MobileHomeTile(
                label: 'Partner With Us',
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.asset(
                    'assets/images/nav_icons/partner_with_us.png',
                    width: 32,
                    height: 32,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) =>
                        const Icon(Icons.handshake_outlined),
                  ),
                ),
                onTap: () => _openPartner(
                  context,
                  section: PartnerPageSection.apply,
                ),
              ),
              MobileHomeTile(
                label: 'View Oilfield Deals',
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.asset(
                    'assets/images/nav_icons/shop_tools.png',
                    width: 32,
                    height: 32,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) =>
                        const Icon(Icons.local_offer_outlined),
                  ),
                ),
                onTap: () => _openPartner(
                  context,
                  section: PartnerPageSection.showcase,
                ),
              ),
            ]),
            const SizedBox(height: 14),
            const IosSectionHeader(title: 'Partner With Us'),
            IosGroupedCard.divided(
              dividerIndent: 57,
              children: [
                navRow(
                  key: const Key('footer-link-partner-with-us'),
                  label: 'Partner With Us',
                  icon: Icons.handshake_outlined,
                  asset: 'assets/images/nav_icons/partner_with_us.png',
                  onTap: () => _openPartner(context),
                ),
                navRow(
                  label: 'OEM Fleet & Crew Trucks',
                  icon: Icons.directions_car_filled_outlined,
                  iconColor: PipeBuyerIosTokens.orange,
                  iconBg: PipeBuyerIosTokens.orangeSoft,
                  onTap: () => _openPartner(
                    context,
                    section: PartnerPageSection.showcase,
                    categoryFilter: 'oem_fleet_crew_trucks',
                  ),
                ),
                navRow(
                  label: 'Oilfield Deals & Discounts',
                  icon: Icons.local_offer_outlined,
                  iconColor: PipeBuyerIosTokens.orange,
                  iconBg: PipeBuyerIosTokens.orangeSoft,
                  onTap: () => _openPartner(
                    context,
                    section: PartnerPageSection.showcase,
                  ),
                ),
                navRow(
                  label: 'Advertise & Sell Products',
                  icon: Icons.campaign_outlined,
                  iconColor: PipeBuyerIosTokens.blue,
                  iconBg: PipeBuyerIosTokens.blueSoft,
                  onTap: () => _openPartner(
                    context,
                    section: PartnerPageSection.apply,
                  ),
                ),
                navRow(
                  key: const Key('footer-link-shop-vendor-apply'),
                  label: 'Store Vendor & Brand Portal',
                  icon: Icons.store_mall_directory_outlined,
                  asset: 'assets/images/nav_icons/vendor_portal.png',
                  onTap: () =>
                      MarketplaceNavigation.openShopVendorApply(context),
                ),
                navRow(
                  key: const Key('footer-link-insurance-carrier-apply'),
                  label: 'Insurance Carrier Onboarding',
                  icon: Icons.domain_add_outlined,
                  asset: 'assets/images/nav_icons/insurance.png',
                  onTap: () =>
                      MarketplaceNavigation.openInsuranceProviderApply(context),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const IosSectionHeader(title: 'Marketplace & Directory'),
            IosGroupedCard.divided(
              dividerIndent: 57,
              children: [
                navRow(
                  label: 'Browse Marketplace',
                  icon: Icons.storefront_outlined,
                  asset: 'assets/images/nav_icons/saved_listings.png',
                  onTap: () => MarketplaceNavigation.goToBrowse(context),
                ),
                navRow(
                  key: const Key('footer-link-shop-store'),
                  label: 'Shop Tools & Gear',
                  icon: Icons.shopping_bag_outlined,
                  asset: 'assets/images/nav_icons/shop_tools.png',
                  onTap: () => MarketplaceNavigation.openShopStore(context),
                ),
                navRow(
                  label: 'Oilfield Directory',
                  icon: Icons.manage_search_rounded,
                  asset: 'assets/images/nav_icons/services_directory.png',
                  onTap: () =>
                      MarketplaceNavigation.openSearchServices(context),
                ),
                navRow(
                  label: 'List Services',
                  icon: Icons.workspace_premium_outlined,
                  asset: 'assets/images/nav_icons/list_a_service.png',
                  onTap: () => MarketplaceNavigation.openListServices(context),
                ),
                navRow(
                  key: const Key('footer-link-commercial-insurance'),
                  label: 'Commercial Insurance',
                  icon: Icons.shield_outlined,
                  asset: 'assets/images/nav_icons/insurance.png',
                  onTap: () => MarketplaceNavigation.openInsuranceHub(context),
                ),
                navRow(
                  label: 'Dispatch & Hauling',
                  icon: Icons.local_shipping_outlined,
                  asset: 'assets/images/nav_icons/dispatch.png',
                  onTap: () => MarketplaceNavigation.goToDispatch(context),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const IosSectionHeader(title: 'Company & Trust'),
            IosGroupedCard.divided(
              dividerIndent: 57,
              children: [
                if (currentSurface != PipeBuyerFooterSurface.about)
                  navRow(
                    label: 'About',
                    icon: Icons.info_outline_rounded,
                    iconColor: PipeBuyerIosTokens.slate,
                    iconBg: PipeBuyerIosTokens.neutralSoft,
                    onTap: () => _openAbout(context),
                  ),
                navRow(
                  label: 'Privacy',
                  icon: Icons.privacy_tip_outlined,
                  asset: 'assets/images/nav_icons/account_admin.png',
                  onTap: () => _openPublicInfo(
                    context,
                    MarketplacePublicInformationKind.privacy,
                  ),
                ),
                navRow(
                  label: 'Terms',
                  icon: Icons.description_outlined,
                  iconColor: PipeBuyerIosTokens.navy,
                  iconBg: PipeBuyerIosTokens.slateSoft,
                  onTap: () => _openPublicInfo(
                    context,
                    MarketplacePublicInformationKind.terms,
                  ),
                ),
                navRow(
                  label: 'Help & Support',
                  icon: Icons.support_agent_outlined,
                  iconColor: PipeBuyerIosTokens.green,
                  iconBg: PipeBuyerIosTokens.greenSoft,
                  onTap: () => _openPublicInfo(
                    context,
                    MarketplacePublicInformationKind.support,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Column(
              children: [
                Text(
                  kPipeBuyerCopyrightLine,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: PipeBuyerIosTokens.slate,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 2),
                IosVersionFooter(
                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PartnerSpotlightBanner extends StatelessWidget {
  const _PartnerSpotlightBanner({
    required this.onPartnerWithUs,
    required this.onExploreDeals,
  });

  final VoidCallback onPartnerWithUs;
  final VoidCallback onExploreDeals;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
      decoration: BoxDecoration(
        color: PipeBuyerColors.orange.withValues(alpha: 0.10),
        border: Border(
          bottom: BorderSide(color: Colors.white.withValues(alpha: 0.10)),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stacked = constraints.maxWidth < 720;
          final copy = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2.5,
                    ),
                    decoration: BoxDecoration(
                      color: PipeBuyerColors.orange,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      'PARTNER WITH US',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Flexible(
                    child: Text(
                      'OEM FLEETS • ADVERTISING • OILFIELD DEALS',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'Promote Your Brand, Showcase Crew Trucks & Sell Direct to the Oilfield',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16.5,
                  height: 1.18,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'We partner with OEM vehicle makers, commercial truck dealers, equipment manufacturers, and suppliers to advertise, showcase products, and deliver exclusive oilfield fleet deals.',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 11.8,
                  height: 1.35,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          );

          final buttons = Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                key: const Key('footer-partner-with-us-cta'),
                onPressed: onPartnerWithUs,
                style: FilledButton.styleFrom(
                  backgroundColor: PipeBuyerColors.orange,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 15,
                    vertical: 10,
                  ),
                  textStyle: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.handshake_outlined, size: 17),
                label: const Text('Partner With Us'),
              ),
              OutlinedButton.icon(
                key: const Key('footer-explore-partner-deals-cta'),
                onPressed: onExploreDeals,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.35)),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  textStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.local_offer_outlined, size: 16),
                label: const Text('View Oilfield Deals'),
              ),
            ],
          );

          if (stacked) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                copy,
                const SizedBox(height: 14),
                buttons,
              ],
            );
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(child: copy),
              const SizedBox(width: 20),
              buttons,
            ],
          );
        },
      ),
    );
  }
}

class _FooterBrandColumn extends StatelessWidget {
  const _FooterBrandColumn({required this.onPartnerTap});

  final VoidCallback onPartnerTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: PipeBuyerColors.orange,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                'PB',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const SizedBox(width: 10),
            const Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'PIPE BUYER',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.5,
                    ),
                  ),
                  Text(
                    'PIPE • EQUIPMENT • SOLUTIONS',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: PipeBuyerColors.orange,
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        const Text(
          'Connecting oilfield operators, contractors, OEM fleet programs, and verified industrial suppliers across North America and global energy basins.',
          style: TextStyle(
            color: Colors.white70,
            fontSize: 12,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 10),
        InkWell(
          onTap: onPartnerTap,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.verified_outlined,
                  size: 15,
                  color: PipeBuyerColors.orange,
                ),
                SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'Commercial Brand & OEM Inquiries Open',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _FooterLinkItem {
  const _FooterLinkItem({
    this.key,
    required this.label,
    required this.icon,
    required this.onTap,
    this.highlight = false,
  });

  final Key? key;
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool highlight;
}

class _FooterLinkColumn extends StatelessWidget {
  const _FooterLinkColumn({
    required this.heading,
    required this.mobileGrid,
    required this.links,
  });

  final bool mobileGrid;
  final String heading;
  final List<_FooterLinkItem> links;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          heading,
          style: const TextStyle(
            color: Colors.white54,
            fontSize: 10,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.0,
          ),
        ),
        const SizedBox(height: 8),
        if (mobileGrid)
          MarketplaceMobileHome.tileGrid(context, [
            for (final item in links)
              MobileHomeTile(
                  key: item.key,
                  label: item.label,
                  leading: Icon(item.icon, size: 19),
                  onTap: item.onTap),
          ])
        else
          for (final item in links)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: InkWell(
                key: item.key,
                onTap: item.onTap,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(vertical: 5, horizontal: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        item.icon,
                        size: 15,
                        color: item.highlight
                            ? PipeBuyerColors.orange
                            : Colors.white60,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: item.highlight
                                ? PipeBuyerColors.orange
                                : Colors.white.withValues(alpha: 0.88),
                            fontSize: 12.5,
                            fontWeight: item.highlight
                                ? FontWeight.w900
                                : FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
      ],
    );
  }
}
