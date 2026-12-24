import 'package:flutter/material.dart';

import '../core/design/pipe_buyer_theme.dart';

/// Canonical color-band families used by oilfield yards, rental operators,
/// and tubular inspectors across Alberta and North America for Tubing, Casing,
/// Drill Pipe, and Line Pipe.
enum PipeBandFamily {
  none,
  white,
  yellow,
  blue,
  green,
  red,
  orange,
  multiple,
  custom,
}

@immutable
class PipeBandPreset {
  const PipeBandPreset({
    required this.family,
    required this.storageValue,
    required this.label,
    required this.shortBadgeLabel,
    required this.typicalClassLabel,
    required this.typicalWallLoss,
    required this.description,
    required this.stripeColor,
    required this.stripeBorderColor,
    required this.badgeBackground,
    required this.badgeForeground,
    required this.badgeBorder,
    this.stripeCount = 1,
    this.suggestedCondition,
  });

  final PipeBandFamily family;
  final String storageValue;
  final String label;
  final String shortBadgeLabel;
  final String typicalClassLabel;
  final String typicalWallLoss;
  final String description;
  final Color stripeColor;
  final Color stripeBorderColor;
  final Color badgeBackground;
  final Color badgeForeground;
  final Color badgeBorder;
  final int stripeCount;
  final String? suggestedCondition;

  bool get isPaintedBand =>
      family != PipeBandFamily.none && storageValue.trim().isNotEmpty;
}

const String kPipeBandIndustryDisclaimer =
    'Exact painted band thresholds vary by yard, inspection standard (API 5CT / API 5D / RP 7G-2 / DS-1), and operator spec. Always confirm remaining wall thickness on the inspection report or tally.';

const Set<String> kTubularBandProductTypes = <String>{
  'Drill Pipe',
  'Drill Stem',
  'Casing',
  'Tubing',
  'Line Pipe',
  'OCTG',
  'Sucker Rod',
};

const Set<String> kMaterialsAndOthersProductTypes = <String>{
  'Steel Plate',
  'Structural Steel',
  'Fittings',
  'Flanges',
  'Culverts',
  'Valves',
  'Pipe Nipples',
  'Pipe Reducers',
  'Pipe Tees',
  'Pipe Caps',
  'Pipe Rack',
  'Rig Mat',
  'Surplus Materials',
};

/// Normalizes legacy `'Pipe, Tubing & Materials'` records into either
/// `'Pipe & Tubing'` (tubulars) or `'Materials & Others'` (fittings, plate,
/// culverts, flanges, rig mats, and general materials) so existing live
/// Firestore inventory routes cleanly without losing backward compatibility.
String normalizeMarketplaceCategory(
  String? category, {
  String? productType,
}) {
  final cleanCategory = (category ?? '').trim();
  final cleanType = (productType ?? '').trim();
  if (cleanCategory == 'Pipe, Tubing & Materials') {
    if (cleanType.isNotEmpty &&
        kMaterialsAndOthersProductTypes.any(
          (item) => item.toLowerCase() == cleanType.toLowerCase(),
        )) {
      return 'Materials & Others';
    }
    return 'Pipe & Tubing';
  }
  return cleanCategory;
}

bool isPipeOrTubularListing({String? category, String? productType}) {
  final normalized = normalizeMarketplaceCategory(
    category,
    productType: productType,
  );
  if (normalized == 'Pipe & Tubing') return true;
  if (productType != null &&
      kTubularBandProductTypes.any(
        (item) => item.toLowerCase() == productType.trim().toLowerCase(),
      )) {
    return true;
  }
  return false;
}

