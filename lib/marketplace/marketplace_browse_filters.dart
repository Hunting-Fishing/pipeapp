import 'package:flutter/material.dart';

import '../core/design/pipe_buyer_theme.dart';
import 'marketplace_pipe_bands.dart';

enum MarketplaceBrowseSort {
  newest,
  priceLowToHigh,
  priceHighToLow,
}

@immutable
class MarketplaceConditionTier {
  const MarketplaceConditionTier({
    required this.value,
    required this.label,
    required this.matchingLiterals,
  });

  final String value;
  final String label;
  final Set<String> matchingLiterals;

  bool matches(String? rawCondition) {
    final clean = (rawCondition ?? '').trim();
    if (clean.isEmpty) return false;
    final lower = clean.toLowerCase();
    if (value.toLowerCase() == lower || label.toLowerCase() == lower) {
      return true;
    }
    return matchingLiterals.any((item) => item.toLowerCase() == lower);
  }
}

@immutable
class MarketplaceCategoryFilterProfile {
  const MarketplaceCategoryFilterProfile({
    required this.category,
    required this.tableTitle,
    required this.tableSubtitle,
    required this.icon,
    required this.productTypes,
    required this.conditionTiers,
    this.supportsPipeSpecs = false,
    this.supportsPropertySpecs = false,
    this.featuredMakes = const <String>[],
    this.yearShortcuts = const <int>[],
    this.maxHoursShortcuts = const <int>[],
    this.inspectionToggleTitle,
    this.inspectionToggleSubtitle,
    this.transactionTypes = const <String>[
      'For Sale',
      'For Rent',
      'Request for Quote',
      'Wanted / Seeking',
    ],
  });

  final String? category;
  final String tableTitle;
  final String tableSubtitle;
  final IconData icon;
  final List<String> productTypes;
  final List<MarketplaceConditionTier> conditionTiers;
  final bool supportsPipeSpecs;
  final bool supportsPropertySpecs;
  final List<String> featuredMakes;
  final List<int> yearShortcuts;
  final List<int> maxHoursShortcuts;
  final String? inspectionToggleTitle;
  final String? inspectionToggleSubtitle;
  final List<String> transactionTypes;

  bool get supportsInspectionToggle =>
      inspectionToggleTitle != null && inspectionToggleTitle!.isNotEmpty;
}

const List<String> kQuickPipeFilterSizes = <String>[
  '2-3/8 in',
  '2-7/8 in',
  '3-1/2 in',
  '4-1/2 in',
  '5-1/2 in',
  '7 in',
  '8-5/8 in',
  '9-5/8 in',
  '13-3/8 in',
];

const List<(String, String)> kQuickPipeFilterGrades = <(String, String)>[
  ('J-55', 'J-55'),
  ('K-55', 'K-55'),
  ('L-80', 'L-80'),
  ('N-80', 'N-80'),
  ('P-110', 'P-110'),
  ('Drill Pipe (E-75–S-135)', '5DP'),
  ('Line Pipe (5L / X-Grade)', '5L'),
  ('Structural / Fence', 'Structural'),
];

const List<String> kPropertyOfferingFilterOptions = <String>[
  'Land only',
  'Land and buildings',
  'Rights or royalty interest',
  'Business only',
];

const List<double> kPropertyMinimumAcreShortcuts = <double>[
  1,
  5,
  10,
  40,
  160,
];

