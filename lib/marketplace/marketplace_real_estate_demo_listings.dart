import 'package:flutter/material.dart';

/// Toggle to easily hide sample MLS demonstration listings once verified
/// brokerage listings are live in production.
const bool kShowSampleRealEstateDemoListings = true;

/// Standard compliance disclosure shown on every real estate listing and hub.
const String kRealEstateAdvertisingOnlyDisclosure =
    'Advertising & subscription platform only. Pipe Buyer never charges a real '
    'estate commission (0% seller fee on Site & Property) and never holds '
    'earnest money or transaction deposits. All representation, offers, and '
    'closings remain strictly with the licensed brokerage.';

/// Standard banner shown on sample/demo MLS listings.
const String kSampleMlsDemoBannerText =
    'SAMPLE / DEMO MLS LISTING — Fictional address, brokerage, and MLS® '
    'identifier provided strictly to demonstrate Pipe Buyer\'s MLS-compliant '
    'property layout. Not a live MLS® listing or real property for sale.';

/// Structured demonstration MLS listing model used in the Real Estate Hub so
/// brokerages can preview commercial/industrial and oil-lease farmland layouts
/// without touching live MLS® data prior to a signed data agreement.
class SampleMlsDemoListing {
  const SampleMlsDemoListing({
    required this.id,
    required this.mlsNumber,
    required this.title,
    required this.productType,
    required this.transactionType,
    required this.priceLabel,
    required this.currency,
    required this.locationLabel,
    required this.fictionalAddress,
    required this.brokerageName,
    required this.sampleLicenseNumber,
    required this.jurisdiction,
    required this.propertyOffering,
    required this.propertyInterest,
    required this.landAreaLabel,
    required this.buildingAreaLabel,
    required this.zoningOrUse,
    required this.financialHighlightLabel,
    required this.financialHighlightValue,
    required this.annualPropertyTaxLabel,
    required this.legalLandDescription,
    required this.surfaceLeaseDetails,
    required this.wellOrLeaseIdentifiers,
    required this.mineralAndRoyaltyRights,
    required this.description,
    required this.features,
    required this.icon,
    required this.accentColor,
  });

  final String id;
  final String mlsNumber;
  final String title;
  final String productType;
  final String transactionType;
  final String priceLabel;
  final String currency;
  final String locationLabel;
  final String fictionalAddress;
  final String brokerageName;
  final String sampleLicenseNumber;
  final String jurisdiction;
  final String propertyOffering;
  final String propertyInterest;
  final String landAreaLabel;
  final String buildingAreaLabel;
  final String zoningOrUse;
  final String financialHighlightLabel;
  final String financialHighlightValue;
  final String annualPropertyTaxLabel;
  final String legalLandDescription;
  final String surfaceLeaseDetails;
  final String wellOrLeaseIdentifiers;
  final String mineralAndRoyaltyRights;
  final String description;
  final List<String> features;
  final IconData icon;
  final Color accentColor;
}