const List<PipeBandPreset> kPipeBandPresets = <PipeBandPreset>[
  PipeBandPreset(
    family: PipeBandFamily.none,
    storageValue: 'No band / unknown',
    label: 'No band / unknown',
    shortBadgeLabel: 'UNBANDED',
    typicalClassLabel: 'Unbanded / Not Color-Coded',
    typicalWallLoss: 'Unverified / No band',
    description:
        'No painted inspection band present, or band color has not been recorded.',
    stripeColor: Color(0xFF94A3B8),
    stripeBorderColor: Color(0xFF64748B),
    badgeBackground: Color(0xFFF1F5F9),
    badgeForeground: Color(0xFF475569),
    badgeBorder: Color(0xFFCBD5E1),
    stripeCount: 0,
  ),
  PipeBandPreset(
    family: PipeBandFamily.white,
    storageValue: 'White band',
    label: 'White band',
    shortBadgeLabel: 'WHITE BAND',
    typicalClassLabel: 'New / Near-New or API Premium',
    typicalWallLoss: '0%–12.5% wall loss',
    description:
        'Often new or near-new tubulars (typically 0%–12.5% wall loss in Alberta OCTG yard grading, or API Spec 5D new/premium drill pipe markings).',
    stripeColor: Color(0xFFFFFFFF),
    stripeBorderColor: Color(0xFF475569),
    badgeBackground: Color(0xFFF8FAFC),
    badgeForeground: Color(0xFF0F172A),
    badgeBorder: Color(0xFF94A3B8),
    stripeCount: 1,
    suggestedCondition: 'New / never used',
  ),
  PipeBandPreset(
    family: PipeBandFamily.white,
    storageValue: 'Double white band',
    label: 'Double white band (2 stripes)',
    shortBadgeLabel: '2× WHITE BAND',
    typicalClassLabel: 'API Premium / Double-Stripe White',
    typicalWallLoss: '0%–12.5% / API Premium',
    description:
        'Double white stripe scheme commonly used in API Spec 5D / RP 7G-2 drill pipe or special premium OCTG yard sorting.',
    stripeColor: Color(0xFFFFFFFF),
    stripeBorderColor: Color(0xFF475569),
    badgeBackground: Color(0xFFF8FAFC),
    badgeForeground: Color(0xFF0F172A),
    badgeBorder: Color(0xFF94A3B8),
    stripeCount: 2,
    suggestedCondition: 'Used — Premium class',
  ),
  PipeBandPreset(
    family: PipeBandFamily.yellow,
    storageValue: 'Yellow band',
    label: 'Yellow band',
    shortBadgeLabel: 'YELLOW BAND',
    typicalClassLabel: 'Premium Used / Light Wear',
    typicalWallLoss: '0%–15% (or 12.5%–15%) loss',
    description:
        'Mid-tier / light wear or Premium used class (commonly 12.5%–15% wall loss in Alberta OCTG grading, or 0%–15% / Premium class in drill pipe inspection).',
    stripeColor: Color(0xFFFACC15),
    stripeBorderColor: Color(0xFFA16207),
    badgeBackground: Color(0xFFFEFCE8),
    badgeForeground: Color(0xFF854D0E),
    badgeBorder: Color(0xFFFACC15),
    stripeCount: 1,
    suggestedCondition: 'Used — Premium class',
  ),
  PipeBandPreset(
    family: PipeBandFamily.yellow,
    storageValue: 'Double yellow band',
    label: 'Double yellow band (2 stripes)',
    shortBadgeLabel: '2× YELLOW BAND',
    typicalClassLabel: 'Double Yellow / Premium or ERW Variant',
    typicalWallLoss: '≤15%–20% loss / 2-stripe',
    description:
        'Two yellow painted bands — used in drill pipe Premium Class (2 yellow bands) or Alberta yard schemes indicating ERW / specific tubular variants.',
    stripeColor: Color(0xFFFACC15),
    stripeBorderColor: Color(0xFFA16207),
    badgeBackground: Color(0xFFFEFCE8),
    badgeForeground: Color(0xFF854D0E),
    badgeBorder: Color(0xFFFACC15),
    stripeCount: 2,
    suggestedCondition: 'Used — Premium class',
  ),
  PipeBandPreset(
    family: PipeBandFamily.blue,
    storageValue: 'Blue band',
    label: 'Blue band',
    shortBadgeLabel: 'BLUE BAND',
    typicalClassLabel: 'Class 2 / Moderate Wear (Mid-Service)',
    typicalWallLoss: '16%–30% wall loss',
    description:
        'Moderate wear / mid-service downhole or line class (commonly 16%–30% wall loss in Alberta OCTG yard classifications, or Class 2 used tubulars).',
    stripeColor: Color(0xFF2563EB),
    stripeBorderColor: Color(0xFF1E40AF),
    badgeBackground: Color(0xFFEFF6FF),
    badgeForeground: Color(0xFF1E40AF),
    badgeBorder: Color(0xFF60A5FA),
    stripeCount: 1,
    suggestedCondition: 'Used — Class 2',
  ),
  PipeBandPreset(
    family: PipeBandFamily.green,
    storageValue: 'Green band',
    label: 'Green band',
    shortBadgeLabel: 'GREEN BAND',
    typicalClassLabel: 'Higher Wear (31%–50%) or Passed Inspection',
    typicalWallLoss: '31%–50% loss / Inspected Pass',
    description:
        'Higher wear / Class 3 / refurbished OCTG (commonly 31%–50% wall loss in Alberta yard charts), or defect-free / passed inspection in certain drill pipe band schemes.',
    stripeColor: Color(0xFF16A34A),
    stripeBorderColor: Color(0xFF166534),
    badgeBackground: Color(0xFFF0FDF4),
    badgeForeground: Color(0xFF166534),
    badgeBorder: Color(0xFF4ADE80),
    stripeCount: 1,
    suggestedCondition: 'Used — serviceable, class unknown',
  ),
  PipeBandPreset(
    family: PipeBandFamily.red,
    storageValue: 'Red band / structural',
    label: 'Red band / structural',
    shortBadgeLabel: 'RED BAND',
    typicalClassLabel: 'Reject / Scrap / Structural & Piling Only',
    typicalWallLoss: '>50% loss / Structural',
    description:
        'Typically downhole reject, scrap, or structural-only (e.g., >50% wall loss in No. 5 / structural OCTG, or defects affecting downhole serviceability). Popular for piling, corrals, fencing, and structural fabrication.',
    stripeColor: Color(0xFFDC2626),
    stripeBorderColor: Color(0xFF991B1B),
    badgeBackground: Color(0xFFFEF2F2),
    badgeForeground: Color(0xFF991B1B),
    badgeBorder: Color(0xFFF87171),
    stripeCount: 1,
    suggestedCondition: 'Used — structural / farm use only',
  ),
  PipeBandPreset(
    family: PipeBandFamily.orange,
    storageValue: 'Orange band',
    label: 'Orange band',
    shortBadgeLabel: 'ORANGE BAND',
    typicalClassLabel: 'Class 3 Drill Pipe / Specialty Yard Sort',
    typicalWallLoss: 'Scheme-specific / Specialty',
    description:
        'Used in API drill pipe Class 3 schemes or operator-specific yard sorting (special drift, heavy wall, or sour-service segregation). Check inspection report.',
    stripeColor: Color(0xFFEA580C),
    stripeBorderColor: Color(0xFF9A3412),
    badgeBackground: Color(0xFFFFF7ED),
    badgeForeground: Color(0xFF9A3412),
    badgeBorder: Color(0xFFFB923C),
    stripeCount: 1,
  ),
  PipeBandPreset(
    family: PipeBandFamily.multiple,
    storageValue: 'Multiple bands',
    label: 'Multiple bands / mixed tally',
    shortBadgeLabel: 'MULTI-BAND',
    typicalClassLabel: 'Mixed Band Lot / Multi-Stripe Tally',
    typicalWallLoss: 'See tally breakdown',
    description:
        'Mixed lot containing multiple band grades or a multi-color operator stripe code. Confirm joint counts per band color in the seller description or tally.',
    stripeColor: Color(0xFF7C3AED),
    stripeBorderColor: Color(0xFF5B21B6),
    badgeBackground: Color(0xFFF5F3FF),
    badgeForeground: Color(0xFF5B21B6),
    badgeBorder: Color(0xFFA78BFA),
    stripeCount: 2,
  ),
  PipeBandPreset(
    family: PipeBandFamily.custom,
    storageValue: 'Other owner or operator marking',
    label: 'Other owner or operator marking',
    shortBadgeLabel: 'CUSTOM BAND',
    typicalClassLabel: 'Custom Stencil or Operator Color Code',
    typicalWallLoss: 'Per seller notes',
    description:
        'Custom operator stencil, coupling color, or proprietary yard band code described by the seller.',
    stripeColor: Color(0xFF0F52BA),
    stripeBorderColor: Color(0xFF1E3A8A),
    badgeBackground: Color(0xFFEFF6FF),
    badgeForeground: Color(0xFF1E3A8A),
    badgeBorder: Color(0xFF93C5FD),
    stripeCount: 1,
  ),
];

