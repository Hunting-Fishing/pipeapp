import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/accessibility/pipe_status_feedback.dart';
import '../core/config/phase1_feature_flags.dart';
import '../core/design/pipe_buyer_theme.dart';
import 'marketplace_deep_links.dart';
import 'marketplace_exp_realty.dart';
import 'marketplace_real_estate_demo_listings.dart';
import 'pipebuyer_ios_kit.dart';

/// Mobile iOS-styled Real Estate & Brokerage Program Hub (/real-estate).
///
/// Gives commercial, industrial, and rural oil-lease brokerages a single place
/// to inspect MLS-format sample listings, review 0%-commission flat-fee and
/// branch/firm advertising pricing, browse verified live Site & Property
/// inventory, and apply for Brokerage Branch, Firm, or Individual Agent
/// listing rights.
class PipeBuyerRealEstateHubPage extends StatefulWidget {
  const PipeBuyerRealEstateHubPage({
    super.key,
    this.initialTab = 0,
  });

  /// 0 = Showcase & Listings, 1 = Apply for Listing Rights.
  final int initialTab;

  @override
  State<PipeBuyerRealEstateHubPage> createState() =>
      _PipeBuyerRealEstateHubPageState();
}

class _RealEstatePricingTier {
  const _RealEstatePricingTier({
    required this.id,
    required this.name,
    required this.priceHeadline,
    required this.billingSubtext,
    required this.scopeLabel,
    required this.highlights,
    this.recommended = false,
    this.foundingSixMonthsFree = false,
  });

  final String id;
  final String name;
  final String priceHeadline;
  final String billingSubtext;
  final String scopeLabel;
  final List<String> highlights;
  final bool recommended;
  final bool foundingSixMonthsFree;
}

