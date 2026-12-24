import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/accessibility/pipe_status_feedback.dart';
import '../core/design/pipe_buyer_brand_title.dart';
import '../core/design/pipe_buyer_theme.dart';
import 'marketplace_auth_page.dart';
import 'marketplace_navigation.dart';
import 'marketplace_subscription_billing_policy.dart';
import 'pipebuyer_business_logo_uploader.dart';
import 'pipebuyer_business_logo_widgets.dart';
import 'pipebuyer_country_flag_icon.dart';
import 'pipebuyer_ios_kit.dart';
import 'pipebuyer_site_footer.dart';
import 'pipebuyer_yellow_pages_client.dart';
import 'pipebuyer_yellow_pages_taxonomy.dart';

const Set<String> _kSanctionedStripeCountries = <String>{
  'BY',
  'CU',
  'IR',
  'KP',
  'RU',
  'SY',
};

class PipeBuyerListServicesPage extends StatefulWidget {
  const PipeBuyerListServicesPage({
    super.key,
    this.client,
    this.claimedCompanyId,
    this.initialCompanyName = '',
    this.initialCity = '',
    this.initialCountryCode = 'CA',
    this.initialRegionCode = 'AB',
    this.initialPhone = '',
    this.initialTier = 'paid_verified',
    this.initialLogoUrl = '',
    this.initialPromotionCode = '',
    this.logoUploader,
  });

  final PipeBuyerYellowPagesClient? client;
  final String? claimedCompanyId;
  final String initialCompanyName;
  final String initialCity;
  final String initialCountryCode;
  final String initialRegionCode;
  final String initialPhone;
  final String initialTier;
  final String initialLogoUrl;
  final String initialPromotionCode;
  final PipeBuyerBusinessLogoUploader? logoUploader;

  @override
  State<PipeBuyerListServicesPage> createState() =>
      _PipeBuyerListServicesPageState();
}

class _PipeBuyerListServicesPageState extends State<PipeBuyerListServicesPage> {
  late final PipeBuyerYellowPagesClient _client =
      widget.client ?? PipeBuyerYellowPagesClient();
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _companyNameController;
  final _contactNameController = TextEditingController();
  late final TextEditingController _phoneController;
  final _tollFreeController = TextEditingController();
  final _emailController = TextEditingController();
  final _websiteController = TextEditingController();
  late final TextEditingController _cityController;
  final _customRegionController = TextEditingController();
  final _servicesController = TextEditingController();
  final _descriptionController = TextEditingController();
  late final TextEditingController _promoCodeController;

  late String _selectedTier;
  late String _countryCode;
  late String _regionCode;
  late String _logoUrl = widget.initialLogoUrl;
  bool _annualBilling = true;
  bool _emergency24x7 = false;
  final Set<String> _selectedCategories = <String>{};
  final Set<String> _selectedBasins = <String>{};
  final Set<String> _selectedCertifications = <String>{};

  bool _submitting = false;
  String? _submittedRequestId;
  String? _checkoutUrl;

  bool get _isSanctionedCountry =>
      _kSanctionedStripeCountries.contains(_countryCode.trim().toUpperCase());

  String get _currencyPrefix =>
      _countryCode.trim().toUpperCase() == 'CA' ? 'CA\$' : 'US\$';