/// Quick-filter options exposed in Browse Marketplace so buyers can filter
/// by color family (matching both single and double stripe variants).
const List<PipeBandPreset> kPipeBandFilterOptions = <PipeBandPreset>[
  PipeBandPreset(
    family: PipeBandFamily.white,
    storageValue: 'White band',
    label: 'White Band (New / 0–12.5% loss)',
    shortBadgeLabel: 'White Band',
    typicalClassLabel: 'New / Near-New',
    typicalWallLoss: '0%–12.5%',
    description: 'Matches White band & Double white band listings.',
    stripeColor: Color(0xFFFFFFFF),
    stripeBorderColor: Color(0xFF475569),
    badgeBackground: Color(0xFFF8FAFC),
    badgeForeground: Color(0xFF0F172A),
    badgeBorder: Color(0xFF94A3B8),
  ),
  PipeBandPreset(
    family: PipeBandFamily.yellow,
    storageValue: 'Yellow band',
    label: 'Yellow Band (Premium / ≤15% loss)',
    shortBadgeLabel: 'Yellow Band',
    typicalClassLabel: 'Premium / Light Wear',
    typicalWallLoss: '0%–15%',
    description: 'Matches Yellow band & Double yellow band listings.',
    stripeColor: Color(0xFFFACC15),
    stripeBorderColor: Color(0xFFA16207),
    badgeBackground: Color(0xFFFEFCE8),
    badgeForeground: Color(0xFF854D0E),
    badgeBorder: Color(0xFFFACC15),
  ),
  PipeBandPreset(
    family: PipeBandFamily.blue,
    storageValue: 'Blue Band',
    label: 'Blue Band (Class 2 / 16–30% loss)',
    shortBadgeLabel: 'Blue Band',
    typicalClassLabel: 'Moderate Wear',
    typicalWallLoss: '16%–30%',
    description: 'Matches Blue band listings.',
    stripeColor: Color(0xFF2563EB),
    stripeBorderColor: Color(0xFF1E40AF),
    badgeBackground: Color(0xFFEFF6FF),
    badgeForeground: Color(0xFF1E40AF),
    badgeBorder: Color(0xFF60A5FA),
  ),
  PipeBandPreset(
    family: PipeBandFamily.green,
    storageValue: 'Green band',
    label: 'Green Band (31–50% loss / Inspected Pass)',
    shortBadgeLabel: 'Green Band',
    typicalClassLabel: 'Class 3 / Inspected Pass',
    typicalWallLoss: '31%–50% / Pass',
    description: 'Matches Green band listings.',
    stripeColor: Color(0xFF16A34A),
    stripeBorderColor: Color(0xFF166534),
    badgeBackground: Color(0xFFF0FDF4),
    badgeForeground: Color(0xFF166534),
    badgeBorder: Color(0xFF4ADE80),
  ),
  PipeBandPreset(
    family: PipeBandFamily.red,
    storageValue: 'Red band / structural',
    label: 'Red Band (Structural / Reject / >50% loss)',
    shortBadgeLabel: 'Red Band',
    typicalClassLabel: 'Structural / Scrap / Piling',
    typicalWallLoss: '>50% / Structural',
    description: 'Matches Red band / structural listings.',
    stripeColor: Color(0xFFDC2626),
    stripeBorderColor: Color(0xFF991B1B),
    badgeBackground: Color(0xFFFEF2F2),
    badgeForeground: Color(0xFF991B1B),
    badgeBorder: Color(0xFFF87171),
  ),
  PipeBandPreset(
    family: PipeBandFamily.orange,
    storageValue: 'Orange band',
    label: 'Orange Band (Class 3 Drill / Specialty)',
    shortBadgeLabel: 'Orange Band',
    typicalClassLabel: 'Specialty / Class 3',
    typicalWallLoss: 'Scheme-specific',
    description: 'Matches Orange band listings.',
    stripeColor: Color(0xFFEA580C),
    stripeBorderColor: Color(0xFF9A3412),
    badgeBackground: Color(0xFFFFF7ED),
    badgeForeground: Color(0xFF9A3412),
    badgeBorder: Color(0xFFFB923C),
  ),
  PipeBandPreset(
    family: PipeBandFamily.multiple,
    storageValue: 'Multiple bands',
    label: 'Multiple Bands / Mixed Tally',
    shortBadgeLabel: 'Multi-Band',
    typicalClassLabel: 'Mixed Band Lot',
    typicalWallLoss: 'Mixed tally',
    description: 'Matches Multiple bands / mixed lot listings.',
    stripeColor: Color(0xFF7C3AED),
    stripeBorderColor: Color(0xFF5B21B6),
    badgeBackground: Color(0xFFF5F3FF),
    badgeForeground: Color(0xFF5B21B6),
    badgeBorder: Color(0xFFA78BFA),
    stripeCount: 2,
  ),
];