MarketplaceCategoryFilterProfile marketplaceFilterProfileFor(
  String? rawCategory,
) {
  final normalized = rawCategory == null || rawCategory.trim().isEmpty
      ? null
      : normalizeMarketplaceCategory(rawCategory);

  switch (normalized) {
    case 'Pipe & Tubing':
      return const MarketplaceCategoryFilterProfile(
        category: 'Pipe & Tubing',
        tableTitle: 'Pipe & Tubing Filter Table',
        tableSubtitle:
            'Filter tubulars by color band, pipe type, OD size, grade & EMI/MTR cert.',
        icon: Icons.horizontal_rule_rounded,
        productTypes: <String>[
          'Tubing',
          'Casing',
          'Drill Pipe',
          'Line Pipe',
          'OCTG',
          'Drill Stem',
          'Sucker Rod',
        ],
        conditionTiers: <MarketplaceConditionTier>[
          MarketplaceConditionTier(
            value: 'New / Surplus',
            label: 'New / Surplus',
            matchingLiterals: <String>{
              'New / never used',
              'New surplus',
              'New',
            },
          ),
          MarketplaceConditionTier(
            value: 'Used — Premium class',
            label: 'Premium Used',
            matchingLiterals: <String>{
              'Used — Premium class',
              'Like new',
              'Excellent',
            },
          ),
          MarketplaceConditionTier(
            value: 'Used — Class 2',
            label: 'Class 2 / Serviceable',
            matchingLiterals: <String>{
              'Used — Class 2',
              'Used — serviceable, class unknown',
              'Good',
            },
          ),
          MarketplaceConditionTier(
            value: 'Used — structural / farm use only',
            label: 'Structural / Farm',
            matchingLiterals: <String>{
              'Used — structural / farm use only',
              'Fair — wear or corrosion present',
              'Fair',
            },
          ),
          MarketplaceConditionTier(
            value: 'Reject / salvage / scrap',
            label: 'Reject / Scrap',
            matchingLiterals: <String>{
              'Poor — repair or sorting required',
              'Reject / salvage / scrap',
              'Salvage / scrap',
            },
          ),
        ],
        supportsPipeSpecs: true,
        inspectionToggleTitle: 'EMI / MTR / Yard Inspected Only',
        inspectionToggleSubtitle:
            'Show tubulars with EMI, UT, third-party report, MTR, or yard color-band inspection',
      );

    case 'Materials & Others':
      return const MarketplaceCategoryFilterProfile(
        category: 'Materials & Others',
        tableTitle: 'Materials & Others Filter Table',
        tableSubtitle:
            'Filter steel plate, fittings, flanges, culverts, rig mats & surplus stock.',
        icon: Icons.layers_outlined,
        productTypes: <String>[
          'Steel Plate',
          'Structural Steel',
          'Fittings',
          'Flanges',
          'Culverts',
          'Valves',
          'Pipe Nipples',
          'Rig Mat',
          'Surplus Materials',
        ],
        conditionTiers: <MarketplaceConditionTier>[
          MarketplaceConditionTier(
            value: 'New / Surplus',
            label: 'New / Surplus',
            matchingLiterals: <String>{
              'New',
              'New surplus',
              'New / never used',
              'Like new',
            },
          ),
          MarketplaceConditionTier(
            value: 'Good / Serviceable',
            label: 'Good / Serviceable',
            matchingLiterals: <String>{
              'Excellent',
              'Good',
              'Used — serviceable',
              'Used — serviceable, class unknown',
            },
          ),
          MarketplaceConditionTier(
            value: 'Fair / Weathered',
            label: 'Fair / Weathered',
            matchingLiterals: <String>{
              'Fair',
              'Fair — wear or corrosion present',
              'Used — structural / farm use only',
            },
          ),
          MarketplaceConditionTier(
            value: 'Salvage / Scrap',
            label: 'Salvage / Scrap',
            matchingLiterals: <String>{
              'Poor — repair required',
              'Poor — repair or sorting required',
              'Salvage / scrap',
              'Reject / salvage / scrap',
              'For parts / salvage',
            },
          ),
        ],
        inspectionToggleTitle: 'Mill Test Report (MTR) / Inspected Only',
        inspectionToggleSubtitle:
            'Only show material lots with MTR or documented third-party inspection',
      );

    case 'Heavy Equipment':
      return const MarketplaceCategoryFilterProfile(
        category: 'Heavy Equipment',
        tableTitle: 'Heavy Equipment Filter Table',
        tableSubtitle:
            'Filter machines by unit type, OEM make, model year, max hours & readiness.',
        icon: Icons.precision_manufacturing_outlined,
        productTypes: <String>[
          'Excavator',
          'Bulldozer',
          'Loader',
          'Backhoe',
          'Skid Steer',
          'Crane',
          'Telehandler',
          'Grader',
          'Compactor',
          'Forklift',
          'Drilling Rig',
        ],
        featuredMakes: <String>[
          'Caterpillar',
          'John Deere',
          'Komatsu',
          'Bobcat',
          'Case',
          'Volvo',
          'Hitachi',
          'Kubota',
        ],
        yearShortcuts: <int>[2015, 2018, 2020, 2022],
        maxHoursShortcuts: <int>[2500, 5000, 10000],
        conditionTiers: <MarketplaceConditionTier>[
          MarketplaceConditionTier(
            value: 'New / Like New',
            label: 'New / Like New',
            matchingLiterals: <String>{'New', 'New surplus', 'Like new'},
          ),
          MarketplaceConditionTier(
            value: 'Field-Ready / Good',
            label: 'Field-Ready / Good',
            matchingLiterals: <String>{'Excellent', 'Good'},
          ),
          MarketplaceConditionTier(
            value: 'Fair / Working',
            label: 'Fair / Working',
            matchingLiterals: <String>{'Fair', 'Poor — repair required'},
          ),
          MarketplaceConditionTier(
            value: 'Parts / Salvage',
            label: 'Parts / Salvage',
            matchingLiterals: <String>{
              'For parts / not operational',
              'Salvage / scrap',
            },
          ),
        ],
        inspectionToggleTitle: 'Third-Party Inspected Machines Only',
        inspectionToggleSubtitle:
            'Filter to equipment with documented mechanical or crane inspection',
      );

    case 'Oil & Gas Equipment':
      return const MarketplaceCategoryFilterProfile(
        category: 'Oil & Gas Equipment',
        tableTitle: 'Oil & Gas Equipment Filter Table',
        tableSubtitle:
            'Filter production, compression, pressure vessels & wellhead packages.',
        icon: Icons.oil_barrel_outlined,
        productTypes: <String>[
          'Wellhead',
          'Valves',
          'Manifold',
          'Separator',
          'Heater Treater',
          'Compressor',
          'Generator',
          'Pump',
          'Pressure Vessel',
          'Flare Stack',
        ],
        featuredMakes: <String>[
          'Ariel',
          'Cameron / SLB',
          'Caterpillar',
          'Waukesha',
          'Gardner Denver',
          'SPM / Weir',
        ],
        conditionTiers: <MarketplaceConditionTier>[
          MarketplaceConditionTier(
            value: 'New / Surplus',
            label: 'New / Surplus',
            matchingLiterals: <String>{'New', 'New surplus', 'Like new'},
          ),
          MarketplaceConditionTier(
            value: 'Service-Ready / Good',
            label: 'Service-Ready',
            matchingLiterals: <String>{'Excellent', 'Good'},
          ),
          MarketplaceConditionTier(
            value: 'Needs Recert / Fair',
            label: 'Needs Recert / Fair',
            matchingLiterals: <String>{'Fair', 'Poor — repair required'},
          ),
          MarketplaceConditionTier(
            value: 'Parts / Salvage',
            label: 'Parts / Salvage',
            matchingLiterals: <String>{
              'For parts / not operational',
              'Salvage / scrap',
            },
          ),
        ],
        inspectionToggleTitle: 'ABSA / Pressure / Third-Party Certified Only',
        inspectionToggleSubtitle:
            'Show process & pressure equipment with active inspection documentation',
      );

    case 'Farm & Ranch Products':
      return const MarketplaceCategoryFilterProfile(
        category: 'Farm & Ranch Products',
        tableTitle: 'Farm & Ranch Filter Table',
        tableSubtitle:
            'Filter livestock panels, fencing, gates, feeders & custom pipe fabrication.',
        icon: Icons.fence_outlined,
        productTypes: <String>[
          'Cattle Panel',
          'Buffalo / Bison Panel',
          'Windbreak Panel',
          'Fence Post',
          'Continuous Fence',
          'Corral Panel',
          'Farm Gate',
          'Cattle Feeder',
          'Bale Feeder',
          'Livestock Shelter',
          'Custom Pipe Fabrication',
        ],
        conditionTiers: <MarketplaceConditionTier>[
          MarketplaceConditionTier(
            value: 'New / Newly Fabricated',
            label: 'New / Fabricated',
            matchingLiterals: <String>{'New', 'New surplus', 'Like new'},
          ),
          MarketplaceConditionTier(
            value: 'Good / Field-Ready',
            label: 'Good / Ready',
            matchingLiterals: <String>{'Excellent', 'Good'},
          ),
          MarketplaceConditionTier(
            value: 'Fair / Used',
            label: 'Fair / Used',
            matchingLiterals: <String>{'Fair', 'Poor — repair required'},
          ),
          MarketplaceConditionTier(
            value: 'Repair / Scrap',
            label: 'Repair / Scrap',
            matchingLiterals: <String>{
              'For parts / not operational',
              'Salvage / scrap',
            },
          ),
        ],
      );

    case 'Tanks & Containers':
      return const MarketplaceCategoryFilterProfile(
        category: 'Tanks & Containers',
        tableTitle: 'Tanks & Containers Filter Table',
        tableSubtitle:
            'Filter storage tanks by vessel type, cleaning status & leak-test readiness.',
        icon: Icons.propane_tank_outlined,
        productTypes: <String>[
          'Frac Tank',
          'Fuel Tank',
          'Water Tank',
          'Chemical Tank',
          'IBC Tote',
          'Propane Tank',
          'Vault Tank',
          'Tank Skid',
        ],
        conditionTiers: <MarketplaceConditionTier>[
          MarketplaceConditionTier(
            value: 'New / Like New',
            label: 'New / Like New',
            matchingLiterals: <String>{'New', 'Like new', 'New surplus'},
          ),
          MarketplaceConditionTier(
            value: 'Used — cleaned and inspected',
            label: 'Cleaned & Inspected',
            matchingLiterals: <String>{'Used — cleaned and inspected'},
          ),
          MarketplaceConditionTier(
            value: 'Used — leak tested',
            label: 'Leak Tested / Serviceable',
            matchingLiterals: <String>{
              'Used — leak tested',
              'Used — serviceable',
              'Good',
              'Excellent',
            },
          ),
          MarketplaceConditionTier(
            value: 'Needs Repair / Salvage',
            label: 'Repair / Salvage',
            matchingLiterals: <String>{
              'Fair — repairs recommended',
              'Poor — repair required',
              'For parts / salvage',
              'Fair',
            },
          ),
        ],
        inspectionToggleTitle: 'Inspected / Certificated Tanks Only',
        inspectionToggleSubtitle:
            'Only show tanks with completed third-party or tank-cleaning inspection',
      );

    case 'Transport & Hauling':
      return const MarketplaceCategoryFilterProfile(
        category: 'Transport & Hauling',
        tableTitle: 'Transport & Hauling Filter Table',
        tableSubtitle:
            'Filter trucks & trailers by configuration, OEM make, year & operating hours.',
        icon: Icons.local_shipping_outlined,
        productTypes: <String>[
          'Semi Truck',
          'Winch Truck',
          'Vacuum Truck',
          'Water Truck',
          'Roll Off Truck',
          'Flatbed Trailer',
          'Lowboy Trailer',
          'Step Deck',
          'Drop Deck',
        ],
        featuredMakes: <String>[
          'Kenworth',
          'Peterbilt',
          'Western Star',
          'Mack',
          'Freightliner',
          'Trail King',
          'Fontaine',
        ],
        yearShortcuts: <int>[2015, 2018, 2020, 2022],
        maxHoursShortcuts: <int>[2500, 5000, 10000],
        conditionTiers: <MarketplaceConditionTier>[
          MarketplaceConditionTier(
            value: 'New / Like New',
            label: 'New / Like New',
            matchingLiterals: <String>{'New', 'New surplus', 'Like new'},
          ),
          MarketplaceConditionTier(
            value: 'Road-Ready / Good',
            label: 'Road-Ready / Good',
            matchingLiterals: <String>{'Excellent', 'Good'},
          ),
          MarketplaceConditionTier(
            value: 'Fair / Working',
            label: 'Fair / Working',
            matchingLiterals: <String>{'Fair', 'Poor — repair required'},
          ),
          MarketplaceConditionTier(
            value: 'Parts / Salvage',
            label: 'Parts / Salvage',
            matchingLiterals: <String>{
              'For parts / not operational',
              'Salvage / scrap',
            },
          ),
        ],
        inspectionToggleTitle: 'CVIP / Safety Inspected Units Only',
        inspectionToggleSubtitle:
            'Show trucks & trailers with active commercial inspection status',
      );

    case 'Portable Buildings':
      return const MarketplaceCategoryFilterProfile(
        category: 'Portable Buildings',
        tableTitle: 'Portable Buildings Filter Table',
        tableSubtitle:
            'Filter site offices, crew shacks, washcars & modular units.',
        icon: Icons.cabin_outlined,
        productTypes: <String>[
          'Portable Office',
          'Crew Shack',
          'Lunchroom',
          'Bathroom Unit',
          'Storage Unit',
          'Guard Shack',
          'Modular Building',
          'Container Office',
        ],
        conditionTiers: <MarketplaceConditionTier>[
          MarketplaceConditionTier(
            value: 'New / Like New',
            label: 'New / Like New',
            matchingLiterals: <String>{'New', 'New surplus', 'Like new'},
          ),
          MarketplaceConditionTier(
            value: 'Site-Ready / Good',
            label: 'Site-Ready / Good',
            matchingLiterals: <String>{'Excellent', 'Good'},
          ),
          MarketplaceConditionTier(
            value: 'Fair / Needs Refurb',
            label: 'Fair / Needs Refurb',
            matchingLiterals: <String>{'Fair', 'Poor — repair required'},
          ),
          MarketplaceConditionTier(
            value: 'As-Is / Salvage',
            label: 'As-Is / Salvage',
            matchingLiterals: <String>{
              'For parts / not operational',
              'Salvage / scrap',
            },
          ),
        ],
      );

    case 'Site Support':
      return const MarketplaceCategoryFilterProfile(
        category: 'Site Support',
        tableTitle: 'Site Support Filter Table',
        tableSubtitle:
            'Filter light towers, generators, welders, lifts & job-site support gear.',
        icon: Icons.construction_outlined,
        productTypes: <String>[
          'Light Tower',
          'Generator',
          'Air Compressor',
          'Welding Machine',
          'Scissor Lift',
          'Boom Lift',
          'Tool Room',
          'Material Cage',
          'Spill Kit',
        ],
        featuredMakes: <String>[
          'Genie / JLG',
          'Caterpillar',
          'Atlas Copco',
          'Miller / Lincoln',
          'Generac / Magnum',
        ],
        maxHoursShortcuts: <int>[1500, 3000, 6000],
        conditionTiers: <MarketplaceConditionTier>[
          MarketplaceConditionTier(
            value: 'New / Like New',
            label: 'New / Like New',
            matchingLiterals: <String>{'New', 'New surplus', 'Like new'},
          ),
          MarketplaceConditionTier(
            value: 'Field-Ready / Good',
            label: 'Field-Ready / Good',
            matchingLiterals: <String>{'Excellent', 'Good'},
          ),
          MarketplaceConditionTier(
            value: 'Fair / Service Needed',
            label: 'Fair / Service Needed',
            matchingLiterals: <String>{'Fair', 'Poor — repair required'},
          ),
          MarketplaceConditionTier(
            value: 'Parts / Salvage',
            label: 'Parts / Salvage',
            matchingLiterals: <String>{
              'For parts / not operational',
              'Salvage / scrap',
            },
          ),
        ],
      );

    case 'Oilfield & Drilling':
      return const MarketplaceCategoryFilterProfile(
        category: 'Oilfield & Drilling',
        tableTitle: 'Oilfield & Drilling Filter Table',
        tableSubtitle:
            'Filter drilling rigs, mud pumps, BOPs, solids control & downhole tools.',
        icon: Icons.factory_outlined,
        productTypes: <String>[
          'Drill Rig',
          'Derrick',
          'Mud Pump',
          'BOP',
          'Shale Shaker',
          'Cementing Unit',
          'Mud Tank',
          'Kelly Bar',
          'Drill Bit',
          'Fishing Tools',
        ],
        featuredMakes: <String>[
          'National / NOV',
          'Gardner Denver',
          'SPM / Weir',
          'Cameron / SLB',
          'Caterpillar',
        ],
        conditionTiers: <MarketplaceConditionTier>[
          MarketplaceConditionTier(
            value: 'New / Surplus',
            label: 'New / Surplus',
            matchingLiterals: <String>{'New', 'New surplus', 'Like new'},
          ),
          MarketplaceConditionTier(
            value: 'Rig-Ready / Good',
            label: 'Rig-Ready / Good',
            matchingLiterals: <String>{'Excellent', 'Good'},
          ),
          MarketplaceConditionTier(
            value: 'Needs Recert / Rebuild',
            label: 'Needs Recert / Rebuild',
            matchingLiterals: <String>{'Fair', 'Poor — repair required'},
          ),
          MarketplaceConditionTier(
            value: 'Parts / Salvage',
            label: 'Parts / Salvage',
            matchingLiterals: <String>{
              'For parts / not operational',
              'Salvage / scrap',
            },
          ),
        ],
        inspectionToggleTitle: 'API / NDT / Third-Party Certified Only',
        inspectionToggleSubtitle:
            'Show drilling & pressure-control assets with inspection certification',
      );

    case 'Site & Property':
      return const MarketplaceCategoryFilterProfile(
        category: 'Site & Property',
        tableTitle: 'Site & Property Filter Table',
        tableSubtitle:
            'Filter yards, industrial real estate, land, leases & mineral/surface rights.',
        icon: Icons.location_city_outlined,
        productTypes: <String>[
          'Storage Yard',
          'Fenced Yard',
          'Industrial Real Estate',
          'Commercial Property',
          'Real Estate & Property',
          'Lots & Vacant Land',
          'Farm & Ranch Land',
          'Business for Sale',
          'Lease Land',
          'Oil & Gas Lease',
          'Surface Rights',
          'Mineral Rights',
          'Well Site',
          'Battery Site',
          'Pipeline',
        ],
        supportsPropertySpecs: true,
        conditionTiers: <MarketplaceConditionTier>[
          MarketplaceConditionTier(
            value: 'Ready for use',
            label: 'Ready for Use',
            matchingLiterals: <String>{'Ready for use'},
          ),
          MarketplaceConditionTier(
            value: 'Developed / serviced',
            label: 'Developed / Serviced',
            matchingLiterals: <String>{'Developed / serviced'},
          ),
          MarketplaceConditionTier(
            value: 'Partially developed',
            label: 'Partially Developed',
            matchingLiterals: <String>{'Partially developed'},
          ),
          MarketplaceConditionTier(
            value: 'Vacant / undeveloped',
            label: 'Vacant Land',
            matchingLiterals: <String>{
              'Vacant / undeveloped',
              'Repairs or remediation required',
            },
          ),
        ],
      );

    default:
      return const MarketplaceCategoryFilterProfile(
        category: null,
        tableTitle: 'All Categories — Quick Filter',
        tableSubtitle:
            'Pick a category in Browse to unlock its dedicated equipment, pipe, tank, or property filter table.',
        icon: Icons.grid_view_rounded,
        productTypes: <String>[],
        conditionTiers: <MarketplaceConditionTier>[
          MarketplaceConditionTier(
            value: 'New / Surplus',
            label: 'New / Surplus',
            matchingLiterals: <String>{
              'New',
              'New surplus',
              'New / never used',
              'Like new',
            },
          ),
          MarketplaceConditionTier(
            value: 'Good / Ready',
            label: 'Good / Ready',
            matchingLiterals: <String>{
              'Excellent',
              'Good',
              'Used — Premium class',
              'Used — Class 2',
              'Used — serviceable, class unknown',
              'Used — cleaned and inspected',
              'Used — leak tested',
              'Used — serviceable',
              'Ready for use',
              'Developed / serviced',
            },
          ),
          MarketplaceConditionTier(
            value: 'Fair / Structural',
            label: 'Fair / Structural',
            matchingLiterals: <String>{
              'Fair',
              'Fair — wear or corrosion present',
              'Fair — repairs recommended',
              'Used — structural / farm use only',
              'Partially developed',
            },
          ),
          MarketplaceConditionTier(
            value: 'Repair / Salvage',
            label: 'Repair / Salvage',
            matchingLiterals: <String>{
              'Poor — repair required',
              'Poor — repair or sorting required',
              'For parts / not operational',
              'For parts / salvage',
              'Salvage / scrap',
              'Reject / salvage / scrap',
              'Repairs or remediation required',
            },
          ),
        ],
      );
  }
}