  @override
  void initState() {
    super.initState();
    _companyNameController =
        TextEditingController(text: widget.initialCompanyName);
    _phoneController = TextEditingController(text: widget.initialPhone);
    _cityController = TextEditingController(text: widget.initialCity);
    final initialPromo = widget.initialPromotionCode.trim();
    _promoCodeController = TextEditingController(text: initialPromo);
    if (initialPromo.isNotEmpty) {
      _annualBilling = false;
    }
    _selectedTier = widget.initialTier;
    _countryCode =
        widget.initialCountryCode.isNotEmpty ? widget.initialCountryCode : 'CA';
    final countryRegions =
        PipeBuyerYellowPagesTaxonomy.regionsForCountry(_countryCode);
    _regionCode = countryRegions.isNotEmpty
        ? (widget.initialRegionCode.isNotEmpty
            ? widget.initialRegionCode
            : countryRegions.first.regionCode)
        : (widget.initialCountryCode == 'CA' ? '' : widget.initialRegionCode);
    _customRegionController.text = _regionCode;

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        _emailController.text = user.email ?? '';
        _contactNameController.text = user.displayName ?? '';
      }
    } catch (_) {
      // Firebase may not be initialized in standalone widget tests.
    }

    final claimedId = widget.claimedCompanyId?.trim() ?? '';
    if (claimedId.isNotEmpty && widget.initialCompanyName.trim().isEmpty) {
      _hydrateClaimedCompany(claimedId);
    }
  }

  Future<void> _hydrateClaimedCompany(String companyId) async {
    try {
      final entry = await _client.getPublicEntry(companyId);
      if (!mounted) return;
      setState(() {
        final name = '${entry['companyName'] ?? ''}'.trim();
        if (_companyNameController.text.trim().isEmpty && name.isNotEmpty) {
          _companyNameController.text = name;
        }
        final phone = '${entry['phone'] ?? entry['publicPhone'] ?? ''}'.trim();
        if (_phoneController.text.trim().isEmpty && phone.isNotEmpty) {
          _phoneController.text = phone;
        }
        final tollFree = '${entry['tollFreePhone'] ?? ''}'.trim();
        if (_tollFreeController.text.trim().isEmpty && tollFree.isNotEmpty) {
          _tollFreeController.text = tollFree;
        }
        final city = '${entry['city'] ?? ''}'.trim();
        if (_cityController.text.trim().isEmpty && city.isNotEmpty) {
          _cityController.text = city;
        }
        final website = '${entry['website'] ?? ''}'.trim();
        if (_websiteController.text.trim().isEmpty && website.isNotEmpty) {
          _websiteController.text = website;
        }
        final cc = '${entry['countryCode'] ?? ''}'.trim().toUpperCase();
        if (cc.isNotEmpty &&
            PipeBuyerYellowPagesTaxonomy.countryByCode(cc) != null) {
          _countryCode = cc;
          final rc = '${entry['regionCode'] ?? ''}'.trim().toUpperCase();
          final regions = PipeBuyerYellowPagesTaxonomy.regionsForCountry(cc);
          if (regions.any((r) => r.regionCode == rc)) {
            _regionCode = rc;
          } else if (regions.isNotEmpty) {
            _regionCode = regions.first.regionCode;
          } else {
            _regionCode = rc;
          }
          _customRegionController.text = _regionCode;
        }
        final rawCats = entry['categories'];
        if (_selectedCategories.isEmpty && rawCats is List) {
          for (final item in rawCats) {
            final label = '$item'.trim();
            if (label.isNotEmpty) _selectedCategories.add(label);
          }
        }
        final rawCodes = entry['categoryCodes'];
        if (_selectedCategories.isEmpty && rawCodes is List) {
          for (final code in rawCodes) {
            final cat = PipeBuyerYellowPagesTaxonomy.byCode('$code'.trim());
            if (cat != null) _selectedCategories.add(cat.label);
          }
        }
      });
    } catch (_) {
      // Non-blocking pre-fill if claim ID is unavailable offline/in tests.
    }
  }

  @override
  void dispose() {
    _companyNameController.dispose();
    _contactNameController.dispose();
    _phoneController.dispose();
    _tollFreeController.dispose();
    _emailController.dispose();
    _websiteController.dispose();
    _cityController.dispose();
    _customRegionController.dispose();
    _servicesController.dispose();
    _descriptionController.dispose();
    _promoCodeController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const MarketplaceAuthPage()),
      );
      if (FirebaseAuth.instance.currentUser == null || !mounted) return;
    }

    if (!_formKey.currentState!.validate()) return;
    if (_selectedCategories.isEmpty) {
      PipeFeedback.show(
        context,
        message: 'Select at least one Oil & Gas service category.',
        tone: PipeStatusTone.warning,
      );
      return;
    }
    if (_isSanctionedCountry && _selectedTier != 'free_verified') {
      PipeFeedback.show(
        context,
        message:
            'Paid Stripe directory plans are unavailable for this jurisdiction due to international payment sanctions. Select Basic Listing or contact compliance.',
        tone: PipeStatusTone.error,
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final services = _servicesController.text
          .split(',')
          .map((item) => item.trim())
          .where((item) => item.isNotEmpty)
          .toList(growable: false);
      final promoCode = _selectedTier == 'free_verified'
          ? ''
          : _promoCodeController.text.trim();
      final effectiveAnnual =
          promoCode.toLowerCase() == 'pipebuyer2026' ? false : _annualBilling;
      final billingInterval = _selectedTier == 'free_verified'
          ? 'none'
          : (effectiveAnnual ? 'yearly' : 'monthly');

      final result = await _client.submitServiceListingRequest(
        claimedCompanyId: widget.claimedCompanyId,
        companyName: _companyNameController.text.trim(),
        contactName: _contactNameController.text.trim(),
        phone: _phoneController.text.trim(),
        tollFreePhone: _tollFreeController.text.trim(),
        email: _emailController.text.trim(),
        website: _websiteController.text.trim(),
        logoUrl: _logoUrl.trim(),
        countryCode: _countryCode,
        regionCode: _regionCode,
        city: _cityController.text.trim(),
        basins: _selectedBasins.toList(growable: false),
        categories: _selectedCategories.toList(growable: false),
        services: services,
        certifications: _selectedCertifications.toList(growable: false),
        emergency24x7: _emergency24x7,
        description: _descriptionController.text.trim(),
        requestedTier: _selectedTier,
        billingInterval: billingInterval,
        promotionCode: promoCode,
      );

      final requestId = result['requestId']?.toString() ?? 'submitted';
      String? checkoutUrl;
      if (_selectedTier != 'free_verified' &&
          marketplaceHostedMembershipBillingAllowed() &&
          requestId != 'submitted') {
        try {
          final checkout = await _client.createListingCheckout(
            requestId: requestId,
            requestedTier: _selectedTier,
            billingInterval: billingInterval,
            promotionCode: promoCode,
          );
          final url = checkout['checkoutUrl']?.toString() ?? '';
          if (url.startsWith('https://')) {
            checkoutUrl = url;
          }
        } catch (checkoutError) {
          if (mounted) {
            PipeFeedback.show(
              context,
              message:
                  'Listing saved (#$requestId). Checkout note: ${checkoutError.toString().replaceFirst(RegExp(r'^Bad state:\s*'), '')}',
              tone: PipeStatusTone.warning,
            );
          }
        }
      }

      if (!mounted) return;
      setState(() {
        _submitting = false;
        _submittedRequestId = requestId;
        _checkoutUrl = checkoutUrl;
      });
      if (checkoutUrl != null) {
        await launchUrl(
          Uri.parse(checkoutUrl),
          webOnlyWindowName: '_self',
        );
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _submitting = false);
      PipeFeedback.show(
        context,
        message: error.toString().replaceFirst(RegExp(r'^Bad state:\s*'), ''),
        tone: PipeStatusTone.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final regions =
        PipeBuyerYellowPagesTaxonomy.regionsForCountry(_countryCode);
    final validRegionCodes = regions.map((r) => r.regionCode).toSet();
    final activeRegion = validRegionCodes.contains(_regionCode)
        ? _regionCode
        : (regions.isNotEmpty ? regions.first.regionCode : '');

    final isCompactScreen = MediaQuery.sizeOf(context).width < 600;

    return Scaffold(
      backgroundColor: PipeBuyerIosTokens.canvas,
      appBar: buildIosAppBar(
        leading:
            !Navigator.of(context).canPop() && GoRouter.maybeOf(context) != null
                ? IconButton(
                    tooltip: 'Back to Search Services',
                    icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
                    onPressed: () => GoRouter.of(context).go('/services'),
                  )
                : null,
        title: isCompactScreen
            ? 'List Services'
            : 'List Services — Oilfield Directory',
        titleSpacing: isCompactScreen ? 0 : null,
        titleWidget: isCompactScreen
            ? PipeBuyerBrandTitle(
                title: 'List Services',
                onHome: () => MarketplaceNavigation.goHome(context),
                onDark: false,
              )
            : null,
        bottom: const PipeBuyerGlobalHubBar(
          currentHub: PipeBuyerGlobalHub.listServices,
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 980),
          child: _submittedRequestId != null
              ? _SuccessConfirmation(
                  requestId: _submittedRequestId!,
                  tier: _selectedTier,
                  checkoutUrl: _checkoutUrl,
                  onDone: () {
                    if (Navigator.of(context).canPop()) {
                      Navigator.of(context).pop(true);
                    } else if (GoRouter.maybeOf(context) != null) {
                      GoRouter.of(context).go('/services');
                    }
                  },
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 40),
                  children: [
                    const PipeBuyerOnboardingTrackBar(
                      currentTrack:
                          PipeBuyerOnboardingTrack.oilfieldDirectoryListing,
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: PipeBuyerIosTokens.card,
                        borderRadius: BorderRadius.circular(
                            PipeBuyerIosTokens.cardRadius),
                        border: Border.all(color: PipeBuyerIosTokens.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: PipeBuyerIosTokens.orangeSoft,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                  color: PipeBuyerIosTokens.orangeBorder),
                            ),
                            child: const Text(
                              'GLOBAL DIRECTORY • NORTH AMERICA & WORLDWIDE',
                              style: TextStyle(
                                color: PipeBuyerIosTokens.orange,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Put Your Service Company First When Oilfield Buyers Search',
                            style: TextStyle(
                              color: PipeBuyerIosTokens.navy,
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Paid Priority listings rank above all basic directory records across Search for Services and Dispatch discovery worldwide, with clickable website/email links, safety badges (COR, ISNetworld, API, ISO), and direct RFQ routing.',
                            style: TextStyle(
                              color: PipeBuyerIosTokens.slate,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        Text(
                          '1. Choose Directory Priority Plan (Founding Global Rates)',
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w900,
                                  ),
                        ),
                        SegmentedButton<bool>(
                          showSelectedIcon: false,
                          segments: const [
                            ButtonSegment<bool>(
                              value: true,
                              label: Text('Annual (Save 18%)'),
                            ),
                            ButtonSegment<bool>(
                              value: false,
                              label: Text('Monthly'),
                            ),
                          ],
                          selected: {_annualBilling},
                          onSelectionChanged: (selection) {
                            setState(() => _annualBilling = selection.first);
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final wide = constraints.maxWidth >= 760;
                        final cards = <Widget>[
                          _TierPlanCard(
                            selected: _selectedTier == 'paid_verified',
                            badge: 'MOST POPULAR • BEST VALUE',
                            title: 'Verified Pro',
                            priceLabel: _annualBilling
                                ? '${_currencyPrefix}24 / mo (${_currencyPrefix}288/yr)'
                                : '${_currencyPrefix}29 / mo',
                            subtitle:
                                'Ranked above 100% of free listings with full clickable profile & RFQ leads. Local currency available at Stripe Checkout.',
                            perks: const [
                              'Priority Rank #2 — above all unpaid basic records',
                              'Blue VERIFIED PRO + 24/7 Emergency Callout badges',
                              'Clickable Website SEO link, Dispatch Email & Call buttons',
                              '1-Click Request Dispatch Quote button on your card',
                              'Up to 10 service categories, 3 basins & COR/ISNetworld badges',
                            ],
                            accentColor: PipeBuyerColors.industrialBlue,
                            onSelect: () =>
                                setState(() => _selectedTier = 'paid_verified'),
                          ),
                          _TierPlanCard(
                            selected: _selectedTier == 'featured_platinum',
                            badge: 'TOP SPOTLIGHT • RANK #1',
                            title: 'Featured Partner',
                            priceLabel: _annualBilling
                                ? '${_currencyPrefix}65 / mo (${_currencyPrefix}780/yr)'
                                : '${_currencyPrefix}79 / mo',
                            subtitle:
                                'Pinned #1 at the top of service, town & basin searches across Dispatch & the Oilfield Directory worldwide.',
                            perks: const [
                              'Pinned #1 top spotlight above standard & Pro results',
                              'Gold FEATURED PARTNER card highlight & founding rate lock',
                              'Unlimited categories & multi-basin global reach (190+ countries)',
                              'Direct Website, Email, Toll-Free & priority RFQ routing',
                              'Full safety badges: COR, ISNetworld, ComplyWorks, ABSA, API',
                            ],
                            accentColor: PipeBuyerColors.orange,
                            onSelect: () => setState(
                              () => _selectedTier = 'featured_platinum',
                            ),
                          ),
                          _TierPlanCard(
                            selected: _selectedTier == 'free_verified',
                            badge: 'BASIC • PHONE ONLY',
                            title: 'Submit Basic Listing',
                            priceLabel: '${_currencyPrefix}0 / mo',
                            subtitle:
                                'Submit a new business phone & town for directory verification below paid members.',
                            perks: const [
                              'Ranked below Featured Partner & Verified Pro members',
                              'Displays Company Name, Town/Province-State & Phone only',
                              'Verified by PipeBuyer Directory Admin before going live',
                            ],
                            accentColor: PipeBuyerColors.slate,
                            onSelect: () =>
                                setState(() => _selectedTier = 'free_verified'),
                          ),
                        ];
                        if (!wide) {
                          return Column(
                            children: cards
                                .map((c) => Padding(
                                      padding:
                                          const EdgeInsets.only(bottom: 10),
                                      child: c,
                                    ))
                                .toList(growable: false),
                          );
                        }
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: cards[0]),
                            const SizedBox(width: 12),
                            Expanded(child: cards[1]),
                            const SizedBox(width: 12),
                            Expanded(child: cards[2]),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 22),
                    Card(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '2. Business & Dispatch Contact Information',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w900),
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _companyNameController,
                                onChanged: (_) => setState(() {}),
                                decoration: const InputDecoration(
                                  labelText:
                                      'Legal or Operating Company Name *',
                                  border: OutlineInputBorder(),
                                ),
                                validator: (v) =>
                                    (v == null || v.trim().isEmpty)
                                        ? 'Enter company name'
                                        : null,
                              ),
                              const SizedBox(height: 12),
                              PipeBuyerBusinessLogoField(
                                fieldKeyPrefix: 'business_directory_logo',
                                logoUrl: _logoUrl,
                                companyName: _companyNameController.text,
                                purpose: 'business_directory',
                                uploader: widget.logoUploader,
                                title:
                                    'Business Logo (Optional — Displayed on Directory Card)',
                                subtitle:
                                    'Upload your company logo for Oilfield Directory cards & profile • PNG, JPG, or WebP (max 2 MB)',
                                onChanged: (url) =>
                                    setState(() => _logoUrl = url),
                              ),
                              const SizedBox(height: 12),
                              LayoutBuilder(
                                builder: (context, rowConstraints) {
                                  final contactField = TextFormField(
                                    controller: _contactNameController,
                                    decoration: const InputDecoration(
                                      labelText: 'Primary Contact Person',
                                      border: OutlineInputBorder(),
                                    ),
                                  );
                                  final emailField = TextFormField(
                                    controller: _emailController,
                                    keyboardType: TextInputType.emailAddress,
                                    decoration: const InputDecoration(
                                      labelText: 'Dispatch / Sales Email *',
                                      border: OutlineInputBorder(),
                                    ),
                                    validator: (v) =>
                                        (v == null || !v.contains('@'))
                                            ? 'Enter a valid business email'
                                            : null,
                                  );
                                  if (rowConstraints.maxWidth < 640) {
                                    return Column(
                                      children: [
                                        contactField,
                                        const SizedBox(height: 12),
                                        emailField,
                                      ],
                                    );
                                  }
                                  return Row(
                                    children: [
                                      Expanded(child: contactField),
                                      const SizedBox(width: 12),
                                      Expanded(child: emailField),
                                    ],
                                  );
                                },
                              ),
                              const SizedBox(height: 12),
                              LayoutBuilder(
                                builder: (context, rowConstraints) {
                                  final selectedCountryMeta =
                                      PipeBuyerYellowPagesTaxonomy
                                          .countryByCode(_countryCode);
                                  final dialHint =
                                      selectedCountryMeta?.dialCode ?? '+1';
                                  final phoneField = TextFormField(
                                    controller: _phoneController,
                                    keyboardType: TextInputType.phone,
                                    decoration: InputDecoration(
                                      labelText:
                                          'Main Dispatch / Office Phone *',
                                      hintText: dialHint == '+1'
                                          ? '+1 (780) 555-0199'
                                          : '$dialHint 20 7946 0958',
                                      prefixIcon: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            PipeBuyerCountryFlagIcon(
                                              countryCode: _countryCode,
                                              width: 20,
                                              height: 14,
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              dialHint,
                                              style: const TextStyle(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      prefixIconConstraints:
                                          const BoxConstraints(
                                        minWidth: 0,
                                        minHeight: 0,
                                      ),
                                      border: const OutlineInputBorder(),
                                    ),
                                    validator: (v) {
                                      final digits = (v ?? '')
                                          .replaceAll(RegExp(r'\D'), '');
                                      if (digits.length < 7 ||
                                          digits.length > 15) {
                                        return 'Enter a valid business phone with area or country code';
                                      }
                                      return null;
                                    },
                                  );
                                  final tollFreeField = TextFormField(
                                    controller: _tollFreeController,
                                    keyboardType: TextInputType.phone,
                                    decoration: const InputDecoration(
                                      labelText: 'Toll-Free Number (Optional)',
                                      hintText: '1-800-555-0199',
                                      border: OutlineInputBorder(),
                                    ),
                                  );
                                  if (rowConstraints.maxWidth < 640) {
                                    return Column(
                                      children: [
                                        phoneField,
                                        const SizedBox(height: 12),
                                        tollFreeField,
                                      ],
                                    );
                                  }
                                  return Row(
                                    children: [
                                      Expanded(child: phoneField),
                                      const SizedBox(width: 12),
                                      Expanded(child: tollFreeField),
                                    ],
                                  );
                                },
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _websiteController,
                                keyboardType: TextInputType.url,
                                decoration: const InputDecoration(
                                  labelText: 'Company Website',
                                  hintText: 'https://yourcompany.com',
                                  border: OutlineInputBorder(),
                                ),
                              ),
                              const SizedBox(height: 18),
                              Text(
                                '3. Country, Province/State & Operating Basins',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w900),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Popular Oil & Gas Markets (Quick Select):',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF475569),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: PipeBuyerYellowPagesTaxonomy
                                        .popularCountriesForContinent('')
                                    .take(12)
                                    .map((c) {
                                  final selected = _countryCode == c.code;
                                  return ChoiceChip(
                                    visualDensity: VisualDensity.compact,
                                    avatar: PipeBuyerCountryFlagIcon(
                                      countryCode: c.code,
                                      width: 17,
                                      height: 12,
                                    ),
                                    label: Text('${c.name} (${c.code})'),
                                    selected: selected,
                                    onSelected: (_) {
                                      final nextRegions =
                                          PipeBuyerYellowPagesTaxonomy
                                              .regionsForCountry(c.code);
                                      setState(() {
                                        _countryCode = c.code;
                                        _regionCode = nextRegions.isNotEmpty
                                            ? nextRegions.first.regionCode
                                            : '';
                                        _customRegionController.text =
                                            _regionCode;
                                      });
                                    },
                                  );
                                }).toList(growable: false),
                              ),
                              const SizedBox(height: 12),
                              LayoutBuilder(
                                builder: (context, rowConstraints) {
                                  final validCountryCode =
                                      PipeBuyerYellowPagesTaxonomy
                                                  .countryByCode(
                                                _countryCode,
                                              ) !=
                                              null
                                          ? _countryCode
                                          : 'CA';
                                  final countryField =
                                      DropdownButtonFormField<String>(
                                    key: ValueKey('country-$validCountryCode'),
                                    initialValue: validCountryCode,
                                    isExpanded: true,
                                    decoration: const InputDecoration(
                                      labelText:
                                          'Country (All Countries A–Z) *',
                                      border: OutlineInputBorder(),
                                    ),
                                    items: PipeBuyerYellowPagesTaxonomy
                                        .countries
                                        .map(
                                          (c) => DropdownMenuItem(
                                            value: c.code,
                                            child: Row(
                                              children: [
                                                PipeBuyerCountryFlagIcon(
                                                  countryCode: c.code,
                                                  width: 20,
                                                  height: 14,
                                                ),
                                                const SizedBox(width: 8),
                                                Expanded(
                                                  child: Text(
                                                    '${c.name} (${c.code}) • ${c.dialCode}',
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        )
                                        .toList(growable: false),
                                    onChanged: (value) {
                                      if (value == null) return;
                                      final nextRegions =
                                          PipeBuyerYellowPagesTaxonomy
                                              .regionsForCountry(value);
                                      setState(() {
                                        _countryCode = value;
                                        _regionCode = nextRegions.isNotEmpty
                                            ? nextRegions.first.regionCode
                                            : '';
                                        _customRegionController.text =
                                            _regionCode;
                                      });
                                    },
                                  );
                                  final Widget regionField = regions.isNotEmpty
                                      ? DropdownButtonFormField<String>(
                                          key: ValueKey(
                                            'region-$_countryCode-$activeRegion',
                                          ),
                                          initialValue: activeRegion,
                                          isExpanded: true,
                                          decoration: const InputDecoration(
                                            labelText: 'Province / State *',
                                            border: OutlineInputBorder(),
                                          ),
                                          items: regions
                                              .map(
                                                (r) => DropdownMenuItem(
                                                  value: r.regionCode,
                                                  child: Text(r.displayLabel),
                                                ),
                                              )
                                              .toList(growable: false),
                                          onChanged: (v) {
                                            if (v != null) {
                                              setState(() => _regionCode = v);
                                            }
                                          },
                                        )
                                      : TextFormField(
                                          controller: _customRegionController,
                                          decoration: const InputDecoration(
                                            labelText:
                                                'State / Province / Region (Optional)',
                                            hintText: 'e.g. Region 4 / Doha',
                                            border: OutlineInputBorder(),
                                          ),
                                          onChanged: (v) =>
                                              _regionCode = v.trim(),
                                        );
                                  final cityField = TextFormField(
                                    controller: _cityController,
                                    decoration: const InputDecoration(
                                      labelText: 'Headquarters / Base Town *',
                                      hintText:
                                          'Nisku / Midland / Aberdeen / Abu Dhabi',
                                      border: OutlineInputBorder(),
                                    ),
                                    validator: (v) =>
                                        (v == null || v.trim().isEmpty)
                                            ? 'Enter town or city'
                                            : null,
                                  );
                                  if (rowConstraints.maxWidth < 680) {
                                    return Column(
                                      children: [
                                        countryField,
                                        const SizedBox(height: 12),
                                        regionField,
                                        const SizedBox(height: 12),
                                        cityField,
                                      ],
                                    );
                                  }
                                  return Row(
                                    children: [
                                      Expanded(child: countryField),
                                      const SizedBox(width: 12),
                                      Expanded(child: regionField),
                                      const SizedBox(width: 12),
                                      Expanded(child: cityField),
                                    ],
                                  );
                                },
                              ),
                              const SizedBox(height: 14),
                              const Text(
                                'Operating Basins / Regions Served',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: PipeBuyerYellowPagesTaxonomy.basins
                                    .map((basin) {
                                  final selected =
                                      _selectedBasins.contains(basin);
                                  return FilterChip(
                                    label: Text(basin),
                                    selected: selected,
                                    onSelected: (val) => setState(() {
                                      if (val) {
                                        _selectedBasins.add(basin);
                                      } else {
                                        _selectedBasins.remove(basin);
                                      }
                                    }),
                                  );
                                }).toList(growable: false),
                              ),
                              const SizedBox(height: 18),
                              Text(
                                '4. Service Categories & Capabilities',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w900),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: PipeBuyerYellowPagesTaxonomy
                                    .categories
                                    .map((cat) {
                                  final selected =
                                      _selectedCategories.contains(cat.label);
                                  return FilterChip(
                                    avatar: Icon(cat.icon, size: 16),
                                    label: Text(cat.shortLabel),
                                    selected: selected,
                                    onSelected: (val) => setState(() {
                                      if (val) {
                                        _selectedCategories.add(cat.label);
                                      } else {
                                        _selectedCategories.remove(cat.label);
                                      }
                                    }),
                                  );
                                }).toList(growable: false),
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _servicesController,
                                decoration: const InputDecoration(
                                  labelText:
                                      'Specific Equipment & Services (comma-separated)',
                                  hintText:
                                      'e.g. Tri-Drive Hydrovac, B-Pressure Rig Welding, 45-Ton Picker, EMI Inspection',
                                  border: OutlineInputBorder(),
                                ),
                              ),
                              const SizedBox(height: 14),
                              const Text(
                                'Safety & Industry Certifications',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: PipeBuyerYellowPagesTaxonomy
                                    .certifications
                                    .map((cert) {
                                  final selected =
                                      _selectedCertifications.contains(cert);
                                  return FilterChip(
                                    label: Text(cert),
                                    selected: selected,
                                    onSelected: (val) => setState(() {
                                      if (val) {
                                        _selectedCertifications.add(cert);
                                      } else {
                                        _selectedCertifications.remove(cert);
                                      }
                                    }),
                                  );
                                }).toList(growable: false),
                              ),
                              const SizedBox(height: 10),
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                value: _emergency24x7,
                                onChanged: (v) =>
                                    setState(() => _emergency24x7 = v),
                                title: const Text(
                                  '24/7 Emergency Oilfield Dispatch Available',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                                subtitle: const Text(
                                  'Highlights your listing when field supervisors filter for urgent 24-hour callout.',
                                ),
                              ),
                              const SizedBox(height: 10),
                              TextFormField(
                                controller: _descriptionController,
                                maxLines: 4,
                                decoration: const InputDecoration(
                                  labelText:
                                      'Company Overview, Fleet Size & Yard Locations',
                                  border: OutlineInputBorder(),
                                ),
                              ),
                              if (_selectedTier != 'free_verified') ...[
                                const SizedBox(height: 16),
                                Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFFBEB),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: PipeBuyerColors.orange
                                          .withValues(alpha: 0.5),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Row(
                                        children: [
                                          Icon(
                                            Icons.local_offer_outlined,
                                            size: 18,
                                            color: PipeBuyerColors.orange,
                                          ),
                                          SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              'Promo Code (First 6 Months Free Eligible on Monthly Plans)',
                                              style: TextStyle(
                                                fontWeight: FontWeight.w800,
                                                fontSize: 13.5,
                                                color: PipeBuyerColors.ink,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      TextFormField(
                                        controller: _promoCodeController,
                                        onChanged: (value) {
                                          setState(() {
                                            if (value.trim().toLowerCase() ==
                                                'pipebuyer2026') {
                                              _annualBilling = false;
                                            }
                                          });
                                        },
                                        decoration: const InputDecoration(
                                          labelText:
                                              'Promo Code (Optional — e.g. pipebuyer2026)',
                                          hintText: 'pipebuyer2026',
                                          filled: true,
                                          fillColor: Colors.white,
                                          border: OutlineInputBorder(),
                                        ),
                                      ),
                                      if (_promoCodeController.text
                                              .trim()
                                              .toLowerCase() ==
                                          'pipebuyer2026') ...[
                                        const SizedBox(height: 8),
                                        const Text(
                                          '✓ Code pipebuyer2026 active: 100% off for your first 6 months on Monthly billing (Verified Pro or Featured Partner).',
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFF15803D),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                              const SizedBox(height: 20),
                              SizedBox(
                                width: double.infinity,
                                height: 50,
                                child: FilledButton.icon(
                                  onPressed: _submitting ? null : _submit,
                                  icon: _submitting
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.rocket_launch_outlined),
                                  label: Text(
                                    _submitting
                                        ? 'Submitting Listing...'
                                        : 'Submit Service Listing (${_tierTitle(_selectedTier)})',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    const PipeBuyerSiteFooter(
                      currentSurface: PipeBuyerFooterSurface.directory,
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  String _tierTitle(String tier) => switch (tier) {
        'featured_platinum' => 'Featured Partner',
        'paid_verified' => 'Verified Pro',
        _ => 'Basic Verification',
      };
}

class _TierPlanCard extends StatelessWidget {
  const _TierPlanCard({
    required this.selected,
    required this.badge,
    required this.title,
    required this.priceLabel,
    required this.subtitle,
    required this.perks,
    required this.accentColor,
    required this.onSelect,
  });

  final bool selected;
  final String badge;
  final String title;
  final String priceLabel;
  final String subtitle;
  final List<String> perks;
  final Color accentColor;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onSelect,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: selected ? PipeBuyerIosTokens.orangeSoft : PipeBuyerIosTokens.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? accentColor : PipeBuyerIosTokens.border,
            width: selected ? 2.0 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                badge,
                style: TextStyle(
                  color: accentColor,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 4),
            Text(
              priceLabel,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: accentColor,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 12,
                color: PipeBuyerColors.muted,
              ),
            ),
            const Divider(height: 20),
            ...perks.map(
              (perk) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.check_circle, size: 15, color: accentColor),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(perk, style: const TextStyle(fontSize: 12)),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SuccessConfirmation extends StatelessWidget {
  const _SuccessConfirmation({
    required this.requestId,
    required this.tier,
    required this.onDone,
    this.checkoutUrl,
  });

  final String requestId;
  final String tier;
  final VoidCallback onDone;
  final String? checkoutUrl;

  @override
  Widget build(BuildContext context) {
    final hasCheckout =
        checkoutUrl != null && checkoutUrl!.startsWith('https://');
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.verified_rounded,
                size: 64,
                color: PipeBuyerColors.success,
              ),
              const SizedBox(height: 16),
              Text(
                hasCheckout
                    ? 'Redirecting to Secure Stripe Checkout…'
                    : 'Service Listing Submitted for Priority Verification',
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 10),
              Text(
                hasCheckout
                    ? 'Reference ID: $requestId\nComplete payment in Stripe Checkout to activate your ${tier.replaceAll('_', ' ')} priority subscription as soon as editorial verification completes.'
                    : 'Reference ID: $requestId\nOur PipeBuyer Directory team will confirm your active business phone & compliance details and activate your ${tier.replaceAll('_', ' ')} placement.',
                textAlign: TextAlign.center,
                style:
                    const TextStyle(color: PipeBuyerColors.muted, height: 1.4),
              ),
              const SizedBox(height: 22),
              if (hasCheckout) ...[
                FilledButton.icon(
                  onPressed: () => launchUrl(
                    Uri.parse(checkoutUrl!),
                    webOnlyWindowName: '_self',
                  ),
                  icon: const Icon(Icons.lock_outline),
                  label: const Text('Continue to Secure Stripe Checkout'),
                ),
                const SizedBox(height: 10),
              ],
              OutlinedButton.icon(
                onPressed: onDone,
                icon: const Icon(Icons.check),
                label: const Text('Return to Search for Services'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