/// Resolves any raw `pipeBand` string stored in Firestore (including custom
/// seller strings or legacy values) into a rich [PipeBandPreset].
PipeBandPreset? resolvePipeBandPreset(String? rawValue) {
  final clean = (rawValue ?? '').trim();
  if (clean.isEmpty || clean.toLowerCase() == 'null') return null;
  final lower = clean.toLowerCase();
  if (lower == 'no band / unknown' ||
      lower == 'no band' ||
      lower == 'none' ||
      lower == 'unbanded' ||
      lower == 'unknown') {
    return null;
  }

  for (final preset in kPipeBandPresets) {
    if (preset.family != PipeBandFamily.none &&
        preset.storageValue.toLowerCase() == lower) {
      return preset;
    }
  }

  final isDouble = lower.contains('double') ||
      lower.contains('2 ') ||
      lower.contains('2x') ||
      lower.contains('two');

  if (lower.contains('white')) {
    return kPipeBandPresets.firstWhere(
      (p) =>
          p.family == PipeBandFamily.white &&
          p.stripeCount == (isDouble ? 2 : 1),
    );
  }
  if (lower.contains('yellow')) {
    return kPipeBandPresets.firstWhere(
      (p) =>
          p.family == PipeBandFamily.yellow &&
          p.stripeCount == (isDouble ? 2 : 1),
    );
  }
  if (lower.contains('blue')) {
    return kPipeBandPresets.firstWhere((p) => p.family == PipeBandFamily.blue);
  }
  if (lower.contains('green')) {
    return kPipeBandPresets.firstWhere((p) => p.family == PipeBandFamily.green);
  }
  if (lower.contains('red')) {
    return kPipeBandPresets.firstWhere((p) => p.family == PipeBandFamily.red);
  }
  if (lower.contains('orange')) {
    return kPipeBandPresets
        .firstWhere((p) => p.family == PipeBandFamily.orange);
  }
  if (lower.contains('multiple') || lower.contains('mixed')) {
    return kPipeBandPresets
        .firstWhere((p) => p.family == PipeBandFamily.multiple);
  }

  final baseCustom =
      kPipeBandPresets.firstWhere((p) => p.family == PipeBandFamily.custom);
  return PipeBandPreset(
    family: PipeBandFamily.custom,
    storageValue: clean,
    label: clean,
    shortBadgeLabel:
        clean.length <= 18 ? clean.toUpperCase() : 'CUSTOM MARKING',
    typicalClassLabel: 'Seller / Operator Pipe Marking',
    typicalWallLoss: 'See listing details',
    description: 'Custom band or stencil specified by seller: "$clean".',
    stripeColor: baseCustom.stripeColor,
    stripeBorderColor: baseCustom.stripeBorderColor,
    badgeBackground: baseCustom.badgeBackground,
    badgeForeground: baseCustom.badgeForeground,
    badgeBorder: baseCustom.badgeBorder,
  );
}

/// Maps a pipe condition string to one of the 5 canonical Pipe Color-Band
/// families (White, Yellow, Blue, Green, Red) when a pipe listing does not yet
/// carry an explicit `pipeBand` field, ensuring every Pipe & Tubing card on
/// Browse uses cohesive color coordination instead of clashing generic borders.
PipeBandPreset? inferPipeColorTierFromCondition(String? rawCondition) {
  final lower = (rawCondition ?? '').trim().toLowerCase();
  if (lower.isEmpty) return null;
  if (lower.contains('new')) {
    return kPipeBandPresets
        .firstWhere((p) => p.storageValue == 'White band');
  }
  if (lower.contains('premium') ||
      lower.contains('like new') ||
      lower.contains('excellent')) {
    return kPipeBandPresets
        .firstWhere((p) => p.storageValue == 'Yellow band');
  }
  if (lower.contains('class 2')) {
    return kPipeBandPresets
        .firstWhere((p) => p.storageValue == 'Blue band');
  }
  if (lower.contains('structural') ||
      lower.contains('farm') ||
      lower.contains('reject') ||
      lower.contains('salvage') ||
      lower.contains('scrap') ||
      lower.contains('poor') ||
      lower.contains('corrosion')) {
    return kPipeBandPresets
        .firstWhere((p) => p.storageValue == 'Red band / structural');
  }
  if (lower.contains('serviceable') || lower == 'good') {
    return kPipeBandPresets
        .firstWhere((p) => p.storageValue == 'Green band');
  }
  return null;
}

@immutable
class PipeColorCoordination {
  const PipeColorCoordination({
    required this.preset,
    required this.isExplicitPaintedBand,
  });

  final PipeBandPreset preset;
  final bool isExplicitPaintedBand;

  Color get cardBorderColor => switch (preset.family) {
        PipeBandFamily.white => const Color(0xFF64748B),
        PipeBandFamily.yellow => const Color(0xFFEAB308),
        PipeBandFamily.blue => const Color(0xFF2563EB),
        PipeBandFamily.green => const Color(0xFF16A34A),
        PipeBandFamily.red => const Color(0xFFDC2626),
        PipeBandFamily.orange => const Color(0xFFEA580C),
        PipeBandFamily.multiple => const Color(0xFF7C3AED),
        _ => preset.badgeBorder,
      };

  Color get topAccentBarColor => switch (preset.family) {
        PipeBandFamily.white => const Color(0xFFE2E8F0),
        PipeBandFamily.yellow => const Color(0xFFFACC15),
        PipeBandFamily.blue => const Color(0xFF2563EB),
        PipeBandFamily.green => const Color(0xFF16A34A),
        PipeBandFamily.red => const Color(0xFFDC2626),
        PipeBandFamily.orange => const Color(0xFFEA580C),
        PipeBandFamily.multiple => const Color(0xFF7C3AED),
        _ => preset.stripeColor,
      };

  String get cardPillLabel {
    if (isExplicitPaintedBand) return preset.shortBadgeLabel;
    return switch (preset.family) {
      PipeBandFamily.white => 'WHITE • NEW / SURPLUS',
      PipeBandFamily.yellow => 'YELLOW • PREMIUM',
      PipeBandFamily.blue => 'BLUE • CLASS 2',
      PipeBandFamily.green => 'GREEN • SERVICEABLE',
      PipeBandFamily.red => 'RED • STRUCTURAL',
      _ => preset.shortBadgeLabel,
    };
  }
}

PipeColorCoordination? resolvePipeColorCoordination({
  required String? category,
  required String? productType,
  required String? rawPipeBand,
  String? condition,
}) {
  final explicit = resolvePipeBandPreset(rawPipeBand);
  if (explicit != null) {
    return PipeColorCoordination(
      preset: explicit,
      isExplicitPaintedBand: true,
    );
  }
  if (!isPipeOrTubularListing(category: category, productType: productType)) {
    return null;
  }
  final inferred = inferPipeColorTierFromCondition(condition);
  if (inferred == null) return null;
  return PipeColorCoordination(
    preset: inferred,
    isExplicitPaintedBand: false,
  );
}

/// Checks whether a listing's `pipeBand` matches a selected filter value by
/// comparing band color families (so filtering by "Yellow band" matches both
/// single and double yellow bands, and "Red band / structural" matches any red
/// band marking). When [fallbackCondition] is provided on Pipe & Tubing browse
/// queries, unbanded legacy pipe listings also match by their canonical color
/// tier.
bool matchesPipeBandFilter({
  required String? listingPipeBand,
  required String? filterPipeBand,
  String? fallbackCondition,
}) {
  if (filterPipeBand == null || filterPipeBand.trim().isEmpty) return true;
  final target = resolvePipeBandPreset(filterPipeBand);
  final actual = resolvePipeBandPreset(listingPipeBand) ??
      (fallbackCondition != null
          ? inferPipeColorTierFromCondition(fallbackCondition)
          : null);
  if (target == null || actual == null) return false;
  return actual.family == target.family;
}