bool matchesCategoryConditionFilter({
  required String? listingCondition,
  required String? filterCondition,
  required String? activeCategory,
}) {
  if (filterCondition == null || filterCondition.trim().isEmpty) return true;
  final cleanListing = (listingCondition ?? '').trim();
  if (cleanListing.isEmpty) return false;
  if (cleanListing.toLowerCase() == filterCondition.trim().toLowerCase()) {
    return true;
  }
  final profile = marketplaceFilterProfileFor(activeCategory);
  for (final tier in profile.conditionTiers) {
    if (tier.value.toLowerCase() == filterCondition.trim().toLowerCase() ||
        tier.label.toLowerCase() == filterCondition.trim().toLowerCase()) {
      return tier.matches(cleanListing);
    }
  }
  return false;
}

class MarketplaceBrowseFilters {
  const MarketplaceBrowseFilters({
    this.transactionType,
    this.productType,
    this.condition,
    this.pipeBand,
    this.pipeSize,
    this.pipeGrade,
    this.equipmentMake,
    this.minimumYear,
    this.maximumHours,
    this.propertyOffering,
    this.minimumAcres,
    this.inspectedOnly = false,
    this.minimumPrice,
    this.maximumPrice,
    this.sort = MarketplaceBrowseSort.newest,
  });