class _PipeBuyerRealEstateHubPageState
    extends State<PipeBuyerRealEstateHubPage> {
  static const _iosCanvas = Color(0xFFF3F5F8);
  static const _iosInk = Color(0xFF0D1117);
  static const _iosBorder = Color(0xFFE2E8F0);
  static const _iosMuted = Color(0xFF5A6B7C);

  late int _selectedTab;
  bool _showDemoListings = kShowSampleRealEstateDemoListings;

  // Billing / Account Scope:
  // 'individual_agent' | 'brokerage_branch' | 'multi_branch_firm'
  String _applicantType = 'brokerage_branch';
  String _preferredPlanId = 'brokerage_branch';
  final _brokerageNameController = TextEditingController();
  final _branchNameController = TextEditingController();
  final _licenseNumberController = TextEditingController();
  final _boardOrMlsController = TextEditingController();
  final _contactEmailController = TextEditingController();
  final _contactPhoneController = TextEditingController();
  final _estimatedBranchesController = TextEditingController(text: '1');
  final _officeSeatCountController = TextEditingController(text: '10');
  final _estimatedListingsController = TextEditingController(text: '15');
  String _jurisdiction = 'CA-AB (Alberta)';
  final Set<String> _selectedDivisions = <String>{
    'Commercial',
    'Farm & Ranch with Oil Leases',
  };
  final Set<String> _selectedCrmFeeds = <String>{};
  bool _submittingApplication = false;

  static const _pricingTiers = <_RealEstatePricingTier>[
    _RealEstatePricingTier(
      id: 'pay_per_listing',
      name: 'Pay-Per-Listing (Flat Fee)',
      priceHeadline: r'$49 flat',
      billingSubtext: r'90 days live • Optional $99 / 30d Featured Boost',
      scopeLabel: 'No subscription required',
      highlights: <String>[
        'Single commercial, yard, or oil-lease farmland listing',
        'Full MLS®-format specs, oil-lease & mineral fields',
        'Direct buyer inquiries — 0% commission',
      ],
    ),
    _RealEstatePricingTier(
      id: 'agent_basic',
      name: 'Agent Basic',
      priceHeadline: r'$0 / mo',
      billingSubtext: 'Free forever • Verified agent profile',
      scopeLabel: 'Individual Agent',
      highlights: <String>[
        'Verified licensed agent profile & licence badge',
        '1 active Site & Property listing included',
        'Direct buyer messaging',
      ],
    ),
    _RealEstatePricingTier(
      id: 'agent_pro',
      name: 'Agent Pro',
      priceHeadline: r'$49 / mo',
      billingSubtext: r'or $490 / yr • 6 months free for Founding Partners',
      scopeLabel: 'Individual Agent',
      foundingSixMonthsFree: true,
      highlights: <String>[
        'Up to 10 active listings + verified agent badge',
        'Dedicated lead inbox + CRM / webhook delivery',
        r'0% commission, $0 referral split',
      ],
    ),
    _RealEstatePricingTier(
      id: 'brokerage_branch',
      name: 'Brokerage Branch / Office',
      priceHeadline: r'$199 / mo',
      billingSubtext:
          r'or $1,990 / yr per licensed branch • 6 months free Founding',
      scopeLabel: 'Per Branch / Office',
      recommended: true,
      foundingSixMonthsFree: true,
      highlights: <String>[
        'Up to 10 licensed agents & 50 active listings per branch',
        'Dedicated branch profile & regional lead routing',
        r'Optional $199/mo CREA DDF® / MLS® feed sync readiness',
      ],
    ),
    _RealEstatePricingTier(
      id: 'multi_branch_firm',
      name: 'Multi-Branch Firm / Division',
      priceHeadline: r'$499 / mo',
      billingSubtext:
          r'or $4,990 / yr • +$99/mo per extra branch • 6 months free Founding',
      scopeLabel: 'Multi-Branch Enterprise',
      foundingSixMonthsFree: true,
      highlights: <String>[
        'Covers up to 3 branches, 30 agents & unlimited active listings',
        'Consolidated HQ / regional division billing on one invoice',
        'Priority feed onboarding & custom CRM webhook routing',
      ],
    ),
  ];

  static const _divisionOptions = <String>[
    'Commercial',
    'Industrial & Pipe Yards',
    'Farm & Ranch with Oil Leases',
    'Mineral & Surface Rights',
    'Well Sites & Energy Corridors',
  ];

  static const _crmFeedOptions = <String>[
    'CREA DDF® (Canada)',
    'US MLS / RESO',
    'BoldTrail / kvCORE',
    'Lofty',
    'Custom HTTPS Webhook',
  ];

  static const _quickBrokerageSuggestions = <String>[
    'eXp Commercial',
    'eXp Land & Ranch',
    'RE/MAX Commercial',
    'Hall & Hall',
    'Royal LePage Commercial',
  ];

  @override
  void initState() {
    super.initState();
    _selectedTab = widget.initialTab.clamp(0, 1);
    final user = FirebaseAuth.instance.currentUser;
    if (user?.email != null && user!.email!.isNotEmpty) {
      _contactEmailController.text = user.email!;
    }
  }

  @override
  void dispose() {
    _brokerageNameController.dispose();
    _branchNameController.dispose();
    _licenseNumberController.dispose();
    _boardOrMlsController.dispose();
    _contactEmailController.dispose();
    _contactPhoneController.dispose();
    _estimatedBranchesController.dispose();
    _officeSeatCountController.dispose();
    _estimatedListingsController.dispose();
    super.dispose();
  }

  String _planLabelForId(String id) {
    for (final tier in _pricingTiers) {
      if (tier.id == id) return '${tier.name} (${tier.priceHeadline})';
    }
    return id;
  }

  void _selectScope(String scope) {
    setState(() {
      _applicantType = scope;
      if (scope == 'individual_agent' &&
          (_preferredPlanId == 'brokerage_branch' ||
              _preferredPlanId == 'multi_branch_firm')) {
        _preferredPlanId = 'agent_pro';
      } else if (scope == 'brokerage_branch') {
        _preferredPlanId = 'brokerage_branch';
        if ((int.tryParse(_estimatedBranchesController.text.trim()) ?? 0) < 1) {
          _estimatedBranchesController.text = '1';
        }
      } else if (scope == 'multi_branch_firm') {
        _preferredPlanId = 'multi_branch_firm';
        if ((int.tryParse(_estimatedBranchesController.text.trim()) ?? 0) < 2) {
          _estimatedBranchesController.text = '3';
        }
      }
    });
  }

  Future<void> _submitBrokerageApplication() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      PipeFeedback.show(
        context,
        message: 'Sign in to submit your brokerage or agent application.',
        tone: PipeStatusTone.warning,
      );
      return;
    }

    final brokerageName = _brokerageNameController.text.trim();
    final branchName = _branchNameController.text.trim();
    final licenseNumber = _licenseNumberController.text.trim();
    final contactEmail = _contactEmailController.text.trim();

    if (brokerageName.isEmpty) {
      PipeFeedback.show(
        context,
        message: 'Enter your licensed brokerage or firm name.',
        tone: PipeStatusTone.warning,
      );
      return;
    }
    if (licenseNumber.isEmpty) {
      PipeFeedback.show(
        context,
        message: 'Enter your active real estate license number.',
        tone: PipeStatusTone.warning,
      );
      return;
    }
    if (_selectedDivisions.isEmpty) {
      PipeFeedback.show(
        context,
        message: 'Select at least one property division.',
        tone: PipeStatusTone.warning,
      );
      return;
    }

    final normalizedEntityId = brokerageName
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');

    final isBranchOrFirm = _applicantType == 'brokerage_branch' ||
        _applicantType == 'multi_branch_firm';
    final roleLabel = switch (_applicantType) {
      'multi_branch_firm' => 'Multi-Branch Firm / Division Admin',
      'brokerage_branch' => 'Brokerage Branch / Managing Broker',
      _ => 'Licensed Real Estate Agent',
    };

    setState(() => _submittingApplication = true);
    try {
      await FirebaseFirestore.instance
          .collection('realtor_agent_applications')
          .doc(user.uid)
          .set({
        'ownerUid': user.uid,
        'applicantType': _applicantType,
        'role': roleLabel,
        'email': contactEmail.isNotEmpty ? contactEmail : (user.email ?? ''),
        'displayName': user.displayName ?? '',
        'brokerageEntityId': normalizedEntityId.isNotEmpty
            ? normalizedEntityId
            : 'licensed-brokerage',
        'brokerageName': brokerageName,
        if (isBranchOrFirm && branchName.isNotEmpty) 'branchName': branchName,
        'jurisdiction': _jurisdiction,
        'licenseNumber': licenseNumber,
        'boardOrMls': _boardOrMlsController.text.trim(),
        'phone': _contactPhoneController.text.trim(),
        'divisions': _selectedDivisions.toList()..sort(),
        'crmOrFeedInterest': _selectedCrmFeeds.toList()..sort(),
        'preferredPlanId': _preferredPlanId,
        'preferredPlanLabel': _planLabelForId(_preferredPlanId),
        if (isBranchOrFirm) ...{
          'estimatedBranches':
              int.tryParse(_estimatedBranchesController.text.trim()) ??
                  (_applicantType == 'multi_branch_firm' ? 3 : 1),
          'officeSeatCount':
              int.tryParse(_officeSeatCountController.text.trim()) ?? 10,
          'estimatedActiveListings':
              int.tryParse(_estimatedListingsController.text.trim()) ?? 15,
        },
        'status': 'pending',
        'submittedAt': FieldValue.serverTimestamp(),
      });
      if (!mounted) return;
      PipeFeedback.show(
        context,
        message:
            'Listing-rights application submitted! Our compliance team will '
            'verify your brokerage license and follow up with your Founding '
            'Partner setup.',
        tone: PipeStatusTone.success,
      );
    } catch (error) {
      if (!mounted) return;
      PipeFeedback.show(
        context,
        message: 'Could not submit application: $error',
        tone: PipeStatusTone.error,
      );
    } finally {
      if (mounted) setState(() => _submittingApplication = false);
    }
  }

  void _openSampleDemoSheet(SampleMlsDemoListing demo) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _iosCanvas,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => DraggableScrollableSheet(
        initialChildSize: 0.88,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) => ListView(
          controller: scrollController,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 14),
            _sampleDemoBanner(),
            const SizedBox(height: 12),
            _iosCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: demo.accentColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${demo.productType} • ${demo.mlsNumber}',
                          style: TextStyle(
                            color: demo.accentColor,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: 'Close preview',
                        onPressed: () => Navigator.of(sheetContext).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    demo.title,
                    style: const TextStyle(
                      color: _iosInk,
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    demo.priceLabel,
                    style: PipeBuyerTypography.tabularPrice(
                      fontSize: 22,
                      color: PipeBuyerColors.orange,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${demo.fictionalAddress} • ${demo.locationLabel}',
                    style: const TextStyle(
                      color: _iosMuted,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    demo.description,
                    style: const TextStyle(
                      color: _iosInk,
                      fontSize: 14,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _iosSectionLabel('MLS® & OIL-LEASE PROPERTY SPECIFICATIONS'),
            _iosCard(
              child: Column(
                children: [
                  _specRow('Offering includes', demo.propertyOffering),
                  _specRow('Interest offered', demo.propertyInterest),
                  _specRow('Land area', demo.landAreaLabel),
                  _specRow('Building / shop area', demo.buildingAreaLabel),
                  _specRow('Zoning / permitted use', demo.zoningOrUse),
                  _specRow(
                    demo.financialHighlightLabel,
                    demo.financialHighlightValue,
                  ),
                  _specRow('Annual property tax', demo.annualPropertyTaxLabel),
                  _specRow('Legal land description', demo.legalLandDescription),
                  _specRow('Surface lease details', demo.surfaceLeaseDetails),
                  _specRow(
                    'Well / lease identifiers',
                    demo.wellOrLeaseIdentifiers,
                  ),
                  _specRow(
                    'Mineral & royalty rights',
                    demo.mineralAndRoyaltyRights,
                    isLast: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _iosSectionLabel('BROKERAGE ATTRIBUTION (SAMPLE)'),
            _iosCard(
              child: Column(
                children: [
                  _specRow('Representing brokerage', demo.brokerageName),
                  _specRow('Sample license #', demo.sampleLicenseNumber),
                  _specRow('Jurisdiction', demo.jurisdiction),
                  _specRow('Sample MLS® ID', demo.mlsNumber, isLast: true),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _complianceDisclosureCard(),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: () {
                Navigator.of(sheetContext).pop();
                setState(() => _selectedTab = 1);
              },
              style: FilledButton.styleFrom(
                backgroundColor: PipeBuyerColors.orange,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.verified_user_outlined),
              label: const Text(
                'Apply for Brokerage Listing Rights',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PipeBuyerIosTokens.canvas,
      appBar: buildIosAppBar(
        title: 'Real Estate & Brokerages',
      ),
      bottomNavigationBar: const IosQuickNavBar(),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 920),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 36),
              children: [
                _buildHeroCard(),
                const SizedBox(height: 14),
                _buildSegmentedControl(),
                const SizedBox(height: 16),
                if (_selectedTab == 0)
                  _buildShowcaseTab()
                else
                  _buildApplyTab(),
                const SizedBox(height: 18),
                const Center(
                  child: Text(
                    kPipeBuyerCopyrightLine,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: PipeBuyerIosTokens.slate,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Center(child: IosVersionFooter()),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeroCard() {
    return Container(
      decoration: BoxDecoration(
        color: PipeBuyerIosTokens.card,
        borderRadius: BorderRadius.circular(PipeBuyerIosTokens.cardRadius),
        border: Border.all(color: PipeBuyerIosTokens.border),
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _pillBadge(
                icon: Icons.real_estate_agent_outlined,
                label: 'US & Canada Brokerage Program',
                bg: PipeBuyerIosTokens.orangeSoft,
                fg: PipeBuyerIosTokens.orange,
              ),
              _pillBadge(
                icon: Icons.gavel_outlined,
                label: '0% Commission • Flat Fee or Branch Plan',
                bg: PipeBuyerIosTokens.greenSoft,
                fg: PipeBuyerIosTokens.green,
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Commercial, Industrial & Oil-Lease Real Estate',
            style: TextStyle(
              color: PipeBuyerIosTokens.navy,
              fontSize: 21,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.35,
              height: 1.18,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Built for licensed commercial brokerages, regional branch offices, '
            'and farm & ranch agents marketing properties with active oil & gas '
            'surface leases or mineral rights across North America.',
            style: TextStyle(
              color: PipeBuyerIosTokens.slate,
              fontSize: 13.5,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: () => setState(() => _selectedTab = 1),
                style: FilledButton.styleFrom(
                  backgroundColor: PipeBuyerIosTokens.orange,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.verified_user_outlined, size: 18),
                label: const Text(
                  'Apply for Listing Rights',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => setState(() => _selectedTab = 0),
                style: OutlinedButton.styleFrom(
                  foregroundColor: PipeBuyerIosTokens.navy,
                  backgroundColor: PipeBuyerIosTokens.canvas,
                  side: const BorderSide(color: PipeBuyerIosTokens.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.visibility_outlined, size: 18),
                label: const Text('Preview MLS® Demos & Pricing'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSegmentedControl() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFE9EFF5),
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.all(3.5),
      child: Row(
        children: [
          Expanded(
            child: _segmentButton(
              index: 0,
              icon: Icons.apartment_rounded,
              label: 'Demos & Branch Pricing',
            ),
          ),
          Expanded(
            child: _segmentButton(
              index: 1,
              icon: Icons.how_to_reg_rounded,
              label: 'Apply for Listing Rights',
            ),
          ),
        ],
      ),
    );
  }

  Widget _segmentButton({
    required int index,
    required IconData icon,
    required String label,
  }) {
    final selected = _selectedTab == index;
    return GestureDetector(
      onTap: () => setState(() => _selectedTab = index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
          boxShadow: selected
              ? const [
                  BoxShadow(
                    color: Color(0x140D1117),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color:
                  selected ? PipeBuyerIosTokens.orange : PipeBuyerIosTokens.slate,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color:
                      selected ? PipeBuyerIosTokens.navy : PipeBuyerIosTokens.slate,
                  fontSize: 12.5,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShowcaseTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _complianceDisclosureCard(),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _iosSectionLabel('MLS®-FORMAT SAMPLE / DEMO LISTINGS'),
            ),
            TextButton.icon(
              onPressed: () =>
                  setState(() => _showDemoListings = !_showDemoListings),
              icon: Icon(
                _showDemoListings
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 16,
              ),
              label: Text(
                _showDemoListings ? 'Hide demos' : 'Show demos',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        if (_showDemoListings) ...[
          _sampleDemoBanner(),
          const SizedBox(height: 10),
          for (final demo in kSampleRealEstateMlsDemoListings) ...[
            _buildSampleDemoCard(demo),
            const SizedBox(height: 12),
          ],
        ] else
          _iosCard(
            child: const Text(
              'Sample MLS® demonstration listings are hidden. Tap "Show demos" '
              'above to preview the commercial yard and oil-lease farmland '
              'templates.',
              style: TextStyle(color: _iosMuted, fontSize: 13),
            ),
          ),
        const SizedBox(height: 8),
        _buildPricingSection(),
        const SizedBox(height: 14),
        StreamBuilder<Phase1FeatureFlags>(
          stream: Phase1FeatureFlagRepository().watch(),
          builder: (context, featureSnap) {
            // Fail closed until the remote regulated-listings flag resolves.
            final regulatedListingsEnabled =
                featureSnap.data?.regulatedListings ?? false;
            if (!regulatedListingsEnabled) {
              return const SizedBox.shrink();
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
            _iosSectionLabel('VERIFIED LIVE SITE & PROPERTY LISTINGS'),
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('public_listings')
                  .where('category', isEqualTo: 'Site & Property')
                  .where('status', isEqualTo: 'active')
                  .limit(12)
                  .snapshots(),
              builder: (context, snap) {
                final docs = snap.data?.docs ?? const [];
                if (docs.isEmpty) {
                  return _iosCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Founding Brokerage Spots Open',
                          style: TextStyle(
                            color: _iosInk,
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Verified brokerage listings appear here automatically '
                          'once approved. Apply now to claim 6 months free under '
                          'the Founding Partner Offer.',
                          style: TextStyle(
                            color: _iosMuted,
                            fontSize: 13,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 12),
                        FilledButton.tonalIcon(
                          onPressed: () => setState(() => _selectedTab = 1),
                          icon: const Icon(Icons.arrow_forward_rounded, size: 17),
                          label: const Text('Apply for Listing Rights'),
                        ),
                      ],
                    ),
                  );
                }
                return Column(
                  children: [
                    for (final doc in docs) ...[
                      _buildLivePropertySummaryCard(doc.id, doc.data()),
                      const SizedBox(height: 10),
                    ],
                  ],
                );
              },
            ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildPricingSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _iosSectionLabel(
          'FIXED-FEE & BRANCH / FIRM ADVERTISING PRICING (0% COMMISSION)',
        ),
        _iosCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text(
                'Why We Bill by Branch / Office (Not Percentage Commission)',
                style: TextStyle(
                  color: _iosInk,
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                ),
              ),
              SizedBox(height: 5),
              Text(
                'Regional brokerage offices operate with their own managing '
                'brokers, budgets, and provincial/state licences. Start a '
                'single branch immediately—or roll up multiple branches under '
                'one Multi-Branch Firm invoice. Founding Partners receive 6 '
                'months free on Agent Pro, Branch/Office, or Firm plans (with '
                'card on file, auto-renewing yearly).',
                style: TextStyle(
                  color: _iosMuted,
                  fontSize: 12.5,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        for (final tier in _pricingTiers) ...[
          _buildPricingTierCard(tier),
          const SizedBox(height: 10),
        ],
        _iosCard(
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.sync_rounded,
                color: PipeBuyerColors.industrialBlue,
                size: 20,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  r'Optional Feed Sync Add-On: $199 / mo per branch/office '
                  '(CREA DDF® / MLS® feed sync once data agreements are signed). '
                  'Stripe checkout activates upon brokerage approval — strictly '
                  r'flat advertising & software fees, 0% commission, $0 referral '
                  r'split, and $0 deposit handling.',
                  style: TextStyle(
                    color: _iosMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    height: 1.42,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPricingTierCard(_RealEstatePricingTier tier) {
    final borderColor = tier.recommended ? PipeBuyerColors.orange : _iosBorder;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: borderColor,
          width: tier.recommended ? 1.8 : 1,
        ),
      ),
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  tier.name,
                  style: const TextStyle(
                    color: _iosInk,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              if (tier.recommended)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: PipeBuyerColors.orangeSoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    'RECOMMENDED',
                    style: TextStyle(
                      color: PipeBuyerColors.orangePressed,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.4,
                    ),
                  ),
                )
              else
                Text(
                  tier.scopeLabel,
                  style: const TextStyle(
                    color: _iosMuted,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                tier.priceHeadline,
                style: PipeBuyerTypography.tabularPrice(
                  fontSize: 21,
                  color: tier.recommended ? PipeBuyerColors.orange : _iosInk,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  tier.billingSubtext,
                  style: const TextStyle(
                    color: _iosMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (final point in tier.highlights)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.check_circle_outline_rounded,
                    size: 16,
                    color: PipeBuyerColors.success,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      point,
                      style: const TextStyle(
                        color: _iosInk,
                        fontSize: 12.5,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () {
                setState(() {
                  _preferredPlanId = tier.id;
                  if (tier.id == 'brokerage_branch') {
                    _applicantType = 'brokerage_branch';
                  } else if (tier.id == 'multi_branch_firm') {
                    _applicantType = 'multi_branch_firm';
                  } else if (tier.id == 'agent_basic' ||
                      tier.id == 'agent_pro') {
                    _applicantType = 'individual_agent';
                  }
                  _selectedTab = 1;
                });
              },
              icon: const Icon(Icons.arrow_forward_rounded, size: 16),
              label: Text(
                'Select ${tier.name}',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSampleDemoCard(SampleMlsDemoListing demo) {
    return _iosCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: const Color(0xFFF59E0B)),
                ),
                child: const Text(
                  'SAMPLE / DEMO MLS LISTING',
                  style: TextStyle(
                    color: Color(0xFF92400E),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  demo.mlsNumber,
                  style: const TextStyle(
                    color: _iosMuted,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: demo.accentColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(demo.icon, color: demo.accentColor, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      demo.title,
                      style: const TextStyle(
                        color: _iosInk,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${demo.productType} • ${demo.locationLabel}',
                      style: const TextStyle(
                        color: _iosMuted,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            demo.priceLabel,
            style: PipeBuyerTypography.tabularPrice(
              fontSize: 19,
              color: PipeBuyerColors.orange,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _factChip(demo.landAreaLabel),
              _factChip(demo.zoningOrUse),
              _factChip(demo.legalLandDescription),
              _factChip(
                '${demo.financialHighlightLabel}: ${demo.financialHighlightValue}',
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(height: 1, color: Color(0xFFEBF0F5)),
          const SizedBox(height: 8),
          Text(
            'Brokerage: ${demo.brokerageName} • Licence ${demo.sampleLicenseNumber}',
            style: const TextStyle(
              color: _iosMuted,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _openSampleDemoSheet(demo),
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.description_outlined, size: 17),
                  label: const Text('Inspect Full MLS® Format'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLivePropertySummaryCard(
    String docId,
    Map<String, dynamic> data,
  ) {
    final title = '${data['title'] ?? 'Property listing'}';
    final productType = '${data['productType'] ?? 'Site & Property'}';
    final location =
        '${data['publicLocationName'] ?? data['location'] ?? 'North America'}';
    final brokerage = '${data['brokerageName'] ?? ''}'.trim();
    final mls = '${data['mlsNumber'] ?? ''}'.trim();
    return _iosCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: _iosInk,
              fontSize: 15,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$productType • $location',
            style: const TextStyle(color: _iosMuted, fontSize: 12.5),
          ),
          if (brokerage.isNotEmpty || mls.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              [
                if (brokerage.isNotEmpty) 'Brokerage: $brokerage',
                if (mls.isNotEmpty) 'MLS® #$mls',
              ].join(' • '),
              style: const TextStyle(
                color: PipeBuyerColors.industrialBlue,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => context.push(MarketplaceDeepLinks.listing(docId)),
            style: OutlinedButton.styleFrom(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.open_in_new_rounded, size: 16),
            label: const Text('View Listing Details'),
          ),
        ],
      ),
    );
  }

  Widget _buildApplyTab() {
    final user = FirebaseAuth.instance.currentUser;
    final isBranchOrFirm = _applicantType == 'brokerage_branch' ||
        _applicantType == 'multi_branch_firm';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _iosCard(
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Founding Partner Launch Offer — 6 Months Free',
                style: TextStyle(
                  color: _iosInk,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
              SizedBox(height: 6),
              Text(
                r'• Pay-Per-Listing: $49 flat / 90 days (+ optional $99 / 30d Featured)'
                '\n'
                r'• Agent Basic: Free ($0/mo — verified profile + 1 listing)'
                '\n'
                r'• Agent Pro: 6 months free, then $49/mo or $490/yr (10 listings)'
                '\n'
                r'• Brokerage Branch / Office (Recommended): 6 months free, then '
                r'$199/mo or $1,990/yr per branch (10 agents, 50 listings)'
                '\n'
                r'• Multi-Branch Firm / Division: 6 months free, then $499/mo or '
                r'$4,990/yr (up to 3 branches / 30 agents / unlimited listings; '
                r'+$99/mo per extra branch)'
                '\n'
                r'• Strictly 0% commission, $0 referral split, $0 deposit handling.',
                style: TextStyle(
                  color: _iosMuted,
                  fontSize: 12.5,
                  height: 1.48,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (user == null)
          _iosCard(
            child: const Row(
              children: [
                Icon(Icons.lock_outline_rounded, color: PipeBuyerColors.orange),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Please sign in with a verified Pipe Buyer account before '
                    'submitting your brokerage or agent license application.',
                    style: TextStyle(
                      color: _iosInk,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          )
        else ...[
          _iosSectionLabel('1. BILLING / ACCOUNT SCOPE'),
          _iosCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      selected: _applicantType == 'individual_agent',
                      avatar: const Icon(Icons.badge_outlined, size: 17),
                      label: const Text('Individual Agent'),
                      onSelected: (_) => _selectScope('individual_agent'),
                    ),
                    ChoiceChip(
                      selected: _applicantType == 'brokerage_branch',
                      avatar: const Icon(Icons.business_outlined, size: 17),
                      label: const Text('Brokerage Branch / Office'),
                      onSelected: (_) => _selectScope('brokerage_branch'),
                    ),
                    ChoiceChip(
                      selected: _applicantType == 'multi_branch_firm',
                      avatar: const Icon(Icons.domain_rounded, size: 17),
                      label: const Text('Multi-Branch Firm / Division'),
                      onSelected: (_) => _selectScope('multi_branch_firm'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _preferredPlanId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Preferred Advertising Plan (0% Commission) *',
                    prefixIcon: Icon(Icons.receipt_long_outlined),
                  ),
                  items: _pricingTiers
                      .map(
                        (tier) => DropdownMenuItem<String>(
                          value: tier.id,
                          child: Text(
                            '${tier.name} — ${tier.priceHeadline}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _preferredPlanId = value);
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _iosSectionLabel('2. BROKERAGE, BRANCH & LICENCE DETAILS'),
          _iosCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _brokerageNameController,
                  decoration: const InputDecoration(
                    labelText: 'Licensed Brokerage / Firm Name *',
                    hintText:
                        'e.g., eXp Commercial, Hall & Hall, RE/MAX Commercial',
                    prefixIcon: Icon(Icons.business_outlined),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _quickBrokerageSuggestions
                      .map(
                        (name) => ActionChip(
                          label: Text(
                            name,
                            style: const TextStyle(fontSize: 11.5),
                          ),
                          visualDensity: VisualDensity.compact,
                          onPressed: () => setState(
                            () => _brokerageNameController.text = name,
                          ),
                        ),
                      )
                      .toList(),
                ),
                if (isBranchOrFirm) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: _branchNameController,
                    decoration: const InputDecoration(
                      labelText: 'Branch / Regional Office Name',
                      hintText:
                          'e.g., Calgary Commercial Branch, Midland Land Office',
                      prefixIcon: Icon(Icons.location_city_outlined),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _jurisdiction,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Province / State Licensing Jurisdiction *',
                    prefixIcon: Icon(Icons.public_outlined),
                  ),
                  items: kNorthAmericaRealtorJurisdictions
                      .map(
                        (j) => DropdownMenuItem<String>(
                          value: j,
                          child: Text(j, overflow: TextOverflow.ellipsis),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) setState(() => _jurisdiction = value);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _licenseNumberController,
                  decoration: const InputDecoration(
                    labelText: 'Active Real Estate License # *',
                    hintText:
                        'Verified against your provincial/state regulator',
                    prefixIcon: Icon(Icons.verified_user_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _boardOrMlsController,
                  decoration: const InputDecoration(
                    labelText: 'MLS® / Real Estate Board (Optional)',
                    hintText: 'e.g., CREB, RAE, HAR, NTREIS, CREA DDF',
                    prefixIcon: Icon(Icons.tag_outlined),
                  ),
                ),
                if (isBranchOrFirm) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      if (_applicantType == 'multi_branch_firm') ...[
                        Expanded(
                          child: TextField(
                            controller: _estimatedBranchesController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Est. Branches',
                              hintText: 'e.g., 3',
                              prefixIcon: Icon(Icons.account_tree_outlined),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: TextField(
                          controller: _officeSeatCountController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Est. Agents',
                            hintText: 'e.g., 10',
                            prefixIcon: Icon(Icons.groups_outlined),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _estimatedListingsController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Est. Listings',
                            hintText: 'e.g., 15',
                            prefixIcon: Icon(Icons.home_work_outlined),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                TextField(
                  controller: _contactEmailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Brokerage Contact Email',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _contactPhoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Direct Phone (Optional)',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _iosSectionLabel('3. PROPERTY DIVISIONS & OPTIONAL CRM / FEED SYNC'),
          _iosCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Divisions you represent *',
                  style: TextStyle(
                    color: _iosInk,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _divisionOptions
                      .map(
                        (division) => FilterChip(
                          selected: _selectedDivisions.contains(division),
                          label: Text(division),
                          onSelected: (selected) => setState(() {
                            if (selected) {
                              _selectedDivisions.add(division);
                            } else {
                              _selectedDivisions.remove(division);
                            }
                          }),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Optional CRM / MLS® Feed Integration Interest',
                  style: TextStyle(
                    color: _iosInk,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _crmFeedOptions
                      .map(
                        (feed) => FilterChip(
                          selected: _selectedCrmFeeds.contains(feed),
                          label: Text(feed),
                          onSelected: (selected) => setState(() {
                            if (selected) {
                              _selectedCrmFeeds.add(feed);
                            } else {
                              _selectedCrmFeeds.remove(feed);
                            }
                          }),
                        ),
                      )
                      .toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed:
                _submittingApplication ? null : _submitBrokerageApplication,
            style: FilledButton.styleFrom(
              backgroundColor: PipeBuyerColors.orange,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(52),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: _submittingApplication
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.send_rounded),
            label: Text(
              _submittingApplication
                  ? 'Submitting Application…'
                  : 'Submit Listing-Rights Application',
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _sampleDemoBanner() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF59E0B)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, color: Color(0xFFB45309), size: 20),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              kSampleMlsDemoBannerText,
              style: TextStyle(
                color: Color(0xFF78350F),
                fontSize: 12,
                fontWeight: FontWeight.w700,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _complianceDisclosureCard() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFECFDF5),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFA7F3D0)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.verified_user_outlined,
            color: Color(0xFF047857),
            size: 20,
          ),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              kRealEstateAdvertisingOnlyDisclosure,
              style: TextStyle(
                color: Color(0xFF065F46),
                fontSize: 12,
                fontWeight: FontWeight.w700,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _iosSectionLabel(String text) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
        child: Text(
          text,
          style: const TextStyle(
            color: _iosMuted,
            fontSize: 11.5,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.7,
          ),
        ),
      );

  Widget _iosCard({required Widget child}) => Container(
        decoration: BoxDecoration(
          color: PipeBuyerIosTokens.card,
          borderRadius: BorderRadius.circular(PipeBuyerIosTokens.cardRadius),
          border: Border.all(color: PipeBuyerIosTokens.border),
        ),
        padding: const EdgeInsets.all(15),
        child: child,
      );

  Widget _pillBadge({
    required IconData icon,
    required String label,
    required Color bg,
    required Color fg,
  }) =>
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                color: fg,
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      );

  Widget _factChip(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          text,
          style: const TextStyle(
            color: _iosInk,
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      );

  Widget _specRow(String label, String value, {bool isLast = false}) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 9),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 2,
                  child: Text(
                    label,
                    style: const TextStyle(
                      color: _iosMuted,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 3,
                  child: Text(
                    value,
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      color: _iosInk,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (!isLast)
            const Divider(
              height: 1,
              thickness: 1,
              color: Color(0xFFEBF0F5),
            ),
        ],
      );
}