/// Pipe-aware inspection status options (preserving all existing values for
/// full backward compatibility while adding tubular EMI / yard-banded / MTR
/// options requested by OCTG & drill pipe sellers).
List<String> marketplaceInspectionStatusesFor({
  String? category,
  String? productType,
}) {
  if (isPipeOrTubularListing(category: category, productType: productType)) {
    return const <String>[
      'Not inspected / unknown',
      'EMI / UT / Drift inspected — report available',
      'Third-party inspected — report available',
      'Yard inspected & color-banded',
      'Third-party inspected — no report available',
      'Mill Test Report (MTR) available',
      'Seller visual inspection only',
      'Previously inspected — date unknown',
      'Inspection / recertification required',
    ];
  }
  return const <String>[
    'Not inspected / unknown',
    'Seller visual inspection only',
    'Third-party inspected — report available',
    'Third-party inspected — no report available',
    'Previously inspected — date unknown',
    'Inspection / recertification required',
  ];
}

/// Returns true when `inspectionStatus` represents a completed formal or yard
/// inspection (excluding uninspected, seller-visual-only, or recert-required).
bool isVerifiedOrCompletedPipeInspection(String? inspectionStatus) {
  final lower = (inspectionStatus ?? '').trim().toLowerCase();
  if (lower.isEmpty) return false;
  if (lower.contains('not inspected') ||
      lower.contains('unknown') && !lower.contains('previously inspected') ||
      lower.contains('required') ||
      lower.contains('visual inspection only')) {
    return false;
  }
  return lower.contains('emi') ||
      lower.contains('third-party inspected') ||
      lower.contains('yard inspected') ||
      lower.contains('color-banded') ||
      lower.contains('mill test report') ||
      lower.contains('mtr') ||
      lower.contains('visual inspection completed') ||
      lower.contains('previously inspected');
}

String? compactPipeInspectionBadgeLabel(String? inspectionStatus) {
  final lower = (inspectionStatus ?? '').trim().toLowerCase();
  if (!isVerifiedOrCompletedPipeInspection(inspectionStatus)) return null;
  if (lower.contains('emi')) return 'EMI INSPECTED';
  if (lower.contains('mtr') || lower.contains('mill test')) {
    return 'MTR CERTIFIED';
  }
  if (lower.contains('report available') && !lower.contains('no report')) {
    return 'INSPECTED • CERT';
  }
  if (lower.contains('color-banded') || lower.contains('yard inspected')) {
    return 'YARD INSPECTED';
  }
  return 'INSPECTED';
}

/// Renders an authentic miniature dark-steel pipe barrel with 1 or 2 painted
/// inspection stripes wrapped vertically around the joint.
class PipeBandSwatch extends StatelessWidget {
  const PipeBandSwatch({
    super.key,
    required this.preset,
    this.width = 24,
    this.height = 14,
  });

  final PipeBandPreset preset;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final isMulti = preset.family == PipeBandFamily.multiple;
    final hasStripe = preset.stripeCount > 0;

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            Color(0xFF475569),
            Color(0xFF1E293B),
            Color(0xFF334155),
          ],
        ),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: const Color(0xFF0F172A).withValues(alpha: 0.45),
          width: 0.8,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: !hasStripe
          ? const SizedBox.shrink()
          : Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: isMulti
                    ? <Widget>[
                        _buildStripe(const Color(0xFFFACC15)),
                        const SizedBox(width: 2),
                        _buildStripe(const Color(0xFF2563EB)),
                        const SizedBox(width: 2),
                        _buildStripe(const Color(0xFF16A34A)),
                      ]
                    : <Widget>[
                        _buildStripe(preset.stripeColor),
                        if (preset.stripeCount >= 2) ...[
                          const SizedBox(width: 2.5),
                          _buildStripe(preset.stripeColor),
                        ],
                      ],
              ),
            ),
    );
  }

  Widget _buildStripe(Color color) {
    return Container(
      width: preset.stripeCount >= 2 ? 3.5 : 5,
      height: height,
      decoration: BoxDecoration(
        color: color,
        border: Border.symmetric(
          vertical: BorderSide(
            color: color == const Color(0xFFFFFFFF)
                ? const Color(0xFF94A3B8)
                : Colors.black.withValues(alpha: 0.25),
            width: 0.5,
          ),
        ),
      ),
    );
  }
}

/// High-contrast pill badge for displaying a pipe's painted inspection color
/// band on listing cards, spec tables, auction cards, and detail headers.
class PipeBandPillBadge extends StatelessWidget {
  const PipeBandPillBadge({
    super.key,
    required this.rawPipeBand,
    this.fallbackCondition,
    this.isPipeContext = false,
    this.onDarkImage = false,
    this.showWallLossHint = false,
    this.compact = false,
  });

  final String? rawPipeBand;
  final String? fallbackCondition;
  final bool isPipeContext;
  final bool onDarkImage;
  final bool showWallLossHint;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final explicit = resolvePipeBandPreset(rawPipeBand);
    final preset = explicit ??
        (isPipeContext
            ? inferPipeColorTierFromCondition(fallbackCondition)
            : null);
    if (preset == null) return const SizedBox.shrink();
    final isExplicit = explicit != null;