  final String? transactionType;
  final String? productType;
  final String? condition;
  final String? pipeBand;
  final String? pipeSize;
  final String? pipeGrade;
  final String? equipmentMake;
  final int? minimumYear;
  final int? maximumHours;
  final String? propertyOffering;
  final double? minimumAcres;
  final bool inspectedOnly;
  final double? minimumPrice;
  final double? maximumPrice;
  final MarketplaceBrowseSort sort;

  bool get hasPriceRange => minimumPrice != null || maximumPrice != null;

  MarketplaceBrowseSort get effectiveSort =>
      hasPriceRange && sort == MarketplaceBrowseSort.newest
          ? MarketplaceBrowseSort.priceLowToHigh
          : sort;

  int get activeCount => <bool>[
        transactionType != null,
        productType != null,
        condition != null,
        pipeBand != null,
        pipeSize != null,
        pipeGrade != null,
        equipmentMake != null,
        minimumYear != null,
        maximumHours != null,
        propertyOffering != null,
        minimumAcres != null,
        inspectedOnly,
        minimumPrice != null,
        maximumPrice != null,
        sort != MarketplaceBrowseSort.newest,
      ].where((active) => active).length;

  String? get validationMessage {
    if (minimumPrice != null && minimumPrice! < 0) {
      return 'Minimum price cannot be negative.';
    }
    if (maximumPrice != null && maximumPrice! < 0) {
      return 'Maximum price cannot be negative.';
    }
    if (minimumPrice != null &&
        maximumPrice != null &&
        minimumPrice! > maximumPrice!) {
      return 'Minimum price cannot be greater than maximum price.';
    }
    return null;
  }