const List<SampleMlsDemoListing> kSampleRealEstateMlsDemoListings =
    <SampleMlsDemoListing>[
  SampleMlsDemoListing(
    id: 'demo-mls-0001',
    mlsNumber: 'DEMO-MLS-0001',
    title: 'Nisku Industrial Pipe Yard, 14,400 sq ft Shop & Laydown',
    productType: 'Industrial Real Estate',
    transactionType: 'For Sale',
    priceLabel: r'$2,450,000 CAD',
    currency: 'CAD',
    locationLabel: 'Nisku / Leduc County, AB',
    fictionalAddress: '1400 Sample Industrial Way (Demo Address Only)',
    brokerageName: 'Sample Commercial Brokerage Inc. — Demo Only',
    sampleLicenseNumber: 'DEMO-AB-10001',
    jurisdiction: 'CA-AB (Alberta)',
    propertyOffering: 'Land and buildings',
    propertyInterest: 'Freehold / fee simple',
    landAreaLabel: '8.5 acres • 3.44 hectares',
    buildingAreaLabel: '14,400 sq ft (6 drive-through bays)',
    zoningOrUse: 'IM — Medium Industrial (Leduc County)',
    financialHighlightLabel: 'Net operating income (sample)',
    financialHighlightValue: r'$218,000 / year',
    annualPropertyTaxLabel: r'$34,200 / year',
    legalLandDescription:
        'Plan 0000000, Block 1, Lot 4 — SW 24-50-25-W4 (Sample)',
    surfaceLeaseDetails:
        'N/A — Fee simple industrial yard; heavy-haul compacted gravel base, '
        'pipe racks, and dual gated super-B approaches.',
    wellOrLeaseIdentifiers: 'None (Industrial Pipe Yard)',
    mineralAndRoyaltyRights:
        'Surface title only — commercial industrial parcel.',
    description:
        'Demonstration commercial/industrial oilfield pipe yard and shop '
        'listing showing Pipe Buyer\'s MLS-ready layout. Features 8.5 acres of '
        'fenced, compacted laydown yard with 3-phase 600V power, 10-ton crane '
        'rails, wash bay, and direct highway corridor access.',
    features: <String>[
      'Power',
      'Water',
      'Natural gas',
      'All-season road access',
      'Fenced / gated',
      'Buildings included',
      'Income producing',
    ],
    icon: Icons.warehouse_outlined,
    accentColor: Color(0xFF0F52BA),
  ),
  SampleMlsDemoListing(
    id: 'demo-mls-0002',
    mlsNumber: 'DEMO-MLS-0002',
    title: '160-Acre Quarter-Section Farmland, Home & Active Oil Leases',
    productType: 'Farm & Ranch Land',
    transactionType: 'For Sale',
    priceLabel: r'$1,680,000 CAD',
    currency: 'CAD',
    locationLabel: 'Red Deer County, AB',
    fictionalAddress: '38210 Sample Range Road 272 (Demo Address Only)',
    brokerageName: 'Sample Rural & Land Realty Ltd. — Demo Only',
    sampleLicenseNumber: 'DEMO-AB-20002',
    jurisdiction: 'CA-AB (Alberta)',
    propertyOffering: 'Land and buildings',
    propertyInterest: 'Freehold with active lease(s)',
    landAreaLabel: '160 acres • 64.75 hectares',
    buildingAreaLabel: '2,450 sq ft residence + 40×60 heated shop',
    zoningOrUse: 'AG — Agricultural District (Red Deer County)',
    financialHighlightLabel: 'Surface lease revenue (sample)',
    financialHighlightValue: r'$11,400 / year',
    annualPropertyTaxLabel: r'$4,850 / year',
    legalLandDescription: 'NW 14-38-27-W4 (Quarter-Section — Sample)',
    surfaceLeaseDetails:
        r'2 active oil & gas wellsite surface leases generating $11,400/yr '
        'combined annual surface rental income (sample terms, assignable on '
        'closing).',
    wellOrLeaseIdentifiers:
        'DEMO-UWI 100/06-14-038-27W4/00 • Sample Surface Lease SL-00042',
    mineralAndRoyaltyRights:
        'Surface title and active surface lease rentals included; subsurface '
        'Crown minerals excluded.',
    description:
        'Demonstration rural residential farmland listing with active oilfield '
        'surface lease income. Showcases Pipe Buyer\'s dedicated legal land '
        'description, surface lease rental breakdown, UWI/lease identifier, '
        'and mineral/royalty rights disclosure fields.',
    features: <String>[
      'Power',
      'Water',
      'Natural gas',
      'Sewer / septic',
      'All-season road access',
      'Buildings included',
      'Active lease(s)',
      'Income producing',
    ],
    icon: Icons.landscape_outlined,
    accentColor: Color(0xFF059669),
  ),
];

bool isSampleDemoMlsListing(Map<String, dynamic> details) =>
    details['isSampleDemo'] == true;