    final background =
        onDarkImage ? const Color(0xEB0F172A) : preset.badgeBackground;
    final foreground = onDarkImage ? Colors.white : preset.badgeForeground;
    final borderColor = onDarkImage
        ? (preset.family == PipeBandFamily.white
            ? Colors.white70
            : preset.stripeColor.withValues(alpha: 0.9))
        : preset.badgeBorder;
    final baseLabel = compact
        ? switch (preset.family) {
            PipeBandFamily.white => 'WHITE',
            PipeBandFamily.yellow => 'YELLOW',
            PipeBandFamily.blue => 'BLUE',
            PipeBandFamily.green => 'GREEN',
            PipeBandFamily.red => 'RED',
            PipeBandFamily.orange => 'ORANGE',
            PipeBandFamily.multiple => 'MULTI',
            PipeBandFamily.custom => 'BAND',
            PipeBandFamily.none => 'BAND',
          }
        : (isExplicit
            ? preset.shortBadgeLabel
            : PipeColorCoordination(
                preset: preset,
                isExplicitPaintedBand: false,
              ).cardPillLabel);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 5.5 : (onDarkImage ? 7.5 : 8),
        vertical: compact ? 2 : (onDarkImage ? 3.5 : 4),
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(compact ? 6 : 8),
        border: Border.all(color: borderColor, width: compact ? 1.0 : 1.15),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          PipeBandSwatch(
            preset: preset,
            width: compact ? 14 : (onDarkImage ? 19 : 21),
            height: compact ? 8 : (onDarkImage ? 11 : 12),
          ),
          SizedBox(width: compact ? 4 : 5),
          Flexible(
            child: Text(
              showWallLossHint &&
                      !compact &&
                      isExplicit &&
                      preset.family != PipeBandFamily.custom &&
                      preset.family != PipeBandFamily.multiple
                  ? '$baseLabel • ${preset.typicalWallLoss}'
                  : baseLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: foreground,
                fontSize: compact ? 9 : (onDarkImage ? 9.5 : 10),
                fontWeight: FontWeight.w800,
                letterSpacing: compact ? 0.25 : 0.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// High-contrast 5-color Pipe Band quick-filter bar (White, Yellow, Blue,
/// Green, Red + Inspected + Band Key) displayed when browsing Pipe & Tubing.
class PipeBandQuickFilterBar extends StatelessWidget {
  const PipeBandQuickFilterBar({
    super.key,
    required this.selectedPipeBand,
    required this.inspectedOnly,
    required this.onSelectPipeBand,
    required this.onToggleInspected,
    required this.onOpenGuide,
  });

  final String? selectedPipeBand;
  final bool inspectedOnly;
  final ValueChanged<String?> onSelectPipeBand;
  final ValueChanged<bool> onToggleInspected;
  final VoidCallback onOpenGuide;

  static const List<PipeBandFamily> _primaryFive = <PipeBandFamily>[
    PipeBandFamily.white,
    PipeBandFamily.yellow,
    PipeBandFamily.blue,
    PipeBandFamily.green,
    PipeBandFamily.red,
  ];

  @override
  Widget build(BuildContext context) {
    final primaryPresets = _primaryFive
        .map(
          (family) =>
              kPipeBandFilterOptions.firstWhere((opt) => opt.family == family),
        )
        .toList(growable: false);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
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
              const Icon(
                Icons.palette_outlined,
                size: 15,
                color: PipeBuyerColors.ink,
              ),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'PIPE COLOR BANDS (WHITE • YELLOW • BLUE • GREEN • RED)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.45,
                    color: PipeBuyerColors.ink,
                  ),
                ),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(6),
                onTap: onOpenGuide,
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.help_outline_rounded,
                        size: 14,
                        color: PipeBuyerColors.industrialBlue,
                      ),
                      SizedBox(width: 3),
                      Text(
                        'Band Key',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: PipeBuyerColors.industrialBlue,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final bandOption in primaryPresets)
                _ColorCoordinatedBandChip(
                  key: ValueKey('browse-pipe-band-${bandOption.family.name}'),
                  preset: bandOption,
                  selected: selectedPipeBand != null &&
                      matchesPipeBandFilter(
                        listingPipeBand: bandOption.storageValue,
                        filterPipeBand: selectedPipeBand,
                      ),
                  onTap: () {
                    final alreadySelected = selectedPipeBand != null &&
                        matchesPipeBandFilter(
                          listingPipeBand: bandOption.storageValue,
                          filterPipeBand: selectedPipeBand,
                        );
                    onSelectPipeBand(
                      alreadySelected ? null : bandOption.storageValue,
                    );
                  },
                ),
              Material(
                color: inspectedOnly
                    ? const Color(0xFFECFDF5)
                    : const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(9),
                child: InkWell(
                  key: const ValueKey('browse-pipe-inspected-chip'),
                  borderRadius: BorderRadius.circular(9),
                  onTap: () => onToggleInspected(!inspectedOnly),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(
                        color: inspectedOnly
                            ? const Color(0xFF059669)
                            : const Color(0xFFCBD5E1),
                        width: inspectedOnly ? 1.7 : 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.verified_rounded,
                          size: 14,
                          color: inspectedOnly
                              ? const Color(0xFF047857)
                              : const Color(0xFF059669),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          'Inspected',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: inspectedOnly
                                ? FontWeight.w900
                                : FontWeight.w800,
                            color: inspectedOnly
                                ? const Color(0xFF065F46)
                                : PipeBuyerColors.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ColorCoordinatedBandChip extends StatelessWidget {
  const _ColorCoordinatedBandChip({
    super.key,
    required this.preset,
    required this.selected,
    required this.onTap,
  });

  final PipeBandPreset preset;
  final bool selected;
  final VoidCallback onTap;

  String get _shortName => switch (preset.family) {
        PipeBandFamily.white => 'White • New',
        PipeBandFamily.yellow => 'Yellow • Prem',
        PipeBandFamily.blue => 'Blue • Cl.2',
        PipeBandFamily.green => 'Green • Insp',
        PipeBandFamily.red => 'Red • Struct',
        _ => preset.shortBadgeLabel,
      };

  @override
  Widget build(BuildContext context) {
    final borderColor = selected
        ? (preset.family == PipeBandFamily.white
            ? const Color(0xFF1E293B)
            : preset.badgeForeground)
        : preset.badgeBorder;
    return Material(
      color: selected
          ? preset.badgeBackground
          : preset.badgeBackground.withValues(alpha: 0.55),
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        borderRadius: BorderRadius.circular(9),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8.5, vertical: 6),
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
              PipeBandSwatch(
                preset: preset,
                width: 19,
                height: 11.5,
              ),
              const SizedBox(width: 5.5),
              Text(
                _shortName,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w900 : FontWeight.w800,
                  color: preset.badgeForeground,
                ),
              ),
              if (selected) ...[
                const SizedBox(width: 4),
                Icon(
                  Icons.check_circle_rounded,
                  size: 13,
                  color: preset.badgeForeground,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Compact badge highlighting completed EMI / Third-Party / Yard / MTR
/// tubular inspection on cards and spec tables.
class PipeInspectedPillBadge extends StatelessWidget {
  const PipeInspectedPillBadge({
    super.key,
    required this.inspectionStatus,
    this.onDarkImage = false,
    this.compact = false,
  });

  final String? inspectionStatus;
  final bool onDarkImage;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final fullLabel = compactPipeInspectionBadgeLabel(inspectionStatus);
    if (fullLabel == null) return const SizedBox.shrink();
    final label = compact
        ? (fullLabel.contains('EMI')
            ? 'EMI'
            : fullLabel.contains('3RD') || fullLabel.contains('THIRD')
                ? '3RD PTY'
                : 'INSP')
        : fullLabel;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 5 : (onDarkImage ? 7.5 : 8),
        vertical: compact ? 2 : (onDarkImage ? 3.5 : 4),
      ),
      decoration: BoxDecoration(
        color: onDarkImage ? const Color(0xE6064E3B) : const Color(0xFFECFDF5),
        borderRadius: BorderRadius.circular(compact ? 6 : 8),
        border: Border.all(
          color:
              onDarkImage ? const Color(0xFF34D399) : const Color(0xFF6EE7B7),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.verified_rounded,
            size: compact ? 10 : 11.5,
            color:
                onDarkImage ? const Color(0xFF6EE7B7) : const Color(0xFF047857),
          ),
          SizedBox(width: compact ? 3 : 4),
          Text(
            label,
            style: TextStyle(
              color: onDarkImage ? Colors.white : const Color(0xFF065F46),
              fontSize: compact ? 9 : (onDarkImage ? 9.5 : 10),
              fontWeight: FontWeight.w800,
              letterSpacing: compact ? 0.2 : 0.35,
            ),
          ),
        ],
      ),
    );
  }
}

/// Interactive reference legend widget explaining Alberta OCTG yard & API
/// Drill Pipe painted color bands. Used both standalone (via modal sheet) and
/// inside the Browse "Color key" legend.
class PipeBandLegendSection extends StatelessWidget {
  const PipeBandLegendSection({super.key});

  @override
  Widget build(BuildContext context) {
    final referenceBands = <PipeBandPreset>[
      kPipeBandPresets.firstWhere(
        (p) => p.storageValue == 'White band',
      ),
      kPipeBandPresets.firstWhere(
        (p) => p.storageValue == 'Yellow band',
      ),
      kPipeBandPresets.firstWhere(
        (p) => p.storageValue == 'Blue band',
      ),
      kPipeBandPresets.firstWhere(
        (p) => p.storageValue == 'Green band',
      ),
      kPipeBandPresets.firstWhere(
        (p) => p.storageValue == 'Red band / structural',
      ),
      kPipeBandPresets.firstWhere(
        (p) => p.storageValue == 'Orange band',
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFCBD5E1)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.palette_outlined,
                    size: 19,
                    color: PipeBuyerColors.ink,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Pipe Inspection Color Bands (Tubing, Casing & Drill Pipe)',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w900,
                        color: PipeBuyerColors.ink,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'Yard and rental operators in Alberta and across North America commonly paint color bands on tubulars to indicate remaining wall thickness or joint-by-joint inspection class:',
                style: TextStyle(
                  fontSize: 12,
                  height: 1.4,
                  color: Color(0xFF334155),
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 16,
                      color: Color(0xFFB45309),
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        kPipeBandIndustryDisclaimer,
                        style: TextStyle(
                          fontSize: 11.5,
                          height: 1.35,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF78350F),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        ...referenceBands.map(
          (band) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: band.badgeBackground,
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: band.badgeBorder),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: PipeBandSwatch(
                      preset: band,
                      width: 34,
                      height: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              band.shortBadgeLabel,
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 12.5,
                                color: band.badgeForeground,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.85),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: band.badgeBorder.withValues(alpha: .7),
                                ),
                              ),
                              child: Text(
                                band.typicalWallLoss,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  color: band.badgeForeground,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          band.description,
                          style: const TextStyle(
                            fontSize: 12,
                            height: 1.38,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                      ],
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

Future<void> showPipeBandReferenceSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetContext) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.82,
      minChildSize: 0.5,
      maxChildSize: 0.94,
      builder: (_, scrollController) => SingleChildScrollView(
        controller: scrollController,
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PipeBandLegendSection(),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
                onPressed: () => Navigator.of(sheetContext).pop(),
                child: const Text('Got it'),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Interactive visual color-band selector card used in Create Listing (Step 2)
/// and Edit Listing for Tubing, Casing, Drill Pipe, and OCTG inventory.
class PipeColorBandFormCard extends StatelessWidget {
  const PipeColorBandFormCard({
    super.key,
    required this.selectedBand,
    required this.customBandController,
    required this.onBandChanged,
    this.selectedCondition,
    this.availableConditions = const <String>[],
    this.onApplySuggestedCondition,
  });

  final String selectedBand;
  final String? selectedCondition;
  final List<String> availableConditions;
  final TextEditingController customBandController;
  final ValueChanged<String> onBandChanged;
  final ValueChanged<String>? onApplySuggestedCondition;

  @override
  Widget build(BuildContext context) {
    final activePreset = kPipeBandPresets.firstWhere(
      (p) => p.storageValue.toLowerCase() == selectedBand.trim().toLowerCase(),
      orElse: () => resolvePipeBandPreset(selectedBand) ?? kPipeBandPresets[0],
    );
    final suggestedCondition = activePreset.suggestedCondition;
    final showConditionSuggestion = suggestedCondition != null &&
        onApplySuggestedCondition != null &&
        availableConditions.contains(suggestedCondition) &&
        selectedCondition != suggestedCondition;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: activePreset.isPaintedBand
              ? activePreset.badgeBorder
              : const Color(0xFFD8E0E9),
          width: activePreset.isPaintedBand ? 1.4 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.palette_outlined,
                    size: 19,
                    color: PipeBuyerColors.ink,
                  ),
                  SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      'Pipe Inspection Color Band (Tubing, Casing & Drill Pipe)',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 13.5,
                        color: PipeBuyerColors.ink,
                      ),
                    ),
                  ),
                ],
              ),
              TextButton.icon(
                onPressed: () => showPipeBandReferenceSheet(context),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                ),
                icon: const Icon(Icons.help_outline_rounded, size: 16),
                label: const Text(
                  'Color Band Guide',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Select the painted yard or EMI inspection band on these joints so buyers can filter by White, Yellow, Blue, Green, or Red Band.',
            style: TextStyle(
              fontSize: 11.5,
              color: Color(0xFF475569),
              height: 1.35,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: kPipeBandPresets.map((preset) {
              final selected = preset.storageValue.toLowerCase() ==
                  selectedBand.trim().toLowerCase();
              return Material(
                color: selected ? preset.badgeBackground : Colors.white,
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  key: ValueKey('pipe-band-chip-${preset.storageValue}'),
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => onBandChanged(preset.storageValue),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: selected
                            ? (preset.isPaintedBand
                                ? preset.badgeForeground
                                : PipeBuyerColors.industrialBlue)
                            : const Color(0xFFD8E0E9),
                        width: selected ? 1.8 : 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (preset.family == PipeBandFamily.none)
                          const Icon(
                            Icons.remove_circle_outline_rounded,
                            size: 15,
                            color: Color(0xFF64748B),
                          )
                        else if (preset.family == PipeBandFamily.custom)
                          const Icon(
                            Icons.edit_outlined,
                            size: 15,
                            color: Color(0xFF0F52BA),
                          )
                        else
                          PipeBandSwatch(
                            preset: preset,
                            width: 22,
                            height: 13,
                          ),
                        const SizedBox(width: 6),
                        Text(
                          preset.family == PipeBandFamily.none
                              ? 'No band'
                              : preset.family == PipeBandFamily.custom
                                  ? 'Custom marking'
                                  : preset.label,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight:
                                selected ? FontWeight.w900 : FontWeight.w700,
                            color: selected
                                ? preset.badgeForeground
                                : const Color(0xFF1E293B),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          if (activePreset.isPaintedBand) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: activePreset.badgeBackground,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: activePreset.badgeBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      PipeBandSwatch(
                        preset: activePreset,
                        width: 26,
                        height: 15,
                      ),
                      Text(
                        '${activePreset.shortBadgeLabel} — ${activePreset.typicalClassLabel}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          color: activePreset.badgeForeground,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          activePreset.typicalWallLoss,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: activePreset.badgeForeground,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    activePreset.description,
                    style: const TextStyle(
                      fontSize: 11.5,
                      height: 1.38,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Note: Band criteria vary by vendor and client spec — include remaining wall % or report # in Inspection details.',
                    style: TextStyle(
                      fontSize: 10.8,
                      fontStyle: FontStyle.italic,
                      color: Color(0xFF475569),
                    ),
                  ),
                  if (showConditionSuggestion) ...[
                    const SizedBox(height: 8),
                    ActionChip(
                      visualDensity: VisualDensity.compact,
                      avatar: Icon(
                        Icons.auto_fix_high_rounded,
                        size: 15,
                        color: activePreset.badgeForeground,
                      ),
                      label: Text(
                        'Match condition: $suggestedCondition',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: activePreset.badgeForeground,
                        ),
                      ),
                      backgroundColor: Colors.white,
                      side: BorderSide(color: activePreset.badgeBorder),
                      onPressed: () =>
                          onApplySuggestedCondition!(suggestedCondition),
                    ),
                  ],
                ],
              ),
            ),
          ],
          if (selectedBand == 'Other owner or operator marking') ...[
            const SizedBox(height: 10),
            TextFormField(
              controller: customBandController,
              decoration: const InputDecoration(
                labelText: 'Describe the pipe marking *',
                hintText:
                    'e.g. 2 green + 1 white stripe, pink stencil, operator code',
                prefixIcon: Icon(Icons.edit_outlined, size: 20),
                fillColor: Colors.white,
              ),
              validator: (value) =>
                  selectedBand == 'Other owner or operator marking' &&
                          (value == null || value.trim().isEmpty)
                      ? 'Describe the marking'
                      : null,
            ),
          ],
        ],
      ),
    );
  }
}