  /// Drops category-exclusive filters that do not belong to [nextCategory] so
  /// switching Browse categories never leaves hidden filters active.
  MarketplaceBrowseFilters sanitizeForCategory(String? nextCategory) {
    final profile = marketplaceFilterProfileFor(nextCategory);
    final validType = productType != null &&
        profile.productTypes.any(
          (item) => item.toLowerCase() == productType!.toLowerCase(),
        );
    final validCondition = condition != null &&
        profile.conditionTiers.any(
          (tier) =>
              tier.value.toLowerCase() == condition!.toLowerCase() ||
              tier.label.toLowerCase() == condition!.toLowerCase() ||
              tier.matches(condition),
        );
    return MarketplaceBrowseFilters(
      transactionType: transactionType,
      productType: validType ? productType : null,
      condition: validCondition ? condition : null,
      pipeBand: profile.supportsPipeSpecs ? pipeBand : null,
      pipeSize: profile.supportsPipeSpecs ? pipeSize : null,
      pipeGrade: profile.supportsPipeSpecs ? pipeGrade : null,
      equipmentMake: profile.featuredMakes.isNotEmpty ? equipmentMake : null,
      minimumYear: profile.yearShortcuts.isNotEmpty ? minimumYear : null,
      maximumHours: profile.maxHoursShortcuts.isNotEmpty ? maximumHours : null,
      propertyOffering: profile.supportsPropertySpecs ? propertyOffering : null,
      minimumAcres: profile.supportsPropertySpecs ? minimumAcres : null,
      inspectedOnly: profile.supportsInspectionToggle ? inspectedOnly : false,
      minimumPrice: minimumPrice,
      maximumPrice: maximumPrice,
      sort: sort,
    );
  }

  MarketplaceBrowseFilters copyWith({
    String? transactionType,
    bool clearTransactionType = false,
    String? productType,
    bool clearProductType = false,
    String? condition,
    bool clearCondition = false,
    String? pipeBand,
    bool clearPipeBand = false,
    String? pipeSize,
    bool clearPipeSize = false,
    String? pipeGrade,
    bool clearPipeGrade = false,
    String? equipmentMake,
    bool clearEquipmentMake = false,
    int? minimumYear,
    bool clearMinimumYear = false,
    int? maximumHours,
    bool clearMaximumHours = false,
    String? propertyOffering,
    bool clearPropertyOffering = false,
    double? minimumAcres,
    bool clearMinimumAcres = false,
    bool? inspectedOnly,
    double? minimumPrice,
    bool clearMinimumPrice = false,
    double? maximumPrice,
    bool clearMaximumPrice = false,
    MarketplaceBrowseSort? sort,
  }) =>
      MarketplaceBrowseFilters(
        transactionType: clearTransactionType
            ? null
            : transactionType ?? this.transactionType,
        productType:
            clearProductType ? null : productType ?? this.productType,
        condition: clearCondition ? null : condition ?? this.condition,
        pipeBand: clearPipeBand ? null : pipeBand ?? this.pipeBand,
        pipeSize: clearPipeSize ? null : pipeSize ?? this.pipeSize,
        pipeGrade: clearPipeGrade ? null : pipeGrade ?? this.pipeGrade,
        equipmentMake:
            clearEquipmentMake ? null : equipmentMake ?? this.equipmentMake,
        minimumYear:
            clearMinimumYear ? null : minimumYear ?? this.minimumYear,
        maximumHours:
            clearMaximumHours ? null : maximumHours ?? this.maximumHours,
        propertyOffering: clearPropertyOffering
            ? null
            : propertyOffering ?? this.propertyOffering,
        minimumAcres:
            clearMinimumAcres ? null : minimumAcres ?? this.minimumAcres,
        inspectedOnly: inspectedOnly ?? this.inspectedOnly,
        minimumPrice:
            clearMinimumPrice ? null : minimumPrice ?? this.minimumPrice,
        maximumPrice:
            clearMaximumPrice ? null : maximumPrice ?? this.maximumPrice,
        sort: sort ?? this.sort,
      );
}

