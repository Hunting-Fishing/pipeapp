import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_app/marketplace/marketplace_browse_filters.dart';

void main() {
  test('price ranges use a deterministic price order', () {
    const filters = MarketplaceBrowseFilters(
      minimumPrice: 1000,
      maximumPrice: 5000,
    );

    expect(filters.validationMessage, isNull);
    expect(filters.hasPriceRange, isTrue);
    expect(filters.effectiveSort, MarketplaceBrowseSort.priceLowToHigh);
  });

  test('invalid price ranges are rejected before querying', () {
    const reversed = MarketplaceBrowseFilters(
      minimumPrice: 5000,
      maximumPrice: 1000,
    );
    const negative = MarketplaceBrowseFilters(minimumPrice: -1);

    expect(reversed.validationMessage,
        'Minimum price cannot be greater than maximum price.');
    expect(negative.validationMessage, 'Minimum price cannot be negative.');
  });

  test('active filter count and clear operations stay consistent', () {
    const filters = MarketplaceBrowseFilters(
      transactionType: 'For Sale',
      condition: 'Good',
      pipeBand: 'Yellow band',
      inspectedOnly: true,
      minimumPrice: 100,
      sort: MarketplaceBrowseSort.priceHighToLow,
    );

    expect(filters.activeCount, 6);
    final cleared = filters.copyWith(
      clearTransactionType: true,
      clearCondition: true,
      clearPipeBand: true,
      inspectedOnly: false,
      clearMinimumPrice: true,
      sort: MarketplaceBrowseSort.newest,
    );
    expect(cleared.activeCount, 0);
  });

  test('each Browse category has a dedicated filter profile without mixed 26-condition bloat',
      () {
    const categories = <String>[
      'Pipe & Tubing',
      'Materials & Others',
      'Heavy Equipment',
      'Oil & Gas Equipment',
      'Farm & Ranch Products',
      'Tanks & Containers',
      'Transport & Hauling',
      'Portable Buildings',
      'Site Support',
      'Oilfield & Drilling',
      'Site & Property',
    ];
    for (final cat in categories) {
      final profile = marketplaceFilterProfileFor(cat);
      expect(profile.category, cat);
      expect(profile.productTypes, isNotEmpty);
      expect(profile.conditionTiers.length, inInclusiveRange(4, 5));
    }
    expect(marketplaceFilterProfileFor('Pipe & Tubing').supportsPipeSpecs, isTrue);
    expect(
      marketplaceFilterProfileFor('Materials & Others').supportsPipeSpecs,
      isFalse,
    );
    expect(
      marketplaceFilterProfileFor('Site & Property').supportsPropertySpecs,
      isTrue,
    );
  });

  test('sanitizeForCategory drops pipe-only filters when switching to Heavy Equipment',
      () {
    const pipeFilters = MarketplaceBrowseFilters(
      productType: 'Tubing',
      pipeBand: 'Yellow band',
      pipeSize: '2-7/8 in',
      pipeGrade: 'L-80',
      inspectedOnly: true,
      minimumPrice: 500,
    );

    final sanitized = pipeFilters.sanitizeForCategory('Heavy Equipment');
    expect(sanitized.productType, isNull);
    expect(sanitized.pipeBand, isNull);
    expect(sanitized.pipeSize, isNull);
    expect(sanitized.pipeGrade, isNull);
    expect(sanitized.inspectedOnly, isTrue);
    expect(sanitized.minimumPrice, 500);
  });
}