/// Prominent tubular inspection & color-band summary banner shown on Listing
/// Details for Pipe, Tubing, Casing, Drill Pipe & OCTG listings.
class PipeInspectionAndBandDetailCard extends StatelessWidget {
  const PipeInspectionAndBandDetailCard({
    super.key,
    required this.rawPipeBand,
    required this.inspectionStatus,
    this.inspectionDetails,
  });

  final String? rawPipeBand;
  final String? inspectionStatus;
  final String? inspectionDetails;

  @override
  Widget build(BuildContext context) {
    final preset = resolvePipeBandPreset(rawPipeBand);
    final statusText = (inspectionStatus ?? '').trim();
    final detailsText = (inspectionDetails ?? '').trim();
    final hasValidStatus = statusText.isNotEmpty && statusText != 'null';
    if (preset == null && !hasValidStatus && detailsText.isEmpty) {
      return const SizedBox.shrink();
    }

    final bgColor = preset?.badgeBackground ?? const Color(0xFFF8FAFC);
    final borderColor = preset?.badgeBorder ?? const Color(0xFFCBD5E1);
    final accentText = preset?.badgeForeground ?? PipeBuyerColors.ink;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (preset != null)
                    PipeBandPillBadge(
                      rawPipeBand: rawPipeBand,
                      showWallLossHint: true,
                    ),
                  PipeInspectedPillBadge(inspectionStatus: statusText),
                  if (preset == null &&
                      compactPipeInspectionBadgeLabel(statusText) == null)
                    const Text(
                      'TUBULAR INSPECTION & BANDING',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5,
                        color: PipeBuyerColors.ink,
                      ),
                    ),
                ],
              ),
              TextButton.icon(
                onPressed: () => showPipeBandReferenceSheet(context),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                ),
                icon: const Icon(Icons.info_outline_rounded, size: 15),
                label: const Text(
                  'Band Color Key',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          if (preset != null) ...[
            const SizedBox(height: 8),
            Text(
              preset.typicalClassLabel,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w900,
                color: accentText,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              preset.description,
              style: const TextStyle(
                fontSize: 12,
                height: 1.38,
                color: Color(0xFF1E293B),
              ),
            ),
          ],
          if (detailsText.isNotEmpty && detailsText != 'null') ...[
            const SizedBox(height: 6),
            Text(
              'Inspection / tally notes: $detailsText',
              style: const TextStyle(
                fontSize: 12,
                height: 1.38,
                color: Color(0xFF334155),
              ),
            ),
          ],
          if (preset != null) ...[
            const SizedBox(height: 7),
            const Text(
              kPipeBandIndustryDisclaimer,
              style: TextStyle(
                fontSize: 10.8,
                height: 1.32,
                fontStyle: FontStyle.italic,
                color: Color(0xFF475569),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