String marketplaceBrowseSortLabel(MarketplaceBrowseSort value) =>
    switch (value) {
      MarketplaceBrowseSort.newest => 'Newest first',
      MarketplaceBrowseSort.priceLowToHigh => 'Price: low to high',
      MarketplaceBrowseSort.priceHighToLow => 'Price: high to low',
    };

bool matchesPipeGradeToken(String? rawGrade, String? filterToken) {
  if (filterToken == null || filterToken.trim().isEmpty) return true;
  final lower = (rawGrade ?? '').trim().toLowerCase();
  if (lower.isEmpty) return false;
  final token = filterToken.trim().toLowerCase();
  if (token == '5dp') {
    return lower.contains('5dp') ||
        lower.contains('e-75') ||
        lower.contains('x-95') ||
        lower.contains('g-105') ||
        lower.contains('s-135');
  }
  if (token == '5l') {
    return lower.contains('5l') ||
        lower.contains('x42') ||
        lower.contains('x52') ||
        lower.contains('x60') ||
        lower.contains('x65') ||
        lower.contains('x70');
  }
  return lower.contains(token);
}

/// Structured, category-tailored filter table displayed in the Browse Filters
/// sheet so every category exposes only its own relevant parameters and concise
/// condition tiers.
class MarketplaceCategoryFilterTable extends StatelessWidget {
  const MarketplaceCategoryFilterTable({
    super.key,
    required this.activeCategory,
    required this.availableCategories,
    required this.draft,
    required this.minimumController,
    required this.maximumController,
    required this.onDraftChanged,
    this.onSwitchCategory,
    this.allPipeSizes = kQuickPipeFilterSizes,
  });

  final String? activeCategory;
  final List<String> availableCategories;
  final MarketplaceBrowseFilters draft;
  final TextEditingController minimumController;
  final TextEditingController maximumController;
  final ValueChanged<MarketplaceBrowseFilters> onDraftChanged;
  final ValueChanged<String?>? onSwitchCategory;
  final List<String> allPipeSizes;

