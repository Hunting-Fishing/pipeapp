import 'dart:async';

import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/config/phase1_feature_flags.dart';
import '../core/accessibility/pipe_accessibility_theme.dart';

import '../core/accessibility/pipe_status_feedback.dart';
import '../core/data/bounded_firestore_query.dart';
import '../core/design/pipe_buyer_modern_cards.dart';
import '../core/design/pipe_buyer_theme.dart';
import '../core/diagnostics/app_diagnostics.dart';
import 'marketplace_actions_repository.dart';
import 'marketplace_auth_page.dart';
import 'marketplace_catalog_repository.dart';
import 'marketplace_command_client.dart';
import 'marketplace_location.dart';
import 'marketplace_location_picker.dart';
import 'marketplace_media_repository.dart';
import 'marketplace_search.dart';
import 'marketplace_money.dart';
import 'marketplace_navigation.dart';
import 'marketplace_reporting.dart';
import 'marketplace_messages_page.dart';
import 'marketplace_account_hub.dart';
import 'marketplace_account_menu.dart';
import 'marketplace_action_menu.dart';
import 'pipebuyer_ios_kit.dart';
import 'pipebuyer_release_updates.dart';
import 'pipebuyer_version_status_line.dart';
import 'marketplace_grouped_navigation.dart';
import 'marketplace_home_welcome.dart';
import 'marketplace_mobile_home.dart';
import 'marketplace_support.dart';
import 'marketplace_vip_access.dart';
import 'marketplace_grid_density.dart';
import 'marketplace_adaptive_layout.dart';
import 'marketplace_adaptive_shell.dart';
import 'marketplace_account_device_repository.dart';
import 'marketplace_admin_access.dart';
import 'marketplace_admin_dashboard.dart';
import 'marketplace_exp_realty.dart';
import 'marketplace_real_estate_demo_listings.dart';
import 'marketplace_avatar_image.dart';
import 'marketplace_auctions_page.dart';
import 'marketplace_browse_filters.dart';
import 'marketplace_dispatch_page.dart';
import 'marketplace_deep_links.dart';
import 'marketplace_data_state.dart';
import 'marketplace_freight_quote.dart';
import 'industrial_icon_assets.dart';
import 'marketplace_catalog_photo_assets.dart';
import 'marketplace_equipment_catalog.dart';
import 'marketplace_equipment_step2_section.dart';
import 'marketplace_listing_form_presentation.dart';
import 'marketplace_listing_status.dart';
import 'marketplace_listing_media.dart';
import 'marketplace_offer_analysis.dart';
import 'marketplace_offer_schedule.dart';
import 'marketplace_offer_commerce_summary.dart';
import 'marketplace_pipe_bands.dart';
import 'marketplace_property_details.dart';
import 'marketplace_serial_decoder.dart';
import 'marketplace_trucking_plan.dart';
import 'pipebuyer_shop_contextual_widgets.dart';
import 'pipebuyer_site_footer.dart';

const _navy = Color(0xFFF8FAFC);
const _panel = Colors.white;
const _orange = Color(0xFF0F52BA);
const _muted = Color(0xFF64748B);
const _iosNavy = Color(0xFF0A2136);
const _iosOrange = Color(0xFFC74A00);
const _iosCanvas = Color(0xFFF4F7FA);
const _iosBorder = Color(0xFFD8E6F2);
const _iosInk = Color(0xFF102033);

Future<void> openMarketplaceListingDetails(
  BuildContext context,
  MarketplaceListing listing,
) async {
  if (listing.documentId != null && GoRouter.maybeOf(context) != null) {
    await context.push(MarketplaceDeepLinks.listing(listing.id));
    return;
  }
  final compact = MarketplaceAdaptiveLayout.windowClassFor(
        MediaQuery.sizeOf(context).width,
      ) ==
      MarketplaceWindowClass.compact;
  if (compact) {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MarketplaceListingDetailsPage(listing: listing),
      ),
    );
    return;
  }
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: _panel,
    builder: (_) => _ListingDetails(listing),
  );
}

const _otherCatalogValue = 'Other / not listed';

List<String> marketplaceConditionsFor(String? category, String? productType) {
  final normalized = normalizeMarketplaceCategory(
    category,
    productType: productType,
  );
  if (normalized == 'Pipe & Tubing' ||
      const {
        'Drill Pipe',
        'Drill Stem',
        'Casing',
        'Tubing',
        'Line Pipe',
        'OCTG',
        'Sucker Rod'
      }.contains(productType)) {
    return const [
      'New / never used',
      'New surplus',
      'Used — Premium class',
      'Used — Class 2',
      'Used — serviceable, class unknown',
      'Used — structural / farm use only',
      'Fair — wear or corrosion present',
      'Poor — repair or sorting required',
      'Reject / salvage / scrap',
    ];
  }
  if (normalized == 'Materials & Others') {
    return const [
      'New',
      'New surplus',
      'Like new',
      'Good',
      'Fair — wear or corrosion present',
      'Salvage / scrap',
    ];
  }
  if (normalized == 'Tanks & Containers') {
    return const [
      'New',
      'Like new',
      'Used — cleaned and inspected',
      'Used — leak tested',
      'Used — serviceable',
      'Fair — repairs recommended',
      'Poor — repair required',
      'For parts / salvage',
    ];
  }
  if (category == 'Site & Property') {
    return const [
      'Ready for use',
      'Developed / serviced',
      'Partially developed',
      'Vacant / undeveloped',
      'Repairs or remediation required',
    ];
  }
  return const [
    'New',
    'New surplus',
    'Like new',
    'Excellent',
    'Good',
    'Fair',
    'Poor — repair required',
    'For parts / not operational',
    'Salvage / scrap',
  ];
}

int naturalCompare(String left, String right) {
  final pattern = RegExp(r'(\d+(?:\.\d+)?)|([^\d]+)');
  final a = pattern.allMatches(left.toLowerCase()).toList();
  final b = pattern.allMatches(right.toLowerCase()).toList();
  for (var i = 0; i < a.length && i < b.length; i++) {
    final av = a[i].group(0)!;
    final bv = b[i].group(0)!;
    final an = num.tryParse(av);
    final bn = num.tryParse(bv);
    final result =
        an != null && bn != null ? an.compareTo(bn) : av.compareTo(bv);
    if (result != 0) return result;
  }
  return a.length.compareTo(b.length);
}

class MarketplaceCategory {
  const MarketplaceCategory(this.name, this.icon, this.types, this.description);

  final String name;
  final IconData icon;
  final List<String> types;
  final String description;
}

const marketplaceCategories = <MarketplaceCategory>[
  MarketplaceCategory(
      'Heavy Equipment',
      Icons.precision_manufacturing,
      [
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
        'Drilling Rig'
      ],
      'Excavators, loaders, dozers, cranes and other industrial machinery.'),
  MarketplaceCategory(
      'Oil & Gas Equipment',
      Icons.oil_barrel,
      [
        'Wellhead',
        'Valves',
        'Manifold',
        'Separator',
        'Heater Treater',
        'Compressor',
        'Generator',
        'Pump',
        'Pressure Vessel',
        'Flare Stack'
      ],
      'Production, processing, pressure-control and field equipment.'),
  MarketplaceCategory(
      'Pipe & Tubing',
      Icons.horizontal_rule,
      [
        'Tubing',
        'Casing',
        'Drill Pipe',
        'Drill Stem',
        'Line Pipe',
        'OCTG',
        'Sucker Rod',
      ],
      'Tubing, casing, drill pipe, line pipe, OCTG and sucker rod.'),
  MarketplaceCategory(
      'Materials & Others',
      Icons.layers_outlined,
      [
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
      'Steel plate, structural steel, fittings, flanges, culverts and surplus materials.'),
  MarketplaceCategory(
      'Farm & Ranch Products',
      Icons.fence,
      [
        'Cattle Panel',
        'Buffalo / Bison Panel',
        'Windbreak Panel',
        'Fence Post',
        'Continuous Fence',
        'Cattle Feeder',
        'Bale Feeder',
        'Farm Gate',
        'Corral Panel',
        'Livestock Shelter',
        'Custom Pipe Fabrication'
      ],
      'Fencing, livestock systems, feeders, gates and fabricated products.'),
  MarketplaceCategory(
      'Tanks & Containers',
      Icons.propane_tank,
      [
        'Fuel Tank',
        'Water Tank',
        'Frac Tank',
        'Chemical Tank',
        'IBC Tote',
        'Propane Tank',
        'Vault Tank',
        'Tank Skid'
      ],
      'Fuel, water, chemical and process storage tanks or containers.'),
  MarketplaceCategory(
      'Transport & Hauling',
      Icons.local_shipping,
      [
        'Semi Truck',
        'Flatbed Trailer',
        'Lowboy Trailer',
        'Roll Off Truck',
        'Winch Truck',
        'Step Deck',
        'Drop Deck',
        'Vacuum Truck',
        'Water Truck'
      ],
      'Highway trucks, trailers, hauling units and specialized transport.'),
  MarketplaceCategory(
      'Portable Buildings',
      Icons.cabin,
      [
        'Portable Office',
        'Crew Shack',
        'Lunchroom',
        'Bathroom Unit',
        'Storage Unit',
        'Guard Shack',
        'Modular Building',
        'Container Office'
      ],
      'Offices, crew facilities, storage and modular site buildings.'),
  MarketplaceCategory(
      'Site Support',
      Icons.construction,
      [
        'Light Tower',
        'Air Compressor',
        'Welding Machine',
        'Generator',
        'Tool Room',
        'Scissor Lift',
        'Boom Lift',
        'Material Cage',
        'Spill Kit'
      ],
      'Power, lighting, access, safety and job-site support equipment.'),
  MarketplaceCategory(
      'Oilfield & Drilling',
      Icons.factory,
      [
        'Derrick',
        'Drill Rig',
        'Mud Pump',
        'Shale Shaker',
        'BOP',
        'Kelly Bar',
        'Drill Bit',
        'Fishing Tools',
        'Cementing Unit',
        'Mud Tank'
      ],
      'Drilling rigs, pressure control, mud systems and downhole tools.'),
  MarketplaceCategory(
      'Site & Property',
      Icons.location_city,
      [
        'Lots & Vacant Land',
        'Real Estate & Property',
        'Business for Sale',
        'Commercial Property',
        'Farm & Ranch Land',
        'Industrial Real Estate',
        'Lease Land',
        'Oil & Gas Lease',
        'Mineral Rights',
        'Surface Rights',
        'Well Site',
        'Pipeline',
        'Battery Site',
        'Access Road',
        'Fenced Yard',
        'Gate',
        'Storage Yard',
      ],
      'Lots, land, real estate, commercial & industrial properties, businesses for sale, leases and rights.'),
];

List<MarketplaceCategory> phase1MarketplaceCategories(
        {required bool regulatedListingsEnabled}) =>
    marketplaceCategories
        .where((category) =>
            category.name != 'Site & Property' || regulatedListingsEnabled)
        .toList(growable: false);

String marketplaceProductTypeDescription(
    String type, MarketplaceCategory category) {
  if (type == _otherCatalogValue) {
    return 'Enter the missing product type and send it for catalog review.';
  }
  final propertyDescription = propertyProductTypeDescriptions[type];
  if (propertyDescription != null) return propertyDescription;
  switch (category.name) {
    case 'Heavy Equipment':
      return 'Include year, hours, operating condition and attachments.';
    case 'Pipe & Tubing':
    case 'Pipe, Tubing & Materials':
      return 'Include OD size, wall/weight, steel grade, color band, inspection and joint count.';
    case 'Materials & Others':
      return 'Include dimensions, material rating, mill cert/inspection and available quantity.';
    case 'Farm & Ranch Products':
      return 'Include dimensions, material, quantity and intended use.';
    case 'Oil & Gas Equipment':
      return 'Include capacity, rating, certification and service condition.';
    case 'Tanks & Containers':
      return 'Include capacity, material, previous service and inspection.';
    case 'Transport & Hauling':
      return 'Include year, configuration, payload and operating condition.';
    case 'Portable Buildings':
      return 'Include dimensions, layout, utilities and transport condition.';
    case 'Site Support':
      return 'Include capacity, power source, runtime and operating condition.';
    case 'Oilfield & Drilling':
      return 'Include manufacturer, model, inspection and operating condition.';
    default:
      return category.description;
  }
}

const pipeNominalSizes = <String>[
  '1/4 in',
  '3/8 in',
  '1/2 in',
  '5/8 in',
  '3/4 in',
  '7/8 in',
  '1 in',
  '1-1/4 in',
  '1-1/2 in',
  '1-3/4 in',
  '2 in',
  '2-1/8 in',
  '2-3/8 in',
  '2-1/2 in',
  '2-7/8 in',
  '3 in',
  '3-1/2 in',
  '3-7/8 in',
  '4 in',
  '4-1/2 in',
  '5 in',
  '5-1/2 in',
  '5-7/8 in',
  '6 in',
  '6-5/8 in',
  '7 in',
  '7-5/8 in',
  '8 in',
  '8-5/8 in',
  '9-5/8 in',
  '10 in',
  '10-3/4 in',
  '11-3/4 in',
  '12 in',
  '13-3/8 in',
  '14 in',
  '16 in',
  '18 in',
  '20 in',
  '24 in',
  '30 in',
  '36 in',
  '42 in',
  '48 in'
];

const suckerRodSizes = <String>[
  '5/8 in',
  '3/4 in',
  '7/8 in',
  '1 in',
  '1-1/8 in'
];

const sellerFriendlyPipeTypes = <String>[
  'Not sure — buyer can verify',
  'Thin wall / light wall',
  'Standard wall',
  'Heavy wall',
  'Extra heavy wall',
  'Drill stem / drill pipe',
  'Production tubing',
  'Casing',
  'Sucker rod',
  'Yellow band / yellow coated',
  'Painted or powder coated',
  'Galvanized',
  'New surplus',
  'Used oilfield pipe'
];

const pipeSchedules = <String>[
  '5',
  '5S',
  '10',
  '10S',
  '20',
  '30',
  '40',
  '40S',
  '60',
  '80',
  '80S',
  '100',
  '120',
  '140',
  '160',
  'STD',
  'XS',
  'XXS'
];

const pipeWallAndScheduleOptions = <String>[
  'Not sure — buyer can verify',
  'Standard wall (STD / SCH 40)',
  'Heavy wall (XS / SCH 80)',
  'Double extra heavy (XXS / SCH 160)',
  'Thin wall / light wall (SCH 10 / 20)',
  'Drill pipe — 14.00 lb/ft',
  'Drill pipe — 16.60 lb/ft',
  'Drill pipe — 19.50 lb/ft',
  'Tubing — 4.70 lb/ft (2-3/8 in)',
  'Tubing — 6.50 lb/ft (2-7/8 in)',
  'Tubing — 9.30 lb/ft (3-1/2 in)',
  'Casing — 11.60 lb/ft (4-1/2 in)',
  'Casing — 13.50 lb/ft (4-1/2 in)',
  'Casing — 15.50 lb/ft (5-1/2 in)',
  'Casing — 17.00 lb/ft (5-1/2 in)',
  'Casing — 20.00 lb/ft (5-1/2 in)',
  'Casing — 23.00 lb/ft (7 in)',
  'Casing — 26.00 lb/ft (7 in)',
  'Casing — 29.00 lb/ft (7 in)',
  'Casing — 36.00 lb/ft (9-5/8 in)',
  'Casing — 40.00 lb/ft (9-5/8 in)',
  'Casing — 54.50 lb/ft (13-3/8 in)',
];

const pipeGradeOptions = <String>[
  'Not sure — buyer can verify',
  'J-55 (API 5CT)',
  'K-55 (API 5CT)',
  'H-40 (API 5CT)',
  'L-80 (API 5CT Sour Service)',
  'N-80 (API 5CT)',
  'C-90 / T-95 (API 5CT)',
  'P-110 (API 5CT High Collapse)',
  'Q-125 (API 5CT)',
  'E-75 (API 5DP Drill Pipe)',
  'X-95 (API 5DP Drill Pipe)',
  'G-105 (API 5DP Drill Pipe)',
  'S-135 (API 5DP Drill Pipe)',
  'API 5L Grade B (Line Pipe)',
  'API 5L X42 / X46 (Line Pipe)',
  'API 5L X52 / X56 (Line Pipe)',
  'API 5L X60 / X65 (Line Pipe)',
  'API 5L X70 / X80 (Line Pipe)',
  'ASTM A53 / A106 Seamless',
  'Grade C / D / K (Sucker Rod)',
  'Structural / Corral / Fence Grade',
];

const pipeConnectionOptions = <String>[
  'Not sure — buyer can verify',
  'Plain End / Beveled (PEB)',
  '8rd STC (Short Round Thread)',
  '8rd LTC (Long Round Thread)',
  'Buttress Thread (BTC)',
  'EUE 8rd (External Upset)',
  'NUE 10rd (Non-Upset)',
  'NC26 (2-3/8 IF)',
  'NC31 (2-7/8 IF)',
  'NC38 (3-1/2 IF)',
  'NC40 (4 FH)',
  'NC46 (4 IF / 4-1/2 XH)',
  'NC50 (4-1/2 IF)',
  '5-1/2 FH / 6-5/8 Reg',
  'XT39 / DS38 / High-Torque',
  'Premium Gas-Tight Connection',
  'Flush Joint / Line Pipe T&C',
  'Victaulic / Grooved / Flanged',
];

const pipeLengthRangeOptions = <String>[
  'Not sure / mixed lengths',
  'Range 1 (18–22 ft / ~6 m)',
  'Range 2 (27–31 ft / ~9.5 m)',
  'Range 3 (38–45 ft / ~12.5 m)',
  '20 ft joints',
  '24 ft joints',
  '30–32 ft joints',
  '40 ft joints',
  '25 ft (Sucker Rod)',
  '30 ft (Sucker Rod)',
  'Cut to length / custom',
];

const equipmentBrandModels = <String, List<String>>{
  'Caterpillar': ['301.8', '305 CR', '320', '336', '950 GC', '966', 'D6', 'D8'],
  'Komatsu': ['PC55MR-5', 'PC210LC-11', 'PC360LC-11', 'WA270-8', 'D65EX-18'],
  'Volvo CE': ['EC18E', 'ECR58', 'EC220E', 'EC300E', 'L90H', 'A40G'],
  'John Deere': ['35 P-Tier', '210 P-Tier', '350 P-Tier', '544 P-Tier', '850K'],
  'Hitachi': ['ZX50U-5N', 'ZX210LC-7', 'ZX350LC-7', 'ZW220-6'],
  'JCB': ['3CX', '4CX', '220X', '540-170', '270T'],
  'Bobcat': ['E35', 'E60', 'S650', 'T76', 'TL619'],
  'Case': ['580SV', 'CX210D', '621G', 'TV450B'],
  'Kubota': ['KX040-4', 'KX080-4', 'SVL75-3', 'SVL97-2', 'RTV-X1100C'],
  'Kenworth': ['T800', 'T880', 'W900', 'W990', 'C500'],
  'Peterbilt': ['367', '379', '389', '567', '589'],
  'Western Star': ['4700', '4800', '4900', '49X', '6900XD'],
  'Mack': ['Granite', 'Pinnacle', 'Anthem', 'Titan'],
  'Freightliner': ['Coronado', 'Cascadia', '114SD', '122SD'],
  'Trail King': ['TK70', 'TK110 HDG', 'TK120', 'Tri-Axle Lowboy'],
  'Fontaine': [
    'Magnitude 55',
    'Magnitude 60',
    'Revolution Flatbed',
    'Workhorse Step Deck'
  ],
  'Sullair': ['185 Series', '375 Series', '900H'],
  'Atlas Copco': ['XAS 188', 'XAS 400', 'QAS 45', 'QAS 150'],
  'Lincoln Electric': ['Ranger 250', 'Vantage 322', 'Air Vantage 600'],
  'Miller': ['Bobcat 265', 'Trailblazer 330', 'Big Blue 600'],
  'National Oilwell Varco': ['TDS-11SA', '14-P-220', 'FD-1600'],
  'Weatherford': ['MPD Package', 'Wellhead System', 'Rod Pump'],
  'Gardner Denver': ['PZ-9', 'PZ-11', 'PAH 275', 'TEE Triplex'],
  'SPM / Weir': ['TWS 600S', 'TWS 2250', 'QWS 2500'],
  'Ariel': ['JGK/4', 'JGT/4', 'JGA/2', 'KBZ/6'],
  'Cameron / SLB': [
    'Type U BOP',
    '10K Wellhead',
    'FC Gate Valve',
    'Choke Manifold'
  ],
  'Grove / Manitowoc': ['RT540E', 'RT765E-2', 'RT890E', 'GMK5250L'],
  'Genie / JLG': ['S-65', 'S-85', 'Z-45/25', '600S', 'G10-55A'],
};

IconData marketplaceIconFor(String? value) {
  final label = (value ?? '').toLowerCase();
  if (label.contains('excavator') || label.contains('backhoe')) {
    return Icons.precision_manufacturing;
  }
  if (label.contains('bulldozer') ||
      label.contains('loader') ||
      label.contains('grader')) {
    return Icons.agriculture;
  }
  if (label.contains('crane') ||
      label.contains('telehandler') ||
      label.contains('lift')) {
    return Icons.construction;
  }
  if (label.contains('forklift')) return Icons.forklift;
  if (label.contains('drill') ||
      label.contains('derrick') ||
      label.contains('rig')) {
    return Icons.factory;
  }
  if (label.contains('pipe') ||
      label.contains('tubing') ||
      label.contains('casing') ||
      label.contains('sucker rod')) {
    return Icons.horizontal_rule;
  }
  if (label.contains('tank') ||
      label.contains('vessel') ||
      label.contains('separator')) {
    return Icons.propane_tank;
  }
  if (label.contains('truck') ||
      label.contains('trailer') ||
      label.contains('deck')) {
    return Icons.local_shipping;
  }
  if (label.contains('office') ||
      label.contains('shack') ||
      label.contains('building') ||
      label.contains('shelter')) {
    return Icons.cabin;
  }
  if (label.contains('panel') ||
      label.contains('fence') ||
      label.contains('gate') ||
      label.contains('feeder')) {
    return Icons.fence;
  }
  if (label.contains('pump') ||
      label.contains('wellhead') ||
      label.contains('oil') ||
      label.contains('bop')) {
    return Icons.oil_barrel;
  }
  if (label.contains('generator') ||
      label.contains('compressor') ||
      label.contains('welding')) {
    return Icons.electrical_services;
  }
  if (label.contains('land') ||
      label.contains('site') ||
      label.contains('yard') ||
      label.contains('real estate')) {
    return Icons.location_city;
  }
  return Icons.warning_amber_rounded;
}

({IconData icon, Color color}) _conditionVisual(String value) {
  final label = value.toLowerCase();
  if (label.contains('new') ||
      label.contains('excellent') ||
      label.contains('ready for use')) {
    return (icon: Icons.verified_outlined, color: Colors.green);
  }
  if (label.contains('like new') ||
      label.contains('premium') ||
      label.contains('serviceable') ||
      label.contains('developed')) {
    return (icon: Icons.check_circle_outline, color: _orange);
  }
  if (label.contains('fair') ||
      label.contains('class 2') ||
      label.contains('partially') ||
      label.contains('wear')) {
    return (icon: Icons.warning_amber_outlined, color: Colors.orange);
  }
  if (label.contains('poor') ||
      label.contains('repair') ||
      label.contains('reject') ||
      label.contains('salvage') ||
      label.contains('scrap') ||
      label.contains('not operational')) {
    return (icon: Icons.build_circle_outlined, color: Colors.red);
  }
  return (icon: Icons.inventory_2_outlined, color: _orange);
}

({IconData icon, Color color}) _inspectionVisual(String value) {
  final label = value.toLowerCase();
  if ((label.contains('report available') &&
          !label.contains('no report available')) ||
      label.contains('emi') ||
      label.contains('mill test report') ||
      label.contains('mtr')) {
    return (icon: Icons.verified_outlined, color: Colors.green);
  }
  if (label.contains('yard inspected') || label.contains('color-banded')) {
    return (icon: Icons.task_alt_outlined, color: const Color(0xFF047857));
  }
  if (label.contains('no report') || label.contains('required')) {
    return (icon: Icons.warning_amber_outlined, color: Colors.orange);
  }
  if (label.contains('visual')) {
    return (icon: Icons.visibility_outlined, color: _orange);
  }
  if (label.contains('previously')) {
    return (icon: Icons.history_outlined, color: const Color(0xFF66758A));
  }
  return (icon: Icons.help_outline, color: const Color(0xFF66758A));
}

IconData _listingTypeIcon(String value) => switch (value) {
      'For Sale' => Icons.sell_outlined,
      'For Rent' => Icons.event_available_outlined,
      'Request for Quote' => Icons.request_quote_outlined,
      _ => Icons.inventory_2_outlined,
    };

IconData _priceBasisIcon(String value) {
  final label = value.toLowerCase();
  if (label.contains('call')) return Icons.phone_outlined;
  if (label.contains('foot') || label.contains('metre')) {
    return Icons.straighten_outlined;
  }
  if (label.contains('joint')) return Icons.linear_scale_outlined;
  if (label.contains('bundle') || label.contains('piece')) {
    return Icons.inventory_2_outlined;
  }
  return Icons.calculate_outlined;
}

class CatalogIcon extends StatelessWidget {
  const CatalogIcon({
    super.key,
    this.label,
    this.fallbackLabel,
    this.size = 22,
  });
  final String? label;
  final String? fallbackLabel;
  final double size;

  @override
  Widget build(BuildContext context) {
    final icon = marketplaceIconFor(label);
    return IndustrialAssetIcon(
        label: label,
        assetPath: MarketplaceCatalogPhotoAssets.forProductType(
                fallbackLabel, label) ??
            MarketplaceCatalogPhotoAssets.forCategory(label) ??
            IndustrialIconAssets.forLabel(label) ??
            IndustrialIconAssets.forLabel(fallbackLabel),
        size: size,
        borderRadius: size < 28 ? 4 : 7,
        fallback: Icon(icon,
            size: size,
            color: icon == Icons.warning_amber_rounded
                ? const Color(0xFFFFC107)
                : _orange));
  }
}

class MarketplaceListing {
  const MarketplaceListing({
    this.documentId,
    required this.title,
    required this.category,
    required this.location,
    required this.price,
    required this.condition,
    required this.icon,
    this.badge,
    this.productType = '',
    this.description = '',
    this.details = const <String, dynamic>{},
    this.sellerUid = '',
    this.sellerName = 'Marketplace seller',
    this.sellerVerified = false,
    this.locationVisibility = LocationVisibility.approximate,
    this.latitude,
    this.longitude,
    this.imageUrl,
    this.createdAt,
    this.views = 0,
    this.saves = 0,
    this.shares = 0,
    this.messages = 0,
    this.boosted = false,
    this.numericPrice,
    this.quantity,
    this.priceBasis = '',
    this.transactionType = 'For Sale',
    this.offerCount = 0,
    this.pendingOfferCount = 0,
    this.saleStatus = '',
    this.acceptedOfferId = '',
    this.originalPrice,
    this.auctionEndAt,
  });

  final String? documentId;
  final String title;
  final String category;
  final String location;
  final String price;
  final String condition;
  final IconData icon;
  final String? badge;
  final String productType;
  final String description;
  final Map<String, dynamic> details;
  final String sellerUid;
  final String sellerName;
  final bool sellerVerified;
  final LocationVisibility locationVisibility;
  final double? latitude;
  final double? longitude;
  final String? imageUrl;
  final DateTime? createdAt;
  final int views;
  final int saves;
  final int shares;
  final int messages;
  final bool boosted;
  final num? numericPrice;
  final int? quantity;
  final String priceBasis;
  final String transactionType;
  final int offerCount;
  final int pendingOfferCount;
  final String saleStatus;
  final String acceptedOfferId;
  final num? originalPrice;
  final DateTime? auctionEndAt;
  String get id =>
      documentId ?? title.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-');

  List<String> get summaryFacts {
    final facts = <String>[];
    String cleanField(String key) {
      final raw = '${details[key] ?? ''}'.trim();
      return raw == 'null' ? '' : raw;
    }

    final pipeSize = cleanField('pipeSize');
    final pipeGrade = cleanField('pipeGrade');
    final pipeConnection = cleanField('pipeConnection');
    final pipeLengthRange = cleanField('pipeLengthRange');
    if (pipeSize.isNotEmpty) facts.add(pipeSize);
    if (pipeGrade.isNotEmpty) facts.add(pipeGrade);
    if (pipeConnection.isNotEmpty) facts.add(pipeConnection);
    if (pipeLengthRange.isNotEmpty) facts.add(pipeLengthRange);

    final acres = details['landAreaAcres'] as num?;
    final hectares = details['landAreaHectares'] as num?;
    final buildingArea = details['buildingAreaValue'] as num?;
    final buildingUnit = '${details['buildingAreaUnit'] ?? ''}';
    final annualRevenue = details['annualRevenue'] as num?;
    if (acres != null && acres > 0) {
      facts.add('${propertyMeasure(acres)} ac');
    } else if (hectares != null && hectares > 0) {
      facts.add('${propertyMeasure(hectares)} ha');
    }
    if (buildingArea != null && buildingArea > 0) {
      facts.add(
          '${propertyMeasure(buildingArea)} ${buildingUnit == 'Square metres' ? 'm²' : 'ft²'} building');
    }
    if (annualRevenue != null && annualRevenue > 0) {
      facts.add('${marketplaceMoney(annualRevenue)}/yr revenue');
    }
    return facts;
  }

  factory MarketplaceListing.fromFirestore(
      DocumentSnapshot<Map<String, dynamic>> document) {
    final data = document.data() ?? const <String, dynamic>{};
    final price = data['price'];
    final basis = '${data['priceBasis'] ?? ''}';
    final transactionType = '${data['transactionType'] ?? 'For Sale'}';
    final isWanted = transactionType == 'Wanted / Seeking';
    final rawCategory = '${data['category'] ?? 'Other'}';
    final rawProductType = '${data['productType'] ?? ''}';
    return MarketplaceListing(
      documentId: document.id,
      title: '${data['title'] ?? 'Untitled listing'}',
      category: normalizeMarketplaceCategory(
        rawCategory,
        productType: rawProductType,
      ),
      location:
          '${data['publicLocationName'] ?? data['nearestTown'] ?? 'Location by request'}',
      price: price == null
          ? (isWanted ? 'Budget open' : 'Contact seller')
          : '${isWanted ? 'Target ' : ''}${marketplaceMoney(price as num)}${basis.isEmpty ? '' : ' • $basis'}',
      condition: '${data['condition'] ?? 'Condition not provided'}',
      icon: marketplaceIconFor('${data['productType'] ?? data['category']}'),
      productType: '${data['productType'] ?? ''}',
      description: '${data['description'] ?? ''}',
      details: Map<String, dynamic>.unmodifiable(data),
      badge: isWanted
          ? 'Wanted'
          : data['boostStatus'] == 'active'
              ? 'Boosted'
              : null,
      sellerUid: '${data['sellerUid'] ?? ''}',
      sellerName: '${data['sellerName'] ?? 'Marketplace seller'}',
      sellerVerified: data['sellerVerified'] == true,
      locationVisibility: locationVisibilityFromValue(
          '${data['locationVisibility'] ?? 'approximate'}'),
      latitude: (data['publicGeoPoint'] as GeoPoint?)?.latitude,
      longitude: (data['publicGeoPoint'] as GeoPoint?)?.longitude,
      imageUrl: marketplaceListingThumbnailUrl(data),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      views: (data['viewCount'] as num?)?.toInt() ?? 0,
      saves: (data['saveCount'] as num?)?.toInt() ?? 0,
      shares: (data['shareCount'] as num?)?.toInt() ?? 0,
      messages: (data['messageCount'] as num?)?.toInt() ?? 0,
      boosted: data['boostStatus'] == 'active',
      numericPrice: price as num?,
      quantity: (data['quantity'] as num?)?.toInt(),
      priceBasis: basis,
      transactionType: transactionType,
      offerCount: (data['offerCount'] as num?)?.toInt() ?? 0,
      pendingOfferCount: (data['pendingOfferCount'] as num?)?.toInt() ?? 0,
      saleStatus: '${data['saleStatus'] ?? data['offerStatus'] ?? ''}',
      acceptedOfferId: '${data['acceptedOfferId'] ?? ''}',
      originalPrice: data['originalPrice'] as num? ??
          data['initialPrice'] as num? ??
          data['previousPrice'] as num?,
      auctionEndAt: (data['auctionEndAt'] as Timestamp?)?.toDate(),
    );
  }
}

/// Full-page listing destination used by browser refreshes and shared links.
class MarketplaceListingRoutePage extends StatefulWidget {
  const MarketplaceListingRoutePage({super.key, required this.listingId});

  final String listingId;

  @override
  State<MarketplaceListingRoutePage> createState() =>
      _MarketplaceListingRoutePageState();
}

class _MarketplaceListingRoutePageState
    extends State<MarketplaceListingRoutePage> {
  late Future<DocumentSnapshot<Map<String, dynamic>>> _listing;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _listing = FirebaseFirestore.instance
        .collection('public_listings')
        .doc(widget.listingId)
        .get();
  }

  void _retry() => setState(_load);

  @override
  Widget build(BuildContext context) =>
      FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        future: _listing,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.done &&
              !snapshot.hasError &&
              snapshot.data != null &&
              snapshot.data!.exists) {
            return MarketplaceListingDetailsPage(
              listing: MarketplaceListing.fromFirestore(snapshot.data!),
            );
          }
          return Scaffold(
            backgroundColor: _iosCanvas,
            appBar: AppBar(
              backgroundColor: Colors.white,
              foregroundColor: _iosInk,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              title: const Text(
                'Listing Details',
                style: TextStyle(
                  color: _iosInk,
                  fontWeight: FontWeight.w800,
                ),
              ),
              actions: [
                IconButton(
                  tooltip: 'Marketplace home',
                  onPressed: () => context.go('/'),
                  icon: const Icon(Icons.home_outlined),
                ),
              ],
            ),
            body: snapshot.connectionState != ConnectionState.done
                ? const Center(child: CircularProgressIndicator())
                : snapshot.hasError
                    ? _MarketplaceRouteLoadFailure(
                        title: 'Listing could not be loaded',
                        message:
                            'Check your connection or account access, then try again.',
                        onRetry: _retry,
                      )
                    : _MarketplaceRouteLoadFailure(
                        title: 'Listing unavailable',
                        message:
                            'This listing may have been removed, archived, or the link may be incorrect.',
                        onRetry: _retry,
                      ),
          );
        },
      );
}

class _MarketplaceRouteLoadFailure extends StatelessWidget {
  const _MarketplaceRouteLoadFailure({
    required this.title,
    required this.message,
    required this.onRetry,
  });

  final String title;
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.link_off_outlined,
                size: 48, color: Colors.deepOrange),
            const SizedBox(height: 12),
            Text(title,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
            TextButton(
              onPressed: () => context.go('/'),
              child: const Text('Return to Marketplace'),
            ),
          ]),
        ),
      );
}

class OilGasMarketplaceApp extends StatefulWidget {
  const OilGasMarketplaceApp({super.key, this.initialTab = 0});
  final int initialTab;

  @override
  State<OilGasMarketplaceApp> createState() => _OilGasMarketplaceAppState();
}

class _OilGasMarketplaceAppState extends State<OilGasMarketplaceApp>
    with WidgetsBindingObserver {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  late int _tab;
  String _search = '';
  String? _category;
  final Set<String> _saved = {};
  final Set<String> _savingListingIds = {};
  final Map<String, String> _savedRequestIds = {};
  final _actions = MarketplaceActionsRepository();
  final _featureRepository = Phase1FeatureFlagRepository();
  final _deviceRepository = MarketplaceAccountDeviceRepository();
  StreamSubscription<User?>? _authSubscription;
  StreamSubscription<Set<String>>? _savedSubscription;
  StreamSubscription<Phase1FeatureFlags>? _featureSubscription;
  Phase1FeatureFlags _features = Phase1FeatureFlags.safeDefaults;
  bool _createAuctionRequested = false;
  bool _createWantedRequested = false;
  bool _savedLoading = false;
  Object? _savedLoadError;
  bool _authResolved = false;
  bool _authGateScheduled = false;
  bool _authRouteOpen = false;
  bool _reconcilingVerification = false;
  bool _isAdminUser = false;
  final Set<String> _syncedVerificationKeys = {};

  void _closeDrawerIfOpen() {
    if (_scaffoldKey.currentState?.isDrawerOpen == true) {
      _scaffoldKey.currentState?.closeDrawer();
    }
  }

  void _handleAdminViewModeChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _refreshAdminAccess() async {
    final authorized = await marketplaceAdministratorAccess();
    if (!mounted) return;
    if (_isAdminUser != authorized) {
      setState(() => _isAdminUser = authorized);
    }
  }

  void _openCreate({bool auction = false, bool wanted = false}) {
    if (!_features.marketplace) {
      _showFeatureUnavailable('Marketplace');
      return;
    }
    if (auction && !_features.auctions) {
      _showFeatureUnavailable('Auctions');
      return;
    }
    if (wanted && !_features.wantedAds) {
      _showFeatureUnavailable('Wanted ads');
      return;
    }
    setState(() {
      _createAuctionRequested = auction;
      _createWantedRequested = wanted;
      _tab = 2;
    });
  }

  void _handleHomeRequest() {
    if (mounted && _tab != 0) setState(() => _tab = 0);
  }

  void _handleDestinationRequest() {
    final request = MarketplaceNavigation.destinationRequests.value;
    if (!mounted || request == null) return;
    MarketplaceNavigation.destinationRequests.value = null;
    final target = request.pageIndex;
    if ((target == 1 || target == 2 || target == 3) && !_features.marketplace) {
      return;
    }
    if (target == 6 && !_features.auctions) return;
    if (target == 7 && !_features.dispatch) return;
    if (_tab != target) _selectTab(target);
  }

  void _handleWantedRequest() {
    if (MarketplaceNavigation.wantedRequests.value == 0) return;
    MarketplaceNavigation.wantedRequests.value = 0;
    if (!mounted || !_features.marketplace) return;
    _openCreate(wanted: true);
  }

  void _handleBrowseSearchRequest() {
    final query = MarketplaceNavigation.browseSearchRequests.value;
    if (!mounted || query == null || !_features.marketplace) return;
    MarketplaceNavigation.browseSearchRequests.value = null;
    setState(() {
      _search = query;
      _tab = 1;
    });
  }

  void _selectTab(int index) {
    setState(() {
      if (index != 2) {
        _createAuctionRequested = false;
        _createWantedRequested = false;
      }
      _tab = index;
    });
    _closeDrawerIfOpen();
  }

  void _selectControlledTab(int index, bool enabled, String label) {
    if (!enabled) {
      _closeDrawerIfOpen();
      _showFeatureUnavailable(label);
      return;
    }
    _selectTab(index);
  }

  void _showFeatureUnavailable(String label) {
    PipeFeedback.show(
      context,
      message:
          '$label is temporarily unavailable. No account or listing data was changed.',
      tone: PipeStatusTone.warning,
    );
  }

  void _handleFeatureFlags(Phase1FeatureFlags flags) {
    if (!mounted) return;
    setState(() {
      _features = flags;
      if ((_tab == 1 || _tab == 2 || _tab == 3) && !flags.marketplace) {
        _tab = 0;
      } else if (_tab == 6 && !flags.auctions) {
        _tab = 0;
      } else if (_tab == 7 && !flags.dispatch) {
        _tab = 0;
      }
    });
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tab = widget.initialTab.clamp(0, 7);
    final pendingDest = MarketplaceNavigation.destinationRequests.value;
    if (pendingDest != null) {
      _tab = pendingDest.pageIndex.clamp(0, 7);
      MarketplaceNavigation.destinationRequests.value = null;
    }
    final pendingSearch = MarketplaceNavigation.browseSearchRequests.value;
    if (pendingSearch != null) {
      _search = pendingSearch;
      _tab = 1;
      MarketplaceNavigation.browseSearchRequests.value = null;
    }
    if (MarketplaceNavigation.wantedRequests.value > 0) {
      MarketplaceNavigation.wantedRequests.value = 0;
      _createAuctionRequested = false;
      _createWantedRequested = true;
      _tab = 2;
    }
    MarketplaceNavigation.homeRequests.addListener(_handleHomeRequest);
    MarketplaceNavigation.destinationRequests
        .addListener(_handleDestinationRequest);
    MarketplaceNavigation.wantedRequests.addListener(_handleWantedRequest);
    MarketplaceNavigation.browseSearchRequests
        .addListener(_handleBrowseSearchRequest);
    marketplaceAdminViewAsUserMode.addListener(_handleAdminViewModeChanged);
    _authSubscription =
        FirebaseAuth.instance.authStateChanges().listen(_handleAuthChanged);
    _featureSubscription = _featureRepository.watch().listen(
      _handleFeatureFlags,
      onError: (Object error, StackTrace stackTrace) {
        AppDiagnostics.record(
          error,
          stackTrace,
          subsystem: 'feature_flags',
          operation: 'watch_phase1_configuration',
          fatal: false,
        );
        _handleFeatureFlags(Phase1FeatureFlags.safeDefaults);
      },
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    MarketplaceNavigation.homeRequests.removeListener(_handleHomeRequest);
    MarketplaceNavigation.destinationRequests
        .removeListener(_handleDestinationRequest);
    MarketplaceNavigation.wantedRequests.removeListener(_handleWantedRequest);
    MarketplaceNavigation.browseSearchRequests
        .removeListener(_handleBrowseSearchRequest);
    marketplaceAdminViewAsUserMode.removeListener(_handleAdminViewModeChanged);
    _authSubscription?.cancel();
    _savedSubscription?.cancel();
    _featureSubscription?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        unawaited(_reconcileAccountVerification(user));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_authResolved || FirebaseAuth.instance.currentUser == null) {
      _scheduleAuthGate();
      return const _MarketplaceAuthControlBackdrop();
    }

    final pages = [
      _HomePage(
          onBrowse: () =>
              _selectControlledTab(1, _features.marketplace, 'Marketplace'),
          onList: () => _openCreate(),
          onAuctions: () =>
              _selectControlledTab(6, _features.auctions, 'Auctions'),
          onDispatch: () =>
              _selectControlledTab(7, _features.dispatch, 'Dispatch'),
          features: _features,
          saved: _saved,
          onSaved: _toggleSaved,
          onCategory: (value) => setState(() {
                _category = value;
                _tab = 1;
              })),
      _features.marketplace
          ? _BrowsePage(
              features: _features,
              search: _search,
              category: _category,
              saved: _saved,
              onSearch: (value) => setState(() => _search = value),
              onCategory: (value) => setState(() => _category = value),
              onSaved: _toggleSaved,
              onList: () => _openCreate(),
              onWanted: () => _openCreate(wanted: true))
          : const _FeatureUnavailablePage(feature: 'Marketplace'),
      _features.marketplace
          ? _StableCreateListingPage(
              key: ValueKey(
                  '${_createAuctionRequested}_${_createWantedRequested}_${_features.revision}'),
              initialAuction: _createAuctionRequested,
              initialWanted: _createWantedRequested,
              auctionsEnabled: _features.auctions,
              wantedAdsEnabled: _features.wantedAds,
              regulatedListingsEnabled: _features.regulatedListings,
              paidFeaturesEnabled: _features.paidFeatures,
              onHome: () => setState(() => _tab = 0))
          : const _FeatureUnavailablePage(feature: 'Marketplace'),
      _features.marketplace
          ? _SavedPage(
              saved: _saved,
              signedIn: FirebaseAuth.instance.currentUser != null,
              loading: _savedLoading,
              error: _savedLoadError,
              onBrowse: () => _selectControlledTab(
                1,
                _features.marketplace,
                'Marketplace',
              ),
              onSaved: _toggleSaved,
              onRemove: _removeSavedListing,
              onAccount: () => _selectTab(5),
              onRetry: () =>
                  _handleAuthChanged(FirebaseAuth.instance.currentUser),
            )
          : const _FeatureUnavailablePage(feature: 'Marketplace'),
      const MarketplaceMessagesPage(),
      MarketplaceAccountHub(
          onAddListing: () => _openCreate(),
          auctionsEnabled: _features.auctions,
          paidFeaturesEnabled: _features.paidFeatures,
          onBrowse: () =>
              _selectControlledTab(1, _features.marketplace, 'Marketplace')),
      _features.auctions
          ? MarketplaceAuctionsPage(
              onCreateAuction: () => _openCreate(auction: true))
          : const _FeatureUnavailablePage(feature: 'Auctions'),
      _features.dispatch
          ? const MarketplaceDispatchPage()
          : const _FeatureUnavailablePage(feature: 'Dispatch'),
    ];

    final phone = MarketplaceAdaptiveLayout.usesPhoneLayout(
      MediaQuery.sizeOf(context).width,
    );
    return Theme(
      data: PipeAccessibilityTheme.apply(
        phone
            ? PipeBuyerTheme.forPhone(PipeBuyerTheme.light())
            : ThemeData.light(useMaterial3: true).copyWith(
                scaffoldBackgroundColor: _navy,
                colorScheme: const ColorScheme.light(
                  primary: _orange,
                  surface: _panel,
                  onSurface: Color(0xFF17202A),
                ),
                inputDecorationTheme: InputDecorationTheme(
                    filled: true,
                    fillColor: const Color(0xFFF0F5FA),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none)),
              ),
      ),
      child: MarketplaceAdaptiveShell(
        browseHasListAction: _isNativeMobile(context),
        scaffoldKey: _scaffoldKey,
        selectedPageIndex: _tab,
        compactSelectedPageIndex: switch (_tab) {
          3 || 6 => 1,
          7 => 0,
          _ => _tab,
        },
        title: [
          'Home',
          'Marketplace',
          _createWantedRequested
              ? 'Wanted Ads & RFQs'
              : (_createAuctionRequested ? 'Create Auction' : 'Create Listing'),
          'Saved',
          'Messages',
          'Account',
          phone ? 'Timed Buying' : 'Auctions',
          'Dispatch'
        ][_tab],
        backgroundColor: phone ? PipeBuyerColors.canvas : _navy,
        navigationBackgroundColor: Colors.white,
        indicatorColor: _orange.withValues(alpha: .18),
        onDestinationSelected: (target) {
          if (target == 8) {
            MarketplaceNavigation.openSearchServices(context);
            return;
          }
          if (target == 9) {
            MarketplaceNavigation.openListServices(context);
            return;
          }
          if (target == 10) {
            MarketplaceNavigation.openInsuranceHub(context);
            return;
          }
          if (target == 11) {
            MarketplaceNavigation.openShopStore(context);
            return;
          }
          if (target == 2) {
            _openCreate();
            return;
          }
          if (target == 1 || target == 3) {
            _selectControlledTab(
              target,
              _features.marketplace,
              'Marketplace',
            );
            return;
          }
          if (target == 6) {
            _selectControlledTab(target, _features.auctions, 'Auctions');
            return;
          }
          if (target == 7) {
            _selectControlledTab(target, _features.dispatch, 'Dispatch');
            return;
          }
          _selectTab(target);
        },
        compactDestinations: <MarketplaceShellDestination>[
          const MarketplaceShellDestination(
            pageIndex: 0,
            label: 'Home',
            icon: Icon(CupertinoIcons.house),
            selectedIcon: Icon(CupertinoIcons.house_fill),
          ),
          if (_features.marketplace) ...[
            const MarketplaceShellDestination(
              pageIndex: 1,
              label: 'Browse',
              icon: Icon(CupertinoIcons.search),
            ),
            const MarketplaceShellDestination(
              pageIndex: 2,
              label: 'Sell',
              icon: Icon(CupertinoIcons.plus_app),
              selectedIcon: Icon(CupertinoIcons.plus_app_fill),
            ),
          ],
          const MarketplaceShellDestination(
            pageIndex: 4,
            label: 'Messages',
            icon: _NavMessageIcon(selected: false, mobile: true),
            selectedIcon: _NavMessageIcon(selected: true, mobile: true),
          ),
          const MarketplaceShellDestination(
            pageIndex: 5,
            label: 'Account',
            icon: _NavAccountIcon(selected: false, mobile: true),
            selectedIcon: _NavAccountIcon(selected: true, mobile: true),
          ),
        ],
        railDestinations: <MarketplaceShellDestination>[
          const MarketplaceShellDestination(
            pageIndex: 0,
            label: 'Home',
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
          ),
          if (_features.marketplace) ...[
            const MarketplaceShellDestination(
              pageIndex: 1,
              label: 'Browse Marketplace',
              icon: Icon(Icons.storefront_outlined),
              selectedIcon: Icon(Icons.storefront),
            ),
            const MarketplaceShellDestination(
              pageIndex: 2,
              label: 'Create Listing',
              icon: Icon(Icons.add_box_outlined),
              selectedIcon: Icon(Icons.add_box),
            ),
            const MarketplaceShellDestination(
              pageIndex: 3,
              label: 'Saved Listings',
              icon: Icon(Icons.bookmark_border),
              selectedIcon: Icon(Icons.bookmark),
            ),
          ],
          const MarketplaceShellDestination(
            pageIndex: 8,
            label: 'Search Services',
            icon: Icon(Icons.manage_search_rounded),
            selectedIcon: Icon(Icons.manage_search_rounded),
          ),
          const MarketplaceShellDestination(
            pageIndex: 9,
            label: 'List Services',
            icon: Icon(Icons.workspace_premium_outlined),
            selectedIcon: Icon(Icons.workspace_premium_rounded),
          ),
          const MarketplaceShellDestination(
            pageIndex: 10,
            label: 'Commercial Insurance',
            icon: Icon(Icons.shield_outlined),
            selectedIcon: Icon(Icons.shield_rounded),
          ),
          const MarketplaceShellDestination(
            pageIndex: 11,
            label: 'Shop Tools & Gear',
            icon: Icon(Icons.shopping_bag_outlined),
            selectedIcon: Icon(Icons.shopping_bag_rounded),
          ),
          const MarketplaceShellDestination(
            pageIndex: 4,
            label: 'Messages',
            icon: _NavMessageIcon(selected: false),
            selectedIcon: _NavMessageIcon(selected: true),
          ),
          const MarketplaceShellDestination(
            pageIndex: 5,
            label: 'Account',
            icon: _NavAccountIcon(selected: false),
            selectedIcon: _NavAccountIcon(selected: true),
          ),
          if (_features.auctions)
            const MarketplaceShellDestination(
              pageIndex: 6,
              label: 'Auctions',
              icon: Icon(Icons.gavel_outlined),
              selectedIcon: Icon(Icons.gavel),
            ),
          if (_features.dispatch)
            const MarketplaceShellDestination(
              pageIndex: 7,
              label: 'Dispatch',
              icon: Icon(Icons.local_shipping_outlined),
              selectedIcon: Icon(Icons.local_shipping),
            ),
        ],
        expandedRailNavigation: MarketplaceGroupedNavigation(
          selectedPageIndex: _tab,
          marketplaceEnabled: _features.marketplace,
          auctionsEnabled: _features.auctions,
          dispatchEnabled: _features.dispatch,
          onDestinationSelected: (target) {
            if (target == 2) {
              _openCreate();
            } else if (target == 6) {
              _selectControlledTab(target, _features.auctions, 'Auctions');
            } else if (target == 7) {
              _selectControlledTab(target, _features.dispatch, 'Dispatch');
            } else {
              _selectTab(target);
            }
          },
          onWanted: () => _openCreate(wanted: true),
          onSearchServices: () =>
              MarketplaceNavigation.openSearchServices(context),
          onListServices: () => MarketplaceNavigation.openListServices(context),
          onPartnerWithUs: () =>
              MarketplaceNavigation.openPartnerWithUs(context),
          onInsuranceHub: () => MarketplaceNavigation.openInsuranceHub(context),
          onShopStore: () => MarketplaceNavigation.openShopStore(context),
          onShopVendorApply: () =>
              MarketplaceNavigation.openShopVendorApply(context),
          onShopAdmin: () => MarketplaceNavigation.openShopAdmin(context),
          isAdmin: _isAdminUser && !marketplaceAdminViewAsUserMode.value,
          wantedSelected: _createWantedRequested,
        ),
        railLeading: Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 16),
          child: Tooltip(
            message: 'Pipe Buyer marketplace',
            child: Image.asset(
              'assets/images/pipe_buyer_logo_transparent.png',
              width: 58,
              height: 42,
              fit: BoxFit.contain,
            ),
          ),
        ),
        railFooter: LayoutBuilder(
          builder: (context, constraints) {
            final signedIn = FirebaseAuth.instance.currentUser != null;
            final extended = constraints.maxWidth >= 180;
            if (!signedIn) {
              if (!extended) {
                return IconButton(
                  tooltip: 'Sign in',
                  onPressed: _openAuth,
                  icon: const Icon(Icons.login),
                );
              }
              return OutlinedButton.icon(
                onPressed: _openAuth,
                icon: const Icon(Icons.login),
                label: const Text('Sign in'),
              );
            }
            return MarketplaceAccountMenuButton(
              extended: extended,
              onAccount: () => _selectTab(5),
              onTrust: () =>
                  MarketplaceNavigation.openVerificationAndSecurity(context),
              onMemberships: () => showDialog<void>(
                context: context,
                builder: (_) => const MarketplaceSubscriptionPlansDialog(),
              ),
              onSupport: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const MarketplaceSupportPage(),
                ),
              ),
              onAdminSettings: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                      const MarketplaceAdminDashboard(initialTabIndex: 7),
                ),
              ),
              onScopedStaffAdmin: () =>
                  MarketplaceNavigation.openScopedStaffAdmin(context),
              onAffiliateLinks: () => MarketplaceNavigation.openShopAdmin(
                context,
                initialTabIndex: 1,
              ),
              onSignOut: _signOut,
            );
          },
        ),
        phoneActions: [
          if (_features.marketplace && _tab != 1)
            PipeAccessibleIconButton(
              label: 'Search Marketplace',
              onTapHint: 'Opens Marketplace search',
              onPressed: () => _selectTab(1),
              icon: const Icon(CupertinoIcons.search),
            ),
        ],
        actions: [
          if (MediaQuery.sizeOf(context).width >= 680)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: OutlinedButton.icon(
                key: const Key('appbar-shop-store-button'),
                onPressed: () => MarketplaceNavigation.openShopStore(context),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(
                    color: PipeBuyerColors.orange,
                  ),
                  backgroundColor: Colors.white.withValues(alpha: 0.08),
                  visualDensity: VisualDensity.compact,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(
                  Icons.shopping_bag_outlined,
                  size: 18,
                  color: PipeBuyerColors.orange,
                ),
                label: const Text(
                  'Shop Store',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
                ),
              ),
            )
          else
            PipeAccessibleIconButton(
              key: const Key('appbar-shop-store-icon'),
              label: 'Shop Tools & Gear',
              onTapHint: 'Opens Pipe Buyer Affiliate & Partner Shopping Store',
              onPressed: () => MarketplaceNavigation.openShopStore(context),
              icon: const Icon(Icons.shopping_bag_outlined),
            ),
          if (MediaQuery.sizeOf(context).width >= 680)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: OutlinedButton.icon(
                onPressed: () =>
                    MarketplaceNavigation.openSearchServices(context),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(
                    color: Color(0xFFF59E0B),
                  ),
                  backgroundColor: Colors.white.withValues(alpha: 0.08),
                  visualDensity: VisualDensity.compact,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(
                  Icons.manage_search_rounded,
                  size: 18,
                  color: Color(0xFFF59E0B),
                ),
                label: const Text(
                  'Services Directory',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
                ),
              ),
            )
          else
            PipeAccessibleIconButton(
              label: 'Services Directory',
              onTapHint: 'Opens PipeBuyer Oilfield Services Directory',
              onPressed: () =>
                  MarketplaceNavigation.openSearchServices(context),
              icon: const Icon(Icons.manage_search_rounded),
            ),
          if (_features.marketplace)
            PipeAccessibleIconButton(
              label: 'Search Marketplace',
              onTapHint: 'Opens Marketplace search',
              onPressed: () => _selectTab(1),
              icon: const Icon(Icons.search_rounded),
            ),
        ],
        drawer: MarketplaceActionMenu(
          quickGridActions: [
            MarketplaceMenuAction(
              icon: Icons.manage_search_rounded,
              asset: 'assets/images/nav_icons/services_directory.png',
              label: 'Services Directory',
              subtitle: 'Find yards & pros',
              selected: false,
              onTap: () {
                _closeDrawerIfOpen();
                MarketplaceNavigation.openSearchServices(context);
              },
            ),
            MarketplaceMenuAction(
              icon: Icons.shopping_bag_outlined,
              asset: 'assets/images/nav_icons/shop_tools.png',
              label: 'Shop Tools & Gear',
              subtitle: 'Tools & PPE',
              selected: false,
              onTap: () {
                _closeDrawerIfOpen();
                MarketplaceNavigation.openShopStore(context);
              },
            ),
            if (_features.dispatch)
              MarketplaceMenuAction(
                icon: Icons.local_shipping_outlined,
                asset: 'assets/images/nav_icons/dispatch.png',
                label: 'Dispatch',
                subtitle: 'Freight & loads',
                selected: _tab == 7,
                onTap: () => _selectTab(7),
              ),
            if (_features.auctions)
              MarketplaceMenuAction(
                icon: Icons.gavel_outlined,
                asset: 'assets/images/nav_icons/timed_buying.png',
                label: 'Timed Buying',
                subtitle: 'Live auctions',
                selected: _tab == 6,
                onTap: () => _selectTab(6),
              ),
          ],
          sections: [
            MarketplaceMenuSection(
              title: 'Marketplace',
              actions: [
                if (_features.marketplace)
                  MarketplaceMenuAction(
                    icon: Icons.bookmark_border_rounded,
                    asset: 'assets/images/nav_icons/saved_listings.png',
                    label: 'Saved Listings',
                    subtitle: 'Bookmarked pipe & gear',
                    selected: _tab == 3,
                    onTap: () => _selectTab(3),
                  ),
                if (_features.marketplace)
                  MarketplaceMenuAction(
                    icon: Icons.request_quote_outlined,
                    asset: 'assets/images/nav_icons/ask_for_price.png',
                    label: 'Ask for a Price',
                    subtitle: 'Post a wanted RFQ',
                    selected: _tab == 2 && _createWantedRequested,
                    onTap: () {
                      _closeDrawerIfOpen();
                      _openCreate(wanted: true);
                    },
                  ),
              ],
            ),
            MarketplaceMenuSection(
              title: 'Services & Business',
              actions: [
                MarketplaceMenuAction(
                  icon: Icons.workspace_premium_outlined,
                  asset: 'assets/images/nav_icons/list_a_service.png',
                  label: 'List a Service',
                  subtitle: 'Add your company',
                  selected: false,
                  onTap: () {
                    _closeDrawerIfOpen();
                    MarketplaceNavigation.openListServices(context);
                  },
                ),
                MarketplaceMenuAction(
                  icon: Icons.shield_outlined,
                  asset: 'assets/images/nav_icons/insurance.png',
                  label: 'Insurance',
                  subtitle: 'Commercial & rig cover',
                  selected: false,
                  onTap: () {
                    _closeDrawerIfOpen();
                    MarketplaceNavigation.openInsuranceHub(context);
                  },
                ),
                MarketplaceMenuAction(
                  icon: Icons.real_estate_agent_outlined,
                  label: 'Real Estate & Brokerages',
                  subtitle: '0% commission hub',
                  selected: false,
                  onTap: () {
                    _closeDrawerIfOpen();
                    MarketplaceNavigation.openRealEstateHub(context);
                  },
                ),
                MarketplaceMenuAction(
                  icon: Icons.store_mall_directory_outlined,
                  asset: 'assets/images/nav_icons/vendor_portal.png',
                  label: 'Vendor & Brand Portal',
                  subtitle: 'OEM & dealer intake',
                  selected: false,
                  onTap: () {
                    _closeDrawerIfOpen();
                    MarketplaceNavigation.openShopVendorApply(context);
                  },
                ),
                MarketplaceMenuAction(
                  icon: Icons.handshake_outlined,
                  asset: 'assets/images/nav_icons/partner_with_us.png',
                  label: 'Partner With Us',
                  subtitle: 'Sponsor & promote',
                  selected: false,
                  onTap: () {
                    _closeDrawerIfOpen();
                    MarketplaceNavigation.openPartnerWithUs(context);
                  },
                ),
              ],
            ),
            MarketplaceMenuSection(
              title: 'App & Updates',
              actions: [
                MarketplaceMenuAction(
                  icon: Icons.system_update_rounded,
                  asset: 'assets/images/nav_icons/whats_new.png',
                  label: "What's New & App History",
                  subtitle: 'Release notes & updates',
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF4EC),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: const Color(0xFFF5D0B5)),
                    ),
                    child: Text(
                      formatPipeBuyerRunningVersion(),
                      style: const TextStyle(
                        color: Color(0xFFC74A00),
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  selected: false,
                  onTap: () {
                    _closeDrawerIfOpen();
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const PipeBuyerReleaseHistoryPage(),
                      ),
                    );
                  },
                ),
              ],
            ),
          ],
          footer: [
            if (FirebaseAuth.instance.currentUser != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
                child: MarketplaceAccountMenuButton(
                  extended: true,
                  onAccount: () => _selectTab(5),
                  onTrust: () {
                    _closeDrawerIfOpen();
                    MarketplaceNavigation.openVerificationAndSecurity(context);
                  },
                  onMemberships: () {
                    _closeDrawerIfOpen();
                    showDialog<void>(
                      context: context,
                      builder: (_) =>
                          const MarketplaceSubscriptionPlansDialog(),
                    );
                  },
                  onSupport: () {
                    _closeDrawerIfOpen();
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const MarketplaceSupportPage(),
                      ),
                    );
                  },
                  onAdminSettings: () {
                    _closeDrawerIfOpen();
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            const MarketplaceAdminDashboard(initialTabIndex: 7),
                      ),
                    );
                  },
                  onScopedStaffAdmin: () {
                    _closeDrawerIfOpen();
                    MarketplaceNavigation.openScopedStaffAdmin(context);
                  },
                  onAffiliateLinks: () {
                    _closeDrawerIfOpen();
                    MarketplaceNavigation.openShopAdmin(
                      context,
                      initialTabIndex: 1,
                    );
                  },
                  onSignOut: _signOut,
                ),
              )
            else
              _DrawerDestination(
                icon: Icons.login,
                label: 'Sign in / Create account',
                selected: false,
                onTap: _openAuth,
              ),
            const PipeBuyerVersionStatusLine(),
          ],
        ),
        body: PipeBuyerReleaseUpdateWatcher(
          child: IndexedStack(index: _tab, children: pages),
        ),
      ),
    );
  }

  Future<void> _toggleSaved(MarketplaceListing listing) async {
    final saving = !_saved.contains(listing.id);
    if (_savingListingIds.contains(listing.id)) return;
    _savingListingIds.add(listing.id);
    setState(() => saving ? _saved.add(listing.id) : _saved.remove(listing.id));
    final requestKey = '${listing.id}:$saving';
    final requestId = _savedRequestIds[requestKey] ??=
        'saved-${listing.id}-$saving-${DateTime.now().microsecondsSinceEpoch}';
    try {
      await _actions.setSavedListing(
        listing.id,
        saving,
        requestId: requestId,
      );
      _savedRequestIds.remove(requestKey);
    } catch (error) {
      if (!mounted) return;
      setState(
          () => saving ? _saved.remove(listing.id) : _saved.add(listing.id));
      PipeFeedback.show(
        context,
        message: marketplaceCommandErrorMessage(
          error,
          fallback: 'Could not update saved listings. Try again.',
        ),
        tone: PipeStatusTone.error,
      );
    } finally {
      _savingListingIds.remove(listing.id);
    }
  }

  Future<void> _removeSavedListing(String listingId) async {
    if (_savingListingIds.contains(listingId)) return;
    _savingListingIds.add(listingId);
    setState(() => _saved.remove(listingId));
    final requestKey = '$listingId:false';
    final requestId = _savedRequestIds[requestKey] ??=
        'saved-$listingId-false-${DateTime.now().microsecondsSinceEpoch}';
    try {
      await _actions.setSavedListing(
        listingId,
        false,
        requestId: requestId,
      );
      _savedRequestIds.remove(requestKey);
    } catch (error) {
      if (!mounted) return;
      setState(() => _saved.add(listingId));
      PipeFeedback.show(
        context,
        message: 'Could not remove the saved listing. Try again.',
        tone: PipeStatusTone.error,
      );
    } finally {
      _savingListingIds.remove(listingId);
    }
  }

  void _handleAuthChanged(User? user) {
    _savedSubscription?.cancel();
    _savedSubscription = null;
    if (!mounted) return;
    setState(() {
      _authResolved = true;
      _saved.clear();
      _savedLoadError = null;
      _savedLoading = user != null;
    });
    if (user == null) {
      _isAdminUser = false;
      setMarketplaceAdminViewAsUserMode(false);
      _syncedVerificationKeys.clear();
      _scheduleAuthGate();
      return;
    }
    unawaited(_refreshAdminAccess());
    unawaited(_registerCurrentDevice(user));
    unawaited(_reconcileAccountVerification(user));
    final userUid = user.uid;
    _savedSubscription = _actions.watchSavedListingIds(userUid).listen(
      (listingIds) {
        if (!mounted || FirebaseAuth.instance.currentUser?.uid != userUid) {
          return;
        }
        setState(() {
          _saved
            ..clear()
            ..addAll(listingIds);
          _savedLoading = false;
          _savedLoadError = null;
        });
      },
      onError: (Object error, StackTrace stackTrace) {
        AppDiagnostics.record(
          error,
          stackTrace,
          subsystem: 'marketplace',
          operation: 'watch_saved_listings',
          fatal: false,
        );
        if (!mounted || FirebaseAuth.instance.currentUser?.uid != userUid) {
          return;
        }
        setState(() {
          _savedLoading = false;
          _savedLoadError = error;
        });
      },
    );
  }

  Future<void> _registerCurrentDevice(User user) async {
    try {
      await _deviceRepository.registerCurrentDevice();
    } catch (error, stackTrace) {
      if (FirebaseAuth.instance.currentUser?.uid != user.uid) return;
      AppDiagnostics.record(
        error,
        stackTrace,
        subsystem: 'account_security',
        operation: 'register_account_device',
        fatal: false,
      );
    }
  }

  Future<void> _reconcileAccountVerification(User initialUser) async {
    if (_reconcilingVerification || _authRouteOpen) return;
    _reconcilingVerification = true;
    try {
      var current = FirebaseAuth.instance.currentUser;
      if (current == null || current.uid != initialUser.uid) return;
      final hadUnverifiedEmail =
          (current.email ?? '').trim().isNotEmpty && !current.emailVerified;
      if (hadUnverifiedEmail) {
        await current.reload();
        current = FirebaseAuth.instance.currentUser;
        if (current == null || current.uid != initialUser.uid) return;
      }

      final emailVerified = current.emailVerified;
      final phoneVerified = (current.phoneNumber ?? '').trim().isNotEmpty;
      if (!emailVerified && !phoneVerified) return;

      final syncKey =
          '${current.uid}:$emailVerified:${current.phoneNumber ?? ''}';
      if (_syncedVerificationKeys.contains(syncKey)) return;

      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(current.uid)
          .get();
      if (!snapshot.exists) return;
      final data = snapshot.data() ?? const <String, dynamic>{};
      final serverEmailVerified = data['emailOwnershipVerified'] == true;
      final serverPhoneVerified = data['phoneOwnershipVerified'] == true;
      final needsSync = (emailVerified && !serverEmailVerified) ||
          (phoneVerified && !serverPhoneVerified);
      if (!needsSync) {
        _syncedVerificationKeys.add(syncKey);
        return;
      }

      await current.getIdToken(true);
      await MarketplaceCommandClient().execute(
        'syncAccountVerification',
        const {},
        timeout: const Duration(seconds: 6),
      );
      _syncedVerificationKeys.add(syncKey);
      if (mounted && hadUnverifiedEmail && emailVerified) {
        setState(() {});
      }
    } catch (_) {
      // Best-effort background reconciliation; never block marketplace usage.
    } finally {
      _reconcilingVerification = false;
    }
  }

  void _scheduleAuthGate() {
    if (!mounted ||
        _authGateScheduled ||
        _authRouteOpen ||
        FirebaseAuth.instance.currentUser != null) {
      return;
    }
    _authGateScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _authGateScheduled = false;
      if (_authRouteOpen || FirebaseAuth.instance.currentUser != null) return;
      unawaited(_showAuth(enforced: true));
    });
  }

  Future<void> _openAuth() => _showAuth(enforced: false);

  Future<void> _showAuth({required bool enforced}) async {
    if (_authRouteOpen) return;
    if (enforced && FirebaseAuth.instance.currentUser != null) return;
    _closeDrawerIfOpen();

    _authRouteOpen = true;
    try {
      final signedIn = await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => enforced
              ? const MarketplaceAuthPage(enforced: true)
              : const MarketplaceAuthPage(),
        ),
      );
      if (!mounted) return;
      setState(() {});
      if (signedIn == true) {
        PipeFeedback.show(
          context,
          message: 'Signed in successfully. Your account is ready.',
          tone: PipeStatusTone.success,
        );
      }
    } finally {
      _authRouteOpen = false;
      if (mounted && enforced && FirebaseAuth.instance.currentUser == null) {
        _scheduleAuthGate();
      }
    }
  }

  Future<void> _signOut() async {
    _closeDrawerIfOpen();
    final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            icon: const Icon(Icons.logout, size: 34),
            title: const Text('Sign out?'),
            content:
                const Text('You can sign back in from the marketplace menu.'),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text('Cancel')),
              FilledButton(
                  onPressed: () => Navigator.pop(dialogContext, true),
                  child: const Text('Sign out'))
            ],
          ),
        ) ??
        false;
    if (!confirmed) return;
    try {
      setMarketplaceAdminViewAsUserMode(false);
      await FirebaseAuth.instance.signOut();
      if (!mounted) return;
      setState(() => _tab = 0);
      PipeFeedback.show(
        context,
        message: 'Signed out successfully. Sign in again from the menu.',
        tone: PipeStatusTone.success,
      );
    } catch (error) {
      if (!mounted) return;
      PipeFeedback.show(
        context,
        message: marketplaceCommandErrorMessage(
          error,
          fallback: 'Sign out failed. Check your connection and try again.',
        ),
        tone: PipeStatusTone.error,
      );
    }
  }
}

class _MarketplaceAuthControlBackdrop extends StatelessWidget {
  const _MarketplaceAuthControlBackdrop();

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFF0D131A),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(
                  'assets/images/pipe_buyer_logo.png',
                  width: 132,
                  height: 96,
                  fit: BoxFit.contain,
                ),
                const SizedBox(height: 18),
                const CircularProgressIndicator(),
                const SizedBox(height: 14),
                const Text(
                  'Opening secure Pipe Buyer access...',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}

class _NavAccountIcon extends StatelessWidget {
  const _NavAccountIcon({required this.selected, this.mobile = false});
  final bool selected;
  final bool mobile;

  @override
  Widget build(BuildContext context) => StreamBuilder<int>(
      stream: MarketplaceMessagesPage.accountNotificationCountStream(),
      builder: (_, notificationSnapshot) =>
          _ProfileCompletionStream(builder: (completion) {
            final notifications = notificationSnapshot.data ?? 0;
            return Badge(
                isLabelVisible: notifications > 0 || completion < 100,
                label:
                    Text(notifications > 0 ? '$notifications' : '$completion%'),
                backgroundColor:
                    notifications > 0 ? Colors.red : const Color(0xFF0878E8),
                child: Icon(mobile
                    ? (selected
                        ? CupertinoIcons.person_crop_circle_fill
                        : CupertinoIcons.person_crop_circle)
                    : (selected ? Icons.person : Icons.person_outline)));
          }));
}

class _ProfileCompletionStream extends StatelessWidget {
  const _ProfileCompletionStream({required this.builder});
  final Widget Function(int completion) builder;

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return builder(0);
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream:
            FirebaseFirestore.instance.collection('users').doc(uid).snapshots(),
        builder: (_, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return builder(100);
          }
          final user = FirebaseAuth.instance.currentUser;
          final data = snapshot.data?.data() ?? const <String, dynamic>{};
          return builder(calculateProfileCompletion(user, data));
        });
  }
}

class _NavMessageIcon extends StatelessWidget {
  const _NavMessageIcon({required this.selected, this.mobile = false});
  final bool selected;
  final bool mobile;
  @override
  Widget build(BuildContext context) => StreamBuilder<int>(
      stream: MarketplaceMessagesPage.unreadCountStream(),
      builder: (_, snapshot) => Badge(
          isLabelVisible: (snapshot.data ?? 0) > 0,
          label: Text('${snapshot.data ?? 0}'),
          child: Icon(mobile
              ? (selected
                  ? CupertinoIcons.chat_bubble_2_fill
                  : CupertinoIcons.chat_bubble_2)
              : (selected ? Icons.forum : Icons.forum_outlined))));
}

class _DrawerDestination extends StatelessWidget {
  const _DrawerDestination(
      {required this.icon,
      required this.label,
      required this.selected,
      required this.onTap});
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      child: ListTile(
          selected: selected,
          selectedColor: _orange,
          selectedTileColor: const Color(0xFFF1F5F9),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          leading: Icon(icon, size: 21),
          title: Text(
            label,
            style: TextStyle(
              fontSize: MarketplaceAdaptiveLayout.usesPhoneLayout(
                MediaQuery.sizeOf(context).width,
              )
                  ? 15
                  : 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          onTap: onTap));
}

class _FeatureUnavailablePage extends StatelessWidget {
  const _FeatureUnavailablePage({required this.feature});

  final String feature;

  @override
  Widget build(BuildContext context) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Card(
            margin: const EdgeInsets.all(24),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.lock_clock_outlined,
                    size: 46,
                    color: _muted,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '$feature is temporarily unavailable',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'This section is safely paused while it is being reviewed. '
                    'Your account and existing information have not changed.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: _muted),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () => MarketplaceNavigation.goHome(context),
                    icon: const Icon(Icons.home_outlined),
                    label: const Text('Return home'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}

class _HomePage extends StatelessWidget {
  const _HomePage(
      {required this.onBrowse,
      required this.onList,
      required this.onAuctions,
      required this.onDispatch,
      required this.features,
      required this.saved,
      required this.onSaved,
      required this.onCategory});
  final VoidCallback onBrowse;
  final VoidCallback onList;
  final VoidCallback onAuctions;
  final VoidCallback onDispatch;
  final Phase1FeatureFlags features;
  final Set<String> saved;
  final ValueChanged<MarketplaceListing> onSaved;
  final ValueChanged<String> onCategory;

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.sizeOf(context).width < 680;
    final platform = Theme.of(context).platform;
    final nativeMobile = !kIsWeb &&
        (platform == TargetPlatform.iOS || platform == TargetPlatform.android);
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1280),
        child: ListView(
          padding: nativeMobile
              ? const EdgeInsets.only(bottom: 28)
              : const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            MarketplaceHomeWelcome(
              includeIntentAndTrust: false,
              signedInHome: nativeMobile
                  ? MarketplaceMobileHome(
                      marketplaceEnabled: features.marketplace,
                      dispatchEnabled: features.dispatch,
                      onBrowse: onBrowse,
                      onList: onList,
                      onDispatch: onDispatch,
                      onCategory: onCategory,
                    )
                  : null,
            ),
            if (isMobile && !nativeMobile) ...[
              const Gap(8),
              const _HomeMobileQuickHubStrip(),
            ],
            const Gap(12),
            if (features.marketplace) ...[
              if (nativeMobile)
                _MobileRemainingCategories(
                  regulatedListingsEnabled: features.regulatedListings,
                  onCategory: onCategory,
                )
              else
                _HomeCategoryStrip(
                  regulatedListingsEnabled: features.regulatedListings,
                  onCategory: (cat) => onCategory(cat ?? ''),
                ),
              _CompactHeading(
                'Live Marketplace Inventory',
                action: 'See all listings',
                onAction: onBrowse,
              ),
              _FeaturedListings(
                regulatedListingsEnabled: features.regulatedListings,
                mobileGrid: nativeMobile,
                onBrowse: onBrowse,
                onList: onList,
                saved: saved,
                onSaved: onSaved,
              ),
              const Gap(16),
              PipeBuyerHomeShopShowcase(wrapCategories: nativeMobile),
            ] else
              _HomeServiceNotice(
                message:
                    'Marketplace browsing and listing are temporarily paused.',
              ),
            const _CompactHeading('Platform Workflows & Services'),
            _HomeQuickActions(
              features: features,
              mobileGrid: nativeMobile,
              onBrowse: onBrowse,
              onList: onList,
              onAuctions: onAuctions,
              onDispatch: onDispatch,
            ),
            const Gap(20),
            PipeBuyerSiteFooter(
              mobileGrid: nativeMobile,
              currentSurface: PipeBuyerFooterSurface.home,
            ),
          ],
        ),
      ),
    );
  }
}

class _MobileRemainingCategories extends StatelessWidget {
  const _MobileRemainingCategories({
    required this.regulatedListingsEnabled,
    required this.onCategory,
  });

  final bool regulatedListingsEnabled;
  final ValueChanged<String> onCategory;

  @override
  Widget build(BuildContext context) {
    final categories = phase1MarketplaceCategories(
      regulatedListingsEnabled: regulatedListingsEnabled,
    )
        .where((item) =>
            !MarketplaceMobileHome.featuredCategories.contains(item.name))
        .toList();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: AlignedGridView.count(
        crossAxisCount: MarketplaceMobileHome.columns(context),
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: categories.length,
        itemBuilder: (context, index) {
          final item = categories[index];
          return MobileHomeTile(
            label: item.name,
            onTap: () => onCategory(item.name),
            leading: IndustrialAssetIcon(
              label: item.name,
              assetPath: MarketplaceCatalogPhotoAssets.forCategory(item.name) ??
                  IndustrialIconAssets.forLabel(item.name),
              size: 40,
              fallback: Icon(item.icon),
            ),
          );
        },
      ),
    );
  }
}

class _HomeMobileQuickHubStrip extends StatelessWidget {
  const _HomeMobileQuickHubStrip();

  @override
  Widget build(BuildContext context) {
    final hubs =
        <({String label, IconData icon, Color color, VoidCallback onTap})>[
      (
        label: '63k+ Directory',
        icon: Icons.manage_search_rounded,
        color: const Color(0xFFF59E0B),
        onTap: () => MarketplaceNavigation.openSearchServices(context),
      ),
      (
        label: 'Shop Store',
        icon: Icons.shopping_bag_outlined,
        color: PipeBuyerColors.orange,
        onTap: () => MarketplaceNavigation.openShopStore(context),
      ),
      (
        label: 'Insurance',
        icon: Icons.shield_outlined,
        color: const Color(0xFF0E7490),
        onTap: () => MarketplaceNavigation.openInsuranceHub(context),
      ),
      (
        label: 'Dispatch',
        icon: Icons.local_shipping_outlined,
        color: PipeBuyerColors.success,
        onTap: () => MarketplaceNavigation.goToDispatch(context),
      ),
      (
        label: 'Partner With Us',
        icon: Icons.handshake_outlined,
        color: PipeBuyerColors.orangePressed,
        onTap: () => MarketplaceNavigation.openPartnerWithUs(context),
      ),
    ];

    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: hubs.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final hub = hubs[index];
          return ActionChip(
            avatar: Icon(hub.icon, size: 15, color: hub.color),
            label: Text(
              hub.label,
              style:
                  const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
            ),
            backgroundColor: Colors.white,
            side: const BorderSide(color: Color(0xFFE2E8F0)),
            padding: const EdgeInsets.symmetric(horizontal: 4),
            visualDensity: VisualDensity.compact,
            onPressed: hub.onTap,
          );
        },
      ),
    );
  }
}

class _HomeQuickActions extends StatelessWidget {
  const _HomeQuickActions({
    required this.features,
    this.mobileGrid = false,
    required this.onBrowse,
    required this.onList,
    required this.onAuctions,
    required this.onDispatch,
  });

  final bool mobileGrid;
  final Phase1FeatureFlags features;
  final VoidCallback onBrowse;
  final VoidCallback onList;
  final VoidCallback onAuctions;
  final VoidCallback onDispatch;

  @override
  Widget build(BuildContext context) {
    final actions = <Widget>[
      if (features.marketplace)
        _QuickAction(
          mobileGrid: mobileGrid,
          icon: LucideIcons.search,
          assetPath: 'assets/images/nav_icons/saved_listings.png',
          label: 'Browse marketplace',
          color: PipeBuyerColors.orange,
          onTap: onBrowse,
        ),
      if (features.marketplace)
        _QuickAction(
          mobileGrid: mobileGrid,
          icon: LucideIcons.packagePlus,
          assetPath: 'assets/images/nav_icons/ask_for_price.png',
          label: 'Create listing',
          color: PipeBuyerColors.orangePressed,
          onTap: onList,
        ),
      if (features.auctions)
        _QuickAction(
          mobileGrid: mobileGrid,
          icon: LucideIcons.gavel,
          assetPath: 'assets/images/nav_icons/timed_buying.png',
          label: 'Timed auctions',
          color: PipeBuyerColors.industrialBlue,
          onTap: onAuctions,
        ),
      if (features.dispatch)
        _QuickAction(
          mobileGrid: mobileGrid,
          icon: LucideIcons.truck,
          assetPath: 'assets/images/nav_icons/dispatch.png',
          label: 'Dispatch services',
          color: PipeBuyerColors.success,
          onTap: onDispatch,
        ),
      _QuickAction(
        mobileGrid: mobileGrid,
        icon: LucideIcons.building2,
        assetPath: 'assets/images/nav_icons/services_directory.png',
        label: 'Search for services',
        color: PipeBuyerColors.orange,
        onTap: () => MarketplaceNavigation.openSearchServices(context),
      ),
      _QuickAction(
        mobileGrid: mobileGrid,
        icon: LucideIcons.badgeCheck,
        assetPath: 'assets/images/nav_icons/list_a_service.png',
        label: 'List services',
        color: PipeBuyerColors.industrialBlue,
        onTap: () => MarketplaceNavigation.openListServices(context),
      ),
      _QuickAction(
        mobileGrid: mobileGrid,
        icon: LucideIcons.shield,
        assetPath: 'assets/images/nav_icons/insurance.png',
        label: 'Commercial insurance',
        color: const Color(0xFF0E7490),
        onTap: () => MarketplaceNavigation.openInsuranceHub(context),
      ),
      _QuickAction(
        mobileGrid: mobileGrid,
        icon: LucideIcons.shoppingBag,
        assetPath: 'assets/images/nav_icons/shop_tools.png',
        label: 'Shop tools & gear',
        color: PipeBuyerColors.orange,
        onTap: () => MarketplaceNavigation.openShopStore(context),
      ),
    ];

    if (actions.isEmpty) {
      return _HomeServiceNotice(
        message: 'Marketplace services are temporarily paused.',
      );
    }

    return LayoutBuilder(builder: (context, constraints) {
      const spacing = 10.0;
      final columns = mobileGrid
          ? MarketplaceMobileHome.columns(context)
          : constraints.maxWidth >= 920
              ? 4
              : constraints.maxWidth >= 340
                  ? 2
                  : 1;
      return AlignedGridView.count(
        crossAxisCount: columns,
        mainAxisSpacing: spacing,
        crossAxisSpacing: spacing,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: actions.length,
        itemBuilder: (context, index) => actions[index],
      );
    });
  }
}

class _HomeCategoryStrip extends StatelessWidget {
  const _HomeCategoryStrip({
    required this.regulatedListingsEnabled,
    required this.onCategory,
  });

  final bool regulatedListingsEnabled;
  final ValueChanged<String?> onCategory;

  @override
  Widget build(BuildContext context) {
    final categories = phase1MarketplaceCategories(
      regulatedListingsEnabled: regulatedListingsEnabled,
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A0F172A),
            blurRadius: 12,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: SizedBox(
        height: 94,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: categories.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (context, index) {
            final item = categories[index];
            final assetPath =
                MarketplaceCatalogPhotoAssets.forCategory(item.name) ??
                    IndustrialIconAssets.forLabel(item.name);
            return PipeBuyerInteractiveCard(
              onTap: () => onCategory(item.name),
              borderRadius: 12,
              child: SizedBox(
                width: 92,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(5, 6, 5, 5),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: PipeBuyerColors.studioSlate,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: PipeBuyerColors.studioRim),
                        ),
                        padding: const EdgeInsets.all(2),
                        child: IndustrialAssetIcon(
                          label: item.name,
                          assetPath: assetPath,
                          size: 48,
                          borderRadius: 10,
                          fit: BoxFit.contain,
                          fallback: Icon(
                            item.icon,
                            size: 24,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const Gap(5),
                      Expanded(
                        child: Center(
                          child: Text(
                            item.name,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 10.2,
                              height: 1.1,
                              fontWeight: FontWeight.w800,
                              color: PipeBuyerColors.ink,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _HomeServiceNotice extends StatelessWidget {
  const _HomeServiceNotice({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Card(
        color: Colors.white,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const Icon(LucideIcons.info, color: _muted),
              const SizedBox(width: 10),
              Expanded(child: Text(message)),
            ],
          ),
        ),
      );
}

class _MarketplaceArtworkPanel extends StatelessWidget {
  const _MarketplaceArtworkPanel({
    required this.label,
    required this.assetPath,
    required this.fallbackIcon,
    this.borderRadius = 16,
  });

  final String label;
  final String? assetPath;
  final IconData fallbackIcon;
  final double borderRadius;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final artSize = (constraints.biggest.shortestSide - 12)
              .clamp(44.0, 224.0)
              .toDouble();
          return Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(borderRadius),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  PipeBuyerColors.studioSlateTop,
                  PipeBuyerColors.studioSlate,
                  PipeBuyerColors.studioSlateDeep,
                ],
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: Center(
              child: IndustrialAssetIcon(
                label: label,
                assetPath: assetPath,
                size: artSize,
                borderRadius: borderRadius == 0 ? 14 : borderRadius - 2,
                fit: BoxFit.contain,
                fallback: Icon(
                  fallbackIcon,
                  size: artSize * .44,
                  color: Colors.white,
                ),
              ),
            ),
          );
        },
      );
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    this.assetPath,
    required this.label,
    this.mobileGrid = false,
    required this.color,
    required this.onTap,
  });

  final bool mobileGrid;
  final IconData icon;
  final String? assetPath;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    if (mobileGrid) {
      final path = assetPath;
      return MobileHomeTile(
        label: label,
        leading: Container(
          width: 36,
          height: 36,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: PipeBuyerIosTokens.canvas,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: PipeBuyerIosTokens.border),
          ),
          child: path != null && path.endsWith('.png')
              ? Image.asset(
                  path,
                  width: 36,
                  height: 36,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Icon(icon, color: color),
                )
              : IndustrialAssetIcon(
                  label: label,
                  assetPath: path,
                  size: 36,
                  fallback: Icon(icon, color: color),
                ),
        ),
        onTap: onTap,
      );
    }
    final (description, actionLabel) = switch (label) {
      'Browse marketplace' => (
          'Shop pipe, OCTG, machinery & site buildings',
          'Explore listings'
        ),
      'Create listing' => (
          'Sell, auction or post a wanted RFQ',
          'Start listing'
        ),
      'Timed auctions' => (
          'Live Timed Buying bids & reserve pricing',
          'View Timed Buying'
        ),
      'Dispatch services' => (
          'Carrier freight quotes, jobs & fleet tools',
          'Open Dispatch'
        ),
      'Search for services' => (
          'Oil & Gas providers, training & crew hotels',
          'Search directory'
        ),
      'List services' => (
          'Priority Verified placement in Oilfield Directory',
          'List business'
        ),
      'Commercial insurance' => (
          'MSA-ready fleet, rig, cargo & liability rates',
          'Compare rates'
        ),
      'Shop tools & gear' => (
          'Pipe wrenches, welding, rigging & FR gear',
          'Shop store'
        ),
      'Partner with us' => (
          'Brand sponsorships, OEM deals & advertising',
          'Advertise brand'
        ),
      _ => ('Open Pipe Buyer services', 'Continue'),
    };
    return PipeBuyerInteractiveCard(
      onTap: onTap,
      borderRadius: 16,
      hoverBorderColor: color,
      child: LayoutBuilder(
        builder: (context, cardConstraints) {
          final compactTile = cardConstraints.maxWidth < 235;
          final iconBoxSize = compactTile ? 44.0 : 56.0;
          return ConstrainedBox(
            constraints: BoxConstraints(minHeight: compactTile ? 82 : 90),
            child: Padding(
              padding: EdgeInsets.all(compactTile ? 10 : 12),
              child: Row(
                children: [
                  Container(
                    width: iconBoxSize,
                    height: iconBoxSize,
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: PipeBuyerColors.studioSlate,
                      borderRadius:
                          BorderRadius.circular(compactTile ? 11 : 13),
                      border: Border.all(color: PipeBuyerColors.studioRim),
                    ),
                    child: IndustrialAssetIcon(
                      label: label,
                      assetPath: assetPath,
                      size: iconBoxSize - 6,
                      borderRadius: compactTile ? 9 : 11,
                      fallback: Icon(
                        icon,
                        color: PipeBuyerColors.orange,
                        size: compactTile ? 20 : 24,
                      ),
                    ),
                  ),
                  SizedBox(width: compactTile ? 8 : 10),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: compactTile ? 12.5 : 14,
                            height: 1.15,
                            fontWeight: FontWeight.w900,
                            color: PipeBuyerColors.ink,
                          ),
                        ),
                        const Gap(3),
                        Text(
                          description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: compactTile ? 10.5 : 11.2,
                            height: 1.22,
                            color: PipeBuyerColors.slate,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const Gap(5),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                actionLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: color,
                                  fontSize: compactTile ? 10.5 : 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const Gap(3),
                            Icon(LucideIcons.arrowRight,
                                color: color, size: 12),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CompactHeading extends StatelessWidget {
  const _CompactHeading(this.title, {this.action, this.onAction});
  final String title;
  final String? action;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.fromLTRB(2, 18, 2, 10),
      child: Row(children: [
        Expanded(
            child: Text(title,
                style: const TextStyle(
                    fontSize: 17.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.2))),
        if (action != null && action!.isNotEmpty)
          TextButton(
            onPressed: onAction,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(action!),
                const Gap(4),
                const Icon(LucideIcons.arrowRight, size: 15),
              ],
            ),
          )
      ]));
}

class _FeaturedListings extends StatelessWidget {
  const _FeaturedListings({
    required this.regulatedListingsEnabled,
    this.mobileGrid = false,
    required this.onBrowse,
    required this.onList,
    required this.saved,
    required this.onSaved,
  });

  final bool mobileGrid;
  final bool regulatedListingsEnabled;
  final VoidCallback onBrowse;
  final VoidCallback onList;
  final Set<String> saved;
  final ValueChanged<MarketplaceListing> onSaved;

  @override
  Widget build(BuildContext context) =>
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('public_listings')
            .where('status', isEqualTo: 'active')
            .limit(8)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _HomeFeedNotice(
              icon: LucideIcons.cloudOff,
              message: 'Featured listings could not be loaded.',
              action: 'Browse marketplace',
              onAction: onBrowse,
            );
          }
          if (!snapshot.hasData) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: PipeBuyerListingSkeletonGrid(count: 4),
            );
          }
          final live = snapshot.data!.docs
              .map((doc) {
                try {
                  return MarketplaceListing.fromFirestore(doc);
                } catch (_) {
                  return null;
                }
              })
              .whereType<MarketplaceListing>()
              .where((listing) =>
                  listing.transactionType != 'Auction' &&
                  (listing.category != 'Site & Property' ||
                      regulatedListingsEnabled))
              .take(4)
              .toList(growable: false);
          if (live.isEmpty) {
            return _HomeFoundingInventoryShowcase(
              mobileGrid: mobileGrid,
              onBrowse: onBrowse,
              onList: onList,
              hasLiveListings: false,
            );
          }
          return LayoutBuilder(
            builder: (context, constraints) {
              if (live.length == 1 &&
                  constraints.maxWidth >= 760 &&
                  !mobileGrid) {
                final item = live.first;
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 5,
                      child: _ListingCard(
                        mobileGrid: mobileGrid,
                        listing: item,
                        saved: saved.contains(item.id),
                        onSaved: () => onSaved(item),
                        isGrid: true,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      flex: 7,
                      child: _HomeFoundingInventoryShowcase(
                        mobileGrid: mobileGrid,
                        onBrowse: onBrowse,
                        onList: onList,
                        hasLiveListings: true,
                      ),
                    ),
                  ],
                );
              }
              final crossAxisCount = mobileGrid
                  ? MarketplaceMobileHome.columns(context)
                  : constraints.maxWidth >= 1040
                      ? 4
                      : constraints.maxWidth >= 760
                          ? 3
                          : (constraints.maxWidth >= 360 ? 2 : 1);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AlignedGridView.count(
                    crossAxisCount: crossAxisCount,
                    mainAxisSpacing: mobileGrid ? 10 : 14,
                    crossAxisSpacing: mobileGrid ? 10 : 14,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: live.length,
                    itemBuilder: (context, index) {
                      final item = live[index];
                      return _ListingCard(
                        mobileGrid: mobileGrid,
                        listing: item,
                        saved: saved.contains(item.id),
                        onSaved: () => onSaved(item),
                        isGrid: true,
                      );
                    },
                  ),
                  if (live.length < 4) ...[
                    const SizedBox(height: 12),
                    _HomeFoundingInventoryShowcase(
                      mobileGrid: mobileGrid,
                      onBrowse: onBrowse,
                      onList: onList,
                      hasLiveListings: true,
                    ),
                  ],
                ],
              );
            },
          );
        },
      );
}

class _HomeFeedNotice extends StatelessWidget {
  const _HomeFeedNotice({
    required this.icon,
    required this.message,
    required this.action,
    required this.onAction,
  });

  final IconData icon;
  final String message;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(icon, color: _muted),
              const SizedBox(width: 10),
              Expanded(child: Text(message)),
              TextButton(onPressed: onAction, child: Text(action)),
            ],
          ),
        ),
      );
}

class _HomeFoundingInventoryShowcase extends StatelessWidget {
  const _HomeFoundingInventoryShowcase({
    required this.onBrowse,
    required this.onList,
    this.hasLiveListings = false,
    this.mobileGrid = false,
  });

  final bool mobileGrid;
  final VoidCallback onBrowse;
  final VoidCallback onList;
  final bool hasLiveListings;

  @override
  Widget build(BuildContext context) {
    if (mobileGrid) {
      return Padding(
        padding: const EdgeInsets.all(10),
        child: MarketplaceMobileHome.tileGrid(context, [
          MobileHomeTile(
              label: 'Publish inventory',
              leading: const Icon(Icons.add_box_outlined),
              onTap: onList),
          MobileHomeTile(
              label: 'Post Wanted / RFQ',
              leading: const Icon(Icons.campaign_outlined),
              onTap: () => MarketplaceNavigation.goToWanted(context)),
          MobileHomeTile(
              label: 'Search directory',
              leading: const Icon(Icons.groups_outlined),
              onTap: () => MarketplaceNavigation.openSearchServices(context)),
          MobileHomeTile(
              label: 'Browse marketplace',
              leading: const Icon(Icons.search),
              onTap: onBrowse),
        ]),
      );
    }
    return Container(
      key: const Key('home_founding_inventory_card'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFDCE5EF)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D0F172A),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: PipeBuyerColors.orangeSoft,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: PipeBuyerColors.orange.withValues(alpha: 0.35),
                  ),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      LucideIcons.packagePlus,
                      size: 13,
                      color: PipeBuyerColors.orangePressed,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'FOUNDING SELLER ONBOARDING',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.6,
                        color: PipeBuyerColors.orangePressed,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: const Color(0xFFBFDBFE)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      LucideIcons.building2,
                      size: 13,
                      color: Color(0xFF1D4ED8),
                    ),
                    SizedBox(width: 6),
                    Text(
                      '63,000+ LIVE DIRECTORY COMPANIES',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.6,
                        color: Color(0xFF1D4ED8),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            hasLiveListings
                ? 'Explore our Demo Showcase Listing — or publish your own inventory next.'
                : 'No active listings yet.',
            style: const TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w900,
              color: PipeBuyerColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            hasLiveListings
                ? 'Click the Demo Listing to see how Pipe Buyer presents OCTG tally specs, EMI inspection certs, structured offers, and instant Dispatch hauling quotes — then list your own surplus pipe or equipment in minutes.'
                : 'Publish founding pipe, tubulars, or heavy equipment inventory to reach buyers across North America, post a Wanted / RFQ request, or search 63,000+ verified oilfield service providers right now.',
            style: const TextStyle(
              color: PipeBuyerColors.slate,
              fontSize: 12.5,
              height: 1.42,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: onList,
                style: FilledButton.styleFrom(
                  backgroundColor: PipeBuyerColors.orange,
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(LucideIcons.packagePlus, size: 16),
                label: const Text('Publish inventory'),
              ),
              OutlinedButton.icon(
                onPressed: () => MarketplaceNavigation.goToWanted(context),
                icon: const Icon(LucideIcons.megaphone, size: 16),
                label: const Text('Post Wanted / RFQ'),
              ),
              OutlinedButton.icon(
                onPressed: () =>
                    MarketplaceNavigation.openSearchServices(context),
                icon: const Icon(LucideIcons.building2, size: 16),
                label: const Text('Search 63,000+ Directory'),
              ),
              TextButton(
                onPressed: onBrowse,
                child: const Text('Browse marketplace'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BrowsePage extends StatefulWidget {
  const _BrowsePage(
      {required this.features,
      required this.search,
      required this.category,
      required this.saved,
      required this.onSearch,
      required this.onCategory,
      required this.onSaved,
      required this.onList,
      required this.onWanted});
  final Phase1FeatureFlags features;
  final String search;
  final String? category;
  final Set<String> saved;
  final ValueChanged<String> onSearch;
  final ValueChanged<String?> onCategory;
  final ValueChanged<MarketplaceListing> onSaved;
  final VoidCallback onList;
  final VoidCallback onWanted;

  @override
  State<_BrowsePage> createState() => _BrowsePageState();
}

bool _isNativeMobile(BuildContext context) =>
    !kIsWeb &&
    (Theme.of(context).platform == TargetPlatform.iOS ||
        Theme.of(context).platform == TargetPlatform.android);

class _BrowsePageState extends State<_BrowsePage> {
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> _documents = [];
  QueryDocumentSnapshot<Map<String, dynamic>>? _cursor;
  MarketplaceBrowseFilters _filters = const MarketplaceBrowseFilters();
  bool _loading = false;
  bool _hasMore = true;
  String? _loadError;
  int _queryGeneration = 0;
  Timer? _searchDebounce;
  int _gridColumns = 0;
  bool _specTableMode = false;
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.search);
    _loadPage(reset: true);
  }

  @override
  void didUpdateWidget(covariant _BrowsePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.search != widget.search &&
        _searchController.text != widget.search) {
      _searchController.value = TextEditingValue(
        text: widget.search,
        selection: TextSelection.collapsed(offset: widget.search.length),
      );
    }
    if (oldWidget.category != widget.category) {
      _filters = _filters.sanitizeForCategory(widget.category);
      _searchDebounce?.cancel();
      _loadPage(reset: true);
    } else if (marketplaceSearchNeedsServerReload(
        oldWidget.search, widget.search)) {
      _searchDebounce?.cancel();
      _searchDebounce = Timer(
        const Duration(milliseconds: 350),
        () {
          if (mounted) _loadPage(reset: true);
        },
      );
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Query<Map<String, dynamic>> _query() {
    Query<Map<String, dynamic>> query = FirebaseFirestore.instance
        .collection('public_listings')
        .where('status', isEqualTo: 'active');
    final searchToken = normalizeMarketplaceSearchQuery(widget.search);
    if (searchToken.isNotEmpty) {
      query = query.where('searchTokens', arrayContains: searchToken);
    }
    return query.orderBy('createdAt', descending: true);
  }

  Future<void> _loadPage({bool reset = false}) async {
    if (_loading && !reset) return;
    if (!reset && !_hasMore) return;
    final generation = reset ? ++_queryGeneration : _queryGeneration;
    setState(() {
      _loading = true;
      _loadError = null;
      if (reset) {
        _documents.clear();
        _cursor = null;
        _hasMore = true;
      }
    });
    try {
      final page = await loadFirestoreDocumentPage(
        _query(),
        after: reset ? null : _cursor,
      );
      if (!mounted || generation != _queryGeneration) return;
      final merged = appendUniqueById(
          reset
              ? const <QueryDocumentSnapshot<Map<String, dynamic>>>[]
              : _documents,
          page.documents,
          (document) => document.id);
      setState(() {
        _documents
          ..clear()
          ..addAll(merged);
        _cursor = page.cursor;
        _hasMore = page.hasMore;
      });
    } on FirebaseException catch (error) {
      if (!mounted || generation != _queryGeneration) return;
      setState(() => _loadError = error.code == 'failed-precondition'
          ? 'Marketplace search is preparing its index. Try again shortly.'
          : 'Listings could not be loaded. Check your connection and retry.');
    } catch (_) {
      if (mounted && generation == _queryGeneration) {
        setState(() => _loadError =
            'Listings could not be loaded. Check your connection and retry.');
      }
    } finally {
      if (mounted && generation == _queryGeneration) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final liveListings =
        _documents.map(MarketplaceListing.fromFirestore).toList();
    final activeNormalizedCategory = widget.category == null
        ? null
        : normalizeMarketplaceCategory(widget.category);
    final results = liveListings.where((item) {
      if (item.details['status'] != 'active' ||
          item.transactionType == 'Auction') {
        return false;
      }
      if (item.category == 'Site & Property' &&
          !widget.features.regulatedListings) {
        return false;
      }
      if (activeNormalizedCategory != null &&
          item.category != activeNormalizedCategory) {
        return false;
      }
      if (_filters.transactionType != null &&
          item.transactionType != _filters.transactionType) {
        return false;
      }
      if (_filters.productType != null &&
          item.productType.trim().toLowerCase() !=
              _filters.productType!.trim().toLowerCase()) {
        return false;
      }
      if (!matchesCategoryConditionFilter(
        listingCondition: item.condition,
        filterCondition: _filters.condition,
        activeCategory: activeNormalizedCategory,
      )) {
        return false;
      }
      if (!matchesPipeBandFilter(
        listingPipeBand: '${item.details['pipeBand'] ?? ''}',
        filterPipeBand: _filters.pipeBand,
        fallbackCondition: isPipeOrTubularListing(
          category: item.category,
          productType: item.productType,
        )
            ? item.condition
            : null,
      )) {
        return false;
      }
      if (_filters.pipeSize != null) {
        final rawSize = '${item.details['pipeSize'] ?? ''}'.trim().toLowerCase();
        final wantedSize = _filters.pipeSize!.trim().toLowerCase();
        final quoteVariant = wantedSize.replaceAll(' in', '"');
        final bareVariant = wantedSize.replaceAll(' in', '');
        final titleLower = item.title.toLowerCase();
        if (rawSize != wantedSize &&
            !titleLower.contains(wantedSize) &&
            !titleLower.contains(quoteVariant) &&
            !RegExp(
              '(^|[^0-9/-])${RegExp.escape(bareVariant)}(["\\s]|in\\b)',
            ).hasMatch(titleLower)) {
          return false;
        }
      }
      if (!matchesPipeGradeToken(
        '${item.details['pipeGrade'] ?? ''} ${item.title}',
        _filters.pipeGrade,
      )) {
        return false;
      }
      if (_filters.equipmentMake != null) {
        final makeToken =
            _filters.equipmentMake!.split('/').first.trim().toLowerCase();
        final haystack =
            '${item.details['brand'] ?? ''} ${item.details['model'] ?? ''} ${item.title}'
                .toLowerCase();
        if (!haystack.contains(makeToken)) return false;
      }
      if (_filters.minimumYear != null) {
        final yr = int.tryParse('${item.details['modelYear'] ?? ''}');
        if (yr == null || yr < _filters.minimumYear!) return false;
      }
      if (_filters.maximumHours != null) {
        final hrs = num.tryParse('${item.details['machineHours'] ?? ''}');
        if (hrs == null || hrs > _filters.maximumHours!) return false;
      }
      if (_filters.propertyOffering != null) {
        final offering =
            '${item.details['propertyOffering'] ?? ''}'.trim().toLowerCase();
        if (offering != _filters.propertyOffering!.trim().toLowerCase()) {
          return false;
        }
      }
      if (_filters.minimumAcres != null) {
        final acres = (item.details['landAreaAcres'] as num?)?.toDouble() ??
            ((item.details['landAreaInputUnit'] == 'Acres')
                ? (item.details['landAreaInputValue'] as num?)?.toDouble()
                : null);
        if (acres == null || acres < _filters.minimumAcres!) return false;
      }
      if (_filters.inspectedOnly &&
          !isVerifiedOrCompletedPipeInspection(
            '${item.details['inspectionStatus'] ?? ''}',
          )) {
        return false;
      }
      if (_filters.minimumPrice != null &&
          (item.numericPrice == null ||
              item.numericPrice! < _filters.minimumPrice!)) {
        return false;
      }
      if (_filters.maximumPrice != null &&
          (item.numericPrice == null ||
              item.numericPrice! > _filters.maximumPrice!)) {
        return false;
      }
      return true;
    }).toList();
    if (normalizeMarketplaceSearchQuery(widget.search).isNotEmpty ||
        _filters.sort != MarketplaceBrowseSort.newest) {
      results.sort((a, b) => switch (_filters.effectiveSort) {
            MarketplaceBrowseSort.newest => (b.createdAt ?? DateTime(2000))
                .compareTo(a.createdAt ?? DateTime(2000)),
            MarketplaceBrowseSort.priceLowToHigh =>
              (a.numericPrice ?? double.infinity)
                  .compareTo(b.numericPrice ?? double.infinity),
            MarketplaceBrowseSort.priceHighToLow =>
              (b.numericPrice ?? double.negativeInfinity)
                  .compareTo(a.numericPrice ?? double.negativeInfinity),
          });
    }
    return MarketplaceScrollableHeaderLayout(
      headerMaxFraction: 0.62,
      header: Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 6),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (_isNativeMobile(context)) ...[
              Container(
                padding: const EdgeInsets.all(3),
                margin: const EdgeInsets.only(bottom: 7),
                decoration: BoxDecoration(
                  color: const Color(0xFFE9EFF5),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Row(
                  children: [
                    for (final tabLabel in const [
                      'Pipe & Tubing',
                      'Materials & Others',
                    ])
                      Expanded(
                        child: GestureDetector(
                          onTap: () => widget.onCategory(
                            activeNormalizedCategory == tabLabel
                                ? null
                                : tabLabel,
                          ),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            decoration: BoxDecoration(
                              color: activeNormalizedCategory == tabLabel
                                  ? Colors.white
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(8.5),
                              boxShadow: activeNormalizedCategory == tabLabel
                                  ? const [
                                      BoxShadow(
                                        color: Color(0x140A2136),
                                        blurRadius: 4,
                                        offset: Offset(0, 1),
                                      ),
                                    ]
                                  : null,
                            ),
                            child: Text(
                              tabLabel,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: activeNormalizedCategory == tabLabel
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                                color: activeNormalizedCategory == tabLabel
                                    ? PipeBuyerIosTokens.orange
                                    : PipeBuyerIosTokens.slate,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
            LayoutBuilder(
              builder: (context, barConstraints) {
                final width = barConstraints.maxWidth;
                final wideBar = width >= 900;
                final phone =
                    width < MarketplaceAdaptiveLayout.compactBreakpoint;
                final actionsPerRow = width >= 290 &&
                        MediaQuery.textScalerOf(context).scale(14) <= 21
                    ? 2
                    : 1;
                final searchBox = TextField(
                  controller: _searchController,
                  onChanged: widget.onSearch,
                  decoration: InputDecoration(
                    isDense: !phone,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: phone ? 14 : 11,
                    ),
                    prefixIcon: const Icon(Icons.search, size: 20),
                    suffixIcon: widget.search.trim().isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            onPressed: () {
                              _searchController.clear();
                              widget.onSearch('');
                            },
                            icon: const Icon(Icons.close_rounded, size: 18),
                          ),
                    hintText: phone
                        ? 'Find pipe, band color, or equipment'
                        : 'Search pipe (2-7/8, L-80, Yellow band), pumps, rigs, or location…',
                  ),
                );
                final buttonStyle = FilledButton.styleFrom(
                  minimumSize: const Size(0, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                );
                final actions = <Widget>[
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    onPressed: () => _showCategoryPicker(
                      context,
                      widget.category,
                      widget.features.regulatedListings,
                      widget.onCategory,
                    ),
                    icon: const Icon(Icons.grid_view_rounded, size: 18),
                    label: Text(widget.category ?? 'All categories'),
                  ),
                  FilledButton.tonalIcon(
                    style: buttonStyle,
                    onPressed: _showFilters,
                    icon: Badge(
                      isLabelVisible: _filters.activeCount > 0,
                      label: Text(_filters.activeCount.toString()),
                      child: const Icon(Icons.tune_rounded, size: 19),
                    ),
                    label: const Text('Filters'),
                  ),
                  FilledButton.tonalIcon(
                    key: const Key('browse_save_search_alert_btn'),
                    style: buttonStyle,
                    onPressed: _openSavedSearchAlertsModal,
                    icon: const Icon(
                      Icons.notifications_active_outlined,
                      size: 19,
                    ),
                    label: const Text('Alerts'),
                  ),
                  FilledButton.tonalIcon(
                    style: buttonStyle,
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const MarketplaceMapSheet(),
                      ),
                    ),
                    icon: const Icon(Icons.map_outlined, size: 19),
                    label: const Text('Map'),
                  ),
                  FilledButton.tonalIcon(
                    style: buttonStyle,
                    onPressed: () => showMarketplaceListingLegend(context),
                    icon: const Icon(Icons.info_outline_rounded, size: 19),
                    label: const Text('Color key'),
                  ),
                ];
                final filterControls = _isNativeMobile(context)
                    ? DecoratedBox(
                        decoration: BoxDecoration(
                          color: PipeBuyerIosTokens.card,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: PipeBuyerIosTokens.border),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: MarketplaceMobileHome.tileGrid(context, [
                            MarketplaceActionTile(
                              compact: true,
                              action: MarketplaceMenuAction(
                                label: widget.category ?? 'All categories',
                                asset: 'pipe_buyer_action_browse.webp',
                                icon: Icons.grid_view_rounded,
                                selected: widget.category != null,
                                onTap: () => _showCategoryPicker(
                                  context,
                                  widget.category,
                                  widget.features.regulatedListings,
                                  widget.onCategory,
                                ),
                              ),
                            ),
                            MarketplaceActionTile(
                              compact: true,
                              leading: Badge(
                                isLabelVisible: _filters.activeCount > 0,
                                label: Text('${_filters.activeCount}'),
                                child: ExcludeSemantics(
                                  child: Image.asset(
                                    'assets/images/pipe_buyer_directory_options.webp',
                                    errorBuilder: (_, __, ___) => const Icon(Icons.tune_rounded, size: 23),
                                  ),
                                ),
                              ),
                              action: MarketplaceMenuAction(
                                label: 'Filters',
                                asset: 'pipe_buyer_directory_options.webp',
                                icon: Icons.tune_rounded,
                                selected: _filters.activeCount > 0,
                                onTap: _showFilters,
                              ),
                            ),
                            MarketplaceActionTile(
                              key: const Key('browse_save_search_alert_btn'),
                              compact: true,
                              action: MarketplaceMenuAction(
                                label: 'Alerts',
                                asset: 'pipe_buyer_browse_alerts.webp',
                                icon: Icons.notifications_outlined,
                                selected: false,
                                onTap: _openSavedSearchAlertsModal,
                              ),
                            ),
                            MarketplaceActionTile(
                              compact: true,
                              action: MarketplaceMenuAction(
                                label: 'Map',
                                asset: 'pipe_buyer_browse_map.webp',
                                icon: Icons.map_outlined,
                                selected: false,
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => const MarketplaceMapSheet(),
                                  ),
                                ),
                              ),
                            ),
                            MarketplaceActionTile(
                              compact: true,
                              action: MarketplaceMenuAction(
                                label: 'Color key',
                                asset: 'pipe_buyer_browse_color_key.webp',
                                icon: Icons.info_outline,
                                selected: false,
                                onTap: () =>
                                    showMarketplaceListingLegend(context),
                              ),
                            ),
                            MarketplaceActionTile(
                              compact: true,
                              action: MarketplaceMenuAction(
                                label: 'List Now',
                                asset: 'pipe_buyer_action_sell.webp',
                                icon: Icons.add_box_outlined,
                                selected: false,
                                onTap: widget.onList,
                              ),
                            ),
                          ]),
                        ),
                      )
                    : Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: phone
                            ? [
                                for (final action in actions.take(4))
                                  SizedBox(
                                    width: (width - (actionsPerRow - 1) * 8) /
                                        actionsPerRow,
                                    child: action,
                                  ),
                                actions.last,
                              ]
                            : actions,
                      );
                if (wideBar) {
                  return Row(
                    children: [
                      Expanded(flex: 2, child: searchBox),
                      const SizedBox(width: 10),
                      Flexible(flex: 3, child: filterControls),
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    searchBox,
                    const SizedBox(height: 8),
                    filterControls,
                  ],
                );
              },
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${results.length} shown • ${_documents.length} loaded',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  key: const Key('browse_spec_table_toggle'),
                  onPressed: () =>
                      setState(() => _specTableMode = !_specTableMode),
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    minimumSize: const Size(0, 36),
                    backgroundColor: _specTableMode
                        ? PipeBuyerColors.orangeSoft
                        : Colors.white,
                    foregroundColor: _specTableMode
                        ? PipeBuyerColors.orangePressed
                        : PipeBuyerColors.ink,
                    side: BorderSide(
                      color: _specTableMode
                          ? PipeBuyerColors.orange
                          : PipeBuyerIosTokens.border,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                  ),
                  icon: Icon(
                    _specTableMode
                        ? Icons.grid_view_rounded
                        : Icons.table_rows_outlined,
                    size: 15,
                  ),
                  label: Text(
                    _specTableMode ? 'Grid Cards' : 'Spec Table',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            if (!_specTableMode || widget.category != null) ...[
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (!_specTableMode)
                    MarketplaceGridDensityBar(
                      mobileBrowse: _isNativeMobile(context),
                      selectedColumns: _gridColumns,
                      onChanged: (cols) => setState(() => _gridColumns = cols),
                    ),
                  if (widget.category != null)
                    ActionChip(
                      avatar: const Icon(Icons.close, size: 15),
                      label: Text(
                        widget.category!,
                        style: const TextStyle(fontSize: 11),
                      ),
                      onPressed: () => widget.onCategory(null),
                    ),
                ],
              ),
            ],
            if (activeNormalizedCategory == 'Site & Property') ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: PipeBuyerIosTokens.border),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.real_estate_agent_outlined,
                      color: PipeBuyerColors.orange,
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Real Estate & Brokerage Hub (0% Commission)',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                              color: PipeBuyerColors.ink,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Preview MLS® sample listings or apply for brokerage listing rights.',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: PipeBuyerColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.tonal(
                      onPressed: () =>
                          MarketplaceNavigation.openRealEstateHub(context),
                      child: const Text('Open Hub'),
                    ),
                  ],
                ),
              ),
            ],
            if (activeNormalizedCategory == 'Pipe & Tubing' ||
                _filters.pipeBand != null) ...[
              const SizedBox(height: 8),
              PipeBandQuickFilterBar(
                selectedPipeBand: _filters.pipeBand,
                inspectedOnly: _filters.inspectedOnly,
                onSelectPipeBand: (nextBand) => _applyFilters(
                  nextBand == null
                      ? _filters.copyWith(clearPipeBand: true)
                      : _filters.copyWith(pipeBand: nextBand),
                ),
                onToggleInspected: (checked) => _applyFilters(
                  _filters.copyWith(inspectedOnly: checked),
                ),
                onOpenGuide: () => showPipeBandReferenceSheet(context),
              ),
            ] else if (activeNormalizedCategory != null) ...[
              const SizedBox(height: 8),
              _CategoryQuickTypeFilterBar(
                category: activeNormalizedCategory,
                selectedType: _filters.productType,
                onSelectType: (nextType) => _applyFilters(
                  nextType == null
                      ? _filters.copyWith(clearProductType: true)
                      : _filters.copyWith(productType: nextType),
                ),
                onOpenFullTable: _showFilters,
              ),
            ],
            if (_filters.activeCount > 0) ...[
              const SizedBox(height: 8),
              Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (_filters.productType != null)
                      InputChip(
                          label: Text(_filters.productType!),
                          onDeleted: () => _applyFilters(
                              _filters.copyWith(clearProductType: true))),
                    if (_filters.transactionType != null)
                      InputChip(
                          label: Text(_filters.transactionType!),
                          onDeleted: () => _applyFilters(
                              _filters.copyWith(clearTransactionType: true))),
                    if (_filters.condition != null)
                      InputChip(
                          label: Text(_filters.condition!),
                          onDeleted: () => _applyFilters(
                              _filters.copyWith(clearCondition: true))),
                    if (_filters.pipeBand != null)
                      InputChip(
                          avatar:
                              resolvePipeBandPreset(_filters.pipeBand) == null
                                  ? null
                                  : PipeBandSwatch(
                                      preset: resolvePipeBandPreset(
                                          _filters.pipeBand)!,
                                      width: 18,
                                      height: 11,
                                    ),
                          label: Text(
                            resolvePipeBandPreset(_filters.pipeBand)
                                    ?.shortBadgeLabel ??
                                _filters.pipeBand!,
                          ),
                          onDeleted: () => _applyFilters(
                              _filters.copyWith(clearPipeBand: true))),
                    if (_filters.pipeSize != null)
                      InputChip(
                          label: Text('OD: ${_filters.pipeSize!}'),
                          onDeleted: () => _applyFilters(
                              _filters.copyWith(clearPipeSize: true))),
                    if (_filters.pipeGrade != null)
                      InputChip(
                          label: Text('Grade: ${_filters.pipeGrade!}'),
                          onDeleted: () => _applyFilters(
                              _filters.copyWith(clearPipeGrade: true))),
                    if (_filters.equipmentMake != null)
                      InputChip(
                          label: Text('Make: ${_filters.equipmentMake!}'),
                          onDeleted: () => _applyFilters(
                              _filters.copyWith(clearEquipmentMake: true))),
                    if (_filters.minimumYear != null)
                      InputChip(
                          label: Text('${_filters.minimumYear!}+ yr'),
                          onDeleted: () => _applyFilters(
                              _filters.copyWith(clearMinimumYear: true))),
                    if (_filters.maximumHours != null)
                      InputChip(
                          label: Text('≤ ${_filters.maximumHours!} hrs'),
                          onDeleted: () => _applyFilters(
                              _filters.copyWith(clearMaximumHours: true))),
                    if (_filters.propertyOffering != null)
                      InputChip(
                          label: Text(_filters.propertyOffering!),
                          onDeleted: () => _applyFilters(
                              _filters.copyWith(clearPropertyOffering: true))),
                    if (_filters.minimumAcres != null)
                      InputChip(
                          label: Text('${_filters.minimumAcres!.toInt()}+ ac'),
                          onDeleted: () => _applyFilters(
                              _filters.copyWith(clearMinimumAcres: true))),
                    if (_filters.inspectedOnly)
                      InputChip(
                          avatar: const Icon(
                            Icons.verified_rounded,
                            size: 16,
                            color: Color(0xFF047857),
                          ),
                          label: const Text('Inspected / Certified'),
                          onDeleted: () => _applyFilters(
                              _filters.copyWith(inspectedOnly: false))),
                    if (_filters.minimumPrice != null)
                      InputChip(
                          label: Text(
                              'From ${marketplaceMoney(_filters.minimumPrice!)}'),
                          onDeleted: () => _applyFilters(
                              _filters.copyWith(clearMinimumPrice: true))),
                    if (_filters.maximumPrice != null)
                      InputChip(
                          label: Text(
                              'To ${marketplaceMoney(_filters.maximumPrice!)}'),
                          onDeleted: () => _applyFilters(
                              _filters.copyWith(clearMaximumPrice: true))),
                    if (_filters.sort != MarketplaceBrowseSort.newest)
                      InputChip(
                          label: Text(marketplaceBrowseSortLabel(_filters.sort)),
                          onDeleted: () => _applyFilters(_filters.copyWith(
                              sort: MarketplaceBrowseSort.newest))),
                    if (_filters.activeCount >= 2)
                      ActionChip(
                        visualDensity: VisualDensity.compact,
                        label: const Text(
                          'Clear all',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        onPressed: () =>
                            _applyFilters(const MarketplaceBrowseFilters()),
                      ),
                  ])
            ]
          ])),
      body: _buildResults(results),
    );
  }

  Widget _buildResults(List<MarketplaceListing> results) {
    if (_loading && _documents.isEmpty) {
      return const SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(14, 8, 14, 28),
        child: PipeBuyerListingSkeletonGrid(count: 8),
      );
    }
    if (_loadError != null && _documents.isEmpty) {
      return MarketplaceDataStateView(
        kind: MarketplaceDataStateKind.error,
        title: 'Marketplace listings could not be loaded',
        message: _loadError!,
        primaryLabel: 'Retry',
        primaryIcon: Icons.refresh,
        onPrimary: () => _loadPage(reset: true),
      );
    }
    if (results.isEmpty) {
      final wanted = _filters.transactionType == 'Wanted / Seeking';
      final hasDiscoveryFilter =
          normalizeMarketplaceSearchQuery(widget.search).isNotEmpty ||
              widget.category != null ||
              _filters.activeCount > 0;
      if (_documents.isEmpty && !hasDiscoveryFilter) {
        return MarketplaceDataStateView(
          kind: MarketplaceDataStateKind.empty,
          icon: Icons.inventory_2_outlined,
          title: 'No Marketplace listings yet',
          message:
              'Be the first to publish inventory on Pipe Buyer, or post a Wanted Ad so sellers know what you need.',
          primaryLabel: 'Create a listing',
          primaryIcon: Icons.add_box_outlined,
          onPrimary: widget.onList,
          secondaryLabel: 'Post a Wanted Ad',
          onSecondary: widget.onWanted,
        );
      }
      return MarketplaceDataStateView(
        kind: MarketplaceDataStateKind.empty,
        icon: wanted ? Icons.campaign_outlined : Icons.search_off_outlined,
        title:
            wanted ? 'No wanted ads match' : 'No listings match your filters',
        message: wanted
            ? 'Adjust the filters or check additional pages for buyer requests.'
            : 'Adjust the search or filters to broaden the Marketplace results.',
        primaryLabel: _hasMore ? 'Search more listings' : null,
        primaryIcon: Icons.expand_more_rounded,
        onPrimary: _hasMore && !_loading ? _loadPage : null,
      );
    }
    final screenWidth = MediaQuery.of(context).size.width;
    if (_specTableMode) {
      return RefreshIndicator(
        onRefresh: () => _loadPage(reset: true),
        child: _MarketplaceSpecTableView(
          activeCategory: widget.category,
          stacked: _isNativeMobile(context) ||
              MarketplaceAdaptiveLayout.usesPhoneLayout(screenWidth),
          results: results,
          saved: widget.saved,
          onSaved: widget.onSaved,
          hasMore: _hasMore,
          loading: _loading,
          onLoadMore: _loadPage,
        ),
      );
    }
    if (_isNativeMobile(context)) {
      return LayoutBuilder(builder: (context, constraints) {
        final columns = MarketplaceGridDensityBar.mobileColumns(
            constraints.maxWidth - 28,
            MediaQuery.textScalerOf(context).scale(16),
            _gridColumns);
        final total =
            MarketplaceGridDensityBar.paddedItemCount(results.length, columns);
        Widget buildTile(int index) {
          if (index >= results.length) {
            return ExcludeSemantics(
              child: Container(
                key: ValueKey('browse-empty-slot-$index'),
                height: 80,
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xffdce3eb)),
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            );
          }
          final item = results[index];
          return _ListingCard(
            listing: item,
            saved: widget.saved.contains(item.id),
            onSaved: () => widget.onSaved(item),
            isGrid: true,
            mobileGrid: true,
            thumbnailOnly: columns == 4,
          );
        }

        return RefreshIndicator(
          onRefresh: () => _loadPage(reset: true),
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 16),
                sliver: SliverList.builder(
                  itemCount: total ~/ columns,
                  itemBuilder: (context, row) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var column = 0; column < columns; column++) ...[
                          if (column > 0)
                            SizedBox(width: columns == 4 ? 6 : 10),
                          Expanded(child: buildTile(row * columns + column)),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              if (_hasMore)
                SliverToBoxAdapter(
                    child: Center(
                        child: OutlinedButton(
                  onPressed: _loading ? null : _loadPage,
                  child: Text(_loading ? 'Loading…' : 'Load more listings'),
                ))),
            ],
          ),
        );
      });
    }
    final effectiveCols =
        MarketplaceGridDensityBar.resolveColumns(screenWidth, _gridColumns);
    if (effectiveCols > 1) {
      return RefreshIndicator(
        onRefresh: () => _loadPage(reset: true),
        child: AlignedGridView.count(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 28),
          crossAxisCount: effectiveCols,
          crossAxisSpacing: 10,
          mainAxisSpacing: 12,
          itemCount: results.length + 1,
          itemBuilder: (context, index) {
            if (index == results.length) {
              return Center(
                child: _hasMore
                    ? OutlinedButton(
                        onPressed: _loading ? null : _loadPage,
                        child: Text(_loading ? 'Loading…' : 'Load more'),
                      )
                    : const SizedBox.shrink(),
              );
            }
            final item = results[index];
            return _ListingCard(
              listing: item,
              saved: widget.saved.contains(item.id),
              onSaved: () => widget.onSaved(item),
              isGrid: true,
            );
          },
        ),
      );
    }
    return RefreshIndicator(
        onRefresh: () => _loadPage(reset: true),
        child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            itemCount: results.length + 1,
            itemBuilder: (context, index) {
              if (index == results.length) {
                return Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                    child: _hasMore
                        ? OutlinedButton.icon(
                            onPressed: _loading ? null : _loadPage,
                            icon: _loading
                                ? const SizedBox.square(
                                    dimension: 18,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2))
                                : const Icon(Icons.expand_more),
                            label: Text(_loading
                                ? 'Loading more…'
                                : 'Load more listings'))
                        : const Center(
                            child: Text('You have reached the end.',
                                style: TextStyle(color: _muted))));
              }
              final item = results[index];
              return _ListingCard(
                  listing: item,
                  saved: widget.saved.contains(item.id),
                  onSaved: () => widget.onSaved(item));
            }));
  }

  void _applyFilters(MarketplaceBrowseFilters filters) {
    setState(() => _filters = filters);
    _loadPage(reset: true);
  }

  Future<void> _showFilters() async {
    final minimumController = TextEditingController(
        text: _filters.minimumPrice?.toStringAsFixed(2) ?? '');
    final maximumController = TextEditingController(
        text: _filters.maximumPrice?.toStringAsFixed(2) ?? '');
    var sheetCategory = widget.category == null
        ? null
        : normalizeMarketplaceCategory(widget.category);
    var draft = _filters.sanitizeForCategory(sheetCategory);
    String? errorMessage;
    final availableCategories = phase1MarketplaceCategories(
      regulatedListingsEnabled: widget.features.regulatedListings,
    ).map((c) => c.name).toList(growable: false);

    final result =
        await PipeBuyerAdaptiveModal.show<(String?, MarketplaceBrowseFilters)>(
            context: context,
            title: 'Category Filter Table',
            subtitle:
                'Tailored specifications & concise condition tiers for each category',
            builder: (sheetContext) => StatefulBuilder(
                builder: (context, setSheetState) => Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          MarketplaceCategoryFilterTable(
                            activeCategory: sheetCategory,
                            availableCategories: availableCategories,
                            draft: draft,
                            minimumController: minimumController,
                            maximumController: maximumController,
                            allPipeSizes: pipeNominalSizes,
                            onSwitchCategory: (nextCat) => setSheetState(() {
                              sheetCategory = nextCat;
                              draft = draft.sanitizeForCategory(nextCat);
                            }),
                            onDraftChanged: (nextDraft) =>
                                setSheetState(() => draft = nextDraft),
                          ),
                          if (errorMessage != null) ...[
                            const SizedBox(height: 10),
                            Text(errorMessage!,
                                style: const TextStyle(
                                    color: Colors.red,
                                    fontWeight: FontWeight.w700))
                          ],
                          const SizedBox(height: 16),
                          Row(children: [
                            Expanded(
                                child: OutlinedButton(
                                    onPressed: () => Navigator.pop(
                                        sheetContext,
                                        (
                                          sheetCategory,
                                          const MarketplaceBrowseFilters(),
                                        )),
                                    child: const Text('Clear filters'))),
                            const SizedBox(width: 10),
                            Expanded(
                                flex: 2,
                                child: FilledButton.icon(
                                    onPressed: () {
                                      final minimumText =
                                          minimumController.text.trim();
                                      final maximumText =
                                          maximumController.text.trim();
                                      final minimum = minimumText.isEmpty
                                          ? null
                                          : marketplaceMoneyValue(minimumText)
                                              ?.toDouble();
                                      final maximum = maximumText.isEmpty
                                          ? null
                                          : marketplaceMoneyValue(maximumText)
                                              ?.toDouble();
                                      if ((minimumText.isNotEmpty &&
                                              minimum == null) ||
                                          (maximumText.isNotEmpty &&
                                              maximum == null)) {
                                        setSheetState(() => errorMessage =
                                            'Enter valid numeric price amounts.');
                                        return;
                                      }
                                      var candidate = draft
                                          .sanitizeForCategory(sheetCategory)
                                          .copyWith(
                                            minimumPrice: minimum,
                                            clearMinimumPrice: minimum == null,
                                            maximumPrice: maximum,
                                            clearMaximumPrice: maximum == null,
                                          );
                                      final validation =
                                          candidate.validationMessage;
                                      if (validation != null) {
                                        setSheetState(
                                            () => errorMessage = validation);
                                        return;
                                      }
                                      if (candidate.hasPriceRange &&
                                          candidate.sort ==
                                              MarketplaceBrowseSort.newest) {
                                        candidate = candidate.copyWith(
                                            sort: MarketplaceBrowseSort
                                                .priceLowToHigh);
                                      }
                                      Navigator.pop(
                                          sheetContext,
                                          (sheetCategory, candidate));
                                    },
                                    icon: const Icon(Icons.check),
                                    label: const Text('Apply filter table')))
                          ])
                        ])));
    minimumController.dispose();
    maximumController.dispose();
    if (result != null && mounted) {
      final (chosenCategory, chosenFilters) = result;
      if (chosenCategory != widget.category) {
        setState(() => _filters = chosenFilters);
        widget.onCategory(chosenCategory);
      } else {
        _applyFilters(chosenFilters);
      }
    }
  }

  static Future<void> _showCategoryPicker(
      BuildContext context,
      String? selected,
      bool regulatedListingsEnabled,
      ValueChanged<String?> onCategory) async {
    final value = await PipeBuyerAdaptiveModal.show<String?>(
      context: context,
      title: 'Browse categories',
      subtitle: 'Pick an equipment, pipe or site category',
      builder: (modalContext) => AlignedGridView.count(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: MediaQuery.sizeOf(modalContext).width > 600 ? 4 : 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        itemCount: phase1MarketplaceCategories(
              regulatedListingsEnabled: regulatedListingsEnabled,
            ).length +
            1,
        itemBuilder: (itemContext, index) {
          final categories = phase1MarketplaceCategories(
            regulatedListingsEnabled: regulatedListingsEnabled,
          );
          if (index == 0) {
            return SizedBox(
              height: 124,
              child: _CategoryPickerTile(
                label: 'All listings',
                icon: LucideIcons.layoutGrid,
                selected: selected == null,
                onTap: () => Navigator.pop(itemContext, '__all__'),
              ),
            );
          }
          final item = categories[index - 1];
          return SizedBox(
            height: 124,
            child: _CategoryPickerTile(
              label: item.name,
              icon: item.icon,
              selected: selected == item.name,
              onTap: () => Navigator.pop(itemContext, item.name),
            ),
          );
        },
      ),
    );
    if (value == '__all__') onCategory(null);
    if (value != null && value != '__all__') onCategory(value);
  }

  String _currentSearchAlertLabel() {
    final parts = <String>[];
    final q = widget.search.trim();
    if (q.isNotEmpty) parts.add('"$q"');
    if (widget.category != null && widget.category!.trim().isNotEmpty) {
      parts.add(widget.category!.trim());
    }
    if (_filters.transactionType != null) {
      parts.add(_filters.transactionType!);
    }
    if (_filters.condition != null) {
      parts.add(_filters.condition!);
    }
    if (_filters.pipeBand != null) {
      parts.add(
        resolvePipeBandPreset(_filters.pipeBand)?.shortBadgeLabel ??
            _filters.pipeBand!,
      );
    }
    if (_filters.inspectedOnly) {
      parts.add('Inspected');
    }
    if (parts.isEmpty) return 'All live inventory alerts';
    final joined = parts.join(' • ');
    return joined.length <= 180 ? joined : joined.substring(0, 180);
  }

  List<String> _currentSearchAlertKeywords() {
    final tokens = <String>[];
    void addTokens(String? raw) {
      if (raw == null || raw.trim().isEmpty) return;
      for (final word in raw
          .toLowerCase()
          .split(RegExp(r'[^a-z0-9./-]+'))
          .map((item) => item.trim())
          .where((item) => item.length >= 2)) {
        if (!tokens.contains(word) && tokens.length < 10) {
          tokens.add(word);
        }
      }
    }

    addTokens(widget.search);
    addTokens(widget.category);
    addTokens(_filters.condition);
    addTokens(_filters.transactionType);
    if (tokens.isEmpty) {
      tokens.add('pipe');
    }
    return tokens;
  }

  Future<void> _saveCurrentSearchAlert(BuildContext sheetContext) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      PipeFeedback.show(
        context,
        message: 'Sign in to save keyword & search alerts.',
        tone: PipeStatusTone.warning,
      );
      return;
    }
    final label = _currentSearchAlertLabel();
    final keywords = _currentSearchAlertKeywords();
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('watch_keywords')
          .add({
        'keywords': keywords,
        'label': label,
        'enabled': true,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (!mounted) return;
      PipeFeedback.show(
        context,
        message: 'Search alert saved: $label',
        tone: PipeStatusTone.success,
      );
    } catch (_) {
      if (!mounted) return;
      PipeFeedback.show(
        context,
        message: 'Could not save search alert right now. Try again.',
        tone: PipeStatusTone.error,
      );
    }
  }

  Future<void> _openSavedSearchAlertsModal() async {
    final user = FirebaseAuth.instance.currentUser;
    await PipeBuyerAdaptiveModal.show<void>(
      context: context,
      title: 'Saved Search & Keyword Alerts',
      subtitle:
          'Get notified when matching pipe, tubulars, or heavy equipment hits the market',
      builder: (sheetContext) {
        final currentLabel = _currentSearchAlertLabel();
        final currentKeywords = _currentSearchAlertKeywords();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFDCE5EF)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'CURRENT SEARCH FILTER',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.6,
                      color: PipeBuyerColors.orangePressed,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    currentLabel,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: PipeBuyerColors.ink,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: currentKeywords
                        .map(
                          (kw) => Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(999),
                              border:
                                  Border.all(color: const Color(0xFFCBD5E1)),
                            ),
                            child: Text(
                              kw,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    key: const Key('confirm_save_search_alert_btn'),
                    onPressed: () => _saveCurrentSearchAlert(sheetContext),
                    style: FilledButton.styleFrom(
                      backgroundColor: PipeBuyerColors.orange,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(
                      Icons.notifications_active_outlined,
                      size: 17,
                    ),
                    label: const Text('Save current search alert'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'YOUR SAVED ALERTS',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.6,
                color: PipeBuyerColors.slate,
              ),
            ),
            const SizedBox(height: 8),
            if (user == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'Sign in to view and manage your saved search alerts.',
                  style: TextStyle(color: _muted, fontSize: 12.5),
                ),
              )
            else
              StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('users')
                    .doc(user.uid)
                    .collection('watch_keywords')
                    .limit(20)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Center(
                        child: SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    );
                  }
                  final docs = snapshot.data!.docs;
                  if (docs.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        'No saved search alerts yet. Save your active search above to receive alerts when matching inventory is published.',
                        style: TextStyle(color: _muted, fontSize: 12.5),
                      ),
                    );
                  }
                  return Column(
                    children: docs.map((doc) {
                      final data = doc.data();
                      final label = '${data['label'] ?? 'Saved search'}'.trim();
                      final keywords = (data['keywords'] is List)
                          ? (data['keywords'] as List)
                              .map((e) => '$e'.trim())
                              .where((e) => e.isNotEmpty)
                              .toList()
                          : const <String>[];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          dense: true,
                          leading: const Icon(
                            Icons.notifications_active_rounded,
                            color: PipeBuyerColors.orange,
                            size: 20,
                          ),
                          title: Text(
                            label,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                          ),
                          subtitle: keywords.isEmpty
                              ? null
                              : Text(
                                  'Keywords: ${keywords.join(', ')}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 11.5),
                                ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              TextButton(
                                onPressed: () {
                                  final query = keywords.join(' ');
                                  _searchController.text = query;
                                  widget.onSearch(query);
                                  Navigator.of(sheetContext).pop();
                                },
                                child: const Text('Apply'),
                              ),
                              IconButton(
                                tooltip: 'Remove alert',
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  size: 18,
                                ),
                                onPressed: () => doc.reference.delete(),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
          ],
        );
      },
    );
  }
}

class _CategoryQuickTypeFilterBar extends StatelessWidget {
  const _CategoryQuickTypeFilterBar({
    required this.category,
    required this.selectedType,
    required this.onSelectType,
    required this.onOpenFullTable,
  });

  final String category;
  final String? selectedType;
  final ValueChanged<String?> onSelectType;
  final VoidCallback onOpenFullTable;

  @override
  Widget build(BuildContext context) {
    final profile = marketplaceFilterProfileFor(category);
    if (profile.productTypes.isEmpty) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(10, 7, 10, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: const Color(0xFFD8E0E9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(profile.icon, size: 15, color: PipeBuyerColors.ink),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  profile.tableTitle.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.45,
                    color: PipeBuyerColors.ink,
                  ),
                ),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(6),
                onTap: onOpenFullTable,
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  child: Text(
                    'All Specs →',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: PipeBuyerColors.orangePressed,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    visualDensity: VisualDensity.compact,
                    label: const Text(
                      'All',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    selected: selectedType == null,
                    onSelected: (_) => onSelectType(null),
                  ),
                ),
                for (final type in profile.productTypes)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      visualDensity: VisualDensity.compact,
                      label: Text(
                        type,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      selected: selectedType == type,
                      onSelected: (selected) =>
                          onSelectType(selected ? type : null),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MarketplaceSpecTableView extends StatelessWidget {
  const _MarketplaceSpecTableView({
    required this.results,
    required this.stacked,
    required this.saved,
    required this.onSaved,
    required this.hasMore,
    required this.loading,
    required this.onLoadMore,
    this.activeCategory,
  });

  final String? activeCategory;
  final List<MarketplaceListing> results;
  final bool stacked;
  final Set<String> saved;
  final ValueChanged<MarketplaceListing> onSaved;
  final bool hasMore;
  final bool loading;
  final VoidCallback onLoadMore;

  void _openListing(BuildContext context, MarketplaceListing item) {
    unawaited(openMarketplaceListingDetails(context, item));
  }

  String _cleanField(MarketplaceListing item, String key) {
    final val = '${item.details[key] ?? ''}'.trim();
    return val == 'null' ? '' : val;
  }

  String _primarySpecColumnHeading(String? normalizedCategory) {
    switch (normalizedCategory) {
      case 'Pipe & Tubing':
        return 'OD • WALL • GRADE • THREAD';
      case 'Materials & Others':
        return 'MATERIAL SPEC & CERT';
      case 'Heavy Equipment':
      case 'Transport & Hauling':
      case 'Site Support':
        return 'MAKE • YEAR • HOURS';
      case 'Oil & Gas Equipment':
      case 'Oilfield & Drilling':
        return 'MAKE / MODEL & CERT';
      case 'Tanks & Containers':
        return 'VESSEL TEST & CONDITION';
      case 'Site & Property':
        return 'OFFERING • ACRES • ZONING';
      default:
        return 'SPECS / CONDITION / QTY';
    }
  }

  String _secondaryColumnHeading(String? normalizedCategory) {
    switch (normalizedCategory) {
      case 'Pipe & Tubing':
        return 'BAND & JOINTS';
      case 'Materials & Others':
        return 'TYPE & LOT QTY';
      case 'Heavy Equipment':
      case 'Transport & Hauling':
      case 'Site Support':
        return 'UNIT TYPE & STATUS';
      case 'Site & Property':
        return 'PROPERTY TYPE';
      default:
        return 'CATEGORY & TYPE';
    }
  }

  String _tailoredPrimarySpecs(
    MarketplaceListing item,
    String? normalizedCategory,
  ) {
    final cat = normalizedCategory ?? item.category;
    if (cat == 'Pipe & Tubing') {
      final parts = <String>[
        _cleanField(item, 'pipeSize'),
        _cleanField(item, 'pipeSchedule'),
        _cleanField(item, 'pipeGrade'),
        _cleanField(item, 'pipeConnection'),
        _cleanField(item, 'pipeLengthRange'),
      ].where((s) => s.isNotEmpty).toList();
      if (parts.isNotEmpty) return parts.join(' • ');
    } else if (cat == 'Heavy Equipment' ||
        cat == 'Transport & Hauling' ||
        cat == 'Site Support' ||
        cat == 'Oil & Gas Equipment' ||
        cat == 'Oilfield & Drilling') {
      final makeModel = [
        _cleanField(item, 'brand'),
        _cleanField(item, 'model'),
      ].where((s) => s.isNotEmpty).join(' ');
      final yr = _cleanField(item, 'modelYear');
      final hrs = _cleanField(item, 'machineHours');
      final op = _cleanField(item, 'operatingStatus');
      final parts = <String>[
        if (makeModel.isNotEmpty) makeModel,
        if (yr.isNotEmpty) yr,
        if (hrs.isNotEmpty) '$hrs hrs',
        if (op.isNotEmpty) op,
        item.condition,
      ].where((s) => s.isNotEmpty).toList();
      if (parts.isNotEmpty) return parts.join(' • ');
    } else if (cat == 'Site & Property') {
      final parts = <String>[
        _cleanField(item, 'propertyOffering'),
        _cleanField(item, 'propertyInterest'),
        ...item.summaryFacts,
        _cleanField(item, 'zoningOrUse'),
        item.condition,
      ].where((s) => s.isNotEmpty).toList();
      if (parts.isNotEmpty) return parts.join(' • ');
    }
    return <String>[
      item.condition,
      if (item.quantity != null) '${item.quantity} pcs/units',
      ...item.summaryFacts.take(3),
    ].where((fact) => fact.trim().isNotEmpty).join(' • ');
  }

  Widget _mobileSpecCard(
    BuildContext context,
    MarketplaceListing item,
    String? normalizedCategory,
  ) {
    final isSaved = saved.contains(item.id);
    final isPipeItem = isPipeOrTubularListing(
      category: item.category,
      productType: item.productType,
    );
    final pipeCoord = resolvePipeColorCoordination(
      category: item.category,
      productType: item.productType,
      rawPipeBand: '${item.details['pipeBand'] ?? ''}',
      condition: item.condition,
    );
    final details = [
      if (item.productType.trim().isNotEmpty)
        '${item.category} • ${item.productType}'
      else
        item.category,
      _tailoredPrimarySpecs(item, normalizedCategory),
      if (item.quantity != null && item.category != 'Site & Property')
        isPipeItem
            ? 'Qty: ${item.quantity} joints / pcs'
            : 'Qty: ${item.quantity} units',
      '${item.location} • ${item.sellerName}',
    ].where((value) => value.trim().isNotEmpty);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: pipeCoord?.cardBorderColor ?? const Color(0xFFD8E6F2),
            width: pipeCoord != null ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (pipeCoord != null)
              Container(
                height: 5,
                decoration: BoxDecoration(
                  color: pipeCoord.topAccentBarColor,
                  border: pipeCoord.preset.family == PipeBandFamily.white
                      ? const Border(
                          bottom: BorderSide(
                            color: Color(0xFF94A3B8),
                            width: 1,
                          ),
                        )
                      : null,
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: DefaultTextStyle.merge(
                style: const TextStyle(color: MarketplaceActionTile.navy),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_isDemoShowcaseListing(item))
                      const Text(
                        'Demo showcase',
                        style: TextStyle(
                          color: MarketplaceActionTile.orange,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    if (pipeCoord != null ||
                        compactPipeInspectionBadgeLabel(
                              '${item.details['inspectionStatus'] ?? ''}',
                            ) !=
                            null) ...[
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            PipeBandPillBadge(
                              rawPipeBand: '${item.details['pipeBand'] ?? ''}',
                              fallbackCondition: item.condition,
                              isPipeContext: isPipeItem,
                            ),
                            PipeInspectedPillBadge(
                              inspectionStatus:
                                  '${item.details['inspectionStatus'] ?? ''}',
                            ),
                          ],
                        ),
                      ),
                    ],
                    Text(
                      _formatListingCardTitle(item),
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 6),
                    for (final detail in details)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Text(
                          detail,
                          style: const TextStyle(fontSize: 12.5),
                        ),
                      ),
                    const SizedBox(height: 2),
                    Text(item.price,
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w900)),
                    Wrap(
                      spacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        TextButton.icon(
                          onPressed: () => _openListing(context, item),
                          icon: const Icon(Icons.arrow_forward),
                          label: const Text('View / Offer'),
                          style: TextButton.styleFrom(
                            foregroundColor: MarketplaceActionTile.orange,
                            minimumSize: const Size(0, 44),
                          ),
                        ),
                        IconButton(
                          tooltip: isSaved ? 'Remove saved' : 'Save',
                          onPressed: () => onSaved(item),
                          icon: Icon(
                              isSaved ? Icons.bookmark : Icons.bookmark_border),
                          color: MarketplaceActionTile.orange,
                        ),
                      ],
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

  @override
  Widget build(BuildContext context) {
    final normalizedCategory = activeCategory == null
        ? null
        : normalizeMarketplaceCategory(activeCategory);
    final profile = marketplaceFilterProfileFor(normalizedCategory);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 28),
      children: [
        Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: const Color(0xFF0A2136),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Row(
            children: [
              Icon(profile.icon, color: const Color(0xFFFFA45E), size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  normalizedCategory == null
                      ? 'Marketplace Spec Table — All Categories'
                      : '$normalizedCategory Spec Table',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Text(
                '${results.length} rows',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        if (stacked)
          DecoratedBox(
            decoration: BoxDecoration(
              color: MarketplaceActionTile.navy,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final item in results)
                    _mobileSpecCard(context, item, normalizedCategory),
                ],
              ),
            ),
          )
        else
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFDCE5EF)),
            ),
            clipBehavior: Clip.antiAlias,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 920),
                child: DataTable(
                  headingRowColor: const WidgetStatePropertyAll(
                    Color(0xFFF1F5F9),
                  ),
                  dataRowMinHeight: 54,
                  dataRowMaxHeight: 68,
                  horizontalMargin: 16,
                  columnSpacing: 20,
                  columns: [
                    const DataColumn(
                      label: Text(
                        'ASSET / TITLE',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        _secondaryColumnHeading(normalizedCategory),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        _primarySpecColumnHeading(normalizedCategory),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    const DataColumn(
                      label: Text(
                        'LOCATION',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    const DataColumn(
                      label: Text(
                        'PRICE',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    const DataColumn(
                      label: Text(
                        'ACTIONS',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ],
                  rows: results.map((item) {
                    final isSaved = saved.contains(item.id);
                    final specs =
                        _tailoredPrimarySpecs(item, normalizedCategory);
                    final isPipeItem = isPipeOrTubularListing(
                      category: item.category,
                      productType: item.productType,
                    );
                    final pipeCoord = resolvePipeColorCoordination(
                      category: item.category,
                      productType: item.productType,
                      rawPipeBand: '${item.details['pipeBand'] ?? ''}',
                      condition: item.condition,
                    );
                    return DataRow(
                      cells: [
                        DataCell(
                          SizedBox(
                            width: 240,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    if (_isDemoShowcaseListing(item)) ...[
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 5,
                                          vertical: 1.5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFFFFBEB),
                                          borderRadius:
                                              BorderRadius.circular(4),
                                          border: Border.all(
                                            color: const Color(0xFFF59E0B),
                                          ),
                                        ),
                                        child: const Text(
                                          'DEMO',
                                          style: TextStyle(
                                            color: Color(0xFFB45309),
                                            fontSize: 8.5,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: 0.4,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                    ],
                                    Expanded(
                                      child: Text(
                                        _formatListingCardTitle(item),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 13,
                                          color: PipeBuyerColors.ink,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                Text(
                                  item.sellerName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: _muted,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          onTap: () => _openListing(context, item),
                        ),
                        DataCell(
                          SizedBox(
                            width: 175,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (normalizedCategory == 'Pipe & Tubing' &&
                                    pipeCoord != null)
                                  PipeBandPillBadge(
                                    rawPipeBand:
                                        '${item.details['pipeBand'] ?? ''}',
                                    fallbackCondition: item.condition,
                                    isPipeContext: isPipeItem,
                                  )
                                else
                                  Text(
                                    item.category,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12,
                                    ),
                                  ),
                                Text(
                                  [
                                    if (item.productType.trim().isNotEmpty)
                                      item.productType,
                                    if (item.quantity != null &&
                                        item.category != 'Site & Property')
                                      '${item.quantity} pcs',
                                  ].join(' • '),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: _muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        DataCell(
                          SizedBox(
                            width: 245,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if ((normalizedCategory != 'Pipe & Tubing' &&
                                        pipeCoord != null) ||
                                    compactPipeInspectionBadgeLabel(
                                          '${item.details['inspectionStatus'] ?? ''}',
                                        ) !=
                                        null) ...[
                                  Wrap(
                                    spacing: 5,
                                    runSpacing: 3,
                                    children: [
                                      if (normalizedCategory != 'Pipe & Tubing')
                                        PipeBandPillBadge(
                                          rawPipeBand:
                                              '${item.details['pipeBand'] ?? ''}',
                                          fallbackCondition: item.condition,
                                          isPipeContext: isPipeItem,
                                        ),
                                      PipeInspectedPillBadge(
                                        inspectionStatus:
                                            '${item.details['inspectionStatus'] ?? ''}',
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 3),
                                ],
                                Text(
                                  specs,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF334155),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        DataCell(
                          SizedBox(
                            width: 130,
                            child: Text(
                              item.location,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        DataCell(
                          Text(
                            item.price,
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 13,
                              color: PipeBuyerColors.ink,
                            ),
                          ),
                        ),
                        DataCell(
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: isSaved ? 'Remove saved' : 'Save',
                                onPressed: () => onSaved(item),
                                icon: Icon(
                                  isSaved
                                      ? Icons.bookmark
                                      : Icons.bookmark_border,
                                  size: 19,
                                  color: isSaved
                                      ? _orange
                                      : const Color(0xFF475569),
                                ),
                              ),
                              OutlinedButton(
                                onPressed: () => _openListing(context, item),
                                style: OutlinedButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                ),
                                child: const Text(
                                  'View / Offer',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),
          ),
        if (hasMore)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Center(
              child: OutlinedButton.icon(
                onPressed: loading ? null : onLoadMore,
                icon: const Icon(Icons.expand_more),
                label: Text(loading ? 'Loading more…' : 'Load more listings'),
              ),
            ),
          ),
      ],
    );
  }
}

class _CategoryPickerTile extends StatelessWidget {
  const _CategoryPickerTile(
      {required this.label,
      required this.icon,
      required this.selected,
      required this.onTap});
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => PipeBuyerHoverLift(
      child: Material(
          color: selected ? const Color(0xFFFFF1E8) : Colors.white,
          shape: RoundedRectangleBorder(
              side: BorderSide(
                  color: selected
                      ? PipeBuyerColors.orange
                      : const Color(0xFFD8E0E9),
                  width: selected ? 2 : 1),
              borderRadius: BorderRadius.circular(16)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
              onTap: onTap,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                        child: _MarketplaceArtworkPanel(
                            label: label,
                            assetPath:
                                MarketplaceCatalogPhotoAssets.forCategory(
                                        label) ??
                                    IndustrialIconAssets.forLabel(label),
                            fallbackIcon: icon,
                            borderRadius: 0)),
                    Padding(
                        padding: const EdgeInsets.fromLTRB(10, 9, 8, 10),
                        child: Row(children: [
                          Expanded(
                              child: Text(label,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      height: 1.15,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800))),
                          if (selected)
                            const Padding(
                                padding: EdgeInsets.only(left: 4),
                                child: Icon(LucideIcons.circleCheck,
                                    size: 18, color: PipeBuyerColors.orange))
                        ]))
                  ]))));
}

bool _isDemoShowcaseListing(MarketplaceListing listing) {
  if (listing.details['isDemoShowcase'] == true) return true;
  return listing.title.trim().toLowerCase().startsWith('demo listing:');
}

String _formatListingCardTitle(MarketplaceListing listing) {
  var raw = listing.title.trim();
  if (raw.isEmpty) return 'Untitled listing';
  if (raw.toLowerCase().startsWith('demo listing:')) {
    raw = raw.substring('demo listing:'.length).trim();
  }
  final isShortOrSingleWord = !raw.contains(' ') || raw.length < 12;
  final isAllLower = raw == raw.toLowerCase();
  if (isShortOrSingleWord || isAllLower) {
    final titleCased = raw
        .split(RegExp(r'\s+'))
        .map((w) => w.isEmpty ? '' : '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
    final brand = '${listing.details['brand'] ?? ''}'.trim();
    final model = '${listing.details['model'] ?? ''}'.trim();
    final extra = [brand, model]
        .where(
            (s) => s.isNotEmpty && !raw.toLowerCase().contains(s.toLowerCase()))
        .join(' ');
    if (extra.isNotEmpty) {
      return '$titleCased — $extra';
    }
    return titleCased;
  }
  return raw;
}

class _ListingCard extends StatelessWidget {
  const _ListingCard({
    required this.listing,
    required this.saved,
    required this.onSaved,
    this.isGrid = false,
    this.mobileGrid = false,
    this.thumbnailOnly = false,
  });

  final bool mobileGrid;
  final bool thumbnailOnly;
  final MarketplaceListing listing;
  final bool saved;
  final VoidCallback onSaved;
  final bool isGrid;

  @override
  Widget build(BuildContext context) {
    final fallbackAssetPath = listing.transactionType == 'Wanted / Seeking'
        ? IndustrialIconAssets.wantedEquipment
        : MarketplaceCatalogPhotoAssets.forProductType(
                listing.category, listing.productType) ??
            IndustrialIconAssets.forLabel(listing.productType) ??
            IndustrialIconAssets.forLabel(listing.title) ??
            MarketplaceCatalogPhotoAssets.forCategory(listing.category) ??
            IndustrialIconAssets.forLabel(listing.category);
    Widget fallbackArtwork() => _MarketplaceArtworkPanel(
          label: listing.title,
          assetPath: fallbackAssetPath,
          fallbackIcon: listing.icon,
          borderRadius: 0,
        );
    void openListing() {
      unawaited(openMarketplaceListingDetails(context, listing));
    }

    if (thumbnailOnly) {
      return Semantics(
        button: true,
        label: '${listing.title}, ${listing.price}',
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: openListing,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AspectRatio(
                  aspectRatio: 1,
                  child: listing.imageUrl == null
                      ? fallbackArtwork()
                      : PipeBuyerCachedImage(
                          imageUrl: listing.imageUrl,
                          fit: BoxFit.cover,
                          fallback: fallbackArtwork()),
                ),
                Padding(
                  padding: const EdgeInsets.all(5),
                  child: Text(listing.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 11, fontWeight: FontWeight.w800)),
                ),
                Align(
                  alignment: Alignment.center,
                  child: IconButton(
                    tooltip:
                        saved ? 'Remove from saved listings' : 'Save listing',
                    onPressed: onSaved,
                    icon: Icon(saved ? Icons.bookmark : Icons.bookmark_border,
                        size: 18),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    final cardPhotos = marketplaceListingImageUrls(listing.details)
        .take(6)
        .toList(growable: false);
    final presentation = MarketplaceListingPresentation.fromMap({
      'sellerUid': listing.sellerUid,
      'createdAt': listing.createdAt,
      'price': listing.numericPrice,
      'originalPrice': listing.originalPrice,
      'offerCount': listing.offerCount,
      'pendingOfferCount': listing.pendingOfferCount,
      'saleStatus': listing.saleStatus,
      'acceptedOfferId': listing.acceptedOfferId,
      'auctionEndAt': listing.auctionEndAt,
    }, currentUserUid: FirebaseAuth.instance.currentUser?.uid);
    final isPipeCard = isPipeOrTubularListing(
      category: listing.category,
      productType: listing.productType,
    );
    final pipeCoordination = resolvePipeColorCoordination(
      category: listing.category,
      productType: listing.productType,
      rawPipeBand: '${listing.details['pipeBand'] ?? ''}',
      condition: listing.condition,
    );
    final effectiveBorderColor = pipeCoordination != null
        ? pipeCoordination.cardBorderColor
        : (presentation.emphasized
            ? presentation.borderColor
            : PipeBuyerIosTokens.border);
    final effectiveBorderWidth = pipeCoordination != null
        ? (mobileGrid ? 1.5 : 2.2)
        : (presentation.emphasized ? 1.8 : 1.0);
    return PipeBuyerHoverLift(
        child: Container(
      margin:
          isGrid ? EdgeInsets.zero : const EdgeInsets.fromLTRB(14, 6, 14, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(mobileGrid ? 14 : 16),
        border: Border.all(
          color: effectiveBorderColor,
          width: effectiveBorderWidth,
        ),
        boxShadow: [
          BoxShadow(
            color: pipeCoordination != null
                ? pipeCoordination.cardBorderColor
                    .withValues(alpha: mobileGrid ? .10 : .20)
                : (presentation.emphasized
                    ? presentation.shadowColor.withValues(alpha: .16)
                    : const Color(0x0A0F172A)),
            blurRadius: mobileGrid ? 8 : 16,
            offset: Offset(0, mobileGrid ? 2 : 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(mobileGrid ? 14 : 16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: openListing,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (pipeCoordination != null)
                Container(
                  width: double.infinity,
                  height: mobileGrid ? 4.0 : 5.5,
                  decoration: BoxDecoration(
                    color: pipeCoordination.topAccentBarColor,
                    border:
                        pipeCoordination.preset.family == PipeBandFamily.white
                            ? const Border(
                                bottom: BorderSide(
                                  color: Color(0xFF94A3B8),
                                  width: 1,
                                ),
                              )
                            : null,
                  ),
                ),
              // Top Hero Thumbnail Header
              Stack(
                children: [
                  AspectRatio(
                    aspectRatio: mobileGrid ? 1.6 : (isGrid ? 1.34 : 2.1),
                    child: listing.imageUrl == null
                        ? fallbackArtwork()
                        : (!mobileGrid && cardPhotos.length > 1
                            ? PipeBuyerPhotoPager(
                                urls: cardPhotos,
                                fallback: fallbackArtwork(),
                              )
                            : PipeBuyerCachedImage(
                                imageUrl: listing.imageUrl,
                                width: double.infinity,
                                height: double.infinity,
                                fit: BoxFit.cover,
                                fallback: fallbackArtwork(),
                              )),
                  ),
                  // Gradient Overlay for readability
                  Positioned.fill(
                    child: Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color(0x33000000),
                            Colors.transparent,
                            Color(0x22000000),
                          ],
                        ),
                      ),
                    ),
                  ),
                  // Top Left Badges
                  if (!mobileGrid)
                    Positioned(
                      top: 10,
                      left: 10,
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          if (_isDemoShowcaseListing(listing))
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFFD97706),
                                    Color(0xFFB45309)
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: const Color(0xFFFDE68A),
                                ),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.auto_awesome_rounded,
                                    size: 11,
                                    color: Colors.white,
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    'DEMO SHOWCASE',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 0.4,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xE60F172A),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              listing.condition.toUpperCase(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ),
                          PipeBandPillBadge(
                            rawPipeBand: '${listing.details['pipeBand'] ?? ''}',
                            fallbackCondition: listing.condition,
                            isPipeContext: isPipeCard,
                            onDarkImage: true,
                          ),
                          if (isPipeCard)
                            PipeInspectedPillBadge(
                              inspectionStatus:
                                  '${listing.details['inspectionStatus'] ?? ''}',
                              onDarkImage: true,
                            ),
                          if (presentation.badges.isNotEmpty)
                            MarketplaceListingBadges(
                                badges: presentation.badges, compact: true),
                        ],
                      ),
                    ),
                  // Compact top-left status dot pill on mobile
                  if (mobileGrid &&
                      (_isDemoShowcaseListing(listing) ||
                          presentation.badges
                              .any((b) => b.label == 'Your listing')))
                    Positioned(
                      top: 6,
                      left: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: _isDemoShowcaseListing(listing)
                              ? const Color(0xEBFFF4EC)
                              : const Color(0xEB0A2136),
                          borderRadius: BorderRadius.circular(6),
                          border: _isDemoShowcaseListing(listing)
                              ? Border.all(
                                  color: const Color(0xFFF5D0B5), width: 0.8)
                              : null,
                        ),
                        child: Text(
                          _isDemoShowcaseListing(listing) ? 'DEMO' : 'YOURS',
                          style: TextStyle(
                            color: _isDemoShowcaseListing(listing)
                                ? PipeBuyerIosTokens.orange
                                : Colors.white,
                            fontSize: 8.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                    ),
                  // Top Right Save Heart Button
                  Positioned(
                    top: mobileGrid ? 6 : 8,
                    right: mobileGrid ? 6 : 8,
                    child: Container(
                      width: mobileGrid ? 30 : null,
                      height: mobileGrid ? 30 : null,
                      decoration: const BoxDecoration(
                        color: Color(0xD9FFFFFF),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Color(0x1A000000),
                            blurRadius: 6,
                          ),
                        ],
                      ),
                      child: IconButton(
                        constraints: BoxConstraints(
                          minWidth: mobileGrid ? 30 : 36,
                          minHeight: mobileGrid ? 30 : 36,
                        ),
                        padding: EdgeInsets.zero,
                        tooltip: saved
                            ? 'Remove from saved listings'
                            : 'Save listing',
                        onPressed: onSaved,
                        icon: Icon(
                          saved ? Icons.bookmark : Icons.bookmark_border,
                          size: mobileGrid ? 16 : 20,
                          color: saved ? _orange : const Color(0xFF475569),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              // Card Details Content
              Padding(
                padding: mobileGrid
                    ? const EdgeInsets.fromLTRB(9, 7, 9, 9)
                    : const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (mobileGrid) ...[
                      if (pipeCoordination != null ||
                          (isPipeCard &&
                              compactPipeInspectionBadgeLabel(
                                    '${listing.details['inspectionStatus'] ?? ''}',
                                  ) !=
                                  null))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Wrap(
                            spacing: 4,
                            runSpacing: 3,
                            children: [
                              PipeBandPillBadge(
                                rawPipeBand:
                                    '${listing.details['pipeBand'] ?? ''}',
                                fallbackCondition: listing.condition,
                                isPipeContext: isPipeCard,
                                compact: true,
                              ),
                              if (isPipeCard)
                                PipeInspectedPillBadge(
                                  inspectionStatus:
                                      '${listing.details['inspectionStatus'] ?? ''}',
                                  compact: true,
                                ),
                            ],
                          ),
                        )
                      else if (listing.condition.trim().isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 2),
                          child: Text(
                            listing.condition,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: PipeBuyerIosTokens.slate,
                            ),
                          ),
                        ),
                    ] else
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              (listing.badge ?? listing.category).toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: _orange,
                                fontSize: 10,
                                fontWeight: listing.badge != null
                                    ? FontWeight.w900
                                    : FontWeight.w800,
                                letterSpacing:
                                    listing.badge != null ? 0.5 : 0.4,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.location_on_outlined,
                                  size: 13,
                                  color: _muted,
                                ),
                                const SizedBox(width: 2),
                                Flexible(
                                  child: Text(
                                    listing.location,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: _muted,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    SizedBox(height: mobileGrid ? 2 : 4),
                    Text(
                      _formatListingCardTitle(listing),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: mobileGrid ? 12.5 : 15,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                        color: PipeBuyerIosTokens.navy,
                      ),
                    ),
                    if (!mobileGrid && listing.summaryFacts.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      PipeBuyerSpecPillStrip(
                        specs: listing.summaryFacts.toList(growable: false),
                      ),
                    ],
                    SizedBox(height: mobileGrid ? 6 : 10),
                    if (mobileGrid) ...[
                      Builder(builder: (context) {
                        final dropBadge = presentation.badges
                            .where((b) => b.label.contains('price drop'))
                            .firstOrNull;
                        final compactDrop = dropBadge == null
                            ? null
                            : RegExp(r'↓\s*[\d.]+%').firstMatch(dropBadge.label)?.group(0);
                        final compactPrice = listing.price
                            .replaceAll('.00', '')
                            .replaceAll(' • Per ', '/');
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Text(
                                compactPrice,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: PipeBuyerTypography.tabularPrice(
                                  fontSize: 13,
                                  color: PipeBuyerIosTokens.navy,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            if (compactDrop != null) ...[
                              const SizedBox(width: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 4.5, vertical: 1.5),
                                decoration: BoxDecoration(
                                  color: PipeBuyerIosTokens.greenSoft,
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                child: Text(
                                  compactDrop,
                                  style: const TextStyle(
                                    color: PipeBuyerIosTokens.green,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        );
                      }),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 11,
                            color: PipeBuyerIosTokens.slate,
                          ),
                          const SizedBox(width: 2),
                          Expanded(
                            child: Text(
                              listing.location,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: PipeBuyerIosTokens.slate,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ] else ...[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Text(
                              listing.price,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: PipeBuyerTypography.tabularPrice(),
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: Color(0xFF94A3B8),
                            size: 22,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      const Divider(height: 1, color: Color(0xFFE8EEF5)),
                      const SizedBox(height: 9),
                      Row(
                        children: [
                          // Seller Avatar & Info
                          CircleAvatar(
                            radius: 12,
                            backgroundColor: const Color(0xFFEFF6FF),
                            child: Text(
                              listing.sellerName.isNotEmpty
                                  ? listing.sellerName[0].toUpperCase()
                                  : 'P',
                              style: const TextStyle(
                                color: _orange,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    listing.sellerName,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Color(0xFF334155),
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                if (listing.sellerVerified)
                                  const Padding(
                                    padding: EdgeInsets.only(left: 4),
                                    child: Icon(LucideIcons.badgeCheck,
                                        size: 14, color: PipeBuyerColors.success),
                                  ),
                              ],
                            ),
                          ),
                          const Icon(Icons.storefront_outlined,
                              size: 15, color: Color(0xFF94A3B8)),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ));
  }
}

/// Full-screen iOS-styled Listing Detail page used on phones and `/listings/:id` routes.
class MarketplaceListingDetailsPage extends StatelessWidget {
  const MarketplaceListingDetailsPage({
    super.key,
    required this.listing,
    this.featureFlagsOverride,
  });

  final MarketplaceListing listing;
  final Phase1FeatureFlags? featureFlagsOverride;

  @override
  Widget build(BuildContext context) => _ListingDetails(
        listing,
        fullPage: true,
        ownScaffold: true,
        featureFlagsOverride: featureFlagsOverride,
      );
}

class _ListingDetails extends StatefulWidget {
  const _ListingDetails(
    this.listing, {
    this.fullPage = false,
    this.ownScaffold = false,
    this.featureFlagsOverride,
  });
  final MarketplaceListing listing;
  final bool fullPage;
  final bool ownScaffold;
  final Phase1FeatureFlags? featureFlagsOverride;
  @override
  State<_ListingDetails> createState() => _ListingDetailsState();
}

class _ListingDetailsState extends State<_ListingDetails> {
  MarketplaceActionsRepository? _actionsInstance;
  MarketplaceActionsRepository get _actions =>
      _actionsInstance ??= MarketplaceActionsRepository();
  StreamSubscription<Phase1FeatureFlags>? _featureSubscription;
  Phase1FeatureFlags _features = Phase1FeatureFlags.safeDefaults;
  bool _following = false;
  bool _notifications = false;
  int _selectedPhotoIndex = 0;
  String? _statusMessage;
  bool get _firebaseReady => Firebase.apps.isNotEmpty;
  MarketplaceListing get listing => widget.listing;
  bool get _isWanted => listing.transactionType == 'Wanted / Seeking';
  List<String> get _galleryPhotos {
    final urls = marketplaceListingImageUrls(listing.details);
    if (urls.isNotEmpty) return urls;
    if (listing.imageUrl != null && listing.imageUrl!.trim().isNotEmpty) {
      return [listing.imageUrl!.trim()];
    }
    return const <String>[];
  }

  @override
  void initState() {
    super.initState();
    if (widget.featureFlagsOverride != null) {
      _features = widget.featureFlagsOverride!;
    } else if (_firebaseReady) {
      _featureSubscription = Phase1FeatureFlagRepository().watch().listen(
        (features) {
          if (mounted) setState(() => _features = features);
        },
        onError: (Object error, StackTrace stackTrace) {
          AppDiagnostics.record(
            error,
            stackTrace,
            subsystem: 'feature_flags',
            operation: 'watch_listing_details_configuration',
            fatal: false,
          );
          if (mounted) {
            setState(() => _features = Phase1FeatureFlags.safeDefaults);
          }
        },
      );
    }
    if (_firebaseReady &&
        listing.documentId != null &&
        FirebaseAuth.instance.currentUser != null) {
      _actions.recordListingEvent(listing.id, 'view').catchError((_) {});
    }
  }

  @override
  void dispose() {
    _featureSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final compact = MarketplaceAdaptiveLayout.windowClassFor(
          MediaQuery.sizeOf(context).width,
        ) ==
        MarketplaceWindowClass.compact;
    if (widget.ownScaffold) {
      return Scaffold(
        backgroundColor: _iosCanvas,
        appBar: _buildIosAppBar(context, compact: compact),
        body: _buildDetails(
          context,
          compact: compact,
          useStickyBar: compact,
        ),
        bottomNavigationBar: compact ? _buildStickyBottomBar(context) : null,
      );
    }
    if (widget.fullPage) return _buildDetails(context, compact: compact);
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: .9,
      minChildSize: .55,
      maxChildSize: .96,
      builder: (context, controller) => _buildDetails(
        context,
        compact: compact,
        controller: controller,
      ),
    );
  }

  PreferredSizeWidget _buildIosAppBar(
    BuildContext context, {
    required bool compact,
  }) {
    final canPop = Navigator.of(context).canPop();
    final largeText = MediaQuery.textScalerOf(context).scale(14) > 18;
    return AppBar(
      backgroundColor: Colors.white,
      foregroundColor: _iosInk,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: true,
      leadingWidth: canPop && !largeText ? 98 : null,
      bottom: const PreferredSize(
        preferredSize: Size.fromHeight(1),
        child: Divider(height: 1, thickness: 1, color: _iosBorder),
      ),
      leading: canPop
          ? (largeText
              ? BackButton(
                  color: _iosInk,
                  onPressed: () => Navigator.of(context).maybePop(),
                )
              : TextButton.icon(
                  onPressed: () => Navigator.of(context).maybePop(),
                  style: TextButton.styleFrom(
                    foregroundColor: _iosInk,
                    padding: const EdgeInsets.only(left: 6, right: 4),
                    minimumSize: const Size(48, 48),
                  ),
                  icon: const Icon(CupertinoIcons.chevron_back, size: 20),
                  label: const Text(
                    'Browse',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                ))
          : (GoRouter.maybeOf(context) != null
              ? IconButton(
                  tooltip: 'Marketplace home',
                  onPressed: () => context.go('/'),
                  icon: const Icon(CupertinoIcons.house),
                )
              : null),
      title: const Text(
        'Listing Details',
        style: TextStyle(
          color: _iosInk,
          fontSize: 17,
          fontWeight: FontWeight.w800,
        ),
      ),
      actions: [
        IconButton(
          tooltip: 'Copy shareable listing link',
          onPressed: _copyShareLink,
          icon: const Icon(CupertinoIcons.share, size: 20),
        ),
        Stack(
          clipBehavior: Clip.none,
          children: [
            IconButton(
              tooltip: 'Listing messages',
              onPressed: _messageSeller,
              icon: const Icon(CupertinoIcons.chat_bubble_text, size: 20),
            ),
            if (_firebaseReady)
              Positioned(
                right: 4,
                top: 4,
                child: ListingMessageBadge(
                  listingId: listing.id,
                  sellerUid: listing.sellerUid,
                ),
              ),
          ],
        ),
        PopupMenuButton<String>(
          tooltip: 'More listing actions',
          icon: const Icon(Icons.more_horiz_rounded),
          onSelected: (action) {
            switch (action) {
              case 'share':
                _copyShareLink();
              case 'report':
                _reportListing();
              case 'home':
                if (GoRouter.maybeOf(context) != null) {
                  context.go('/');
                } else {
                  Navigator.of(context).maybePop();
                }
            }
          },
          itemBuilder: (context) => [
            const PopupMenuItem<String>(
              value: 'share',
              child: ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.link_outlined, color: _iosInk),
                title: Text('Copy shareable listing link'),
              ),
            ),
            const PopupMenuItem<String>(
              value: 'report',
              child: ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.flag_outlined, color: Color(0xFFB91C1C)),
                title: Text('Report listing'),
              ),
            ),
            if (GoRouter.maybeOf(context) != null)
              const PopupMenuItem<String>(
                value: 'home',
                child: ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.home_outlined, color: _iosInk),
                  title: Text('Marketplace home'),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildStickyBottomBar(BuildContext context) {
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    if (keyboardOpen) return const SizedBox.shrink();
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: _iosBorder)),
        boxShadow: [
          BoxShadow(
            color: Color(0x120A2136),
            blurRadius: 12,
            offset: Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        child: _contactActions(context, sticky: true),
      ),
    );
  }

  String _priceSubtitle() {
    final parts = <String>[];
    if (listing.priceBasis.trim().isNotEmpty) {
      parts.add('Price ${listing.priceBasis.trim().toLowerCase()}');
    }
    if (listing.quantity != null && listing.quantity! > 0) {
      final basisLower = listing.priceBasis.toLowerCase();
      final unit = basisLower.contains('joint')
          ? 'joints'
          : basisLower.contains('piece') || basisLower.contains('each')
              ? 'pieces'
              : 'units';
      parts.add('${listing.quantity} $unit available');
    }
    return parts.join(' · ');
  }

  Widget _iosSectionCard({
    required Widget child,
    EdgeInsetsGeometry padding = const EdgeInsets.all(14),
  }) =>
      Container(
        width: double.infinity,
        padding: padding,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _iosBorder),
        ),
        child: child,
      );

  Widget _buildDetails(
    BuildContext context, {
    required bool compact,
    ScrollController? controller,
    bool useStickyBar = false,
  }) {
    final clampedIndex = _galleryPhotos.isEmpty
        ? 0
        : _selectedPhotoIndex.clamp(0, _galleryPhotos.length - 1);
    final priceSub = _priceSubtitle();
    return ListView(
      controller: controller,
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        useStickyBar ? 24 : MediaQuery.viewPaddingOf(context).bottom + 24,
      ),
      children: [
        if (!widget.fullPage)
          Center(
            child: Container(
              width: 44,
              height: 4,
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFCBD5E1),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
        if (!widget.ownScaffold)
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              IconButton.filledTonal(
                tooltip: 'Copy shareable listing link',
                onPressed: _copyShareLink,
                icon: const Icon(Icons.link_outlined),
              ),
              if (!compact) ...[
                const SizedBox(width: 6),
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    IconButton.filledTonal(
                      tooltip: 'Listing messages',
                      onPressed: _messageSeller,
                      icon: const Icon(Icons.chat_bubble_outline),
                    ),
                    if (_firebaseReady)
                      Positioned(
                        right: -2,
                        top: -2,
                        child: ListingMessageBadge(
                          listingId: listing.id,
                          sellerUid: listing.sellerUid,
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        if (_statusMessage != null)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: const Color(0xFFA7F3D0)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x140A2136),
                  blurRadius: 10,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.check_circle_rounded,
                  color: PipeBuyerColors.success,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _statusMessage!,
                    style: const TextStyle(
                      color: _iosInk,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Dismiss status message',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => setState(() => _statusMessage = null),
                  icon: const Icon(Icons.close, size: 18),
                ),
              ],
            ),
          ),
        Container(
          height: _galleryPhotos.isEmpty ? 170 : 224,
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _iosBorder),
          ),
          child: _galleryPhotos.isEmpty
              ? Center(
                  child: IndustrialAssetIcon(
                    label: listing.title,
                    assetPath: _isWanted
                        ? IndustrialIconAssets.wantedEquipment
                        : MarketplaceCatalogPhotoAssets.forProductType(
                                listing.category, listing.productType) ??
                            IndustrialIconAssets.forLabel(
                                listing.productType) ??
                            IndustrialIconAssets.forLabel(listing.title) ??
                            MarketplaceCatalogPhotoAssets.forCategory(
                                listing.category) ??
                            IndustrialIconAssets.forLabel(listing.category),
                    size: 136,
                    borderRadius: 16,
                    fallback: Icon(listing.icon, size: 90, color: _iosOrange),
                  ),
                )
              : GestureDetector(
                  onTap: () => PipeBuyerPhotoLightbox.open(
                    context,
                    photos: _galleryPhotos,
                    initialIndex: clampedIndex,
                    title: listing.title,
                  ),
                  child: MouseRegion(
                    cursor: SystemMouseCursors.zoomIn,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(15),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          PipeBuyerCachedImage(
                            imageUrl: _galleryPhotos[clampedIndex],
                            width: double.infinity,
                            height: 224,
                            fit: BoxFit.cover,
                            fallback: Center(
                              child: Icon(
                                listing.icon,
                                size: 90,
                                color: _iosOrange,
                              ),
                            ),
                          ),
                          Positioned(
                            left: 10,
                            bottom: 10,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: _iosNavy.withValues(alpha: .82),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                child: Text(
                                  '${clampedIndex + 1} / ${_galleryPhotos.length}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            right: 10,
                            bottom: 10,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: _iosNavy.withValues(alpha: .82),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Padding(
                                padding: EdgeInsets.all(6),
                                child: Icon(
                                  Icons.open_in_full_rounded,
                                  color: Colors.white,
                                  size: 16,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
        ),
        if (_galleryPhotos.length > 1) ...[
          const SizedBox(height: 10),
          SizedBox(
            height: 64,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _galleryPhotos.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final selected = index == clampedIndex;
                return GestureDetector(
                  onTap: () => setState(() => _selectedPhotoIndex = index),
                  child: Container(
                    width: 76,
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: selected ? _iosOrange : _iosBorder,
                        width: selected ? 2.5 : 1,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(7),
                      child: PipeBuyerCachedImage(
                        imageUrl: _galleryPhotos[index],
                        fit: BoxFit.cover,
                        fallback: ColoredBox(
                          color: const Color(0xFFF1F5F9),
                          child: Icon(
                            listing.icon,
                            size: 22,
                            color: _iosOrange,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
        const SizedBox(height: 16),
        if (_isDemoShowcaseListing(listing)) ...[
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBEB),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFF59E0B)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.auto_awesome_rounded,
                      size: 18,
                      color: Color(0xFFB45309),
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'OFFICIAL DEMO SHOWCASE LISTING',
                        style: TextStyle(
                          color: Color(0xFF92400E),
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'This sample listing demonstrates how completed OCTG, pipe, and heavy equipment listings appear to buyers — with structured technical specs, MTR status, tally details, and direct offer/freight workflows.',
                  style: TextStyle(
                    color: Color(0xFF78350F),
                    fontSize: 12.5,
                    height: 1.4,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: () {
                        Navigator.of(context).maybePop();
                        MarketplaceNavigation.goToSell(context);
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFD97706),
                        foregroundColor: Colors.white,
                        visualDensity: VisualDensity.compact,
                      ),
                      icon: const Icon(Icons.add_box_outlined, size: 16),
                      label: const Text('Publish Your Own Inventory'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(context).maybePop();
                        MarketplaceNavigation.goToWanted(context);
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF92400E),
                        side: const BorderSide(color: Color(0xFFD97706)),
                        visualDensity: VisualDensity.compact,
                      ),
                      icon: const Icon(Icons.campaign_outlined, size: 16),
                      label: const Text('Post Wanted / RFQ'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
        Text(
          listing.category.toUpperCase(),
          style: const TextStyle(
            color: _iosOrange,
            fontWeight: FontWeight.w900,
            fontSize: 11.5,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          _formatListingCardTitle(listing),
          style: const TextStyle(
            color: _iosInk,
            fontSize: 23,
            height: 1.15,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            PipeBandPillBadge(
              rawPipeBand: '${listing.details['pipeBand'] ?? ''}',
              showWallLossHint: true,
            ),
            if (isPipeOrTubularListing(
              category: listing.category,
              productType: listing.productType,
            ))
              PipeInspectedPillBadge(
                inspectionStatus:
                    '${listing.details['inspectionStatus'] ?? ''}',
              ),
            if (listing.condition.trim().isNotEmpty)
              _ListingMetaPill(
                icon: Icons.verified_outlined,
                label: listing.condition.trim(),
              ),
            if (listing.location.trim().isNotEmpty)
              _ListingMetaPill(
                icon: Icons.location_on_outlined,
                label: listing.location.trim(),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _iosNavy,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'LISTING PRICE',
                style: TextStyle(
                  color: Color(0xFF94A3B8),
                  fontSize: 10.5,
                  letterSpacing: 0.8,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                listing.price,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                ),
              ),
              if (priceSub.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(
                  priceSub,
                  style: const TextStyle(
                    color: Color(0xFFCBD5E1),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (compact && !useStickyBar) ...[
          const SizedBox(height: 12),
          _contactActions(context),
        ],
        const SizedBox(height: 12),
        Material(
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: _iosBorder),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: _showSellerProfile,
            child: Padding(
              padding: const EdgeInsets.all(13),
              child: Row(
                children: [
                  _buildSellerAvatar(),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                listing.sellerName,
                                style: const TextStyle(
                                  color: _iosInk,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                            if (listing.sellerVerified)
                              const Padding(
                                padding: EdgeInsets.only(left: 5),
                                child: Icon(
                                  LucideIcons.badgeCheck,
                                  size: 17,
                                  color: PipeBuyerColors.success,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _isWanted
                              ? 'View buyer profile and wanted ads'
                              : 'View seller profile and listings',
                          style: const TextStyle(color: _muted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: _muted),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        _iosSectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Description',
                style: TextStyle(
                  color: _iosInk,
                  fontSize: 15.5,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                listing.description.trim().isNotEmpty
                    ? listing.description.trim()
                    : _isWanted
                        ? 'Buyer-provided requirements, acceptable specifications, quantity, and delivery needs are shown below. Confirm final terms in secure messages.'
                        : 'Seller-provided specifications, inspection documents, serial information, and logistics details are available on request.',
                style: const TextStyle(
                  color: Color(0xFF334155),
                  fontSize: 13.5,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
        if (isPipeOrTubularListing(
              category: listing.category,
              productType: listing.productType,
            ) ||
            resolvePipeBandPreset('${listing.details['pipeBand'] ?? ''}') !=
                null) ...[
          const SizedBox(height: 12),
          PipeInspectionAndBandDetailCard(
            rawPipeBand: '${listing.details['pipeBand'] ?? ''}',
            inspectionStatus: '${listing.details['inspectionStatus'] ?? ''}',
            inspectionDetails: '${listing.details['inspectionDetails'] ?? ''}',
          ),
        ],
        if (_hasStructuredDetails) ...[
          const SizedBox(height: 12),
          _structuredDetailsPanel(),
        ],
        const SizedBox(height: 12),
        _locationPanel(),
        if (!compact) ...[
          const SizedBox(height: 14),
          _contactActions(context),
        ],
        if (_features.dispatch) ...[
          const SizedBox(height: 12),
          MarketplaceDispatchQuoteCard(onPressed: _getTruckingQuote),
        ],
        if (!_isWanted) ...[
          const SizedBox(height: 12),
          PipeBuyerContextualShopCard(
            marketplaceCategory: listing.category,
          ),
        ],
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _setFollow(!_following),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _iosInk,
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: _iosBorder),
                  minimumSize: const Size(0, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: Icon(
                  _following
                      ? Icons.person_remove_outlined
                      : Icons.person_add_alt,
                  color: _iosOrange,
                ),
                label: Text(
                  _following
                      ? 'Following ${_isWanted ? 'buyer' : 'seller'}'
                      : 'Follow ${_isWanted ? 'buyer' : 'seller'}',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Material(
              color: _notifications ? const Color(0xFFFFF0E4) : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: _notifications ? _iosOrange : _iosBorder,
                ),
              ),
              child: IconButton(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                tooltip: _notifications
                    ? 'New listing alerts on'
                    : 'Notify me of new listings',
                onPressed: () => _setNotifications(!_notifications),
                icon: Icon(
                  _notifications
                      ? Icons.notifications_active
                      : Icons.notifications_none,
                  color: _notifications ? _iosOrange : _iosInk,
                ),
              ),
            ),
          ],
        ),
        if (!widget.ownScaffold)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: _reportListing,
              icon: const Icon(Icons.flag_outlined),
              label: const Text('Report listing'),
            ),
          ),
      ],
    );
  }

  Widget _buildSellerAvatar() {
    final initial =
        listing.sellerName.isEmpty ? '?' : listing.sellerName[0].toUpperCase();
    final fallback = CircleAvatar(
      radius: 20,
      backgroundColor: _iosNavy,
      child: Text(
        initial,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
    if (!_firebaseReady) return fallback;
    return MarketplaceUserAvatar(
      userUid: listing.sellerUid,
      size: 40,
      fallback: fallback,
    );
  }

  Widget _contactActions(BuildContext context, {bool sticky = false}) {
    final messageLabel = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Text(
            _isWanted ? 'Respond to wanted ad' : 'Message seller',
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (_firebaseReady) ...[
          const SizedBox(width: 4),
          ListingMessageBadge(
            listingId: listing.id,
            sellerUid: listing.sellerUid,
          ),
        ],
      ],
    );
    if (_isWanted) {
      return FilledButton.icon(
        onPressed: _messageSeller,
        icon: const Icon(Icons.reply_outlined),
        label: messageLabel,
        style: FilledButton.styleFrom(
          backgroundColor: _iosNavy,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      );
    }

    final messageButton = OutlinedButton.icon(
      onPressed: _messageSeller,
      icon: const Icon(CupertinoIcons.chat_bubble_text, size: 18),
      label: messageLabel,
      style: OutlinedButton.styleFrom(
        foregroundColor: _iosInk,
        backgroundColor: Colors.white,
        side: const BorderSide(color: _iosNavy, width: 1.3),
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        textStyle: const TextStyle(fontWeight: FontWeight.w800),
      ),
    );
    if (!_features.offers) return messageButton;

    final offerButton = FilledButton(
      onPressed: _makeOffer,
      style: FilledButton.styleFrom(
        backgroundColor: _iosOrange,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        textStyle: const TextStyle(fontWeight: FontWeight.w800),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text('Make offer', overflow: TextOverflow.ellipsis),
          ),
          SizedBox(width: 6),
          Icon(Icons.arrow_forward_rounded, size: 18),
        ],
      ),
    );
    if (MediaQuery.sizeOf(context).width < 360 ||
        MediaQuery.textScalerOf(context).scale(14) > 18) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          messageButton,
          const SizedBox(height: 8),
          offerButton,
        ],
      );
    }
    return Row(
      children: [
        Expanded(flex: sticky ? 1 : 3, child: messageButton),
        const SizedBox(width: 10),
        Expanded(flex: sticky ? 1 : 2, child: offerButton),
      ],
    );
  }

  Future<void> _copyShareLink() async {
    final target = MarketplaceDeepLinks.shareTarget(
      MarketplaceDeepLinks.listing(listing.id),
    );
    await Clipboard.setData(ClipboardData(text: target));
    if (_firebaseReady &&
        listing.documentId != null &&
        FirebaseAuth.instance.currentUser != null) {
      _actions.recordListingEvent(listing.id, 'share').catchError((_) {});
    }
    if (mounted) {
      final msg = target.startsWith('http')
          ? 'Shareable listing link copied.'
          : 'Listing route copied. Public mobile links activate after the app domain is approved.';
      _notice(msg);
    }
  }

  bool get _hasStructuredDetails {
    const fields = [
      'productType',
      'pipeSize',
      'pipeSchedule',
      'pipeGrade',
      'pipeConnection',
      'pipeLengthRange',
      'pipeBand',
      'brand',
      'model',
      'modelYear',
      'serialNumber',
      'engineDetails',
      'machineHours',
      'operatingStatus',
      'maintenanceHistory',
      'attachments',
      'quantity',
      'inspectionStatus',
      'propertyOffering',
      'propertyInterest',
      'landAreaInputValue',
      'buildingAreaValue',
      'zoningOrUse',
      'monthlyRevenue',
      'annualRevenue',
      'netOperatingIncome',
      'annualPropertyTax',
      'leaseDetails',
      'legalLandDescription',
      'surfaceLeaseDetails',
      'wellOrLeaseIdentifiers',
      'mineralAndRoyaltyRights',
      'propertyFeatures',
    ];
    return fields.any((field) {
      final value = listing.details[field];
      if (value is Iterable) return value.isNotEmpty;
      return value != null && '$value'.trim().isNotEmpty;
    });
  }

  Widget _structuredDetailsPanel() {
    final details = listing.details;
    final entries = <({String label, String value, IconData icon})>[];
    void addRow(String label, Object? value, IconData icon) {
      final text = '${value ?? ''}'.trim();
      if (text.isEmpty || text == 'null') return;
      entries.add((label: label, value: text, icon: icon));
    }

    addRow('Product type', details['productType'], Icons.inventory_2_outlined);
    addRow('Pipe size', details['pipeSize'], Icons.straighten);
    addRow('Wall / weight', details['pipeSchedule'], Icons.layers_outlined);
    addRow('Steel grade', details['pipeGrade'], Icons.shield_outlined);
    addRow(
        'Thread / connection', details['pipeConnection'], Icons.link_outlined);
    addRow('Length / range', details['pipeLengthRange'],
        Icons.linear_scale_outlined);
    addRow('Pipe band', details['pipeBand'], Icons.color_lens_outlined);
    addRow(
        'Serial / PIN', details['serialNumber'], Icons.qr_code_scanner_rounded);
    final brand = '${details['brand'] ?? ''}'.trim();
    final model = '${details['model'] ?? ''}'.trim();
    if (brand.isNotEmpty || model.isNotEmpty) {
      addRow(
          'Make and model',
          [brand, model].where((v) => v.isNotEmpty).join(' '),
          Icons.precision_manufacturing_outlined);
    }
    addRow('Model year', details['modelYear'], Icons.calendar_today_outlined);
    addRow('Engine / powertrain', details['engineDetails'],
        Icons.settings_outlined);
    final machineHours = details['machineHours'] as num?;
    if (machineHours != null) {
      addRow('Machine hours', '${propertyMeasure(machineHours)} hours',
          Icons.schedule);
    }
    addRow('Operating status', details['operatingStatus'],
        Icons.engineering_outlined);
    addRow('Maintenance history', details['maintenanceHistory'],
        Icons.history_outlined);
    addRow('Attachments', details['attachments'], Icons.construction_outlined);
    final quantity = details['quantity'] as num?;
    if (quantity != null && listing.category != 'Site & Property') {
      addRow('Available quantity', propertyMeasure(quantity), Icons.numbers);
    }
    addRow(
        'Inspection', details['inspectionStatus'], Icons.fact_check_outlined);

    final landInput = details['landAreaInputValue'] as num?;
    final landUnit = '${details['landAreaInputUnit'] ?? ''}';
    final acres = details['landAreaAcres'] as num?;
    final hectares = details['landAreaHectares'] as num?;
    if (landInput != null) {
      var display = '${propertyMeasure(landInput)} $landUnit';
      if (acres != null && hectares != null) {
        display =
            '${propertyMeasure(acres)} acres • ${propertyMeasure(hectares)} hectares';
      }
      addRow('Land area', display, Icons.landscape_outlined);
    }
    final buildingArea = details['buildingAreaValue'] as num?;
    if (buildingArea != null) {
      addRow(
          'Building area',
          '${propertyMeasure(buildingArea)} ${details['buildingAreaUnit'] ?? ''}',
          Icons.warehouse_outlined);
    }
    addRow('Offering includes', details['propertyOffering'],
        Icons.real_estate_agent_outlined);
    addRow('Interest offered', details['propertyInterest'],
        Icons.account_balance_outlined);
    addRow(
        'Zoning / permitted use', details['zoningOrUse'], Icons.map_outlined);

    void addMoney(String label, String field, IconData icon,
        {String suffix = ''}) {
      final value = details[field] as num?;
      if (value != null && value > 0) {
        addRow(label, '${marketplaceMoney(value)}$suffix', icon);
      }
    }

    addMoney('Monthly gross revenue', 'monthlyRevenue',
        Icons.calendar_view_month_outlined,
        suffix: ' / month');
    addMoney(
        'Annual gross revenue', 'annualRevenue', Icons.calendar_today_outlined,
        suffix: ' / year');
    addMoney('Net operating income', 'netOperatingIncome',
        Icons.trending_up_outlined,
        suffix: ' / year');
    addMoney(
        'Annual property tax', 'annualPropertyTax', Icons.receipt_long_outlined,
        suffix: ' / year');
    addRow('Lease / rights details', details['leaseDetails'],
        Icons.description_outlined);
    addRow('Legal land description', details['legalLandDescription'],
        Icons.pin_drop_outlined);
    addRow('Surface lease details', details['surfaceLeaseDetails'],
        Icons.oil_barrel_outlined);
    addRow('Well / lease identifiers', details['wellOrLeaseIdentifiers'],
        Icons.confirmation_number_outlined);
    addRow('Mineral & royalty rights', details['mineralAndRoyaltyRights'],
        Icons.layers_outlined);
    addRow('Listed by', details['listingRepresentation'], Icons.badge_outlined);
    addRow('Representing brokerage', details['brokerageName'],
        Icons.business_outlined);
    addRow('Agent license #', details['agentLicenseNumber'],
        Icons.verified_user_outlined);
    addRow('Jurisdiction', details['agentJurisdiction'], Icons.public_outlined);
    addRow('MLS® / listing ID', details['mlsNumber'], Icons.tag_outlined);

    final features = (details['propertyFeatures'] as Iterable?)
            ?.map((value) => '$value')
            .where((value) => value.trim().isNotEmpty)
            .toList() ??
        const <String>[];
    return _iosSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Listing details',
            style: TextStyle(
              color: _iosInk,
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
          ),
          if (entries.isNotEmpty) ...[
            const SizedBox(height: 6),
            for (var i = 0; i < entries.length; i++) ...[
              if (i > 0)
                const Divider(
                  height: 1,
                  thickness: 1,
                  color: Color(0xFFEBF0F5),
                ),
              _listingDetailRow(
                entries[i].label,
                entries[i].value,
                entries[i].icon,
              ),
            ],
          ],
          if (features.isNotEmpty) ...[
            const Divider(height: 20, color: _iosBorder),
            const Text(
              'Property features',
              style: TextStyle(color: _iosInk, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: features
                  .map(
                    (feature) => Chip(
                      avatar: const Icon(
                        Icons.check_circle_outline,
                        size: 16,
                        color: Colors.green,
                      ),
                      label: Text(feature),
                      visualDensity: VisualDensity.compact,
                    ),
                  )
                  .toList(),
            ),
          ],
          if (listing.category == 'Site & Property') ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: const Color(0xFFECFDF5),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFA7F3D0)),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.verified_user_outlined,
                    size: 18,
                    color: Color(0xFF047857),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      kRealEstateAdvertisingOnlyDisclosure,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF065F46),
                        height: 1.38,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            CreaDdfComplianceAttributionNotice(details: details),
            ExpRealtyLeadInquiryCard(
              listingId: listing.id,
              listingTitle: listing.title,
              locationLabel: listing.location,
              sellerUid: listing.sellerUid,
            ),
          ],
        ],
      ),
    );
  }

  Widget _listingDetailRow(String label, String value, IconData icon) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 19, color: _iosOrange),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: Text(
                label,
                style: const TextStyle(fontSize: 13, color: _muted),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 3,
              child: Text(
                value,
                textAlign: TextAlign.right,
                style: const TextStyle(
                  color: _iosInk,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      );

  Widget _locationPanel() {
    final hasPoint = listing.latitude != null && listing.longitude != null;
    final canMap = hasPoint &&
        (listing.locationVisibility == LocationVisibility.exact ||
            listing.locationVisibility == LocationVisibility.approximate);
    if (canMap) {
      return _iosSectionCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    _isWanted ? 'Requested delivery area' : 'Pickup location',
                    style: const TextStyle(
                      color: _iosInk,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                Text(
                  listing.locationVisibility == LocationVisibility.approximate
                      ? 'Approximate area'
                      : 'Exact location',
                  style: const TextStyle(color: _muted, fontSize: 12),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ListingLocationMap(
              point: LatLng(listing.latitude!, listing.longitude!),
              approximate:
                  listing.locationVisibility == LocationVisibility.approximate,
            ),
          ],
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7ED),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFED7AA)),
      ),
      child: Row(
        children: [
          const Icon(Icons.location_off_outlined, color: _iosOrange),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  listing.locationVisibility == LocationVisibility.hidden
                      ? (_isWanted
                          ? 'Delivery area hidden for privacy'
                          : 'Location hidden for site security')
                      : (_isWanted
                          ? 'Exact delivery area available by request'
                          : 'Exact location available by request'),
                  style: const TextStyle(
                    color: _iosInk,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  _isWanted
                      ? 'Ask the buyer to confirm the destination or service area.'
                      : 'Ask the seller for pickup directions.',
                  style: const TextStyle(fontSize: 12, color: _muted),
                ),
              ],
            ),
          ),
          IconButton.filled(
            style: IconButton.styleFrom(
              backgroundColor: _iosOrange,
              foregroundColor: Colors.white,
            ),
            tooltip: 'Request location',
            onPressed: _requestLocation,
            icon: const Icon(Icons.send_outlined),
          ),
        ],
      ),
    );
  }

  Future<void> _setFollow(bool value) async {
    if (!_firebaseReady) {
      setState(() => _following = value);
      _notice(
        value
            ? '${_isWanted ? 'Buyer' : 'Seller'} saved to your follows.'
            : '${_isWanted ? 'Buyer' : 'Seller'} removed from your follows.',
      );
      return;
    }
    try {
      await _actions.followSeller(
        listing.sellerUid,
        follow: value,
        notify: value && _notifications,
      );
      if (mounted) setState(() => _following = value);
      _notice(
        value
            ? '${_isWanted ? 'Buyer' : 'Seller'} saved to your follows.'
            : '${_isWanted ? 'Buyer' : 'Seller'} removed from your follows.',
      );
    } catch (error) {
      _notice(_actionError(error), tone: PipeStatusTone.error);
    }
  }

  Future<void> _setNotifications(bool value) async {
    if (!_firebaseReady) {
      setState(() {
        if (value) _following = true;
        _notifications = value;
      });
      _notice(
        value
            ? '${_isWanted ? 'New wanted ad' : 'New listing'} alerts enabled.'
            : 'Listing alerts disabled.',
      );
      return;
    }
    try {
      await _actions.followSeller(
        listing.sellerUid,
        follow: true,
        notify: value,
      );
      if (mounted) {
        setState(() {
          if (value) _following = true;
          _notifications = value;
        });
      }
      _notice(
        value
            ? '${_isWanted ? 'New wanted ad' : 'New listing'} alerts enabled.'
            : 'Listing alerts disabled.',
      );
    } catch (error) {
      _notice(_actionError(error), tone: PipeStatusTone.error);
    }
  }

  Future<void> _showDemoShowcasePreviewDialog({
    required String title,
    required String message,
  }) async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(
          Icons.auto_awesome_rounded,
          color: Color(0xFFD97706),
          size: 32,
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Text(
            message,
            style: const TextStyle(height: 1.45),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close Preview'),
          ),
          OutlinedButton.icon(
            onPressed: () {
              Navigator.pop(dialogContext);
              Navigator.of(context).maybePop();
              MarketplaceNavigation.goToWanted(context);
            },
            icon: const Icon(Icons.campaign_outlined, size: 16),
            label: const Text('Post Wanted / RFQ'),
          ),
          FilledButton.icon(
            onPressed: () {
              Navigator.pop(dialogContext);
              Navigator.of(context).maybePop();
              MarketplaceNavigation.goToSell(context);
            },
            style: FilledButton.styleFrom(
              backgroundColor: _iosOrange,
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.add_box_outlined, size: 16),
            label: const Text('List Equipment / Pipe'),
          ),
        ],
      ),
    );
  }

  Future<void> _messageSeller() async {
    if (_isDemoShowcaseListing(listing)) {
      await _showDemoShowcasePreviewDialog(
        title: 'Demo Showcase Messaging Preview',
        message:
            'This is Pipe Buyer’s official Demo Showcase listing. On live seller listings, clicking "Message seller" opens a direct, authenticated thread with the seller to request MTRs, inspection tallies, or pickup release coordinates.',
      );
      return;
    }
    if (!_firebaseReady) {
      _notice('Sign in to message the seller.', tone: PipeStatusTone.warning);
      return;
    }
    if (FirebaseAuth.instance.currentUser == null) {
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const MarketplaceAuthPage()),
      );
      if (FirebaseAuth.instance.currentUser == null) return;
    }
    try {
      final conversationId = await _actions.ensureConversation(
        listingId: listing.id,
        listingTitle: listing.title,
        sellerUid: listing.sellerUid,
        sellerName: listing.sellerName,
      );
      if (!mounted) return;
      await context.push(MarketplaceDeepLinks.conversation(conversationId));
    } catch (error) {
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          icon: const Icon(Icons.error_outline, color: Colors.red),
          title: const Text('Message could not be opened'),
          content: Text(_actionError(error)),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    }
  }

  String? _missingOfferRequirementMessage({
    required int requestedQty,
    required int listedQty,
    required String unitLabel,
    required num offeredUnit,
    required MarketplaceTruckingPlan? truckingPlan,
    required MarketplaceLocation? dispatchDeliveryLocation,
    required DateTime? truckingDate,
  }) {
    if (requestedQty <= 0) {
      return 'Enter at least 1 $unitLabel to submit';
    }
    if (listing.quantity != null && requestedQty > listedQty) {
      return 'Reduce quantity to $listedQty $unitLabel or fewer to submit';
    }
    if (offeredUnit <= 0) {
      return 'Enter an offer price above \$0 to submit';
    }
    if (truckingPlan == null) {
      return 'Select a trucking plan to submit';
    }
    if (truckingPlan == MarketplaceTruckingPlan.requestDispatch &&
        dispatchDeliveryLocation == null) {
      return 'Select a delivery location for Dispatch to submit';
    }
    if (truckingPlan == MarketplaceTruckingPlan.requestDispatch &&
        truckingDate == null) {
      return 'Add a trucking date to submit';
    }
    return null;
  }

  Future<void> _makeOffer() async {
    if (!_features.offers) {
      _notice('Offers are temporarily unavailable.',
          tone: PipeStatusTone.warning);
      return;
    }
    if (listing.transactionType == 'Auction') {
      if (!_firebaseReady) {
        return _notice('Sign in to participate in auctions.',
            tone: PipeStatusTone.warning);
      }
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) {
        return _notice('Sign in to participate in auctions.',
            tone: PipeStatusTone.warning);
      }
      final user =
          await FirebaseFirestore.instance.collection('users').doc(uid).get();
      final score = (user.data()?['userScore'] as num?)?.toInt() ?? 70;
      if (score <= 50) {
        return _notice(
          'A User Score above 50 is required to participate in auctions.',
          tone: PipeStatusTone.warning,
        );
      }
    }
    if (!mounted) return;
    final amount =
        TextEditingController(text: listing.numericPrice?.toStringAsFixed(2));
    final quantity = TextEditingController(
      text: listing.quantity == null ? '1' : '${listing.quantity}',
    );
    final note = TextEditingController();
    MarketplaceLocation? dispatchDeliveryLocation;
    DateTime? purchaseDate;
    DateTime? moneyTransferDate;
    DateTime? truckingDate;
    MarketplaceTruckingPlan? truckingPlan;

    final submitted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, refresh) {
          final offeredUnit =
              num.tryParse(amount.text.replaceAll(',', '')) ?? 0;
          final requestedQty =
              int.tryParse(quantity.text.replaceAll(RegExp(r'[^0-9]'), '')) ??
                  0;
          final askingUnit = listing.numericPrice ?? 0;
          final listedQty =
              listing.quantity ?? (requestedQty > 0 ? requestedQty : 1);
          final basisLower = listing.priceBasis.toLowerCase();
          final unitLabel = basisLower.contains('joint')
              ? 'joints'
              : basisLower.contains('piece') || basisLower.contains('each')
                  ? 'pieces'
                  : 'units';
          // PIPEBUYER_OFFER_SUMMARY_V4: original listing values remain static.
          final analysis = MarketplaceOfferAnalysis(
            listedQuantity: listedQty,
            requestedQuantity: requestedQty,
            askingUnitPrice: askingUnit,
            offeredUnitPrice: offeredUnit,
          );
          final missingReason = _missingOfferRequirementMessage(
            requestedQty: requestedQty,
            listedQty: listedQty,
            unitLabel: unitLabel,
            offeredUnit: offeredUnit,
            truckingPlan: truckingPlan,
            dispatchDeliveryLocation: dispatchDeliveryLocation,
            truckingDate: truckingDate,
          );

          void stepQuantity(int delta) {
            final next = (requestedQty + delta).clamp(
              1,
              listing.quantity ?? 999999,
            );
            quantity.text = '$next';
            refresh(() {});
          }

          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
            ),
            child: Align(
              alignment: Alignment.bottomCenter,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: 620,
                  maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.94,
                ),
                child: Material(
                  color: _iosCanvas,
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(24)),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ColoredBox(
                        color: Colors.white,
                        child: Column(
                          children: [
                            const SizedBox(height: 10),
                            Container(
                              width: 40,
                              height: 4,
                              decoration: BoxDecoration(
                                color: const Color(0xFFCBD5E1),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(18, 6, 10, 10),
                              child: Row(
                                children: [
                                  const Expanded(
                                    child: Text(
                                      'Make an offer',
                                      style: TextStyle(
                                        color: _iosInk,
                                        fontSize: 20,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Close offer sheet',
                                    onPressed: () =>
                                        Navigator.pop(sheetContext, false),
                                    style: IconButton.styleFrom(
                                      backgroundColor: const Color(0xFFF1F5F9),
                                      foregroundColor: _iosInk,
                                    ),
                                    icon: const Icon(Icons.close_rounded,
                                        size: 20),
                                  ),
                                ],
                              ),
                            ),
                            const Divider(
                                height: 1, thickness: 1, color: _iosBorder),
                          ],
                        ),
                      ),
                      Flexible(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: _iosNavy,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Seller asks ${listing.price}',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 16.5,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                          if (listing.quantity != null) ...[
                                            const SizedBox(height: 2),
                                            Text(
                                              '${listing.quantity} $unitLabel available',
                                              style: const TextStyle(
                                                color: Color(0xFFCBD5E1),
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Container(
                                      width: 46,
                                      height: 46,
                                      decoration: BoxDecoration(
                                        color:
                                            Colors.white.withValues(alpha: .12),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: _galleryPhotos.isNotEmpty
                                          ? ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                              child: PipeBuyerCachedImage(
                                                imageUrl: _galleryPhotos.first,
                                                fit: BoxFit.cover,
                                                fallback: Icon(
                                                  listing.icon,
                                                  color: Colors.white,
                                                ),
                                              ),
                                            )
                                          : Icon(
                                              listing.icon,
                                              color: Colors.white,
                                            ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                              _iosSectionCard(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        const Expanded(
                                          child: Text(
                                            'Quantity requested',
                                            style: TextStyle(
                                              color: _iosInk,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                        IconButton(
                                          tooltip: 'Decrease quantity',
                                          onPressed: requestedQty > 1
                                              ? () => stepQuantity(-1)
                                              : null,
                                          icon: const Icon(
                                              Icons.remove_circle_outline),
                                        ),
                                        IconButton(
                                          tooltip: 'Increase quantity',
                                          onPressed: listing.quantity == null ||
                                                  requestedQty < listedQty
                                              ? () => stepQuantity(1)
                                              : null,
                                          icon: const Icon(
                                              Icons.add_circle_outline),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    MarketplaceOfferQuantityField(
                                      controller: quantity,
                                      availableQuantity: listedQty,
                                      unitLabel: unitLabel,
                                      errorText: requestedQty <= 0
                                          ? 'Enter at least 1 $unitLabel.'
                                          : (listing.quantity != null &&
                                                  requestedQty > listedQty)
                                              ? 'Only $listedQty $unitLabel are available.'
                                              : null,
                                      onChanged: (_) => refresh(() {}),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                              _iosSectionCard(
                                child: TextField(
                                  controller: amount,
                                  onChanged: (_) => refresh(() {}),
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                  decoration: InputDecoration(
                                    labelText: 'Offer price',
                                    hintText: 'e.g. 70.00',
                                    helperText: listing.priceBasis.isEmpty
                                        ? 'Enter your price using the listing’s pricing unit.'
                                        : 'Price ${listing.priceBasis.toLowerCase()}',
                                    prefixText: '\$ ',
                                  ),
                                ),
                              ),
                              if (requestedQty > 0 && offeredUnit > 0) ...[
                                const SizedBox(height: 12),
                                MarketplaceOfferCommerceSummary(
                                  analysis: analysis,
                                  unitLabel: unitLabel,
                                ),
                              ],
                              const SizedBox(height: 12),
                              _iosSectionCard(
                                child: TextField(
                                  controller: note,
                                  maxLines: 3,
                                  decoration: const InputDecoration(
                                    labelText:
                                        'Conditions or message (optional)',
                                    hintText:
                                        'e.g. Conditional on inspection, documents, loading or pickup access',
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  const Expanded(
                                    child: Text(
                                      'Trucking plan',
                                      style: TextStyle(
                                        color: _iosInk,
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: truckingPlan == null
                                          ? const Color(0xFFFFEDD5)
                                          : const Color(0xFFE2E8F0),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      'required',
                                      style: TextStyle(
                                        color: truckingPlan == null
                                            ? _iosOrange
                                            : _iosInk,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              MarketplaceTruckingPlanSelector(
                                dispatchEnabled: _features.dispatch,
                                value: truckingPlan,
                                onChanged: (value) => refresh(() {
                                  truckingPlan = value;
                                  if (value !=
                                      MarketplaceTruckingPlan.requestDispatch) {
                                    dispatchDeliveryLocation = null;
                                  }
                                }),
                              ),
                              if (truckingPlan ==
                                  MarketplaceTruckingPlan.requestDispatch) ...[
                                const SizedBox(height: 8),
                                MarketplaceDeliveryLocationSelector(
                                  value: dispatchDeliveryLocation,
                                  onChanged: (value) => refresh(
                                    () => dispatchDeliveryLocation = value,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Container(
                                  padding: const EdgeInsets.all(11),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEAF8F1),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                        color: const Color(0xFFA7F3D0)),
                                  ),
                                  child: const Row(
                                    children: [
                                      Icon(
                                        Icons.verified_user_outlined,
                                        color: Colors.green,
                                        size: 18,
                                      ),
                                      SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          'Carrier bidding remains separate from the purchase price. You choose the winning trucking quote.',
                                          style: TextStyle(
                                            color: _iosInk,
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              const SizedBox(height: 14),
                              const Text(
                                'Proposed dates',
                                style: TextStyle(
                                  color: _iosInk,
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 2),
                              const Text(
                                'Add dates that matter to this purchase. A trucking date is required when requesting Dispatch.',
                                style: TextStyle(
                                  color: Color(0xFF66758A),
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 8),
                              MarketplaceOfferScheduleCard(
                                milestones: marketplaceOfferMilestones({
                                  'purchaseDate': purchaseDate,
                                  'moneyTransferDate': moneyTransferDate,
                                  'truckingDate': truckingDate,
                                }),
                                onMilestoneDateSelected: (dates) => refresh(() {
                                  purchaseDate = dates['purchase'];
                                  moneyTransferDate = dates['money_transfer'];
                                  truckingDate = dates['trucking'];
                                }),
                              ),
                            ],
                          ),
                        ),
                      ),
                      DecoratedBox(
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          border: Border(top: BorderSide(color: _iosBorder)),
                        ),
                        child: SafeArea(
                          top: false,
                          minimum: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (missingReason != null)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Text(
                                    missingReason,
                                    key: const Key(
                                        'make-offer-missing-requirement'),
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: _iosOrange,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              Wrap(
                                spacing: 10,
                                runSpacing: 8,
                                alignment: WrapAlignment.end,
                                children: [
                                  SizedBox(
                                    width:
                                        MediaQuery.sizeOf(sheetContext).width <
                                                340
                                            ? double.infinity
                                            : 120,
                                    child: OutlinedButton(
                                      onPressed: () =>
                                          Navigator.pop(sheetContext, false),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: _iosInk,
                                        side:
                                            const BorderSide(color: _iosBorder),
                                        minimumSize: const Size(0, 48),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(14),
                                        ),
                                      ),
                                      child: const Text(
                                        'Cancel',
                                        style: TextStyle(
                                            fontWeight: FontWeight.w800),
                                      ),
                                    ),
                                  ),
                                  SizedBox(
                                    width:
                                        MediaQuery.sizeOf(sheetContext).width <
                                                340
                                            ? double.infinity
                                            : 190,
                                    child: FilledButton(
                                      onPressed: missingReason != null
                                          ? null
                                          : () =>
                                              Navigator.pop(sheetContext, true),
                                      style: FilledButton.styleFrom(
                                        backgroundColor: _iosOrange,
                                        foregroundColor: Colors.white,
                                        disabledBackgroundColor:
                                            const Color(0xFFFED7AA),
                                        disabledForegroundColor: Colors.white,
                                        minimumSize: const Size(0, 48),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(14),
                                        ),
                                      ),
                                      child: const Text(
                                        'Submit offer',
                                        style: TextStyle(
                                            fontWeight: FontWeight.w800),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
    if (submitted != true) {
      amount.dispose();
      quantity.dispose();
      note.dispose();
      return;
    }
    final value = num.tryParse(amount.text.replaceAll(',', ''));
    final requestedQty =
        int.tryParse(quantity.text.replaceAll(RegExp(r'[^0-9]'), ''));
    if (value == null || value <= 0) {
      return _notice('Enter a valid offer amount.', tone: PipeStatusTone.error);
    }
    if (requestedQty == null || requestedQty <= 0) {
      return _notice('Enter a valid quantity.', tone: PipeStatusTone.error);
    }
    if (_isDemoShowcaseListing(listing)) {
      amount.dispose();
      quantity.dispose();
      note.dispose();
      await _showDemoShowcasePreviewDialog(
        title: 'Offer & Dispatch Preview Complete',
        message:
            'Your sample offer of \$${value.toStringAsFixed(2)} ($requestedQty units) was previewed on the Demo Showcase listing. On live listings, submitting an offer notifies the seller immediately and optionally opens your freight lane on the Dispatch Load Board.',
      );
      return;
    }
    try {
      await _actions.makeOffer(
        listingId: listing.id,
        sellerUid: listing.sellerUid,
        offeredUnitPrice: value,
        requestedQuantity: requestedQty,
        askingUnitPrice: listing.numericPrice,
        availableQuantity: listing.quantity,
        priceBasis: listing.priceBasis,
        note: note.text,
        purchaseDate: purchaseDate,
        moneyTransferDate: moneyTransferDate,
        truckingDate: truckingDate,
        truckingPlan: truckingPlan!.storageValue,
        dispatchDelivery: dispatchDeliveryLocation?.publicName.trim() ?? '',
        dispatchDeliveryLocation: dispatchDeliveryLocation,
        listingTitle: listing.title,
        pickupLabel: listing.location,
      );
      _notice(
        truckingPlan == MarketplaceTruckingPlan.requestDispatch
            ? 'Offer submitted. Your Dispatch request is live for carrier bids.'
            : 'Offer submitted to the seller.',
      );
    } catch (error) {
      _notice(_actionError(error), tone: PipeStatusTone.error);
    } finally {
      amount.dispose();
      quantity.dispose();
      note.dispose();
    }
  }

  Future<void> _reportListing() async {
    if (!_firebaseReady) {
      return _notice('Sign in to report a listing.',
          tone: PipeStatusTone.warning);
    }
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      return _notice('Sign in to report a listing.',
          tone: PipeStatusTone.warning);
    }
    if (uid == listing.sellerUid) {
      return _notice('You cannot report your own listing.',
          tone: PipeStatusTone.warning);
    }
    if (!mounted) return;
    final submitted = await showMarketplaceReportDialog(
      context,
      reportedUid: listing.sellerUid,
      targetType: 'listing',
      listingId: listing.id,
    );
    if (submitted) {
      _notice(
        'Thank you. Your report and evidence were sent for private review.',
      );
    }
  }

  Future<void> _getTruckingQuote() async {
    final id = listing.documentId;
    if (id == null || !_firebaseReady) return;
    final document = await FirebaseFirestore.instance
        .collection('public_listings')
        .doc(id)
        .get();
    if (!mounted || !document.exists) return;
    await MarketplaceFreightQuote.show(
      context,
      listingId: id,
      listing: document.data()!,
    );
  }

  Future<void> _requestLocation() async {
    final note = await _textDialog(
      _isWanted ? 'Confirm delivery area' : 'Request pickup location',
      _isWanted
          ? 'Please confirm the delivery destination or service area for this request.'
          : 'Please share pickup directions and an available viewing time.',
      'Send request',
    );
    if (note == null) return;
    if (!_firebaseReady) {
      _notice(
          'Location request sent to the ${_isWanted ? 'buyer' : 'seller'}.');
      return;
    }
    try {
      await _actions.requestLocation(
        listingId: listing.id,
        sellerUid: listing.sellerUid,
        note: note,
      );
      _notice(
        'Location request sent to the ${_isWanted ? 'buyer' : 'seller'}.',
      );
    } catch (error) {
      _notice(_actionError(error), tone: PipeStatusTone.error);
    }
  }

  Future<String?> _textDialog(
    String title,
    String initial,
    String action,
  ) async {
    final controller = TextEditingController(text: initial);
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(controller: controller, maxLines: 4),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: _iosOrange,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: Text(action),
          ),
        ],
      ),
    );
    controller.dispose();
    return result == null || result.isEmpty ? null : result;
  }

  void _showSellerProfile() {
    if (GoRouter.maybeOf(context) != null) {
      context.push(MarketplaceDeepLinks.profile(listing.sellerUid));
    }
  }

  String _actionError(Object error) {
    if (error is StateError) return error.message.toString();
    if (error is FirebaseException) {
      return '${error.message ?? 'Firebase rejected this action.'}\nCode: ${error.code}';
    }
    return 'Action failed. Check your connection and try again.';
  }

  void _notice(String text, {PipeStatusTone tone = PipeStatusTone.success}) {
    if (!mounted) return;
    setState(() => _statusMessage = text);
    PipeFeedback.show(context, message: text, tone: tone);
  }
}

class _ListingMetaPill extends StatelessWidget {
  const _ListingMetaPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: const Color(0xFFE8EEF5),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: _iosNavy),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                style: const TextStyle(
                  color: _iosInk,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      );
}

class _StableCreateListingPage extends StatefulWidget {
  const _StableCreateListingPage({
    super.key,
    required this.onHome,
    required this.auctionsEnabled,
    required this.wantedAdsEnabled,
    required this.regulatedListingsEnabled,
    required this.paidFeaturesEnabled,
    this.initialAuction = false,
    this.initialWanted = false,
  });

  final VoidCallback onHome;
  final bool initialAuction;
  final bool initialWanted;
  final bool auctionsEnabled;
  final bool wantedAdsEnabled;
  final bool regulatedListingsEnabled;
  final bool paidFeaturesEnabled;

  @override
  State<_StableCreateListingPage> createState() =>
      _StableCreateListingPageState();
}

class _StableCreateListingPageState extends State<_StableCreateListingPage> {
  final _sellerScroll = ScrollController();
  final _sellerSearch = TextEditingController();
  int _sellerStage = -1;
  bool _showSellerCategories = false;

  void _showSellerStage(int stage) {
    FocusScope.of(context).unfocus();
    setState(() => _sellerStage = stage);
    if (_sellerScroll.hasClients) _sellerScroll.jumpTo(0);
  }

  final _formKey = GlobalKey<FormState>();
  final _repository = MarketplaceCatalogRepository();
  final _mediaRepository = MarketplaceMediaRepository();
  final _title = TextEditingController();
  final _price = TextEditingController();
  final _description = TextEditingController();
  final _brand = TextEditingController();
  final _model = TextEditingController();
  final _manualEquipmentYear = TextEditingController();
  final _serialDecoder = MarketplaceSerialDecoder();
  final _quantity = TextEditingController();
  final _inspectionDetails = TextEditingController();
  final _machineHours = TextEditingController();
  final _serialNumber = TextEditingController();
  final _engineDetails = TextEditingController();
  final _attachments = TextEditingController();
  final _customProductType = TextEditingController();
  final _customPipeSize = TextEditingController();
  final _customPipeSchedule = TextEditingController();
  final _customPipeGrade = TextEditingController();
  final _customPipeConnection = TextEditingController();
  final _customPipeBand = TextEditingController();
  final _reservePrice = TextEditingController();
  final _buyItNowPrice = TextEditingController();
  final _minimumBidIncrement = TextEditingController(text: '25');
  final _landArea = TextEditingController();
  final _buildingArea = TextEditingController();
  final _zoningOrUse = TextEditingController();
  final _monthlyRevenue = TextEditingController();
  final _annualRevenue = TextEditingController();
  final _netOperatingIncome = TextEditingController();
  final _annualPropertyTax = TextEditingController();
  final _leaseDetails = TextEditingController();
  final _legalLandDescription = TextEditingController();
  final _surfaceLeaseDetails = TextEditingController();
  final _wellOrLeaseIdentifiers = TextEditingController();
  final _mineralAndRoyaltyRights = TextEditingController();
  final _brokerageName = TextEditingController();
  final _agentLicenseNumber = TextEditingController();
  final _mlsNumber = TextEditingController();
  String _listingRepresentation = 'Owner / Principal';
  String _brokerageEntityId = 'other-licensed-brokerage';
  String _agentJurisdiction = 'CA-AB (Alberta)';
  DateTime? _auctionStartAt;
  DateTime? _auctionEndAt;
  String? _category;
  String? _productType;
  String? _pipeSize;
  String? _pipeSchedule;
  String? _pipeGrade;
  String? _pipeConnection;
  String? _pipeLengthRange;
  String? _condition;
  String? _equipmentBrand;
  String? _equipmentModel;
  int? _equipmentYear;
  String _maintenanceHistory = 'Unknown / not available';
  String _operatingStatus = 'Operational';
  String _inspectionStatus = 'Not inspected / unknown';
  String _pipeBand = 'No band / unknown';
  String _listingType = 'For Sale';
  String _priceBasis = 'Per piece';
  String _priceFlexibility = 'Open to offers';
  String _landAreaUnit = 'Acres';
  String _buildingAreaUnit = 'Square feet';
  String _propertyInterest = 'Freehold / fee simple';
  String _propertyOffering = 'Land only';
  final Set<String> _propertyFeatures = <String>{};
  List<String> _pipeSizes = pipeNominalSizes;
  EquipmentCatalog _equipmentCatalog = EquipmentCatalog.fromLegacyBrandMap(
    equipmentBrandModels,
  );
  final Set<String> _hydratedManufacturerShards = <String>{};
  final List<XFile> _photos = [];
  int? _thumbnailPhotoIndex;
  XFile? _video;
  bool _boostRequested = false;
  MarketplaceLocation? _location;
  bool _publishing = false;
  bool _selectingPhotos = false;
  bool _selectingVideo = false;
  int _mediaCompleted = 0;
  int _mediaTotal = 0;
  double _mediaProgress = 0;
  String? _backgroundUploadMessage;
  String? _pendingDraftId;
  String? _pendingPublishRequestId;
  bool _didAttemptPublish = false;

  bool get _isAuction => _listingType == 'Auction';
  bool get _isWanted => _listingType == 'Wanted / Seeking';
  bool get _isProperty => _category == 'Site & Property';
  bool get _isPipeSelection =>
      isPipeOrTubularListing(category: _category, productType: _productType);
  bool get _isStructuredEquipment =>
      !_isProperty &&
      !_isPipeSelection &&
      categoryUsesStructuredEquipmentCatalog(_category);
  bool get _requiresEquipmentSpecs =>
      _isStructuredEquipment &&
      categoryRequiresEquipmentYearAndModel(_category);
  bool get _usesManualEquipmentYearAndModel =>
      _equipmentBrand != null &&
      _equipmentCatalog.requiresManualModelAndYear(_equipmentBrand);

  String _resolvedEquipmentBrand() {
    if (!_isStructuredEquipment) return _brand.text.trim();
    if (_equipmentBrand == _otherCatalogValue) return _brand.text.trim();
    return (_equipmentBrand ?? '').trim();
  }

  String _resolvedEquipmentModel() {
    if (!_isStructuredEquipment) return _model.text.trim();
    if (_usesManualEquipmentYearAndModel ||
        _equipmentModel == _otherCatalogValue) {
      return _model.text.trim();
    }
    return (_equipmentModel ?? '').trim();
  }

  int? _resolvedEquipmentYear() {
    if (!_isStructuredEquipment) return null;
    if (_usesManualEquipmentYearAndModel) {
      final parsed = int.tryParse(_manualEquipmentYear.text.trim());
      final maxYear = DateTime.now().year + 1;
      if (parsed != null && parsed >= 1900 && parsed <= maxYear) {
        return parsed;
      }
      return null;
    }
    return _equipmentYear;
  }

  bool get _equipmentChecklistComplete {
    if (!_requiresEquipmentSpecs) return true;
    return _resolvedEquipmentBrand().isNotEmpty &&
        _resolvedEquipmentYear() != null &&
        _resolvedEquipmentModel().isNotEmpty;
  }

  Future<void> _maybeHydrateManufacturerShard(String? brandName) async {
    final entry = _equipmentCatalog.findManufacturer(brandName);
    if (entry == null || !_hydratedManufacturerShards.add(entry.id)) return;
    final shard = await _repository.loadEquipmentManufacturerShard(entry.id);
    if (shard != null && mounted) {
      setState(() {
        _equipmentCatalog = _equipmentCatalog.mergeManufacturerOverrides([
          shard,
        ]);
      });
    }
  }

  String get _placement {
    if (_isAuction) return 'Auction';
    if (_isWanted) return 'Wanted';
    return 'Marketplace';
  }

  @override
  void initState() {
    super.initState();
    if (widget.initialAuction && widget.auctionsEnabled) {
      _listingType = 'Auction';
      _auctionStartAt = DateTime.now().add(const Duration(minutes: 10));
      _auctionEndAt = DateTime.now().add(const Duration(days: 7));
      _sellerStage = 1;
    } else if (widget.initialWanted && widget.wantedAdsEnabled) {
      _listingType = 'Wanted / Seeking';
      _priceFlexibility = 'Open to offers';
      _sellerStage = 1;
    }
    _loadCatalogs();
  }

  Future<void> _loadCatalogs() async {
    final results = await Future.wait([
      _repository.loadPipeSizes(pipeNominalSizes),
      _repository.loadEquipmentCatalog(equipmentBrandModels),
    ]);
    if (mounted) {
      setState(() {
        _pipeSizes = results[0] as List<String>;
        _equipmentCatalog = results[1] as EquipmentCatalog;
      });
    }
  }

  void _setPlacement(String placement) {
    final normalized = placement == 'Timed Buying' ? 'Auction' : placement;
    if (normalized == 'Auction' && !widget.auctionsEnabled) {
      _showDisabledFeature('Timed auctions');
      return;
    }
    if (normalized == 'Wanted' && !widget.wantedAdsEnabled) {
      _showDisabledFeature('Wanted ads');
      return;
    }
    setState(() {
      switch (normalized) {
        case 'Auction':
          _listingType = 'Auction';
          _auctionStartAt ??= DateTime.now().add(const Duration(minutes: 10));
          _auctionEndAt ??= DateTime.now().add(const Duration(days: 7));
          break;
        case 'Wanted':
          _listingType = 'Wanted / Seeking';
          _priceFlexibility = 'Open to offers';
          break;
        default:
          _listingType = 'For Sale';
      }
    });
  }

  void _showDisabledFeature(String feature) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('$feature are temporarily unavailable.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  void _selectSellerCategory(String? value) => setState(() {
        _category = value;
        _productType = null;
        _pipeSize = null;
        _pipeSchedule = null;
        _pipeGrade = null;
        _pipeConnection = null;
        _pipeLengthRange = null;
        _condition = null;
        _inspectionStatus = 'Not inspected / unknown';
        _pipeBand = 'No band / unknown';
        _equipmentBrand = null;
        _equipmentModel = null;
        _equipmentYear = null;
        _manualEquipmentYear.clear();
        _brand.clear();
        _model.clear();
        _serialNumber.clear();
        _engineDetails.clear();
        _machineHours.clear();
        _attachments.clear();
        _quantity.text = value == 'Heavy Equipment' ||
                value == 'Transport & Hauling' ||
                value == 'Site & Property'
            ? '1'
            : '';
        _priceBasis =
            value == 'Heavy Equipment' || value == 'Transport & Hauling'
                ? 'Total asking price'
                : value == 'Pipe & Tubing' ||
                        value == 'Pipe, Tubing & Materials'
                    ? 'Per piece'
                    : 'Total asking price';
      });

  void _selectSellerType(String? value) => setState(() {
        _productType = value;
        _pipeSize = null;
        _pipeSchedule = null;
        _pipeGrade = null;
        _pipeConnection = null;
        _pipeLengthRange = null;
        _condition = null;
        if (_category == 'Heavy Equipment' ||
            _category == 'Transport & Hauling') {
          if (_quantity.text.trim().isEmpty) {
            _quantity.text = '1';
          }
          _priceBasis = 'Total asking price';
        } else if (_category == 'Site & Property') {
          _quantity.text = '1';
          _priceBasis = 'Total asking price';
          if (value == 'Business for Sale') {
            _propertyOffering = 'Business only';
            _propertyInterest = 'Business interest';
          } else if (value == 'Lots & Vacant Land' ||
              value == 'Farm & Ranch Land') {
            _propertyOffering = 'Land only';
            _propertyInterest = 'Freehold / fee simple';
          } else if (value == 'Real Estate & Property' ||
              value == 'Commercial Property' ||
              value == 'Industrial Real Estate') {
            _propertyOffering = 'Land and buildings';
            _propertyInterest = 'Freehold / fee simple';
          } else if (value == 'Mineral Rights' ||
              value == 'Surface Rights' ||
              value == 'Oil & Gas Lease' ||
              value == 'Pipeline') {
            _propertyOffering = 'Rights or royalty interest';
            _propertyInterest = value == 'Mineral Rights'
                ? 'Mineral rights'
                : value == 'Surface Rights'
                    ? 'Surface rights'
                    : value == 'Pipeline'
                        ? 'Easement / right-of-way'
                        : 'Oil and gas lease';
          }
        }
      });

  Widget _sellerDraft() {
    final rows = [
      (
        1,
        'Item',
        _title.text.trim().isEmpty
            ? _productType ?? 'Choose item'
            : _title.text.trim(),
        Icons.inventory_2_outlined
      ),
      (
        2,
        'Specifications',
        _condition == null ? 'Add specs & condition' : _condition!,
        Icons.tune_outlined
      ),
      (
        3,
        'Price & description',
        _description.text.trim().isEmpty ? 'Add details' : _listingType,
        Icons.sell_outlined
      ),
      (
        4,
        'Pickup, privacy & media',
        _location == null
            ? 'Set location'
            : '${_photos.length} photos · Location set',
        Icons.add_location_alt_outlined
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(_title.text.trim().isEmpty ? 'Your listing' : _title.text.trim(),
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
        const SizedBox(height: 12),
        if (_photos.isNotEmpty)
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: FutureBuilder<Uint8List>(
              future: _photos[
                      (_thumbnailPhotoIndex ?? 0).clamp(0, _photos.length - 1)]
                  .readAsBytes(),
              builder: (context, snapshot) => snapshot.hasData
                  ? Image.memory(snapshot.data!, height: 140, fit: BoxFit.cover)
                  : const SizedBox(height: 140),
            ),
          ),
        MobileHomeTile(
            label: 'Photos · ${_photos.length}/12',
            leading: const Icon(Icons.add_a_photo_outlined),
            onTap: () => _showSellerStage(4)),
        const SizedBox(height: 8),
        for (final (stage, title, value, icon) in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: MobileHomeTile(
                label: '$title\n$value',
                leading: Icon(icon),
                onTap: () => _showSellerStage(stage)),
          ),
        FilledButton(
            onPressed: _publishing ? null : _reviewSellerListing,
            child: Text(_publishing ? 'Publishing…' : 'Review listing')),
      ],
    );
  }

  Future<void> _reviewSellerListing() async {
    FocusScope.of(context).unfocus();
    final invalid = _formKey.currentState!.validateGranularly();
    if (invalid.isNotEmpty) {
      final steps = invalid
          .map((field) =>
              field.context
                  .findAncestorWidgetOfExactType<
                      MarketplaceListingSectionCard>()
                  ?.step ??
              1)
          .toList()
        ..sort();
      _showSellerStage(steps.first);
      PipeFeedback.show(context,
          message: 'Complete the highlighted fields.',
          tone: PipeStatusTone.warning);
      return;
    }
    if (_location == null) {
      _showSellerStage(4);
      PipeFeedback.show(context,
          message: 'Set a location and privacy level.',
          tone: PipeStatusTone.warning);
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Review listing'),
        content: SingleChildScrollView(
          child: Text([
            _title.text.trim(),
            _listingType,
            if (_price.text.trim().isNotEmpty)
              'Price (CAD): ${_price.text.trim()}',
            _description.text.trim(),
            '${_photos.length} photos',
            if (_boostRequested) 'Listing boost requested',
          ].join('\n\n')),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Keep editing')),
          FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Publish')),
        ],
      ),
    );
    if (mounted && confirmed == true && !_publishing) await _publish();
  }

  Widget _listingHeader(User user) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          children: [
            const Text(
              'Create listing',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.3,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: const Color(0xFFDCE5EF)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.verified_user_outlined,
                    size: 14,
                    color: _orange,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Listing as ${user.email ?? 'your marketplace account'}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: _muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        MarketplaceListingPlacementSelector(
          selected: _isAuction ? 'Timed Buying' : _placement,
          onChanged: _setPlacement,
          timedBuyingEnabled: widget.auctionsEnabled,
          wantedEnabled: widget.wantedAdsEnabled,
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFDCE5EF)),
          ),
          child: Wrap(
            spacing: 10,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.table_chart_outlined,
                    size: 18,
                    color: PipeBuyerColors.orange,
                  ),
                  SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Have a pipe yard tally sheet or dealer spreadsheet? Paste a CSV / TSV row to pre-fill specs.',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: PipeBuyerColors.ink,
                      ),
                    ),
                  ),
                ],
              ),
              OutlinedButton.icon(
                key: const Key('create_listing_csv_import_btn'),
                onPressed: _openCsvQuickImportDialog,
                style: OutlinedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
                icon: const Icon(Icons.upload_file_outlined, size: 16),
                label: const Text(
                  'Quick-Import CSV / Yard Row',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _openCsvQuickImportDialog() async {
    final csvController = TextEditingController();
    final imported = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Quick-Import Yard Sheet / CSV Row'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Paste a comma- or tab-separated row from your pipe tally or equipment spreadsheet. Supported column order:',
                style: TextStyle(fontSize: 12.5, color: _muted),
              ),
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'Title, Category, ProductType, Size/Model, Grade/Brand, Quantity, Price, Condition, Description',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    fontFamily: 'monospace',
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('csv_import_text_input'),
                controller: csvController,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'CSV or Tab-Separated Row',
                  hintText:
                      'Enter or paste your inventory row (optional header row is automatically skipped)',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton.icon(
            key: const Key('csv_import_apply_btn'),
            onPressed: () =>
                Navigator.of(dialogContext).pop(csvController.text.trim()),
            icon: const Icon(Icons.check_rounded, size: 17),
            label: const Text('Apply to Form'),
          ),
        ],
      ),
    );
    csvController.dispose();
    if (imported == null || imported.trim().isEmpty || !mounted) return;
    _applyCsvRowToForm(imported);
  }

  void _applyCsvRowToForm(String rawInput) {
    final lines = rawInput
        .split(RegExp(r'\r?\n'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();
    if (lines.isEmpty) return;
    var dataLine = lines.first;
    if (lines.length > 1 &&
        dataLine.toLowerCase().contains('title') &&
        dataLine.toLowerCase().contains('category')) {
      dataLine = lines[1];
    }
    final delimiter = dataLine.contains('\t') ? '\t' : ',';
    final cols = dataLine.split(delimiter).map((c) => c.trim()).toList();
    if (cols.isEmpty) return;

    final categories = phase1MarketplaceCategories(
      regulatedListingsEnabled: widget.regulatedListingsEnabled,
    );

    setState(() {
      if (cols.isNotEmpty && cols[0].isNotEmpty) {
        _title.text = cols[0];
      }
      if (cols.length > 1 && cols[1].isNotEmpty) {
        final matchedCat = categories
            .where(
              (c) =>
                  c.name.toLowerCase() == cols[1].toLowerCase() ||
                  c.name.toLowerCase().contains(cols[1].toLowerCase()),
            )
            .firstOrNull;
        if (matchedCat != null) {
          _category = matchedCat.name;
        }
      }
      final activeCat =
          categories.where((c) => c.name == _category).firstOrNull;
      if (cols.length > 2 && cols[2].isNotEmpty && activeCat != null) {
        final matchedType = activeCat.types
            .where((t) => t.toLowerCase() == cols[2].toLowerCase())
            .firstOrNull;
        if (matchedType != null) {
          _productType = matchedType;
        } else {
          _productType = _otherCatalogValue;
          _customProductType.text = cols[2];
        }
      }
      if (cols.length > 3 && cols[3].isNotEmpty) {
        if (_isPipeSelection) {
          if (_pipeSizes.contains(cols[3])) {
            _pipeSize = cols[3];
          } else {
            _pipeSize = _otherCatalogValue;
            _customPipeSize.text = cols[3];
          }
        } else {
          _model.text = cols[3];
        }
      }
      if (cols.length > 4 && cols[4].isNotEmpty) {
        if (_isPipeSelection) {
          _pipeGrade = _otherCatalogValue;
          _customPipeGrade.text = cols[4];
        } else {
          _brand.text = cols[4];
        }
      }
      if (cols.length > 5 && cols[5].isNotEmpty) {
        _quantity.text = cols[5].replaceAll(RegExp(r'[^0-9]'), '');
      }
      if (cols.length > 6 && cols[6].isNotEmpty) {
        _price.text = cols[6].replaceAll(RegExp(r'[^0-9.]'), '');
      }
      if (cols.length > 7 && cols[7].isNotEmpty) {
        final condOptions = marketplaceConditionsFor(_category, _productType);
        final matchedCond = condOptions
            .where((c) => c.toLowerCase().contains(cols[7].toLowerCase()))
            .firstOrNull;
        if (matchedCond != null) {
          _condition = matchedCond;
        }
      }
      if (cols.length > 8 && cols[8].isNotEmpty) {
        _description.text = cols.sublist(8).join(', ');
      }
    });
    PipeFeedback.show(
      context,
      message: 'Imported specifications into listing form.',
      tone: PipeStatusTone.success,
    );
  }

  Widget _wantedSetupCard() => const Card(
        margin: EdgeInsets.zero,
        color: Color(0xFFF3F0FF),
        child: Padding(
          padding: EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.campaign_outlined, color: Color(0xFF7557D3)),
                  SizedBox(width: 8),
                  Text(
                    'Wanted ad requirements',
                    style: TextStyle(fontWeight: FontWeight.w900),
                  ),
                ],
              ),
              SizedBox(height: 8),
              Text(
                'Enter the exact item, acceptable condition, quantity needed, target budget, and delivery or search area. Suppliers can open your public profile and respond through secure in-app messages.',
              ),
              SizedBox(height: 8),
              Text(
                'Do not include private contact, payment, or site-access details in the public description.',
                style: TextStyle(fontSize: 11, color: _muted),
              ),
            ],
          ),
        ),
      );

  @override
  void dispose() {
    _sellerScroll.dispose();
    _sellerSearch.dispose();
    _title.dispose();
    _price.dispose();
    _description.dispose();
    _brand.dispose();
    _model.dispose();
    _manualEquipmentYear.dispose();
    _serialDecoder.dispose();
    _quantity.dispose();
    _inspectionDetails.dispose();
    _machineHours.dispose();
    _serialNumber.dispose();
    _engineDetails.dispose();
    _attachments.dispose();
    _customProductType.dispose();
    _customPipeSize.dispose();
    _customPipeSchedule.dispose();
    _customPipeGrade.dispose();
    _customPipeConnection.dispose();
    _customPipeBand.dispose();
    _reservePrice.dispose();
    _buyItNowPrice.dispose();
    _minimumBidIncrement.dispose();
    _landArea.dispose();
    _buildingArea.dispose();
    _zoningOrUse.dispose();
    _monthlyRevenue.dispose();
    _annualRevenue.dispose();
    _netOperatingIncome.dispose();
    _annualPropertyTax.dispose();
    _leaseDetails.dispose();
    _legalLandDescription.dispose();
    _surfaceLeaseDetails.dispose();
    _wellOrLeaseIdentifiers.dispose();
    _mineralAndRoyaltyRights.dispose();
    _brokerageName.dispose();
    _agentLicenseNumber.dispose();
    _mlsNumber.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return _signInRequired();

    final categories = phase1MarketplaceCategories(
      regulatedListingsEnabled: widget.regulatedListingsEnabled,
    );
    final category =
        categories.where((item) => item.name == _category).firstOrNull;
    final isPipe = _isPipeSelection;
    final isMachine = _category == 'Heavy Equipment';
    final isStructuredEquipment = _isStructuredEquipment;
    final requiresEquipmentSpecs = _requiresEquipmentSpecs;
    final isProperty = _isProperty;
    final isRental = _listingType == 'For Rent';
    final basePriceBasisOptions = isMachine
        ? const ['Total asking price', 'Price per machine', 'Call for price']
        : isProperty
            ? const [
                'Total asking price',
                'Per acre',
                'Per hectare',
                'Monthly lease',
                'Annual lease',
                'Call for price',
              ]
            : isPipe
                ? const [
                    'Per piece',
                    'Total for all',
                    'Per foot',
                    'Per metre',
                    'Per joint',
                    'Per bundle',
                    'Call for price',
                  ]
                : const ['Total asking price', 'Per item', 'Call for price'];
    final priceBasisOptions = isRental
        ? <String>{
            'Per day',
            'Per week',
            'Per month',
            ...basePriceBasisOptions,
          }.toList(growable: false)
        : basePriceBasisOptions;
    final displayedPriceBasis = priceBasisOptions.contains(_priceBasis)
        ? _priceBasis
        : priceBasisOptions.first;
    final conditionOptions = marketplaceConditionsFor(_category, _productType);
    final isWanted = _isWanted;
    final platform = Theme.of(context).platform;
    final guidedSeller = !kIsWeb &&
        (platform == TargetPlatform.iOS || platform == TargetPlatform.android);
    final inheritedTheme = Theme.of(context);
    final controlRadius = BorderRadius.circular(10);
    const fieldBorderColor = Color(0xFFCFD9E6);
    const fieldErrorColor = Color(0xFFD92D20);
    const fieldSuccessColor = Color(0xFF148A45);
    final compactFormTheme = inheritedTheme.copyWith(
      inputDecorationTheme: inheritedTheme.inputDecorationTheme.copyWith(
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 11,
        ),
        labelStyle: const TextStyle(
          color: Color(0xFF475569),
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        floatingLabelStyle: WidgetStateTextStyle.resolveWith((states) {
          if (states.contains(WidgetState.error)) {
            return const TextStyle(
              color: fieldErrorColor,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            );
          }
          if (states.contains(WidgetState.focused)) {
            return const TextStyle(
              color: _orange,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            );
          }
          return const TextStyle(
            color: Color(0xFF475569),
            fontSize: 12,
            fontWeight: FontWeight.w700,
          );
        }),
        hintStyle: const TextStyle(color: _muted, fontSize: 13),
        errorStyle: const TextStyle(
          color: fieldErrorColor,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
        prefixIconColor: const Color(0xFF526378),
        suffixIconColor: const Color(0xFF526378),
        border: OutlineInputBorder(
          borderRadius: controlRadius,
          borderSide: const BorderSide(color: fieldBorderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: controlRadius,
          borderSide: const BorderSide(color: fieldBorderColor),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: controlRadius,
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: controlRadius,
          borderSide: const BorderSide(color: _orange, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: controlRadius,
          borderSide: const BorderSide(color: fieldErrorColor),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: controlRadius,
          borderSide: const BorderSide(
            color: fieldErrorColor,
            width: 1.8,
          ),
        ),
      ),
    );

    final sortedCategories = categories.toList()
      ..sort((a, b) => naturalCompare(a.name, b.name));
    final sortedProductTypes = ((category?.types ?? const <String>[]).toList()
          ..sort(naturalCompare))
        .followedBy(const [_otherCatalogValue]).toList(growable: false);

    final Widget categoryDropdown = DropdownButtonFormField<String>(
      initialValue: _category,
      isExpanded: true,
      itemHeight: null,
      decoration: InputDecoration(
        labelText: 'Category *',
        prefixIconConstraints: const BoxConstraints(
          minWidth: 42,
          minHeight: 38,
        ),
        prefixIcon: _category == null
            ? const Icon(Icons.category_outlined, size: 20)
            : Padding(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
                child: CatalogIcon(label: _category, size: 22),
              ),
      ),
      selectedItemBuilder: (context) => sortedCategories
          .map(
            (item) => Align(
              alignment: Alignment.centerLeft,
              child: Text(
                item.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          )
          .toList(),
      items: sortedCategories
          .map(
            (item) => DropdownMenuItem(
              value: item.name,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    SizedBox.square(
                      dimension: 34,
                      child: Center(
                        child: CatalogIcon(label: item.name, size: 30),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          Text(
                            item.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: _muted,
                              fontSize: 10.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
          .toList(),
      onChanged: _selectSellerCategory,
      validator: (selectedValue) =>
          selectedValue == null ? 'Select a category' : null,
    );

    final Widget productTypeDropdown = DropdownButtonFormField<String>(
      initialValue: _productType,
      isExpanded: true,
      itemHeight: null,
      decoration: InputDecoration(
        labelText: 'Product type *',
        prefixIconConstraints: const BoxConstraints(
          minWidth: 42,
          minHeight: 38,
        ),
        prefixIcon: _productType == null
            ? const Icon(Icons.inventory_2_outlined, size: 20)
            : Padding(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
                child: CatalogIcon(
                  label: _productType,
                  fallbackLabel: _category,
                  size: 22,
                ),
              ),
      ),
      selectedItemBuilder: category == null
          ? null
          : (context) => sortedProductTypes
              .map(
                (type) => Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    type,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              )
              .toList(),
      items: sortedProductTypes
          .map(
            (type) => DropdownMenuItem(
              value: type,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    SizedBox.square(
                      dimension: 34,
                      child: Center(
                        child: CatalogIcon(
                          label: type,
                          fallbackLabel: _category,
                          size: 30,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            type,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          if (category != null)
                            Text(
                              marketplaceProductTypeDescription(type, category),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _muted,
                                fontSize: 10.5,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
          .toList(),
      onChanged: category == null ? null : _selectSellerType,
      validator: (selectedValue) =>
          selectedValue == null ? 'Select a product type' : null,
    );

    final Widget quantityField = TextFormField(
      key: ValueKey('quantity-$isMachine'),
      controller: _quantity,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(
        labelText: isMachine
            ? (isWanted ? 'Machines needed *' : 'Identical machines *')
            : (isWanted ? 'Quantity needed *' : 'Quantity *'),
        hintText: isMachine ? '1' : 'e.g. 43',
        suffixText: isMachine ? 'unit(s)' : 'pcs',
        prefixIcon: const Icon(Icons.numbers, size: 20),
      ),
      validator: (value) => (value == null || value.trim().isEmpty)
          ? isWanted
              ? 'Enter the quantity needed'
              : 'Enter the available quantity'
          : null,
    );

    final Widget conditionDropdown = DropdownButtonFormField<String>(
      key: ValueKey(
        'condition-${_category ?? ''}-${_productType ?? ''}-${_condition ?? ''}',
      ),
      initialValue: _condition,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: isWanted
            ? 'Acceptable condition / quality *'
            : 'Condition / quality *',
        prefixIcon: const Icon(Icons.fact_check_outlined, size: 20),
      ),
      selectedItemBuilder: (context) => conditionOptions
          .map(
            (value) => Align(
              alignment: Alignment.centerLeft,
              child: Text(value, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          )
          .toList(),
      items: conditionOptions.map((value) {
        final visual = _conditionVisual(value);
        return DropdownMenuItem(
          value: value,
          child: MarketplaceFormOption(
            label: value,
            icon: visual.icon,
            iconColor: visual.color,
          ),
        );
      }).toList(),
      onChanged: (value) => setState(() => _condition = value),
      validator: (selectedValue) =>
          selectedValue == null ? 'Select condition' : null,
    );

    final inspectionOptions = marketplaceInspectionStatusesFor(
      category: _category,
      productType: _productType,
    );
    final effectiveInspectionStatus =
        inspectionOptions.contains(_inspectionStatus)
            ? _inspectionStatus
            : inspectionOptions.first;
    final Widget inspectionStatusDropdown = DropdownButtonFormField<String>(
      key: ValueKey(
        'inspection-${_category ?? ''}-${_productType ?? ''}-$effectiveInspectionStatus',
      ),
      initialValue: effectiveInspectionStatus,
      isExpanded: true,
      decoration: InputDecoration(
        labelText:
            isPipe ? 'Tubular inspection / MTR status' : 'Inspection status',
        prefixIcon: const Icon(Icons.search_outlined, size: 20),
      ),
      selectedItemBuilder: (context) => inspectionOptions
          .map(
            (value) => Align(
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          )
          .toList(),
      items: inspectionOptions.map((value) {
        final visual = _inspectionVisual(value);
        return DropdownMenuItem(
          value: value,
          child: MarketplaceFormOption(
            label: value,
            icon: visual.icon,
            iconColor: visual.color,
          ),
        );
      }).toList(),
      onChanged: (value) => setState(
        () => _inspectionStatus = value ?? 'Not inspected / unknown',
      ),
    );

    final Widget inspectionDetailsField = TextFormField(
      controller: _inspectionDetails,
      decoration: const InputDecoration(
        labelText: 'Inspection details (optional)',
        hintText: 'Inspector, date, report #, wall loss or test',
        prefixIcon: Icon(Icons.description_outlined, size: 20),
      ),
    );

    final Widget priceAmountField = TextFormField(
      controller: _price,
      onChanged: (_) => setState(() {}),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: const [MarketplaceMoneyInputFormatter()],
      enabled: _priceBasis != 'Call for price',
      decoration: InputDecoration(
        labelText: isWanted
            ? 'Target budget / price (CAD)'
            : isMachine
                ? (_isAuction
                    ? 'Starting bid (CAD) *'
                    : 'Equipment asking price (CAD)')
                : (_isAuction ? 'Starting bid (CAD) *' : 'Price (CAD)'),
        hintText: isWanted
            ? 'Optional target budget'
            : _isAuction
                ? 'Required starting bid'
                : 'Blank = contact seller',
        prefixIcon: const Icon(Icons.attach_money, size: 20),
      ),
      validator: (value) => _isAuction &&
              num.tryParse(value?.replaceAll(RegExp(r'[^0-9.]'), '') ?? '') ==
                  null
          ? 'Enter a starting bid'
          : null,
    );

    final Widget priceBasisDropdown = DropdownButtonFormField<String>(
      initialValue: displayedPriceBasis,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: isWanted ? 'Budget is based on' : 'Price is',
        prefixIcon: const Icon(Icons.calculate_outlined, size: 20),
      ),
      selectedItemBuilder: (context) => priceBasisOptions
          .map(
            (value) => Align(
              alignment: Alignment.centerLeft,
              child: Text(value, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          )
          .toList(),
      items: priceBasisOptions
          .map(
            (value) => DropdownMenuItem(
              value: value,
              child: MarketplaceFormOption(
                label: value,
                icon: _priceBasisIcon(value),
              ),
            ),
          )
          .toList(),
      onChanged: (value) => setState(() {
        _priceBasis = value ?? priceBasisOptions.first;
        if (_priceBasis == 'Call for price') _price.clear();
      }),
    );

    final Widget? marketplaceListingTypeDropdown = (!_isAuction && !isWanted)
        ? DropdownButtonFormField<String>(
            initialValue: _listingType,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Listing type *',
              prefixIcon: Icon(Icons.sell_outlined, size: 20),
            ),
            selectedItemBuilder: (context) =>
                const ['For Sale', 'For Rent', 'Request for Quote']
                    .map(
                      (value) => Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          value,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
            items: const ['For Sale', 'For Rent', 'Request for Quote']
                .map(
                  (type) => DropdownMenuItem(
                    value: type,
                    child: MarketplaceFormOption(
                      label: type,
                      icon: _listingTypeIcon(type),
                    ),
                  ),
                )
                .toList(),
            onChanged: (value) => setState(() {
              _listingType = value ?? 'For Sale';
              if (_listingType == 'For Rent' &&
                  !const {
                    'Per day',
                    'Per week',
                    'Per month',
                  }.contains(_priceBasis)) {
                _priceBasis = 'Per day';
              } else if (_listingType == 'Request for Quote') {
                _priceBasis = 'Call for price';
                _price.clear();
              }
            }),
          )
        : null;

    final Widget locationButton = OutlinedButton.icon(
      onPressed: _chooseLocation,
      icon: Icon(
        _location == null
            ? Icons.add_location_alt_outlined
            : Icons.check_circle_rounded,
        color: _location == null ? _orange : fieldSuccessColor,
        size: 19,
      ),
      label: Text(
        _location == null
            ? isWanted
                ? 'Set delivery or search area & privacy *'
                : 'Set pickup location & privacy *'
            : '${_location!.publicName} • ${_location!.visibility.label}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      style: OutlinedButton.styleFrom(
        backgroundColor: const Color(0xFFF8FAFC),
        side: BorderSide(
          color: _location == null
              ? fieldBorderColor
              : fieldSuccessColor.withValues(alpha: 0.55),
        ),
        shape: RoundedRectangleBorder(borderRadius: controlRadius),
        minimumSize: const Size.fromHeight(48),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        alignment: Alignment.centerLeft,
      ),
    );

    final Widget mediaUploaderBox = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: controlRadius,
        border: Border.all(color: fieldBorderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.photo_library_outlined,
                    size: 18,
                    color: Color(0xFF475569),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${isWanted ? 'Reference photos' : 'Photos'} ${_photos.length}/12',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Text(
                    '• Max 5 MB',
                    style: TextStyle(fontSize: 11, color: _muted),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      minimumSize: const Size(0, 32),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: _photos.length >= 12 || _selectingPhotos
                        ? null
                        : _selectPhotos,
                    icon: _selectingPhotos
                        ? const SizedBox.square(
                            dimension: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(
                            Icons.add_photo_alternate_outlined,
                            size: 16,
                          ),
                    label: Text(
                      _selectingPhotos ? 'Loading…' : 'Add photos',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  const SizedBox(width: 4),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      minimumSize: const Size(0, 32),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: _selectingVideo ? null : _selectVideo,
                    icon: _selectingVideo
                        ? const SizedBox.square(
                            dimension: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.videocam_outlined, size: 16),
                    label: Text(
                      _video == null ? 'Add video' : 'Replace video',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  if (_video != null)
                    IconButton(
                      tooltip: 'Remove video',
                      visualDensity: VisualDensity.compact,
                      constraints: const BoxConstraints(
                        minWidth: 28,
                        minHeight: 28,
                      ),
                      padding: EdgeInsets.zero,
                      onPressed: () => setState(() => _video = null),
                      icon: const Icon(Icons.close, size: 16),
                    ),
                ],
              ),
            ],
          ),
          if (_video != null) ...[
            const SizedBox(height: 4),
            Text(
              'Video attached: ${_video!.name} (max 45s / 25 MB)',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: fieldSuccessColor,
              ),
            ),
          ],
          if (_photos.isNotEmpty) ...[
            const SizedBox(height: 8),
            const Text(
              'Tap a photo to set the listing thumbnail:',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: List.generate(
                _photos.length,
                (index) => GestureDetector(
                  onTap: () => setState(() => _thumbnailPhotoIndex = index),
                  child: Container(
                    width: 86,
                    padding: const EdgeInsets.all(2.5),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: _thumbnailPhotoIndex == index
                            ? _orange
                            : const Color(0xFFD8E0E9),
                        width: _thumbnailPhotoIndex == index ? 2.5 : 1,
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(7),
                          child: FutureBuilder<Uint8List>(
                            future: _photos[index].readAsBytes(),
                            builder: (context, snapshot) => SizedBox(
                              width: 80,
                              height: 66,
                              child: snapshot.hasData
                                  ? Image.memory(
                                      snapshot.data!,
                                      fit: BoxFit.cover,
                                    )
                                  : const ColoredBox(
                                      color: Color(0xFFE8EEF5),
                                      child: Center(
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      ),
                                    ),
                            ),
                          ),
                        ),
                        if (_thumbnailPhotoIndex == index)
                          const Positioned(
                            left: 3,
                            bottom: 3,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: _orange,
                                borderRadius: BorderRadius.all(
                                  Radius.circular(8),
                                ),
                              ),
                              child: Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 5,
                                  vertical: 2,
                                ),
                                child: Text(
                                  'Cover',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 8,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        Positioned(
                          right: 2,
                          top: 2,
                          child: InkWell(
                            onTap: () => _removePhoto(index),
                            child: const CircleAvatar(
                              radius: 10,
                              backgroundColor: Colors.black87,
                              child: Icon(
                                Icons.close,
                                size: 12,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );

    final Widget publishButton = FilledButton.icon(
      onPressed: _publishing ? null : _publish,
      icon: _publishing
          ? const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.publish_outlined, size: 19),
      label: Text(
        _publishing
            ? _mediaTotal > 0 && _mediaCompleted < _mediaTotal
                ? 'Uploading $_mediaCompleted of $_mediaTotal…'
                : 'Publishing…'
            : _pendingDraftId != null
                ? 'Retry draft upload & publish'
                : isWanted
                    ? 'Publish wanted ad'
                    : _isAuction
                        ? 'Publish timed auction'
                        : 'Publish listing',
      ),
      style: FilledButton.styleFrom(
        backgroundColor: _orange,
        foregroundColor: Colors.white,
        minimumSize: const Size(210, 50),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
        shape: RoundedRectangleBorder(borderRadius: controlRadius),
      ),
    );

    return Theme(
      data: compactFormTheme,
      child: ListView(
        controller: _sellerScroll,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 980),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!guidedSeller)
                    _listingHeader(user)
                  else if (_sellerStage == -1) ...[
                    const Text('What would you like to do?',
                        style: TextStyle(
                            fontSize: 24, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 12),
                    MarketplaceMobileHome.tileGrid(context, [
                      for (final (label, placement, icon, asset) in [
                        (
                          'Sell an item',
                          'Marketplace',
                          Icons.storefront_outlined,
                          'pipe_buyer_action_sell.webp',
                        ),
                        (
                          'Rent out equipment',
                          'For Rent',
                          Icons.event_available_outlined,
                          'mobile_home_excavator.webp',
                        ),
                        (
                          'Request a quote',
                          'Request for Quote',
                          Icons.request_quote_outlined,
                          'pipe_buyer_action_list_services.webp',
                        ),
                        if (widget.auctionsEnabled)
                          (
                            'Timed Buying',
                            'Timed Buying',
                            Icons.timer_outlined,
                            'pipe_buyer_action_timed_buying.webp',
                          ),
                        if (widget.wantedAdsEnabled)
                          (
                            'Post a wanted ad',
                            'Wanted Ad',
                            Icons.campaign_outlined,
                            'pipe_buyer_action_wanted.webp',
                          ),
                      ])
                        MarketplaceActionTile(
                          compact: true,
                          action: MarketplaceMenuAction(
                            label: label,
                            icon: icon,
                            asset: asset,
                            selected: false,
                            onTap: () {
                              _setPlacement(placement);
                              if (placement == 'For Rent' ||
                                  placement == 'Request for Quote') {
                                setState(() => _listingType = placement);
                              }
                              _showSellerStage(1);
                            },
                          ),
                        ),
                    ]),
                  ] else if (_sellerStage == 0)
                    _sellerDraft()
                  else
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () => _showSellerStage(
                            _sellerStage == 1 && _productType == null ? -1 : 0),
                        icon: const Icon(Icons.arrow_back),
                        label: Text(_sellerStage == 1 && _productType == null
                            ? 'Listing options'
                            : 'Your listing'),
                      ),
                    ),
                  const SizedBox(height: 12),
                  Form(
                    key: _formKey,
                    autovalidateMode: _didAttemptPublish
                        ? AutovalidateMode.onUserInteraction
                        : AutovalidateMode.disabled,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // ====================================================
                        // STEP 1: CATEGORY & CORE IDENTITY (COMPACT 2-ROW CARD)
                        // ====================================================
                        MarketplaceListingSectionCard(
                          step: 1,
                          visible: !guidedSeller || _sellerStage == 1,
                          showStep: !guidedSeller,
                          title: guidedSeller
                              ? 'What are you listing?'
                              : 'Category & core identity',
                          description:
                              'Headline title, category, and product type.',
                          icon: Icons.category_outlined,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (guidedSeller) ...[
                                TextField(
                                  controller: _sellerSearch,
                                  onChanged: (_) => setState(() {}),
                                  decoration: const InputDecoration(
                                      labelText:
                                          'Search categories or item types',
                                      prefixIcon: Icon(Icons.search)),
                                ),
                                const SizedBox(height: 10),
                                if (_sellerSearch.text.trim().isEmpty &&
                                    category != null &&
                                    !_showSellerCategories)
                                  MobileHomeTile(
                                    label: '${category.name} · Change',
                                    leading: CatalogIcon(
                                        label: category.name, size: 30),
                                    onTap: () => setState(
                                        () => _showSellerCategories = true),
                                  )
                                else if (_sellerSearch.text.trim().isEmpty)
                                  MarketplaceMobileHome.tileGrid(context, [
                                    for (final item in sortedCategories)
                                      MobileHomeTile(
                                          label: item.name,
                                          leading: _category == item.name
                                              ? const Icon(Icons.check_circle,
                                                  color: _orange)
                                              : CatalogIcon(
                                                  label: item.name, size: 30),
                                          onTap: () {
                                            if (_category != item.name) {
                                              _selectSellerCategory(item.name);
                                            }
                                            setState(() =>
                                                _showSellerCategories = false);
                                          }),
                                  ])
                                else ...[
                                  for (final item in sortedCategories)
                                    for (final type in item.types)
                                      if ('${item.name} $type'
                                          .toLowerCase()
                                          .contains(_sellerSearch.text
                                              .trim()
                                              .toLowerCase()))
                                        ListTile(
                                          title: Text(type),
                                          subtitle: Text(item.name),
                                          onTap: () {
                                            if (_category != item.name)
                                              _selectSellerCategory(item.name);
                                            if (_productType != type)
                                              _selectSellerType(type);
                                            _sellerSearch.clear();
                                            if (_title.text.trim().isEmpty)
                                              _title.text = type;
                                            _showSellerStage(2);
                                          },
                                        ),
                                ],
                                const SizedBox(height: 10),
                              ],
                              if (guidedSeller) ...[
                                Offstage(
                                    offstage: true,
                                    child:
                                        ExcludeFocus(child: categoryDropdown)),
                                if (category != null)
                                  KeyedSubtree(
                                      key: ValueKey(category.name),
                                      child: productTypeDropdown),
                                const SizedBox(height: 10),
                              ],
                              TextFormField(
                                controller: _title,
                                onChanged: (_) => setState(() {}),
                                decoration: InputDecoration(
                                  labelText: isWanted
                                      ? 'Wanted item title *'
                                      : 'Listing title *',
                                  hintText: isWanted
                                      ? 'Example: Wanted — 2-7/8 drill pipe, 40+ joints'
                                      : 'Example: 2022 Case SV340B Skid Steer or 2-7/8 drill pipe',
                                  prefixIcon: const Icon(Icons.title, size: 20),
                                ),
                                validator: (value) =>
                                    value == null || value.trim().isEmpty
                                        ? isWanted
                                            ? 'Enter what you are looking for'
                                            : 'Enter a listing title'
                                        : null,
                              ),
                              const SizedBox(height: 10),
                              if (!guidedSeller)
                                MarketplaceListingResponsiveFields(
                                  breakpoint: 620,
                                  spacing: 10,
                                  children: [
                                    categoryDropdown,
                                    productTypeDropdown,
                                  ],
                                ),
                              if (_productType == _otherCatalogValue) ...[
                                const SizedBox(height: 10),
                                TextFormField(
                                  controller: _customProductType,
                                  decoration: const InputDecoration(
                                    labelText: 'Enter product type *',
                                    prefixIcon: Icon(
                                      Icons.edit_outlined,
                                      size: 20,
                                    ),
                                  ),
                                  validator: (value) =>
                                      _productType == _otherCatalogValue &&
                                              (value == null ||
                                                  value.trim().isEmpty)
                                          ? 'Enter the product type'
                                          : null,
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),

                        // ====================================================
                        // STEP 2: SPECIFICATIONS, QUANTITY & CONDITION
                        // ====================================================
                        MarketplaceListingSectionCard(
                          step: 2,
                          visible: !guidedSeller || _sellerStage == 2,
                          showStep: !guidedSeller,
                          title: isProperty
                              ? 'Property, land & business details'
                              : 'Specifications, quantity & condition',
                          description: isProperty
                              ? 'Provide land area, building size, zoning, included assets, revenue, and lease or tenure details.'
                              : 'Auto-fill from VIN / PIN or search 50+ years of verified specs, quantity, and inspection status.',
                          icon: isProperty
                              ? Icons.domain_outlined
                              : Icons.tune_outlined,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (isProperty) ...[
                                _propertyDetailsCard(),
                                const SizedBox(height: 10),
                              ],
                              if (isStructuredEquipment) ...[
                                MarketplaceEquipmentStep2Section(
                                  category: _category,
                                  productType: _productType,
                                  catalog: _equipmentCatalog,
                                  serialDecoder: _serialDecoder,
                                  requiredSpecs: requiresEquipmentSpecs,
                                  selectedBrand: _equipmentBrand,
                                  selectedYear: _equipmentYear,
                                  selectedModel: _equipmentModel,
                                  operatingStatus: _operatingStatus,
                                  maintenanceHistory: _maintenanceHistory,
                                  serialNumberController: _serialNumber,
                                  customBrandController: _brand,
                                  manualYearController: _manualEquipmentYear,
                                  manualModelController: _model,
                                  engineDetailsController: _engineDetails,
                                  machineHoursController: _machineHours,
                                  attachmentsController: _attachments,
                                  onSelectionChanged: (selection) {
                                    setState(() {
                                      _equipmentBrand = selection.brand;
                                      _equipmentYear = selection.year;
                                      _equipmentModel = selection.model;
                                      if (_productType == null &&
                                          selection.inferredProductType !=
                                              null &&
                                          category != null &&
                                          category.types.contains(
                                            selection.inferredProductType,
                                          )) {
                                        _productType =
                                            selection.inferredProductType;
                                      }
                                    });
                                    _maybeHydrateManufacturerShard(
                                      selection.brand,
                                    );
                                  },
                                  onOperatingStatusChanged: (status) =>
                                      setState(() => _operatingStatus = status),
                                  onMaintenanceHistoryChanged: (history) =>
                                      setState(
                                    () => _maintenanceHistory = history,
                                  ),
                                ),
                                const SizedBox(height: 10),
                              ] else if (!isProperty) ...[
                                MarketplaceListingResponsiveFields(
                                  breakpoint: 620,
                                  spacing: 10,
                                  children: [
                                    TextFormField(
                                      controller: _brand,
                                      decoration: InputDecoration(
                                        labelText: isPipe
                                            ? 'Mill or manufacturer (optional)'
                                            : 'Brand or manufacturer',
                                        hintText: isPipe
                                            ? 'Mill or manufacturer name'
                                            : null,
                                        prefixIcon: const Icon(
                                          Icons.factory_outlined,
                                          size: 20,
                                        ),
                                      ),
                                    ),
                                    if (isPipe)
                                      DropdownButtonFormField<String>(
                                        initialValue: _pipeSize,
                                        isExpanded: true,
                                        decoration: const InputDecoration(
                                          labelText:
                                              'Pipe size (OD / nominal) *',
                                          prefixIcon: Icon(
                                            Icons.straighten,
                                            size: 20,
                                          ),
                                        ),
                                        items: ((_productType == 'Sucker Rod'
                                                    ? suckerRodSizes
                                                    : _pipeSizes)
                                                .toList()
                                              ..sort(naturalCompare))
                                            .followedBy(const [
                                              _otherCatalogValue,
                                            ])
                                            .map(
                                              (size) => DropdownMenuItem(
                                                value: size,
                                                child: Text(size),
                                              ),
                                            )
                                            .toList(),
                                        onChanged: (value) =>
                                            setState(() => _pipeSize = value),
                                        validator: (selectedValue) =>
                                            isPipe && selectedValue == null
                                                ? 'Select the pipe size'
                                                : null,
                                      )
                                    else
                                      TextFormField(
                                        controller: _model,
                                        decoration: const InputDecoration(
                                          labelText: 'Model, size or grade',
                                          prefixIcon: Icon(
                                            Icons
                                                .precision_manufacturing_outlined,
                                            size: 20,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                if (isPipe &&
                                    _pipeSize == _otherCatalogValue) ...[
                                  const SizedBox(height: 10),
                                  TextFormField(
                                    controller: _customPipeSize,
                                    decoration: const InputDecoration(
                                      labelText: 'Enter pipe size *',
                                      hintText: 'Include nominal size and unit',
                                      prefixIcon: Icon(
                                        Icons.edit_outlined,
                                        size: 20,
                                      ),
                                    ),
                                    validator: (value) =>
                                        _pipeSize == _otherCatalogValue &&
                                                (value == null ||
                                                    value.trim().isEmpty)
                                            ? 'Enter the pipe size'
                                            : null,
                                  ),
                                ],
                                if (isPipe) ...[
                                  const SizedBox(height: 10),
                                  MarketplaceListingResponsiveFields(
                                    breakpoint: 620,
                                    spacing: 10,
                                    children: [
                                      DropdownButtonFormField<String>(
                                        initialValue: _pipeSchedule,
                                        isExpanded: true,
                                        decoration: const InputDecoration(
                                          labelText:
                                              'Pipe type, wall or weight',
                                          prefixIcon: Icon(
                                            Icons.layers_outlined,
                                            size: 20,
                                          ),
                                        ),
                                        items: pipeWallAndScheduleOptions
                                            .followedBy(const [
                                              _otherCatalogValue,
                                            ])
                                            .map(
                                              (option) => DropdownMenuItem(
                                                value: option,
                                                child: Text(option),
                                              ),
                                            )
                                            .toList(),
                                        onChanged: (value) => setState(
                                          () => _pipeSchedule = value,
                                        ),
                                      ),
                                      DropdownButtonFormField<String>(
                                        initialValue: _pipeGrade,
                                        isExpanded: true,
                                        decoration: const InputDecoration(
                                          labelText: 'Steel grade / API spec',
                                          prefixIcon: Icon(
                                            Icons.shield_outlined,
                                            size: 20,
                                          ),
                                        ),
                                        items: pipeGradeOptions
                                            .followedBy(const [
                                              _otherCatalogValue,
                                            ])
                                            .map(
                                              (option) => DropdownMenuItem(
                                                value: option,
                                                child: Text(option),
                                              ),
                                            )
                                            .toList(),
                                        onChanged: (value) =>
                                            setState(() => _pipeGrade = value),
                                      ),
                                    ],
                                  ),
                                  if (_pipeSchedule == _otherCatalogValue) ...[
                                    const SizedBox(height: 10),
                                    TextFormField(
                                      controller: _customPipeSchedule,
                                      decoration: const InputDecoration(
                                        labelText:
                                            'Enter wall thickness, weight or schedule *',
                                        hintText:
                                            'Example: 0.375 in wall, 17.0 lb/ft, Sch 120',
                                        prefixIcon: Icon(
                                          Icons.edit_outlined,
                                          size: 20,
                                        ),
                                      ),
                                      validator: (value) => _pipeSchedule ==
                                                  _otherCatalogValue &&
                                              (value == null ||
                                                  value.trim().isEmpty)
                                          ? 'Enter the wall, weight or schedule'
                                          : null,
                                    ),
                                  ],
                                  if (_pipeGrade == _otherCatalogValue) ...[
                                    const SizedBox(height: 10),
                                    TextFormField(
                                      controller: _customPipeGrade,
                                      decoration: const InputDecoration(
                                        labelText: 'Enter steel grade *',
                                        hintText:
                                            'Example: P110EC, Q125, CSA Z245.1 Gr 483',
                                        prefixIcon: Icon(
                                          Icons.edit_outlined,
                                          size: 20,
                                        ),
                                      ),
                                      validator: (value) =>
                                          _pipeGrade == _otherCatalogValue &&
                                                  (value == null ||
                                                      value.trim().isEmpty)
                                              ? 'Enter the steel grade'
                                              : null,
                                    ),
                                  ],
                                  const SizedBox(height: 10),
                                  MarketplaceListingResponsiveFields(
                                    breakpoint: 620,
                                    spacing: 10,
                                    children: [
                                      DropdownButtonFormField<String>(
                                        initialValue: _pipeConnection,
                                        isExpanded: true,
                                        decoration: const InputDecoration(
                                          labelText: 'Thread / end connection',
                                          prefixIcon: Icon(
                                            Icons.link_outlined,
                                            size: 20,
                                          ),
                                        ),
                                        items: pipeConnectionOptions
                                            .followedBy(const [
                                              _otherCatalogValue,
                                            ])
                                            .map(
                                              (option) => DropdownMenuItem(
                                                value: option,
                                                child: Text(option),
                                              ),
                                            )
                                            .toList(),
                                        onChanged: (value) => setState(
                                          () => _pipeConnection = value,
                                        ),
                                      ),
                                      DropdownButtonFormField<String>(
                                        initialValue: _pipeLengthRange,
                                        isExpanded: true,
                                        decoration: const InputDecoration(
                                          labelText: 'Joint length / API Range',
                                          prefixIcon: Icon(
                                            Icons.linear_scale_outlined,
                                            size: 20,
                                          ),
                                        ),
                                        items: pipeLengthRangeOptions
                                            .map(
                                              (option) => DropdownMenuItem(
                                                value: option,
                                                child: Text(option),
                                              ),
                                            )
                                            .toList(),
                                        onChanged: (value) => setState(
                                          () => _pipeLengthRange = value,
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (_pipeConnection ==
                                      _otherCatalogValue) ...[
                                    const SizedBox(height: 10),
                                    TextFormField(
                                      controller: _customPipeConnection,
                                      decoration: const InputDecoration(
                                        labelText:
                                            'Enter thread or connection *',
                                        hintText:
                                            'Example: premium or API thread connection',
                                        prefixIcon: Icon(
                                          Icons.edit_outlined,
                                          size: 20,
                                        ),
                                      ),
                                      validator: (value) => _pipeConnection ==
                                                  _otherCatalogValue &&
                                              (value == null ||
                                                  value.trim().isEmpty)
                                          ? 'Enter the thread or connection'
                                          : null,
                                    ),
                                  ],
                                ],
                                const SizedBox(height: 10),
                              ],
                              if (!isProperty)
                                LayoutBuilder(
                                  builder: (context, rowConstraints) {
                                    if (rowConstraints.maxWidth >= 620) {
                                      return Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Expanded(
                                            flex: 2,
                                            child: quantityField,
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            flex: 3,
                                            child: conditionDropdown,
                                          ),
                                        ],
                                      );
                                    }
                                    return Column(
                                      children: [
                                        quantityField,
                                        const SizedBox(height: 10),
                                        conditionDropdown,
                                      ],
                                    );
                                  },
                                )
                              else
                                conditionDropdown,
                              const SizedBox(height: 10),
                              MarketplaceListingResponsiveFields(
                                breakpoint: 620,
                                spacing: 10,
                                children: [
                                  inspectionStatusDropdown,
                                  inspectionDetailsField,
                                ],
                              ),
                              if (isPipe) ...[
                                const SizedBox(height: 12),
                                PipeColorBandFormCard(
                                  selectedBand: _pipeBand,
                                  selectedCondition: _condition,
                                  availableConditions: conditionOptions,
                                  customBandController: _customPipeBand,
                                  onBandChanged: (nextBand) =>
                                      setState(() => _pipeBand = nextBand),
                                  onApplySuggestedCondition: (suggested) =>
                                      setState(() => _condition = suggested),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),

                        // ====================================================
                        // STEP 3: PRICING, TERMS & DESCRIPTION
                        // ====================================================
                        MarketplaceListingSectionCard(
                          step: 3,
                          visible: !guidedSeller || _sellerStage == 3,
                          showStep: !guidedSeller,
                          title: 'Pricing, terms & description',
                          description:
                              'Transaction type, asking price or rate, negotiation terms, and item description.',
                          icon: Icons.payments_outlined,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (_isAuction) ...[
                                _auctionSetupCard(),
                                const SizedBox(height: 10),
                              ],
                              if (isWanted) ...[
                                _wantedSetupCard(),
                                const SizedBox(height: 10),
                              ],
                              if (marketplaceListingTypeDropdown != null)
                                LayoutBuilder(
                                  builder: (context, rowConstraints) {
                                    if (rowConstraints.maxWidth >= 700) {
                                      return Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Expanded(
                                            flex: 3,
                                            child:
                                                marketplaceListingTypeDropdown,
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            flex: 4,
                                            child: priceAmountField,
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            flex: 3,
                                            child: priceBasisDropdown,
                                          ),
                                        ],
                                      );
                                    }
                                    return Column(
                                      children: [
                                        marketplaceListingTypeDropdown,
                                        const SizedBox(height: 10),
                                        MarketplaceListingResponsiveFields(
                                          breakpoint: 520,
                                          spacing: 10,
                                          children: [
                                            priceAmountField,
                                            priceBasisDropdown,
                                          ],
                                        ),
                                      ],
                                    );
                                  },
                                )
                              else
                                MarketplaceListingResponsiveFields(
                                  breakpoint: 560,
                                  spacing: 10,
                                  children: [
                                    priceAmountField,
                                    priceBasisDropdown,
                                  ],
                                ),
                              const SizedBox(height: 10),
                              if (!isWanted)
                                Wrap(
                                  spacing: 10,
                                  runSpacing: 6,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    const Text(
                                      'Price terms:',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: _muted,
                                      ),
                                    ),
                                    SegmentedButton<String>(
                                      segments: const [
                                        ButtonSegment(
                                          value: 'Open to offers',
                                          icon: Icon(
                                            Icons.handshake_outlined,
                                            size: 16,
                                          ),
                                          label: Text('Open to offers'),
                                        ),
                                        ButtonSegment(
                                          value: 'Firm',
                                          icon: Icon(
                                            Icons.lock_outline,
                                            size: 16,
                                          ),
                                          label: Text('Firm'),
                                        ),
                                      ],
                                      selected: {_priceFlexibility},
                                      onSelectionChanged: (value) => setState(
                                        () => _priceFlexibility = value.first,
                                      ),
                                    ),
                                  ],
                                )
                              else
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEAF8F1),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Row(
                                    children: [
                                      Icon(
                                        Icons.info_outline,
                                        size: 17,
                                        color: Colors.green,
                                      ),
                                      SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          'Target budget is guidance only — final pricing and terms are agreed securely with the responding supplier.',
                                          style: TextStyle(fontSize: 11.5),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              const SizedBox(height: 10),
                              TextFormField(
                                controller: _description,
                                onChanged: (_) => setState(() {}),
                                minLines: 3,
                                maxLines: 6,
                                decoration: InputDecoration(
                                  labelText: isWanted
                                      ? 'Requirements *'
                                      : 'Description *',
                                  hintText: isWanted
                                      ? 'Required specifications, acceptable substitutes, deadline, and delivery needs'
                                      : 'Condition, service history, specifications, and pickup details',
                                  alignLabelWithHint: true,
                                ),
                                validator: (value) => value == null ||
                                        value.trim().isEmpty
                                    ? isWanted
                                        ? 'Describe what suppliers must provide'
                                        : 'Add a description'
                                    : null,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),

                        // ====================================================
                        // STEP 4: LOCATION, MEDIA & PUBLISH
                        // ====================================================
                        MarketplaceListingSectionCard(
                          step: 4,
                          visible: !guidedSeller || _sellerStage == 4,
                          showStep: !guidedSeller,
                          title: 'Location, media & publish',
                          description:
                              'Set location privacy, attach photos or walk-around video, and publish.',
                          icon: Icons.add_location_alt_outlined,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              MarketplaceListingResponsiveFields(
                                breakpoint: 660,
                                spacing: 10,
                                children: [locationButton, mediaUploaderBox],
                              ),
                              if (_mediaTotal > 0) ...[
                                const SizedBox(height: 10),
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF8FAFC),
                                    borderRadius: controlRadius,
                                    border: Border.all(color: fieldBorderColor),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _backgroundUploadMessage ??
                                            'Uploading media…',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      LinearProgressIndicator(
                                        value: _mediaTotal == 0
                                            ? null
                                            : _mediaProgress.clamp(0, 1),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${(_mediaProgress * 100).round()}% • $_mediaCompleted of $_mediaTotal files complete',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: _muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              if (widget.paidFeaturesEnabled) ...[
                                const SizedBox(height: 10),
                                Container(
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFF5E8),
                                    borderRadius: controlRadius,
                                    border: Border.all(
                                      color: const Color(0xFFF5D0A9),
                                    ),
                                  ),
                                  child: SwitchListTile(
                                    dense: true,
                                    value: _boostRequested,
                                    onChanged: (value) =>
                                        setState(() => _boostRequested = value),
                                    secondary: const Icon(
                                      Icons.rocket_launch_outlined,
                                      color: _orange,
                                    ),
                                    title: const Text(
                                      'Boost listing — \$3',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    subtitle: const Text(
                                      'Marks this listing for checkout after payment is connected.',
                                    ),
                                  ),
                                ),
                              ],
                              if (!guidedSeller) const SizedBox(height: 12),
                              if (!guidedSeller)
                                LayoutBuilder(
                                  builder: (context, footerConstraints) {
                                    final checklist =
                                        MarketplaceListingPublishChecklist(
                                      destinationLabel: _isAuction
                                          ? 'Timed Buying'
                                          : isWanted
                                              ? 'Wanted Ad'
                                              : 'Marketplace',
                                      items: [
                                        MarketplaceListingChecklistItem(
                                          label: 'Title & category',
                                          complete:
                                              _title.text.trim().isNotEmpty &&
                                                  _category != null &&
                                                  _productType != null,
                                        ),
                                        MarketplaceListingChecklistItem(
                                          label: 'Specs & condition',
                                          complete: _condition != null &&
                                              (isProperty ||
                                                  _quantity.text
                                                      .trim()
                                                      .isNotEmpty) &&
                                              (!isPipe || _pipeSize != null) &&
                                              _equipmentChecklistComplete,
                                        ),
                                        MarketplaceListingChecklistItem(
                                          label: 'Pricing & description',
                                          complete: _description.text
                                                  .trim()
                                                  .isNotEmpty &&
                                              (!_isAuction ||
                                                  _price.text
                                                      .trim()
                                                      .isNotEmpty),
                                        ),
                                        MarketplaceListingChecklistItem(
                                          label: 'Location & privacy',
                                          complete: _location != null,
                                        ),
                                      ],
                                    );
                                    if (footerConstraints.maxWidth >= 680) {
                                      return Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.center,
                                        children: [
                                          Expanded(child: checklist),
                                          const SizedBox(width: 12),
                                          publishButton,
                                        ],
                                      );
                                    }
                                    return Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        checklist,
                                        const SizedBox(height: 10),
                                        publishButton,
                                      ],
                                    );
                                  },
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (guidedSeller && _sellerStage > 0) ...[
                    if (_sellerStage <= 2)
                      TextButton.icon(
                        onPressed: _openCsvQuickImportDialog,
                        icon: const Icon(Icons.upload_file_outlined),
                        label: const Text('Import CSV / yard row'),
                      ),
                    FilledButton(
                      onPressed: _sellerStage == 1 &&
                              (_category == null || _productType == null)
                          ? null
                          : () {
                              if (_sellerStage == 1 &&
                                  _title.text.trim().isEmpty &&
                                  _productType != _otherCatalogValue) {
                                _title.text = _productType!;
                              }
                              if (_sellerStage == 2 &&
                                  _isPipeSelection &&
                                  _title.text.trim() == _productType) {
                                _title.text = [
                                  if (_pipeSize != null &&
                                      _pipeSize != _otherCatalogValue)
                                    _pipeSize!,
                                  if (_pipeGrade != null &&
                                      _pipeGrade != _otherCatalogValue)
                                    _pipeGrade!,
                                  _productType!,
                                ].join(' ');
                              }
                              _showSellerStage(_sellerStage == 1 ? 2 : 0);
                            },
                      child: Text(_sellerStage == 1
                          ? 'Continue to specs'
                          : 'Back to your listing'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  bool get _propertyNeedsLandArea => const {
        'Lots & Vacant Land',
        'Real Estate & Property',
        'Commercial Property',
        'Farm & Ranch Land',
        'Fenced Yard',
        'Industrial Real Estate',
        'Lease Land',
        'Oil & Gas Lease',
        'Storage Yard',
        'Surface Rights',
      }.contains(_productType);

  Widget _propertyDetailsCard() {
    final areaValue = propertyNumber(_landArea.text);
    final conversion = convertPropertyArea(areaValue, _landAreaUnit);
    final monthlyRevenue = marketplaceMoneyValue(_monthlyRevenue.text);
    final enteredAnnualRevenue = marketplaceMoneyValue(_annualRevenue.text);
    final annualRevenue = enteredAnnualRevenue ??
        (monthlyRevenue == null ? null : monthlyRevenue * 12);
    final monthlyEquivalent = monthlyRevenue ??
        (enteredAnnualRevenue == null ? null : enteredAnnualRevenue / 12);
    return Card(
      margin: EdgeInsets.zero,
      color: const Color(0xFFF7FAFE),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: Color(0xFFE0F0FF),
                  child: Icon(Icons.real_estate_agent_outlined, color: _orange),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Property, business and rights details',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        'These details appear as structured facts on the public listing.',
                        style: TextStyle(fontSize: 11, color: _muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _propertyOffering,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'What is included in the offering? *',
                prefixIcon: Icon(Icons.inventory_outlined),
              ),
              items: propertyOfferingOptions
                  .map(
                    (value) =>
                        DropdownMenuItem(value: value, child: Text(value)),
                  )
                  .toList(),
              onChanged: (value) =>
                  setState(() => _propertyOffering = value ?? 'Land only'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _propertyInterest,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Interest or title being offered *',
                prefixIcon: Icon(Icons.account_balance_outlined),
              ),
              items: propertyInterestOptions
                  .map(
                    (value) =>
                        DropdownMenuItem(value: value, child: Text(value)),
                  )
                  .toList(),
              onChanged: (value) => setState(
                () => _propertyInterest = value ?? 'Freehold / fee simple',
              ),
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: TextFormField(
                    controller: _landArea,
                    onChanged: (_) => setState(() {}),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText:
                          'Land area${_propertyNeedsLandArea ? ' *' : ''}',
                      hintText: 'Example: 160',
                      prefixIcon: const Icon(Icons.landscape_outlined),
                    ),
                    validator: (value) {
                      if (!_propertyNeedsLandArea) return null;
                      final parsed = propertyNumber(value ?? '');
                      return parsed == null || parsed <= 0
                          ? 'Enter the land area'
                          : null;
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: DropdownButtonFormField<String>(
                    initialValue: _landAreaUnit,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Area unit'),
                    items: propertyAreaUnits
                        .map(
                          (value) => DropdownMenuItem(
                            value: value,
                            child: Text(value),
                          ),
                        )
                        .toList(),
                    onChanged: (value) =>
                        setState(() => _landAreaUnit = value ?? 'Acres'),
                  ),
                ),
              ],
            ),
            if (conversion.hasLandMeasure) ...[
              const SizedBox(height: 7),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${propertyMeasure(conversion.acres!)} acres • ${propertyMeasure(conversion.hectares!)} hectares',
                  style: const TextStyle(
                    color: Color(0xFF334E68),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: TextFormField(
                    controller: _buildingArea,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Building area (optional)',
                      hintText: 'Total enclosed area',
                      prefixIcon: Icon(Icons.warehouse_outlined),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: DropdownButtonFormField<String>(
                    initialValue: _buildingAreaUnit,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Building unit',
                    ),
                    items: propertyBuildingAreaUnits
                        .map(
                          (value) => DropdownMenuItem(
                            value: value,
                            child: Text(value),
                          ),
                        )
                        .toList(),
                    onChanged: (value) => setState(
                      () => _buildingAreaUnit = value ?? 'Square feet',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _zoningOrUse,
              decoration: const InputDecoration(
                labelText: 'Zoning or permitted use',
                hintText: 'Example: Heavy industrial, agricultural, mixed use',
                prefixIcon: Icon(Icons.map_outlined),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Income and operating information',
              style: TextStyle(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 3),
            const Text(
              'Optional seller-provided figures. Buyers should verify financial records during due diligence.',
              style: TextStyle(fontSize: 11, color: _muted),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _monthlyRevenue,
                    onChanged: (_) => setState(() {}),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: const [MarketplaceMoneyInputFormatter()],
                    decoration: const InputDecoration(
                      labelText: 'Gross revenue / month',
                      hintText: '0.00',
                      prefixText: r'$ ',
                      prefixIcon: Icon(Icons.calendar_view_month_outlined),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextFormField(
                    controller: _annualRevenue,
                    onChanged: (_) => setState(() {}),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: const [MarketplaceMoneyInputFormatter()],
                    decoration: const InputDecoration(
                      labelText: 'Gross revenue / year',
                      hintText: '0.00',
                      prefixText: r'$ ',
                      prefixIcon: Icon(Icons.calendar_today_outlined),
                    ),
                  ),
                ),
              ],
            ),
            if (annualRevenue != null || monthlyEquivalent != null) ...[
              const SizedBox(height: 7),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF8F1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Revenue equivalent: ${monthlyEquivalent == null ? '—' : '${marketplaceMoney(monthlyEquivalent)} / month'} • ${annualRevenue == null ? '—' : '${marketplaceMoney(annualRevenue)} / year'}',
                  style: const TextStyle(
                    color: Color(0xFF18794E),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _netOperatingIncome,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: const [MarketplaceMoneyInputFormatter()],
                    decoration: const InputDecoration(
                      labelText: 'Annual NOI',
                      hintText: 'Optional',
                      prefixText: r'$ ',
                      prefixIcon: Icon(Icons.trending_up_outlined),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextFormField(
                    controller: _annualPropertyTax,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: const [MarketplaceMoneyInputFormatter()],
                    decoration: const InputDecoration(
                      labelText: 'Annual property tax',
                      hintText: 'Optional',
                      prefixText: r'$ ',
                      prefixIcon: Icon(Icons.receipt_long_outlined),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _leaseDetails,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Lease, rights or business details',
                hintText:
                    'Tenants, term, renewal, royalty, included assets or sale structure',
                alignLabelWithHint: true,
                prefixIcon: Icon(Icons.description_outlined),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Oil-lease, surface & land description (optional)',
              style: TextStyle(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _legalLandDescription,
              decoration: const InputDecoration(
                labelText: 'Legal land description',
                hintText: 'e.g., NW 14-38-27-W4, Section-Township-Range, or Abstract',
                prefixIcon: Icon(Icons.pin_drop_outlined),
              ),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _surfaceLeaseDetails,
              minLines: 2,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Surface lease details',
                hintText: 'Active oil/gas surface lease count and annual rental income',
                alignLabelWithHint: true,
                prefixIcon: Icon(Icons.oil_barrel_outlined),
              ),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _wellOrLeaseIdentifiers,
              decoration: const InputDecoration(
                labelText: 'Well / lease identifiers',
                hintText: 'e.g., UWI, API number, or RRC / surface lease ID',
                prefixIcon: Icon(Icons.confirmation_number_outlined),
              ),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _mineralAndRoyaltyRights,
              minLines: 2,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Mineral & royalty rights',
                hintText: 'Surface rights only vs. mineral / royalty % included',
                alignLabelWithHint: true,
                prefixIcon: Icon(Icons.layers_outlined),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: const Color(0xFFECFDF5),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFA7F3D0)),
              ),
              child: const Text(
                '0% commission — Site & Property listings are advertising & '
                'subscription only. Unverified accounts are queued for '
                'brokerage/compliance review before going live.',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF065F46),
                ),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Property features',
              style: TextStyle(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 7),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: propertyFeatureOptions
                  .map(
                    (feature) => FilterChip(
                      selected: _propertyFeatures.contains(feature),
                      avatar: Icon(
                        _propertyFeatures.contains(feature)
                            ? Icons.check_circle
                            : Icons.add_circle_outline,
                        size: 17,
                      ),
                      label: Text(feature),
                      onSelected: (selected) => setState(() {
                        if (selected) {
                          _propertyFeatures.add(feature);
                        } else {
                          _propertyFeatures.remove(feature);
                        }
                      }),
                    ),
                  )
                  .toList(),
            ),
            ExpRealtyListingRepresentationSection(
              representation: _listingRepresentation,
              brokerageEntityId: _brokerageEntityId,
              brokerageNameController: _brokerageName,
              agentLicenseController: _agentLicenseNumber,
              agentJurisdiction: _agentJurisdiction,
              mlsNumberController: _mlsNumber,
              onRepresentationChanged: (value) =>
                  setState(() => _listingRepresentation = value),
              onBrokerageEntityChanged: (value) =>
                  setState(() => _brokerageEntityId = value),
              onJurisdictionChanged: (value) =>
                  setState(() => _agentJurisdiction = value),
            ),
          ],
        ),
      ),
    );
  }

  Widget _signInRequired() => ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 72),
          const Icon(Icons.lock_person_outlined, size: 64, color: _orange),
          const SizedBox(height: 18),
          const Text(
            'Sign in to create a listing',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 8),
          const Text(
            'Listings must be connected to a verified personal or business account.',
            textAlign: TextAlign.center,
            style: TextStyle(color: _muted),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _openSignIn,
            icon: const Icon(Icons.login),
            label: const Text('Sign in or create account'),
          ),
        ],
      );

  Future<void> _openSignIn() async {
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const MarketplaceAuthPage()));
    if (mounted) setState(() {});
  }

  Widget _auctionSetupCard() => Card(
        margin: EdgeInsets.zero,
        color: const Color(0xFFFFF4E5),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.schedule, color: Color(0xFFF08A24)),
                  SizedBox(width: 8),
                  Text(
                    'Timed auction schedule',
                    style: TextStyle(fontWeight: FontWeight.w900),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.play_circle_outline),
                title: const Text('Bidding starts'),
                subtitle: Text(_formatAuctionDate(_auctionStartAt)),
                trailing: const Icon(Icons.edit_calendar_outlined),
                onTap: () => _pickAuctionDate(start: true),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.flag_outlined),
                title: const Text('Bidding ends'),
                subtitle: Text(_formatAuctionDate(_auctionEndAt)),
                trailing: const Icon(Icons.edit_calendar_outlined),
                onTap: () => _pickAuctionDate(start: false),
              ),
              TextFormField(
                controller: _minimumBidIncrement,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: const [MarketplaceMoneyInputFormatter()],
                decoration: const InputDecoration(
                  labelText: 'Minimum bid increase (CAD) *',
                  prefixIcon: Icon(Icons.trending_up),
                ),
                validator: (value) {
                  final amount = num.tryParse(
                    value?.replaceAll(RegExp(r'[^0-9.]'), '') ?? '',
                  );
                  return amount == null || amount <= 0
                      ? 'Enter an amount greater than zero'
                      : null;
                },
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _reservePrice,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: const [MarketplaceMoneyInputFormatter()],
                decoration: const InputDecoration(
                  labelText: 'Reserve price (optional)',
                  helperText:
                      'The item does not sell unless this amount is reached.',
                  prefixIcon: Icon(Icons.lock_outline),
                ),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _buyItNowPrice,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: const [MarketplaceMoneyInputFormatter()],
                decoration: const InputDecoration(
                  labelText: 'Buy It Now price (optional)',
                  helperText:
                      'A buyer can immediately purchase and close the auction at this price.',
                  prefixIcon: Icon(Icons.flash_on_outlined),
                ),
              ),
            ],
          ),
        ),
      );

  Future<void> _pickAuctionDate({required bool start}) async {
    final initial = (start ? _auctionStartAt : _auctionEndAt) ??
        DateTime.now().add(Duration(hours: start ? 1 : 24));
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null || !mounted) return;
    final selected = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    setState(() {
      if (start) {
        _auctionStartAt = selected;
        if (_auctionEndAt == null || !_auctionEndAt!.isAfter(selected)) {
          _auctionEndAt = selected.add(const Duration(days: 7));
        }
      } else {
        _auctionEndAt = selected;
      }
    });
  }

  String _formatAuctionDate(DateTime? value) {
    if (value == null) return 'Select date and time';
    final time = TimeOfDay.fromDateTime(value).format(context);
    return '${value.year}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')} • $time';
  }

  Future<void> _chooseLocation() async {
    final result = await MarketplaceLocationPicker.show(context, _location);
    if (result != null && mounted) setState(() => _location = result);
  }

  Future<void> _selectPhotos() async {
    final source = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Add listing photos',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                ),
              ),
              const SizedBox(height: 6),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Choose existing photos or use this device camera. You can select the thumbnail before publishing.',
                ),
              ),
              const SizedBox(height: 14),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Choose from device'),
                subtitle: const Text('Select one or more JPEG or PNG photos'),
                onTap: () => Navigator.pop(sheetContext, 'gallery'),
              ),
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined),
                title: const Text('Take a photo'),
                subtitle: const Text('Open the camera for one new photo'),
                onTap: () => Navigator.pop(sheetContext, 'camera'),
              ),
            ],
          ),
        ),
      ),
    );
    if (source == null || !mounted) return;
    setState(() => _selectingPhotos = true);
    List<XFile> selected = const [];
    var pickerFailed = false;
    try {
      if (source == 'camera') {
        final photo = await _mediaRepository.capturePhoto(_photos.length);
        if (photo != null) selected = [photo];
      } else {
        selected = await _mediaRepository.pickPhotos(_photos.length);
      }
    } on MissingPluginException catch (error) {
      pickerFailed = true;
      _showMediaPickerError(error);
    } on PlatformException catch (error) {
      pickerFailed = true;
      _showMediaPickerError(error);
    } catch (error) {
      pickerFailed = true;
      _showMediaPickerError(error);
    } finally {
      if (mounted) setState(() => _selectingPhotos = false);
    }
    if (!mounted) return;
    setState(() {
      _photos.addAll(selected);
      if (_photos.isNotEmpty) _thumbnailPhotoIndex ??= 0;
    });
    if (selected.isEmpty && !pickerFailed) {
      PipeFeedback.show(
        context,
        message:
            'No photo was added. Use JPEG or PNG files no larger than 5 MB each.',
        tone: PipeStatusTone.warning,
      );
    }
  }

  void _removePhoto(int index) {
    setState(() {
      _photos.removeAt(index);
      if (_photos.isEmpty) {
        _thumbnailPhotoIndex = null;
      } else if (_thumbnailPhotoIndex == index) {
        _thumbnailPhotoIndex = 0;
      } else if ((_thumbnailPhotoIndex ?? 0) > index) {
        _thumbnailPhotoIndex = _thumbnailPhotoIndex! - 1;
      }
    });
  }

  Future<void> _selectVideo() async {
    setState(() => _selectingVideo = true);
    XFile? selected;
    var pickerFailed = false;
    try {
      selected = await _mediaRepository.pickVideo();
    } on MissingPluginException catch (error) {
      pickerFailed = true;
      _showMediaPickerError(error);
    } on PlatformException catch (error) {
      pickerFailed = true;
      _showMediaPickerError(error);
    } catch (error) {
      pickerFailed = true;
      _showMediaPickerError(error);
    } finally {
      if (mounted) setState(() => _selectingVideo = false);
    }
    if (!mounted) return;
    if (selected == null && !pickerFailed) {
      PipeFeedback.show(
        context,
        message: 'Video must be 45 seconds or less and under 25 MB.',
        tone: PipeStatusTone.warning,
      );
      return;
    }
    if (selected == null) return;
    setState(() => _video = selected);
  }

  void _showMediaPickerError(Object error) {
    if (!mounted) return;
    final message = switch (error) {
      PlatformException(code: 'camera_access_denied') =>
        'Camera access was denied. Allow camera access in your browser or device settings and try again.',
      PlatformException(code: 'no_available_camera') =>
        'No camera was detected on this device. Connect a camera or choose a photo from your device.',
      PlatformException(code: 'photo_access_denied') =>
        'Photo access was denied. Allow photo access in device settings and try again.',
      MissingPluginException() =>
        'The photo chooser is unavailable. Refresh the app or restart it after installation.',
      _ =>
        'The selected media could not be opened. Try another file or restart the chooser.',
    };
    PipeFeedback.show(context, message: message, tone: PipeStatusTone.error);
  }

  Future<void> _publish() async {
    if (_isAuction && !widget.auctionsEnabled) {
      _showDisabledFeature('Timed auctions');
      return;
    }
    if (_isWanted && !widget.wantedAdsEnabled) {
      _showDisabledFeature('Wanted ads');
      return;
    }
    if (_isProperty && !widget.regulatedListingsEnabled) {
      _showDisabledFeature('Property and rights listings');
      return;
    }
    if (_boostRequested && !widget.paidFeaturesEnabled) {
      setState(() => _boostRequested = false);
      _showDisabledFeature('Paid listing boosts');
      return;
    }
    if (!_didAttemptPublish) {
      setState(() => _didAttemptPublish = true);
    }
    if (!_formKey.currentState!.validate()) return;
    if (_location == null) {
      PipeFeedback.show(
        context,
        message: _isWanted
            ? 'Set the requested delivery or search area and privacy level.'
            : 'Set a pickup location and privacy level.',
        tone: PipeStatusTone.warning,
      );
      return;
    }
    if (_listingType == 'Auction') {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return;
      final user =
          await FirebaseFirestore.instance.collection('users').doc(uid).get();
      final data = user.data() ?? const <String, dynamic>{};
      if (!mounted) return;
      final score = (data['userScore'] as num?)?.toInt() ?? 70;
      final completion = (data['profileCompletion'] as num?)?.toInt() ?? 0;
      final isAdmin = await marketplaceEffectiveAdminUiAccess();
      if (!mounted) return;
      if (!isAdmin &&
          (score < 80 ||
              completion != 100 ||
              data['accountVerified'] != true ||
              (data['accountVerificationReviewVersion'] as num? ?? 0) < 1)) {
        PipeFeedback.show(
          context,
          message:
              'Auction listings require a User Score of 80+, 100% profile completion, and verified account status.',
          tone: PipeStatusTone.warning,
        );
        return;
      }
      if (_auctionStartAt == null ||
          _auctionEndAt == null ||
          !_auctionEndAt!.isAfter(_auctionStartAt!)) {
        PipeFeedback.show(
          context,
          message:
              'Choose a valid auction start and end time. The end must be after the start.',
          tone: PipeStatusTone.warning,
        );
        return;
      }
    }
    setState(() => _publishing = true);
    try {
      final rawPrice = marketplaceMoneyValue(_price.text);
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw StateError('Sign in required.');
      final isPipeListing = _isPipeSelection;
      final isStructuredEquipment = _isStructuredEquipment;
      final isProperty = _isProperty;
      final landAreaInput = propertyNumber(_landArea.text);
      final landArea = convertPropertyArea(landAreaInput, _landAreaUnit);
      final monthlyRevenue = marketplaceMoneyValue(_monthlyRevenue.text);
      final enteredAnnualRevenue = marketplaceMoneyValue(_annualRevenue.text);
      final annualRevenue = enteredAnnualRevenue ??
          (monthlyRevenue == null ? null : monthlyRevenue * 12);
      final listingId = _pendingDraftId ?? _repository.newListingId();
      _pendingDraftId = listingId;
      _pendingPublishRequestId ??=
          FirebaseFirestore.instance.collection('draft_publications').doc().id;
      final queuedPhotos = List<XFile>.from(_photos);
      final selectedThumbnail = _thumbnailPhotoIndex;
      if (selectedThumbnail != null &&
          selectedThumbnail > 0 &&
          selectedThumbnail < queuedPhotos.length) {
        final thumbnail = queuedPhotos.removeAt(selectedThumbnail);
        queuedPhotos.insert(0, thumbnail);
      }
      final queuedVideo = _video;
      final hasQueuedMedia = queuedPhotos.isNotEmpty || queuedVideo != null;
      final listingValues = <String, dynamic>{
        'title': _title.text.trim(),
        'category': _category,
        'productType': _productType == _otherCatalogValue
            ? _customProductType.text.trim()
            : _productType,
        'brand': _resolvedEquipmentBrand(),
        'model': _resolvedEquipmentModel(),
        'modelYear': _resolvedEquipmentYear(),
        'machineHours': isStructuredEquipment
            ? int.tryParse(_machineHours.text.replaceAll(RegExp(r'[^0-9]'), ''))
            : null,
        'operatingStatus': isStructuredEquipment ? _operatingStatus : null,
        'maintenanceHistory':
            isStructuredEquipment ? _maintenanceHistory : null,
        'serialNumber':
            isStructuredEquipment ? _serialNumber.text.trim() : null,
        'engineDetails':
            isStructuredEquipment ? _engineDetails.text.trim() : null,
        'attachments': isStructuredEquipment ? _attachments.text.trim() : null,
        'pipeSize': _pipeSize == _otherCatalogValue
            ? _customPipeSize.text.trim()
            : _pipeSize,
        'pipeSchedule': isPipeListing
            ? (_pipeSchedule == _otherCatalogValue
                ? _customPipeSchedule.text.trim()
                : _pipeSchedule)
            : null,
        'pipeGrade': isPipeListing
            ? (_pipeGrade == _otherCatalogValue
                ? _customPipeGrade.text.trim()
                : _pipeGrade)
            : null,
        'pipeConnection': isPipeListing
            ? (_pipeConnection == _otherCatalogValue
                ? _customPipeConnection.text.trim()
                : _pipeConnection)
            : null,
        'pipeLengthRange': isPipeListing ? _pipeLengthRange : null,
        'quantity': int.tryParse(
          _quantity.text.replaceAll(RegExp(r'[^0-9]'), ''),
        ),
        'quantityAndLength': _quantity.text.trim(),
        'condition': _condition,
        'inspectionStatus': _inspectionStatus,
        'inspectionDetails': _inspectionDetails.text.trim(),
        'pipeBand': isPipeListing
            ? (_pipeBand == 'Other owner or operator marking'
                ? _customPipeBand.text.trim()
                : _pipeBand)
            : null,
        if (isProperty) ...{
          'propertyOffering': _propertyOffering,
          'propertyInterest': _propertyInterest,
          'landAreaInputValue': landAreaInput,
          'landAreaInputUnit': _landAreaUnit,
          'landAreaAcres': landArea.acres,
          'landAreaHectares': landArea.hectares,
          'buildingAreaValue': propertyNumber(_buildingArea.text),
          'buildingAreaUnit': _buildingAreaUnit,
          'zoningOrUse': _zoningOrUse.text.trim(),
          'monthlyRevenue': monthlyRevenue,
          'annualRevenue': annualRevenue,
          'netOperatingIncome': marketplaceMoneyValue(_netOperatingIncome.text),
          'annualPropertyTax': marketplaceMoneyValue(_annualPropertyTax.text),
          'leaseDetails': _leaseDetails.text.trim(),
          if (_legalLandDescription.text.trim().isNotEmpty)
            'legalLandDescription': _legalLandDescription.text.trim(),
          if (_surfaceLeaseDetails.text.trim().isNotEmpty)
            'surfaceLeaseDetails': _surfaceLeaseDetails.text.trim(),
          if (_wellOrLeaseIdentifiers.text.trim().isNotEmpty)
            'wellOrLeaseIdentifiers': _wellOrLeaseIdentifiers.text.trim(),
          if (_mineralAndRoyaltyRights.text.trim().isNotEmpty)
            'mineralAndRoyaltyRights': _mineralAndRoyaltyRights.text.trim(),
          'propertyFeatures': _propertyFeatures.toList()..sort(),
          'listingRepresentation': _listingRepresentation,
          if (_listingRepresentation == 'Licensed Realtor / Brokerage') ...{
            'brokerageEntityId': _brokerageEntityId,
            'brokerageName': _brokerageName.text.trim().isNotEmpty
                ? _brokerageName.text.trim()
                : (kDefaultExpBrokerageOptions
                        .where((e) => e.id == _brokerageEntityId)
                        .firstOrNull
                        ?.legalName ??
                    ''),
            'agentLicenseNumber': _agentLicenseNumber.text.trim(),
            'agentJurisdiction': _agentJurisdiction,
            'mlsNumber': _mlsNumber.text.trim(),
          },
        },
        'transactionType': _listingType,
        if (_isWanted) ...{
          'wantedStatus': 'open',
          'responseCount': 0,
          'requestType': 'wanted_ad',
        },
        'price': rawPrice,
        if (_listingType == 'Auction') ...{
          'startingBid': rawPrice,
          'currentBid': 0,
          'minimumBidIncrement':
              marketplaceMoneyValue(_minimumBidIncrement.text) ?? 1,
          'reservePrice': marketplaceMoneyValue(_reservePrice.text),
          'buyItNowPrice': marketplaceMoneyValue(_buyItNowPrice.text),
          'auctionStartAt': Timestamp.fromDate(_auctionStartAt!),
          'auctionEndAt': Timestamp.fromDate(_auctionEndAt!),
          'bidCount': 0,
          'auctionStatus':
              _auctionStartAt!.isAfter(DateTime.now()) ? 'scheduled' : 'live',
        },
        'priceBasis': _priceBasis,
        'priceFlexibility': _priceFlexibility,
        'openToOffers': _priceFlexibility == 'Open to offers',
        'currency': 'CAD',
        'description': _description.text.trim(),
        'sellerName': user.displayName ?? user.email ?? 'Marketplace seller',
        'sellerPhotoUrl': user.photoURL,
        'sellerVerified': false,
        'imageUrls': const <String>[],
        'thumbnailUrl': null,
        'videoUrl': null,
        'mediaPhotoCount': queuedPhotos.length,
        'hasVideo': queuedVideo != null,
        'mediaUploadStatus': hasQueuedMedia ? 'queued' : 'none',
        'boostRequested': _boostRequested,
        'boostPrice': _boostRequested ? 3 : null,
        'boostCurrency': _boostRequested ? 'CAD' : null,
        'boostStatus': _boostRequested ? 'awaiting_payment_setup' : 'none',
        'viewCount': 0,
        'saveCount': 0,
        'shareCount': 0,
        'messageCount': 0,
        'offerCount': 0,
      };
      await _repository.createListingDraft(
        listingValues,
        location: _location!,
        listingId: listingId,
      );
      if (hasQueuedMedia) {
        await _uploadDraftMedia(listingId, queuedPhotos, queuedVideo);
      }
      await _repository.publishListingDraft(
        listingId,
        requestId: _pendingPublishRequestId!,
      );
      final catalogSuggestions = <Map<String, String>>[
        if (_productType == _otherCatalogValue)
          {
            'field': 'productType',
            'value': _customProductType.text.trim(),
            'category': _category ?? '',
            'context': 'Create listing',
          },
        if (_equipmentBrand == _otherCatalogValue)
          {
            'field': 'equipmentBrand',
            'value': _brand.text.trim(),
            'category': _category ?? '',
            'context': _productType ?? '',
          },
        if ((_equipmentModel == _otherCatalogValue ||
                _usesManualEquipmentYearAndModel) &&
            _model.text.trim().isNotEmpty)
          {
            'field': 'equipmentModel',
            'value': _model.text.trim(),
            'category': _resolvedEquipmentBrand(),
            'context': _productType ?? '',
          },
        if (_pipeSize == _otherCatalogValue)
          {
            'field': 'pipeSize',
            'value': _customPipeSize.text.trim(),
            'category': _category ?? '',
            'context': _productType ?? '',
          },
        if (_pipeBand == 'Other owner or operator marking')
          {
            'field': 'pipeBand',
            'value': _customPipeBand.text.trim(),
            'category': _category ?? '',
            'context': _productType ?? '',
          },
      ];
      if (catalogSuggestions.isNotEmpty) {
        try {
          await _repository.submitCatalogSuggestions(
            listingId: listingId,
            suggestions: catalogSuggestions,
          );
        } catch (error) {
          debugPrint('Catalog suggestion submission failed: $error');
        }
      }
      if (!mounted) return;
      _formKey.currentState!.reset();
      _title.clear();
      _price.clear();
      _description.clear();
      _brand.clear();
      _model.clear();
      _manualEquipmentYear.clear();
      _quantity.clear();
      _inspectionDetails.clear();
      _machineHours.clear();
      _serialNumber.clear();
      _engineDetails.clear();
      _attachments.clear();
      _customProductType.clear();
      _customPipeSize.clear();
      _customPipeSchedule.clear();
      _customPipeGrade.clear();
      _customPipeConnection.clear();
      _customPipeBand.clear();
      _reservePrice.clear();
      _buyItNowPrice.clear();
      _minimumBidIncrement.text = '25';
      _landArea.clear();
      _buildingArea.clear();
      _zoningOrUse.clear();
      _monthlyRevenue.clear();
      _annualRevenue.clear();
      _netOperatingIncome.clear();
      _annualPropertyTax.clear();
      _leaseDetails.clear();
      _legalLandDescription.clear();
      _surfaceLeaseDetails.clear();
      _wellOrLeaseIdentifiers.clear();
      _mineralAndRoyaltyRights.clear();
      _photos.clear();
      _thumbnailPhotoIndex = null;
      _video = null;
      setState(() {
        _category = null;
        _productType = null;
        _pipeSize = null;
        _pipeSchedule = null;
        _pipeGrade = null;
        _pipeConnection = null;
        _pipeLengthRange = null;
        _condition = null;
        _inspectionStatus = 'Not inspected / unknown';
        _pipeBand = 'No band / unknown';
        _equipmentBrand = null;
        _equipmentModel = null;
        _equipmentYear = null;
        _maintenanceHistory = 'Unknown / not available';
        _operatingStatus = 'Operational';
        _priceBasis = 'Per piece';
        _priceFlexibility = 'Open to offers';
        _landAreaUnit = 'Acres';
        _buildingAreaUnit = 'Square feet';
        _propertyInterest = 'Freehold / fee simple';
        _propertyOffering = 'Land only';
        _propertyFeatures.clear();
        _boostRequested = false;
        _location = null;
        _auctionStartAt = null;
        _auctionEndAt = null;
        _listingType = widget.initialAuction ? 'Auction' : 'For Sale';
        _sellerStage = -1;
        _showSellerCategories = false;
        _sellerSearch.clear();
      });
      _pendingDraftId = null;
      _pendingPublishRequestId = null;
      _mediaCompleted = 0;
      _mediaTotal = 0;
      _mediaProgress = 0;
      _backgroundUploadMessage = null;
      try {
        await _showPublishedOptions(listingId);
      } catch (error) {
        if (mounted) {
          PipeFeedback.show(
            context,
            message:
                'Listing published successfully, but the preview could not open. View it from My Listings or Auctions.',
            tone: PipeStatusTone.warning,
          );
        }
      }
    } catch (error) {
      debugPrint('Listing publication failed: $error');
      if (mounted) {
        final message = switch (error) {
          StateError() => error.message.toString(),
          MarketplaceMediaUploadException() => error.userMessage,
          _ => 'The listing could not be published. Your form is still here; '
              'check your connection and try again.',
        };
        PipeFeedback.show(
          context,
          message: message,
          tone: PipeStatusTone.error,
        );
      }
    } finally {
      if (mounted) setState(() => _publishing = false);
    }
  }

  Future<void> _uploadDraftMedia(
    String listingId,
    List<XFile> photos,
    XFile? video,
  ) async {
    final total = photos.length + (video == null ? 0 : 1);
    if (mounted) {
      setState(() {
        _mediaCompleted = 0;
        _mediaTotal = total;
        _mediaProgress = 0;
        _backgroundUploadMessage =
            'Uploading selected media before the listing becomes public…';
      });
    }
    try {
      await _repository.updateListingDraftMedia(
        listingId,
        imageUrls: const [],
        thumbnailUrl: null,
        status: 'uploading',
      );
      final media = await _mediaRepository.upload(
        listingId: listingId,
        photos: photos,
        video: video,
        onProgress: (progress) {
          if (!mounted) return;
          setState(() {
            _mediaCompleted = progress.completedFiles;
            _mediaProgress = progress.overallProgress;
            _backgroundUploadMessage = progress.retrying
                ? 'Connection interrupted — retrying ${progress.currentFile} (${progress.attempt} of ${progress.maxAttempts})'
                : 'Uploading ${progress.currentFile}…';
          });
        },
      );
      await _repository.updateListingDraftMedia(
        listingId,
        imageUrls: media.imageUrls,
        imageHashes: media.imageHashes,
        thumbnailUrl: media.imageUrls.firstOrNull,
        videoUrl: media.videoUrl,
        status: 'complete',
      );
      if (mounted) {
        setState(() {
          _mediaCompleted = total;
          _mediaProgress = 1;
          _backgroundUploadMessage =
              'Media upload complete — finalizing publication…';
        });
      }
    } catch (error) {
      try {
        await _repository.updateListingDraftMedia(
          listingId,
          imageUrls: const [],
          thumbnailUrl: null,
          status: 'failed',
          error: error.toString(),
        );
      } catch (_) {}
      if (mounted) {
        setState(
          () => _backgroundUploadMessage =
              'Upload paused. The listing remains a private draft; retry when your connection is ready.',
        );
      }
      rethrow;
    }
  }

  Future<void> _showPublishedOptions(String listingId) async {
    if (!mounted) return;
    final choice = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Listing published'),
        content: const Text('Would you like to list another item?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, 'home'),
            child: const Text('Go home'),
          ),
          OutlinedButton(
            onPressed: () => Navigator.pop(context, 'view'),
            child: const Text('View listing'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, 'another'),
            child: const Text('List another'),
          ),
        ],
      ),
    );
    if (!mounted || choice == 'another') return;
    if (choice == 'home') {
      widget.onHome();
      return;
    }
    final result = await FirebaseFirestore.instance
        .collection('public_listings')
        .where(FieldPath.documentId, isEqualTo: listingId)
        .limit(1)
        .get();
    if (!mounted || result.docs.isEmpty) return;
    await openMarketplaceListingDetails(
      context,
      MarketplaceListing.fromFirestore(result.docs.first),
    );
  }
}

/*
 * Retired FlutterFlow vehicle-listing form.
 * Kept temporarily as migration reference, but excluded from compilation so
 * the marketplace has one authoritative create-listing workflow.
class _AddListingPage extends StatefulWidget {
  const _AddListingPage();
  @override
  State<_AddListingPage> createState() => _AddListingPageState();
}

class _AddListingPageState extends State<_AddListingPage> {
  final _form = GlobalKey<FormState>();
  final _catalogRepository = MarketplaceCatalogRepository();
  final _titleController = TextEditingController();
  final _priceController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _quantityController = TextEditingController();
  final _gradeController = TextEditingController();
  String? _category;
  String? _type;
  String? _brand;
  String? _model;
  String? _pipeSize;
  String? _pipeSchedule;
  MarketplaceLocation? _location;
  String _transaction = 'For Sale';
  List<String> _pipeSizes = pipeNominalSizes;
  Map<String, List<String>> _brandModels = equipmentBrandModels;

  @override
  void initState() {
    super.initState();
    _loadCatalog();
  }

  Future<void> _loadCatalog() async {
    final results = await Future.wait([
      _catalogRepository.loadPipeSizes(pipeNominalSizes),
      _catalogRepository.loadBrandModels(equipmentBrandModels),
    ]);
    if (!mounted) return;
    setState(() {
      _pipeSizes = results[0] as List<String>;
      _brandModels = results[1] as Map<String, List<String>>;
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _priceController.dispose();
    _descriptionController.dispose();
    _quantityController.dispose();
    _gradeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selected = marketplaceCategories
        .where((item) => item.name == _category)
        .firstOrNull;
    final isPipe = _category == 'Pipe, Tubing & Materials';
    final isFabricated = _category == 'Farm & Ranch Products';
    final availablePipeSizes =
        _type == 'Sucker Rod' ? suckerRodSizes : _pipeSizes;
    final availableModels = _brandModels[_brand] ?? const <String>[];
    return ListView(padding: const EdgeInsets.all(20), children: [
      const Text('Create listing',
          style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900)),
      const Text('Reach qualified industrial buyers and operators.',
          style: TextStyle(color: _muted)),
      const SizedBox(height: 22),
      Form(
          key: _form,
          child: Column(children: [
            DropdownButtonFormField<String>(
                value: _category,
                decoration: InputDecoration(
                    labelText: 'Product category',
                    prefixIcon: CatalogIcon(label: _category)),
                items: marketplaceCategories
                    .map((item) => DropdownMenuItem(
                        value: item.name,
                        child: Row(children: [
                          Icon(item.icon, color: _orange, size: 20),
                          const SizedBox(width: 9),
                          Flexible(child: Text(item.name))
                        ])))
                    .toList(),
                onChanged: (value) => setState(() {
                      _category = value;
                      _type = null;
                      _brand = null;
                      _model = null;
                      _pipeSize = null;
                      _pipeSchedule = null;
                    }),
                validator: (value) =>
                    value == null ? 'Select a category' : null),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
                value: _type,
                decoration: InputDecoration(
                    labelText: 'Product type',
                    prefixIcon: CatalogIcon(
                        label: _type, fallbackLabel: _category)),
                items: (selected?.types ?? const <String>[])
                    .map((item) => DropdownMenuItem(
                        value: item,
                        child: Row(children: [
                          CatalogIcon(label: item, fallbackLabel: _category, size: 20),
                          const SizedBox(width: 9),
                          Text(item)
                        ])))
                    .toList(),
                onChanged: selected == null
                    ? null
                    : (value) => setState(() => _type = value),
                validator: (value) =>
                    value == null ? 'Select a product type' : null),
            const SizedBox(height: 12),
            TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                    labelText: 'Listing title',
                    hintText: 'e.g. 2022 Hydraulic Excavator'),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter a title'
                    : null),
            const SizedBox(height: 12),
            if (isPipe)
              Row(children: [
                Expanded(
                    child: DropdownButtonFormField<String>(
                        value: _pipeSize,
                        decoration: const InputDecoration(
                            labelText: 'Nominal pipe size'),
                        items: availablePipeSizes
                            .map((item) => DropdownMenuItem(
                                value: item, child: Text(item)))
                            .toList(),
                        onChanged: (value) => setState(() => _pipeSize = value),
                        validator: (value) =>
                            value == null ? 'Select size' : null)),
                const SizedBox(width: 10),
                Expanded(
                    child: DropdownButtonFormField<String>(
                        value: _pipeSchedule,
                        decoration: const InputDecoration(
                            labelText: 'Pipe type / wall',
                            hintText: 'Not sure is OK'),
                        items: sellerFriendlyPipeTypes
                            .map((item) => DropdownMenuItem(
                                value: item, child: Text(item)))
                            .toList(),
                        onChanged: (value) =>
                            setState(() => _pipeSchedule = value),
                        validator: (value) =>
                            value == null ? 'Choose best description' : null)),
              ])
            else if (isFabricated)
              Column(children: [
                Row(children: [
                  Expanded(
                      child: TextFormField(
                          decoration: const InputDecoration(
                              labelText: 'Overall width / length',
                              hintText: "e.g. 16 ft"))),
                  const SizedBox(width: 10),
                  Expanded(
                      child: TextFormField(
                          decoration: const InputDecoration(
                              labelText: 'Overall height',
                              hintText: "e.g. 5 ft"))),
                ]),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(
                      child: DropdownButtonFormField<String>(
                          value: _pipeSize,
                          decoration: const InputDecoration(
                              labelText: 'Pipe / rod used'),
                          items: _pipeSizes
                              .map((item) => DropdownMenuItem(
                                  value: item, child: Text(item)))
                              .toList(),
                          onChanged: (value) =>
                              setState(() => _pipeSize = value))),
                  const SizedBox(width: 10),
                  Expanded(
                      child: DropdownButtonFormField<String>(
                          value: _pipeSchedule,
                          decoration:
                              const InputDecoration(labelText: 'Finish'),
                          items: const [
                            'Raw steel',
                            'Painted',
                            'Powder coated',
                            'Galvanized',
                            'Used oilfield pipe',
                            'Not sure'
                          ]
                              .map((item) => DropdownMenuItem(
                                  value: item, child: Text(item)))
                              .toList(),
                          onChanged: (value) =>
                              setState(() => _pipeSchedule = value))),
                ]),
              ])
            else if (selected != null)
              Row(children: [
                Expanded(
                    child: DropdownButtonFormField<String>(
                        value: _brand,
                        decoration: InputDecoration(
                            labelText: 'Brand',
                            prefixIcon: const Icon(Icons.factory_outlined)),
                        items: _brandModels.keys
                            .map((item) => DropdownMenuItem(
                                value: item,
                                child: Row(children: [
                                  const Icon(Icons.factory_outlined,
                                      color: _orange, size: 20),
                                  const SizedBox(width: 9),
                                  Flexible(child: Text(item))
                                ])))
                            .toList(),
                        onChanged: (value) => setState(() {
                              _brand = value;
                              _model = null;
                            }))),
                const SizedBox(width: 10),
                Expanded(
                    child: DropdownButtonFormField<String>(
                        value: _model,
                        decoration: InputDecoration(
                            labelText: 'Model',
                            prefixIcon:
                                const Icon(Icons.precision_manufacturing)),
                        items: availableModels
                            .map((item) => DropdownMenuItem(
                                value: item, child: Text(item)))
                            .toList(),
                        onChanged: _brand == null
                            ? null
                            : (value) => setState(() => _model = value))),
              ])
            else
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                    color: const Color(0xFFFFF5E8),
                    borderRadius: BorderRadius.circular(12)),
                child: const Row(children: [
                  Icon(Icons.touch_app_outlined, color: _orange),
                  SizedBox(width: 10),
                  Expanded(
                      child: Text(
                          'Select a product category to load the correct listing fields.')),
                ]),
              ),
            const SizedBox(height: 12),
            if (isPipe) ...[
              TextFormField(
                  controller: _quantityController,
                  decoration: const InputDecoration(
                      labelText: 'Length and quantity',
                      hintText: 'e.g. 32 ft joints • 60 pieces')),
              const SizedBox(height: 12),
              TextFormField(
                  controller: _gradeController,
                  decoration: const InputDecoration(
                      labelText: 'Grade / schedule (optional)',
                      hintText: 'Only enter this if you know it')),
              const SizedBox(height: 12),
            ],
            DropdownButtonFormField<String>(
                value: _transaction,
                decoration: const InputDecoration(labelText: 'Listing type'),
                items: const [
                  'For Sale',
                  'For Rent',
                  'Auction',
                  'Request for Quote',
                  'Wanted / Seeking'
                ]
                    .map((item) =>
                        DropdownMenuItem(value: item, child: Text(item)))
                    .toList(),
                onChanged: (value) => setState(() => _transaction = value!)),
            const SizedBox(height: 12),
            TextFormField(
                controller: _priceController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                    labelText: 'Price', prefixText: '\$ ')),
            const SizedBox(height: 12),
            FormField<MarketplaceLocation>(
                initialValue: _location,
                validator: (_) => _location == null
                    ? 'Choose a pickup location and privacy level'
                    : null,
                builder: (field) => Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          OutlinedButton.icon(
                              onPressed: () async {
                                final result =
                                    await MarketplaceLocationPicker.show(
                                        context, _location);
                                if (result == null) return;
                                setState(() => _location = result);
                                field.didChange(result);
                              },
                              icon: const Icon(Icons.add_location_alt_outlined),
                              label: Text(_location == null
                                  ? 'Set address, map pin & privacy'
                                  : '${_location!.publicName} • ${_location!.visibility.label}'),
                              style: OutlinedButton.styleFrom(
                                  minimumSize: const Size.fromHeight(54),
                                  alignment: Alignment.centerLeft)),
                          if (field.hasError)
                            Padding(
                                padding:
                                    const EdgeInsets.only(left: 12, top: 6),
                                child: Text(field.errorText!,
                                    style: TextStyle(
                                        color:
                                            Theme.of(context).colorScheme.error,
                                        fontSize: 12)))
                        ])),
            const SizedBox(height: 12),
            TextFormField(
                controller: _descriptionController,
                maxLines: 4,
                decoration: const InputDecoration(
                    labelText: 'Description & specifications',
                    alignLabelWithHint: true)),
            const SizedBox(height: 14),
            OutlinedButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.add_a_photo_outlined),
                label: const Text('Add photos and documents'),
                style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(54))),
            const SizedBox(height: 18),
            FilledButton(
                onPressed: () async {
                  if (!_form.currentState!.validate()) return;
                  try {
                    final rawPrice = _priceController.text
                        .replaceAll(RegExp(r'[^0-9.]'), '');
                    final user = FirebaseAuth.instance.currentUser;
                    await _catalogRepository.publishListing({
                      'title': _titleController.text.trim(),
                      'category': _category,
                      'productType': _type,
                      'brand': _brand,
                      'model': _model,
                      'pipeSize': _pipeSize,
                      'pipeDescription': _pipeSchedule,
                      'quantityAndLength': _quantityController.text.trim(),
                      'gradeOrSchedule': _gradeController.text.trim(),
                      'transactionType': _transaction,
                      'price': num.tryParse(rawPrice),
                      'currency': 'CAD',
                      'description': _descriptionController.text.trim(),
                      'sellerName': user?.displayName ?? 'Marketplace seller',
                      'sellerVerified': false,
                      'imageUrls': const <String>[],
                    }, location: _location);
                    if (!context.mounted) return;
                    PipeFeedback.show(
                      context,
                      message: 'Listing published successfully.',
                      tone: PipeStatusTone.success,
                    );
                  } catch (error) {
                    if (!context.mounted) return;
                    PipeFeedback.show(
                      context,
                      message: marketplaceCommandErrorMessage(
                        error,
                        fallback:
                            'The listing could not be published. Check your connection and sign-in, then try again.',
                      ),
                      tone: PipeStatusTone.error,
                    );
                  }
                },
                style: FilledButton.styleFrom(
                    backgroundColor: _orange,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(56)),
                child: const Text('Publish listing',
                    style: TextStyle(fontWeight: FontWeight.w800)))
          ]))
    ]);
  }
}

*/
class _SavedPage extends StatelessWidget {
  const _SavedPage({
    required this.saved,
    required this.signedIn,
    required this.loading,
    required this.error,
    required this.onBrowse,
    required this.onSaved,
    required this.onRemove,
    required this.onAccount,
    required this.onRetry,
  });

  final Set<String> saved;
  final bool signedIn;
  final bool loading;
  final Object? error;
  final VoidCallback onBrowse;
  final ValueChanged<MarketplaceListing> onSaved;
  final ValueChanged<String> onRemove;
  final VoidCallback onAccount;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Saved listings',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900)),
          const SizedBox(height: 4),
          const Text(
            'Your saved items stay with your account on every device.',
            style: TextStyle(color: _muted),
          ),
          const SizedBox(height: 18),
          Expanded(child: _body(context)),
        ]));
  }

  Widget _body(BuildContext context) {
    if (!signedIn) {
      return MarketplaceDataStateView(
        kind: MarketplaceDataStateKind.unavailable,
        icon: Icons.account_circle_outlined,
        title: 'Sign in to see your saved listings',
        message: 'Saved items are private and linked to your account.',
        primaryLabel: 'Open account',
        onPrimary: onAccount,
      );
    }
    if (loading) {
      return const MarketplaceDataStateView.loading(
        title: 'Loading saved listings',
        message: 'Restoring the items saved to your account…',
      );
    }
    if (error != null) {
      return MarketplaceDataStateView.failure(
        error: error,
        resource: 'Saved listings',
        onRetry: onRetry,
      );
    }
    if (saved.isEmpty) {
      return MarketplaceDataStateView(
        kind: MarketplaceDataStateKind.empty,
        icon: Icons.bookmark_border,
        title: 'No saved listings yet',
        message: 'Use the bookmark on a listing to keep it here.',
        primaryLabel: 'Browse marketplace',
        onPrimary: onBrowse,
      );
    }
    return ListView(
      children: saved
          .map((listingId) => _SavedListingCard(
                listingId: listingId,
                onSaved: onSaved,
                onRemove: onRemove,
              ))
          .toList(growable: false),
    );
  }
}

class _SavedListingCard extends StatelessWidget {
  const _SavedListingCard({
    required this.listingId,
    required this.onSaved,
    required this.onRemove,
  });

  final String listingId;
  final ValueChanged<MarketplaceListing> onSaved;
  final ValueChanged<String> onRemove;

  @override
  Widget build(BuildContext context) =>
      StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('public_listings')
            .doc(listingId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _unavailable(
              context,
              'This saved listing could not be loaded.',
            );
          }
          if (!snapshot.hasData) {
            return const Card(
                child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator())));
          }
          if (!snapshot.data!.exists) {
            return _unavailable(
              context,
              'This listing is no longer available.',
            );
          }
          final listing = MarketplaceListing.fromFirestore(snapshot.data!);
          return _ListingCard(
            listing: listing,
            saved: true,
            onSaved: () => onSaved(listing),
          );
        },
      );

  Widget _unavailable(BuildContext context, String message) => Card(
        child: ListTile(
          leading: const Icon(Icons.inventory_2_outlined, color: _muted),
          title: Text(message),
          subtitle: const Text('You can remove it from your saved items.'),
          trailing: IconButton(
            tooltip: 'Remove saved listing',
            onPressed: () => onRemove(listingId),
            icon: const Icon(Icons.bookmark_remove_outlined),
          ),
        ),
      );
}
