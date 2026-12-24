import 'package:flutter/material.dart';

import '../core/design/pipe_buyer_components.dart';
import '../core/design/pipe_buyer_theme.dart';
import 'marketplace_admin_access.dart';
import 'marketplace_data_state.dart';
import 'marketplace_payment_readiness.dart';
import 'marketplace_tax_compliance_admin_page.dart';
import 'marketplace_weight_catalog_admin.dart';
import 'pipebuyer_ios_kit.dart';

class MarketplaceAdminTransactionPortal extends StatefulWidget {
  const MarketplaceAdminTransactionPortal({super.key});

  @override
  State<MarketplaceAdminTransactionPortal> createState() =>
      _MarketplaceAdminTransactionPortalState();
}

class _MarketplaceAdminTransactionPortalState
    extends State<MarketplaceAdminTransactionPortal> {
  bool _isAuthorized = false;
  bool _isLoadingAuth = true;
  int _selectedSection = 0;

  @override
  void initState() {
    super.initState();
    _checkAdminAuth();
  }

  Future<void> _checkAdminAuth() async {
    final authorized = await marketplaceAdministratorAccess(
      forceRefresh: true,
    );
    if (!mounted) return;
    setState(() {
      _isAuthorized = authorized;
      _isLoadingAuth = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingAuth) {
      return const Scaffold(
        body: MarketplaceDataStateView.loading(
          title: 'Verifying administrator access',
          message: 'Checking role and security requirements…',
        ),
      );
    }

    if (!_isAuthorized) {
      return Scaffold(
        backgroundColor: PipeBuyerIosTokens.canvas,
        appBar: buildIosAppBar(title: 'Admin Access Required'),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: PipeBuyerSectionCard(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        color: PipeBuyerColors.danger.withValues(alpha: .09),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: PipeBuyerColors.danger.withValues(alpha: .20),
                        ),
                      ),
                      child: const Icon(
                        Icons.admin_panel_settings_outlined,
                        size: 34,
                        color: PipeBuyerColors.danger,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const PipeBuyerStatusBadge(
                      label: 'PROTECTED ADMIN AREA',
                      icon: Icons.lock_outline,
                      tone: PipeBuyerStatusTone.danger,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Administrator privileges required',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w900,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Sign in with an approved administrator account and complete multi-factor authentication before accessing billing, fee, tax, transaction, or reference-data controls.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            height: 1.45,
                          ),
                    ),
                    const SizedBox(height: 18),
                    OutlinedButton.icon(
                      onPressed: () {
                        setState(() => _isLoadingAuth = true);
                        _checkAdminAuth();
                      },
                      icon: const Icon(Icons.refresh),
                      label: const Text('Re-check administrator access'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    const options = <IosSectionOption>[
      IosSectionOption(
        index: 0,
        label: 'Fees & Tax',
        icon: Icons.price_check_outlined,
        subtitle: 'Platform fee schedule & payment readiness',
      ),
      IosSectionOption(
        index: 1,
        label: 'Tax Compliance',
        icon: Icons.fact_check_outlined,
        svgIcon: PipeBuyerIosIcons.taxCompliance,
        subtitle: 'Exemptions & compliance verification',
      ),
      IosSectionOption(
        index: 2,
        label: 'Weight Catalog',
        icon: Icons.scale_outlined,
        svgIcon: PipeBuyerIosIcons.weightCatalog,
        subtitle: 'Planning weights & community corrections',
      ),
      IosSectionOption(
        index: 3,
        label: 'Transaction Records',
        icon: Icons.receipt_long_outlined,
        subtitle: 'Read-only lifecycle & settlement records',
      ),
    ];

    const panels = <Widget>[
      MarketplacePaymentReadinessPanel(),
      MarketplaceTaxComplianceAdminPage(),
      MarketplaceWeightCatalogAdminPage(),
      MarketplaceTransactionRecordsPanel(),
    ];

    return Scaffold(
      backgroundColor: PipeBuyerIosTokens.canvas,
      appBar: buildIosAppBar(
        title: 'Administration',
        actions: const [
          Center(
            child: Padding(
              padding: EdgeInsets.only(right: 14),
              child: IosStatusPill(
                label: 'ADMIN',
                icon: Icons.admin_panel_settings_outlined,
                background: PipeBuyerIosTokens.purpleSoft,
                foreground: PipeBuyerIosTokens.purple,
                borderColor: PipeBuyerIosTokens.purpleBorder,
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
            child: IosSectionPickerCard(
              options: options,
              selectedIndex: _selectedSection,
              sheetTitle: 'Administration Sections',
              helperCaption: 'Fees & Tax · Compliance · Weights · Records',
              onSelected: (index) => setState(() => _selectedSection = index),
            ),
          ),
          Expanded(
            child: IndexedStack(
              index: _selectedSection,
              children: panels,
            ),
          ),
        ],
      ),
    );
  }
}