  @override
  Widget build(BuildContext context) {
    final profile = marketplaceFilterProfileFor(activeCategory);
    final primaryFiveBands = <PipeBandFamily>[
      PipeBandFamily.white,
      PipeBandFamily.yellow,
      PipeBandFamily.blue,
      PipeBandFamily.green,
      PipeBandFamily.red,
    ]
        .map(
          (f) => kPipeBandFilterOptions.firstWhere((opt) => opt.family == f),
        )
        .toList(growable: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Category Table Header Card
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF0A2136),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0xFFC74A00),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(profile.icon, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.tableTitle,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      profile.tableSubtitle,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 11.5,
                        height: 1.32,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (onSwitchCategory != null && availableCategories.isNotEmpty) ...[
          const SizedBox(height: 10),
          _FilterTableRowCard(
            label: 'BROWSE CATEGORY TABLE',
            trailing: activeCategory != null
                ? TextButton(
                    onPressed: () => onSwitchCategory!(null),
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                    ),
                    child: const Text(
                      'All categories',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  )
                : null,
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final cat in availableCategories)
                  _FilterPill(
                    label: cat,
                    selected: activeCategory == cat,
                    onTap: () => onSwitchCategory!(
                      activeCategory == cat ? null : cat,
                    ),
                  ),
              ],
            ),
          ),
        ],

        // Row 1: Category-specific Item / Sub-Type
        if (profile.productTypes.isNotEmpty) ...[
          const SizedBox(height: 10),
          _FilterTableRowCard(
            label: profile.supportsPipeSpecs
                ? 'TUBULAR / PIPE TYPE'
                : profile.supportsPropertySpecs
                    ? 'PROPERTY / SITE TYPE'
                    : 'ITEM / UNIT TYPE',
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _FilterPill(
                  label: 'All types',
                  selected: draft.productType == null,
                  onTap: () => onDraftChanged(
                    draft.copyWith(clearProductType: true),
                  ),
                ),
                for (final type in profile.productTypes)
                  _FilterPill(
                    label: type,
                    selected: draft.productType == type,
                    onTap: () => onDraftChanged(
                      draft.productType == type
                          ? draft.copyWith(clearProductType: true)
                          : draft.copyWith(productType: type),
                    ),
                  ),
              ],
            ),
          ),
        ],

        // Row 2A: Pipe & Tubing Exclusive Specs (Color Bands, OD, Steel Grade)
        if (profile.supportsPipeSpecs) ...[
          const SizedBox(height: 10),
          _FilterTableRowCard(
            label: 'PIPE INSPECTION COLOR BAND',
            trailing: TextButton.icon(
              onPressed: () => showPipeBandReferenceSheet(context),
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 6),
              ),
              icon: const Icon(Icons.help_outline_rounded, size: 14),
              label: const Text(
                'Color Key',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
              ),
            ),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _FilterPill(
                  label: 'All bands',
                  selected: draft.pipeBand == null,
                  onTap: () => onDraftChanged(
                    draft.copyWith(clearPipeBand: true),
                  ),
                ),
                for (final band in primaryFiveBands)
                  _PipeBandTableSwatchPill(
                    preset: band,
                    selected: draft.pipeBand != null &&
                        matchesPipeBandFilter(
                          listingPipeBand: band.storageValue,
                          filterPipeBand: draft.pipeBand,
                        ),
                    onTap: () {
                      final isSelected = draft.pipeBand != null &&
                          matchesPipeBandFilter(
                            listingPipeBand: band.storageValue,
                            filterPipeBand: draft.pipeBand,
                          );
                      onDraftChanged(
                        isSelected
                            ? draft.copyWith(clearPipeBand: true)
                            : draft.copyWith(pipeBand: band.storageValue),
                      );
                    },
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          _FilterTableRowCard(
            label: 'NOMINAL SIZE / OD',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _FilterPill(
                      label: 'All sizes',
                      selected: draft.pipeSize == null,
                      onTap: () => onDraftChanged(
                        draft.copyWith(clearPipeSize: true),
                      ),
                    ),
                    for (final od in kQuickPipeFilterSizes)
                      _FilterPill(
                        label: od,
                        selected: draft.pipeSize == od,
                        onTap: () => onDraftChanged(
                          draft.pipeSize == od
                              ? draft.copyWith(clearPipeSize: true)
                              : draft.copyWith(pipeSize: od),
                        ),
                      ),
                  ],
                ),
                if (allPipeSizes.length > kQuickPipeFilterSizes.length) ...[
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: allPipeSizes.contains(draft.pipeSize)
                        ? draft.pipeSize!
                        : '__all__',
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Or choose exact OD / nominal size',
                      isDense: true,
                      prefixIcon: Icon(Icons.straighten_outlined, size: 18),
                    ),
                    items: [
                      const DropdownMenuItem(
                        value: '__all__',
                        child: Text('Any pipe size'),
                      ),
                      ...allPipeSizes.map(
                        (s) => DropdownMenuItem(value: s, child: Text(s)),
                      ),
                    ],
                    onChanged: (val) => onDraftChanged(
                      val == null || val == '__all__'
                          ? draft.copyWith(clearPipeSize: true)
                          : draft.copyWith(pipeSize: val),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 10),
          _FilterTableRowCard(
            label: 'STEEL GRADE (API 5CT / 5DP / 5L)',
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _FilterPill(
                  label: 'All grades',
                  selected: draft.pipeGrade == null,
                  onTap: () => onDraftChanged(
                    draft.copyWith(clearPipeGrade: true),
                  ),
                ),
                for (final (label, token) in kQuickPipeFilterGrades)
                  _FilterPill(
                    label: label,
                    selected: draft.pipeGrade == token,
                    onTap: () => onDraftChanged(
                      draft.pipeGrade == token
                          ? draft.copyWith(clearPipeGrade: true)
                          : draft.copyWith(pipeGrade: token),
                    ),
                  ),
              ],
            ),
          ),
        ],

        // Row 2B: Equipment Make / Year / Max Hours (Motorized & Process Categories)
        if (profile.featuredMakes.isNotEmpty) ...[
          const SizedBox(height: 10),
          _FilterTableRowCard(
            label: 'MANUFACTURER / MAKE',
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _FilterPill(
                  label: 'All makes',
                  selected: draft.equipmentMake == null,
                  onTap: () => onDraftChanged(
                    draft.copyWith(clearEquipmentMake: true),
                  ),
                ),
                for (final make in profile.featuredMakes)
                  _FilterPill(
                    label: make,
                    selected: draft.equipmentMake == make,
                    onTap: () => onDraftChanged(
                      draft.equipmentMake == make
                          ? draft.copyWith(clearEquipmentMake: true)
                          : draft.copyWith(equipmentMake: make),
                    ),
                  ),
              ],
            ),
          ),
        ],
        if (profile.yearShortcuts.isNotEmpty ||
            profile.maxHoursShortcuts.isNotEmpty) ...[
          const SizedBox(height: 10),
          _FilterTableRowCard(
            label: profile.yearShortcuts.isNotEmpty
                ? 'MODEL YEAR & MAX MACHINE HOURS'
                : 'MAXIMUM RUNTIME HOURS',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (profile.yearShortcuts.isNotEmpty) ...[
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _FilterPill(
                        label: 'Any year',
                        selected: draft.minimumYear == null,
                        onTap: () => onDraftChanged(
                          draft.copyWith(clearMinimumYear: true),
                        ),
                      ),
                      for (final yr in profile.yearShortcuts)
                        _FilterPill(
                          label: '$yr & newer',
                          selected: draft.minimumYear == yr,
                          onTap: () => onDraftChanged(
                            draft.minimumYear == yr
                                ? draft.copyWith(clearMinimumYear: true)
                                : draft.copyWith(minimumYear: yr),
                          ),
                        ),
                    ],
                  ),
                ],
                if (profile.yearShortcuts.isNotEmpty &&
                    profile.maxHoursShortcuts.isNotEmpty)
                  const SizedBox(height: 8),
                if (profile.maxHoursShortcuts.isNotEmpty)
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _FilterPill(
                        label: 'Any hours',
                        selected: draft.maximumHours == null,
                        onTap: () => onDraftChanged(
                          draft.copyWith(clearMaximumHours: true),
                        ),
                      ),
                      for (final hrs in profile.maxHoursShortcuts)
                        _FilterPill(
                          label: '≤ ${_formatNumber(hrs)} hrs',
                          selected: draft.maximumHours == hrs,
                          onTap: () => onDraftChanged(
                            draft.maximumHours == hrs
                                ? draft.copyWith(clearMaximumHours: true)
                                : draft.copyWith(maximumHours: hrs),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ],

        // Row 2C: Site & Property Exclusive Specs (Offering & Min Acres)
        if (profile.supportsPropertySpecs) ...[
          const SizedBox(height: 10),
          _FilterTableRowCard(
            label: 'OFFERING & LAND SIZE',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _FilterPill(
                      label: 'All offerings',
                      selected: draft.propertyOffering == null,
                      onTap: () => onDraftChanged(
                        draft.copyWith(clearPropertyOffering: true),
                      ),
                    ),
                    for (final offering in kPropertyOfferingFilterOptions)
                      _FilterPill(
                        label: offering,
                        selected: draft.propertyOffering == offering,
                        onTap: () => onDraftChanged(
                          draft.propertyOffering == offering
                              ? draft.copyWith(clearPropertyOffering: true)
                              : draft.copyWith(propertyOffering: offering),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _FilterPill(
                      label: 'Any acreage',
                      selected: draft.minimumAcres == null,
                      onTap: () => onDraftChanged(
                        draft.copyWith(clearMinimumAcres: true),
                      ),
                    ),
                    for (final ac in kPropertyMinimumAcreShortcuts)
                      _FilterPill(
                        label: '${ac.toInt()}+ acres',
                        selected: draft.minimumAcres == ac,
                        onTap: () => onDraftChanged(
                          draft.minimumAcres == ac
                              ? draft.copyWith(clearMinimumAcres: true)
                              : draft.copyWith(minimumAcres: ac),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],

        // Row 3: Concise Category-Scoped Condition Tiers (4-5 crisp pills!)
        const SizedBox(height: 10),
        _FilterTableRowCard(
          label: profile.supportsPropertySpecs
              ? 'SITE READINESS'
              : 'CONDITION / GRADE',
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _FilterPill(
                label: 'All conditions',
                selected: draft.condition == null,
                onTap: () => onDraftChanged(
                  draft.copyWith(clearCondition: true),
                ),
              ),
              for (final tier in profile.conditionTiers)
                _FilterPill(
                  label: tier.label,
                  selected: draft.condition != null &&
                      (draft.condition!.toLowerCase() ==
                              tier.value.toLowerCase() ||
                          draft.condition!.toLowerCase() ==
                              tier.label.toLowerCase() ||
                          tier.matches(draft.condition)),
                  onTap: () {
                    final alreadySelected = draft.condition != null &&
                        (draft.condition!.toLowerCase() ==
                                tier.value.toLowerCase() ||
                            draft.condition!.toLowerCase() ==
                                tier.label.toLowerCase());
                    onDraftChanged(
                      alreadySelected
                          ? draft.copyWith(clearCondition: true)
                          : draft.copyWith(condition: tier.value),
                    );
                  },
                ),
            ],
          ),
        ),

        // Row 4: Category-Specific Inspection / Certification Toggle
        if (profile.supportsInspectionToggle) ...[
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: draft.inspectedOnly
                  ? const Color(0xFFECFDF5)
                  : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: draft.inspectedOnly
                    ? const Color(0xFF059669)
                    : const Color(0xFFDCE5EF),
                width: draft.inspectedOnly ? 1.5 : 1,
              ),
            ),
            child: SwitchListTile.adaptive(
              dense: true,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
              activeTrackColor: const Color(0xFF059669),
              value: draft.inspectedOnly,
              title: Text(
                profile.inspectionToggleTitle!,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w900,
                  color: PipeBuyerColors.ink,
                ),
              ),
              subtitle: profile.inspectionToggleSubtitle == null
                  ? null
                  : Text(
                      profile.inspectionToggleSubtitle!,
                      style: const TextStyle(fontSize: 11),
                    ),
              onChanged: (checked) => onDraftChanged(
                draft.copyWith(inspectedOnly: checked),
              ),
            ),
          ),
        ],

        // Row 5: Listing Type & Price / Sort Table Row
        const SizedBox(height: 10),
        _FilterTableRowCard(
          label: 'LISTING TYPE, PRICE & SORT',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _FilterPill(
                    label: 'All types',
                    selected: draft.transactionType == null,
                    onTap: () => onDraftChanged(
                      draft.copyWith(clearTransactionType: true),
                    ),
                  ),
                  for (final tx in profile.transactionTypes)
                    _FilterPill(
                      label: tx == 'Request for Quote'
                          ? 'RFQ'
                          : tx == 'Wanted / Seeking'
                              ? 'Wanted'
                              : tx,
                      selected: draft.transactionType == tx,
                      onTap: () => onDraftChanged(
                        draft.transactionType == tx
                            ? draft.copyWith(clearTransactionType: true)
                            : draft.copyWith(transactionType: tx),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: minimumController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Min price',
                        isDense: true,
                        prefixText: r'$ ',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: maximumController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Max price',
                        isDense: true,
                        prefixText: r'$ ',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final sort in MarketplaceBrowseSort.values)
                    _FilterPill(
                      label: marketplaceBrowseSortLabel(sort),
                      selected: draft.sort == sort,
                      onTap: () => onDraftChanged(draft.copyWith(sort: sort)),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  static String _formatNumber(int value) {
    final raw = '$value';
    if (raw.length <= 3) return raw;
    return '${raw.substring(0, raw.length - 3)},${raw.substring(raw.length - 3)}';
  }
}

class _FilterTableRowCard extends StatelessWidget {
  const _FilterTableRowCard({
    required this.label,
    required this.child,
    this.trailing,
  });

  final String label;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(11, 9, 11, 11),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFDCE5EF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.55,
                    color: Color(0xFF475569),
                  ),
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
          const SizedBox(height: 7),
          child,
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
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
      color: selected ? const Color(0xFFFFF1E8) : Colors.white,
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        borderRadius: BorderRadius.circular(9),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6.5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: selected
                  ? const Color(0xFFC74A00)
                  : const Color(0xFFD5DEE8),
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: selected ? FontWeight.w900 : FontWeight.w700,
              color: selected
                  ? const Color(0xFF9A3412)
                  : const Color(0xFF1E293B),
            ),
          ),
        ),
      ),
    );
  }
}

