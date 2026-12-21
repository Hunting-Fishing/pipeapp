import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../core/accessibility/pipe_status_feedback.dart';
import '../core/design/pipe_buyer_theme.dart';
import 'marketplace_exp_realty.dart';
import 'marketplace_real_estate_demo_listings.dart';

/// Mobile iOS-styled Real Estate & Brokerage Program Hub (/real-estate).
///
/// Gives commercial, industrial, and rural oil-lease brokerages a single place
/// to inspect MLS-format sample listings, browse verified live Site & Property
/// inventory, and apply for Brokerage Office or Individual Agent listing rights.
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

class _PipeBuyerRealEstateHubPageState
    extends State<PipeBuyerRealEstateHubPage> {
  static const _iosCanvas = Color(0xFFF3F5F8);
  static const _iosInk = Color(0xFF0D1117);
  static const _iosBorder = Color(0xFFE2E8F0);
  static const _iosMuted = Color(0xFF5A6B7C);

  late int _selectedTab;
  bool _showDemoListings = kShowSampleRealEstateDemoListings;

  String _applicantType = 'brokerage_office';
  final _brokerageNameController = TextEditingController();
  final _licenseNumberController = TextEditingController();
  final _boardOrMlsController = TextEditingController();
  final _contactEmailController = TextEditingController();
  final _contactPhoneController = TextEditingController();
  final _officeSeatCountController = TextEditingController(text: '10');
  String _jurisdiction = 'CA-AB (Alberta)';
  final Set<String> _selectedDivisions = <String>{
    'Commercial',
    'Farm & Ranch with Oil Leases',
  };
  final Set<String> _selectedCrmFeeds = <String>{};
  bool _submittingApplication = false;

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
    _licenseNumberController.dispose();
    _boardOrMlsController.dispose();
    _contactEmailController.dispose();
    _contactPhoneController.dispose();
    _officeSeatCountController.dispose();
    super.dispose();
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

    setState(() => _submittingApplication = true);
    try {
      await FirebaseFirestore.instance
          .collection('realtor_agent_applications')
          .doc(user.uid)
          .set({
        'ownerUid': user.uid,
        'applicantType': _applicantType,
        'role': _applicantType == 'brokerage_office'
            ? 'Brokerage Office / Managing Broker'
            : 'Licensed Real Estate Agent',
        'email': contactEmail.isNotEmpty ? contactEmail : (user.email ?? ''),
        'displayName': user.displayName ?? '',
        'brokerageEntityId': normalizedEntityId.isNotEmpty
            ? normalizedEntityId
            : 'licensed-brokerage',
        'brokerageName': brokerageName,
        'jurisdiction': _jurisdiction,
        'licenseNumber': licenseNumber,
        'boardOrMls': _boardOrMlsController.text.trim(),
        'phone': _contactPhoneController.text.trim(),
        'divisions': _selectedDivisions.toList()..sort(),
        'crmOrFeedInterest': _selectedCrmFeeds.toList()..sort(),
        if (_applicantType == 'brokerage_office')
          'officeSeatCount':
              int.tryParse(_officeSeatCountController.text.trim()) ?? 10,
        'status': 'pending',
        'submittedAt': FieldValue.serverTimestamp(),
      });
      if (!mounted) return;
      PipeFeedback.show(
        context,
        message:
            'Listing-rights application submitted! Our compliance team will '
            'verify your brokerage license and follow up shortly.',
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
      backgroundColor: _iosCanvas,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: _iosBorder),
        ),
        title: const Text(
          'Real Estate & Brokerages',
          style: TextStyle(
            color: _iosInk,
            fontSize: 18,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.3,
          ),
        ),
      ),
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
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            PipeBuyerColors.studioSlateTop,
            PipeBuyerColors.studioSlate,
            PipeBuyerColors.studioSlateDeep,
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: PipeBuyerColors.studioRim),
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
                bg: PipeBuyerColors.orange.withValues(alpha: 0.2),
                fg: const Color(0xFFFFB27A),
              ),
              _pillBadge(
                icon: Icons.gavel_outlined,
                label: '0% Commission • Advertising Only',
                bg: const Color(0xFF059669).withValues(alpha: 0.22),
                fg: const Color(0xFF6EE7B7),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Commercial, Industrial & Oil-Lease Real Estate',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.4,
              height: 1.18,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Built for licensed commercial brokerages, industrial yard specialists, '
            'and farm & ranch agents marketing properties with active oil & gas '
            'surface leases or mineral rights across North America.',
            style: TextStyle(
              color: Color(0xFFCBD5E1),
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
                  backgroundColor: PipeBuyerColors.orange,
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
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Color(0xFF475569)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.visibility_outlined, size: 18),
                label: const Text('Preview MLS® Demo Listings'),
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
        color: const Color(0xFFE6ECF2),
        borderRadius: BorderRadius.circular(14),
      ),
      padding: const EdgeInsets.all(4),
      child: Row(
        children: [
          Expanded(
            child: _segmentButton(
              index: 0,
              icon: Icons.apartment_rounded,
              label: 'Listings & MLS® Demos',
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
              size: 17,
              color: selected ? PipeBuyerColors.orange : _iosMuted,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: selected ? _iosInk : _iosMuted,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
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
                      'the Founding Brokerage Pilot.',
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
                  _buildLivePropertySummaryCard(doc.data()),
                  const SizedBox(height: 10),
                ],
              ],
            );
          },
        ),
      ],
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

  Widget _buildLivePropertySummaryCard(Map<String, dynamic> data) {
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
        ],
      ),
    );
  }

  Widget _buildApplyTab() {
    final user = FirebaseAuth.instance.currentUser;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _iosCard(
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Founding Brokerage Pilot — 6 Months Free',
                style: TextStyle(
                  color: _iosInk,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
              SizedBox(height: 6),
              Text(
                r'• Agent Basic: Free (verified profile + 1 listing)'
                '\n'
                r'• Agent Pro: 6 months free, then $49/mo or $490/yr'
                '\n'
                r'• Brokerage Office: 6 months free, then $299/mo or $2,990/yr '
                '(10 agent seats, 50 listings)\n'
                '• 0% commission — Pipe Buyer is strictly an advertising & lead '
                'platform and never holds deposits.',
                style: TextStyle(
                  color: _iosMuted,
                  fontSize: 13,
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
          _iosSectionLabel('1. ACCOUNT TYPE'),
          _iosCard(
            child: SegmentedButton<String>(
              segments: const [
                ButtonSegment<String>(
                  value: 'brokerage_office',
                  icon: Icon(Icons.business_outlined),
                  label: Text('Brokerage Office'),
                ),
                ButtonSegment<String>(
                  value: 'individual_agent',
                  icon: Icon(Icons.badge_outlined),
                  label: Text('Individual Agent'),
                ),
              ],
              selected: <String>{_applicantType},
              onSelectionChanged: (selection) => setState(
                () => _applicantType = selection.first,
              ),
            ),
          ),
          const SizedBox(height: 14),
          _iosSectionLabel('2. BROKERAGE & LICENCE DETAILS'),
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
                if (_applicantType == 'brokerage_office') ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: _officeSeatCountController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Estimated Agent Seats',
                      hintText: 'e.g., 10',
                      prefixIcon: Icon(Icons.groups_outlined),
                    ),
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
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _iosBorder),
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