class _PipeBandTableSwatchPill extends StatelessWidget {
  const _PipeBandTableSwatchPill({
    required this.preset,
    required this.selected,
    required this.onTap,
  });

  final PipeBandPreset preset;
  final bool selected;
  final VoidCallback onTap;

  String get _compactBandText => switch (preset.family) {
        PipeBandFamily.white => 'White (New / 0–12.5%)',
        PipeBandFamily.yellow => 'Yellow (Prem / ≤15%)',
        PipeBandFamily.blue => 'Blue (Class 2 / 16–30%)',
        PipeBandFamily.green => 'Green (Class 3 / Pass)',
        PipeBandFamily.red => 'Red (Structural / >50%)',
        _ => preset.shortBadgeLabel,
      };

  @override
  Widget build(BuildContext context) {
    final borderColor = selected
        ? (preset.family == PipeBandFamily.white
            ? const Color(0xFF0F172A)
            : preset.badgeForeground)
        : preset.badgeBorder;
    return Material(
      color: selected
          ? preset.badgeBackground
          : preset.badgeBackground.withValues(alpha: 0.6),
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        borderRadius: BorderRadius.circular(9),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6.5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: borderColor,
              width: selected ? 1.85 : 1.15,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              PipeBandSwatch(preset: preset, width: 20, height: 12),
              const SizedBox(width: 6),
              Text(
                _compactBandText,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: selected ? FontWeight.w900 : FontWeight.w800,
                  color: preset.badgeForeground,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
