import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../core/accessibility/pipe_status_feedback.dart';
import '../core/design/pipe_buyer_brand_title.dart';
import '../core/design/pipe_buyer_theme.dart';
import 'marketplace_navigation.dart';
import 'marketplace_action_menu.dart';
import 'marketplace_adaptive_layout.dart';
import 'marketplace_mobile_home.dart';
import 'pipebuyer_shop_client.dart';
import 'pipebuyer_shop_directory.dart';
import 'pipebuyer_shop_taxonomy.dart';
import 'pipebuyer_shop_vendor_apply_page.dart';
import 'pipebuyer_site_footer.dart';

const Color _kShopeeOrange = Color(0xFFEE4D2D);
const Color _kShopeeOrangeDark = Color(0xFFD73211);
const Color _kStoreCanvas = Color(0xFFF5F5F7);

class PipeBuyerShopStorePage extends StatefulWidget {
  const PipeBuyerShopStorePage({
    super.key,
    this.client,
    this.sessionOverride,
    this.initialQuery = '',
    this.initialCategoryCode = '',
    this.initialBrand = '',
    this.initialSourceCode = '',
  });

  final PipeBuyerShopClient? client;
  final Future<PipeBuyerShopRoleSession> Function()? sessionOverride;
  final String initialQuery;
  final String initialCategoryCode;
  final String initialBrand;
  final String initialSourceCode;

  @override
  State<PipeBuyerShopStorePage> createState() => _PipeBuyerShopStorePageState();
}

class _PipeBuyerShopStorePageState extends State<PipeBuyerShopStorePage>
    with WidgetsBindingObserver {
  static const List<String> _trendingKeywords = <String>[
    'Milwaukee M18',
    'Pipe Wrench',
    'Welding Helmet',
    'Grade 70 Chain',
    'H2S Monitor',
    'Transfer Pump',
    'Post Driver',
  ];

  static const List<(String label, String brand)> _featuredBrandPills =
      <(String, String)>[
    ('Milwaukee Tool Selection', 'Milwaukee'),
    ('RIDGID Pipe Tools', 'RIDGID'),
    ('Lincoln Electric', 'Lincoln Electric'),
    ('Miller Welding', 'Miller'),
    ('Fill-Rite Pumps', 'Fill-Rite'),
    ('Carhartt FR', 'Carhartt'),
  ];

  late PipeBuyerShopClient _client;
  late final TextEditingController _searchController;

  PipeBuyerShopSettings _settings = const PipeBuyerShopSettings();
  List<PipeBuyerShopProduct> _products = const [];
  Set<String> _savedIds = <String>{};

  late String _selectedCategoryCode;
  String _selectedSubcategory = '';
  Set<String> _selectedBrands = {};
  PipeBuyerShopSourceType? _selectedSource;
  String _regionCode = '';
  final _detailCountry = ValueNotifier<String>('');
  int _loadGeneration = 0;
  bool _requestingPermission = false;
  bool _needsRefresh = false;
  String _sortBy = 'featured';
  bool _savedOnly = false;
  int _visibleLimit = 60;
  bool _loadingLive = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _client = widget.client ?? PipeBuyerShopClient();
    _searchController = TextEditingController(text: widget.initialQuery);
    _selectedCategoryCode =
        PipeBuyerShopTaxonomy.categoryByCode(
              widget.initialCategoryCode,
              includeVendorCategories: true,
            ) !=
            null
        ? widget.initialCategoryCode
        : '';
    if (widget.initialBrand.trim().isNotEmpty)
      _selectedBrands.add(widget.initialBrand.trim());
    if (widget.initialSourceCode.trim().isNotEmpty) {
      _selectedSource =
          PipeBuyerShopSourceType.fromCode(widget.initialSourceCode);
    }
    _hydrateStore(requestPermission: true);
  }

  @override
  void didUpdateWidget(covariant PipeBuyerShopStorePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.client != widget.client) {
      _client = widget.client ?? PipeBuyerShopClient();
      _hydrateStore();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _detailCountry.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused && !_requestingPermission) {
      ++_loadGeneration;
      _needsRefresh = true;
      _detailCountry.value = '';
      setState(() {
        _regionCode = '';
        _products = [];
      });
    } else if (state == AppLifecycleState.resumed && _needsRefresh) {
      _needsRefresh = false;
      _hydrateStore();
    }
  }

  String get _countryLabel {
    if (_regionCode.isEmpty)
      return _loadingLive ? 'Finding your country…' : 'Location needed';
    if (_regionCode == 'PH') return 'Shopping in the Philippines';
    return 'Shopping in ${PipeBuyerShopTaxonomy.countryOptionByCode(_regionCode)?.shortLabel ?? _regionCode}';
  }

  Future<void> _hydrateStore({bool requestPermission = false}) async {
    final generation = ++_loadGeneration;
    _detailCountry.value = '';
    setState(() {
      _loadingLive = true;
      _regionCode = '';
      _products = [];
    });
    _requestingPermission = requestPermission;
    final savedFuture = _client.loadSavedProductIds();
    final catalogFuture = _client.loadStoreCatalog();
    final region = await _client.resolveShopCountry(
      requestPermission: requestPermission,
    );
    if (!mounted || generation != _loadGeneration) return;
    _requestingPermission = false;
    final saved = await savedFuture;
    final snapshot = await catalogFuture;

    if (!mounted || generation != _loadGeneration) return;
    setState(() {
      _savedIds = saved;
      _regionCode = region;
      _settings = snapshot.settings;
      _products = snapshot.products
          .where((p) => p.hasLocalOffer(region, snapshot.settings))
          .toList();
      _loadingLive = false;
    });
    _detailCountry.value = region;
  }

  Future<void> _toggleSave(PipeBuyerShopProduct product) async {
    final updated = await _client.toggleSavedProduct(product, _savedIds);
    if (!mounted) return;
    final savedNow = updated.contains(product.id);
    setState(() => _savedIds = updated);
    PipeFeedback.show(
      context,
      message: savedNow
          ? 'Saved "${product.title}" to your Saved list.'
          : 'Removed from your Saved list.',
      tone: PipeStatusTone.info,
    );
  }

  Future<void> _buyOrOpenPartner(
    PipeBuyerShopProduct product, {
    String placement = 'store_grid',
  }) async {
    final opened = await _client.openLocalProductLink(
      product: product,
      settings: _settings,
      regionCode: _regionCode,
      placement: placement,
    );
    if (!mounted) return;
    if (!opened) {
      _hydrateStore();
      PipeFeedback.show(
        context,
        message:
            'Could not open this local offer. Check your location and try again.',
        tone: PipeStatusTone.warning,
      );
    }
  }

  Future<void> _openVendorApply({String initialBrand = ''}) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => PipeBuyerShopVendorApplyPage(
          client: _client,
          initialBrand: initialBrand,
        ),
      ),
    );
  }

  Future<void> _openProductSuggestionDialog({String initialName = ''}) async {
    final submitted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => PipeBuyerProductSuggestionDialog(
        client: _client,
        initialProductName: initialName,
        initialCategoryCode: _selectedCategoryCode.isNotEmpty
            ? _selectedCategoryCode
            : 'power_hand_tools',
      ),
    );
    if (submitted == true && mounted) {
      PipeFeedback.show(
        context,
        message:
            'Thank you! Your product suggestion has been sent to our Store team.',
        tone: PipeStatusTone.success,
      );
    }
  }

  void _clearAllFilters() {
    setState(() {
      _searchController.clear();
      _selectedCategoryCode = '';
      _selectedSubcategory = '';
      _selectedBrands = {};
      _selectedSource = null;
      _savedOnly = false;
      _sortBy = 'featured';
      _visibleLimit = 60;
    });
  }

  List<PipeBuyerShopProduct> get _productsMatchingNonCountryFilters {
    final query = _searchController.text.trim().toLowerCase();
    final terms = query.isEmpty
        ? const <String>[]
        : query.split(RegExp(r'\s+'));

    return _products
        .where((item) {
          if (item.status != 'active') return false;
          if (_savedOnly && !_savedIds.contains(item.id)) return false;
          if (_selectedCategoryCode.isNotEmpty &&
              item.categoryCode != _selectedCategoryCode) {
            return false;
          }
          if (_selectedSubcategory.isNotEmpty &&
              item.subcategory.toLowerCase() !=
                  _selectedSubcategory.toLowerCase()) {
            return false;
          }
          if (_selectedSource != null && item.sourceType != _selectedSource) {
            return false;
          }
          if (_selectedBrands.isNotEmpty &&
              !_selectedBrands.any(
                (b) => b.toLowerCase() == item.brand.toLowerCase(),
              )) {
            return false;
          }
          if (terms.isNotEmpty) {
            final haystack = [
              item.title,
              item.brand,
              item.vendorName,
              item.subcategory,
              item.description,
              item.category.label,
              ...item.highlights,
              ...item.tags,
            ].join(' ').toLowerCase();
            if (!terms.every(haystack.contains)) return false;
          }
          return true;
        })
        .toList(growable: false);
  }

  bool get _hasListingDates => _products.any((p) => p.listedAt != null);

  List<PipeBuyerShopProduct> get _filteredProducts {
    final matched = _productsMatchingNonCountryFilters.toList();

    switch (_sortBy) {
      case 'newest':
        matched.sort((a, b) {
          final byDate = (b.listedAt?.millisecondsSinceEpoch ?? 0).compareTo(
            a.listedAt?.millisecondsSinceEpoch ?? 0,
          );
          return byDate != 0 ? byDate : a.id.compareTo(b.id);
        });
      case 'popular':
        matched.sort((a, b) {
          final clickCmp = b.clickCount.compareTo(a.clickCount);
          if (clickCmp != 0) return clickCmp;
          return a.priorityRank.compareTo(b.priorityRank);
        });
      case 'price_asc':
        matched.sort((a, b) {
          final pa = a.numericPrice ?? double.infinity;
          final pb = b.numericPrice ?? double.infinity;
          final cmp = pa.compareTo(pb);
          if (cmp != 0) return cmp;
          return a.title.compareTo(b.title);
        });
      case 'price_desc':
        matched.sort((a, b) {
          final pa = a.numericPrice ?? -1;
          final pb = b.numericPrice ?? -1;
          final cmp = pb.compareTo(pa);
          if (cmp != 0) return cmp;
          return a.title.compareTo(b.title);
        });
      case 'brand':
        matched.sort((a, b) {
          final brandCmp = a.brand.compareTo(b.brand);
          if (brandCmp != 0) return brandCmp;
          return a.title.compareTo(b.title);
        });
      default:
        matched.sort((a, b) {
          if (a.featured != b.featured) return a.featured ? -1 : 1;
          final rankCmp = a.priorityRank.compareTo(b.priorityRank);
          if (rankCmp != 0) return rankCmp;
          return a.title.compareTo(b.title);
        });
    }
    return matched;
  }

  List<String> get _availableBrands {
    final counts = <String, int>{};
    for (final p in _products) {
      if (_selectedCategoryCode.isNotEmpty &&
          p.categoryCode != _selectedCategoryCode) {
        continue;
      }
      if (_selectedSubcategory.isNotEmpty &&
          p.subcategory != _selectedSubcategory)
        continue;
      if (p.brand.trim().isEmpty) continue;
      counts[p.brand] = (counts[p.brand] ?? 0) + 1;
    }
    final brands = counts.keys.toList()
      ..sort((a, b) => (counts[b] ?? 0).compareTo(counts[a] ?? 0));
    return brands;
  }

  PipeBuyerShopCategory? _mobileShopCategory(String code) {
    for (final category in shopDepartments) {
      if (category.code == code) return category;
    }
    return null;
  }

  Future<void> _openMobileCategories() async {
    final result = await chooseShopDepartment(
      context,
      countryLabel: _countryLabel,
    );
    if (mounted && result != null) {
      _selectMobileCategory(result.$1, result.$2);
    }
  }

  void _selectMobileCategory(String code, [String subcategory = '']) {
    setState(() {
      _selectedCategoryCode = code;
      _selectedSubcategory = subcategory;
      _visibleLimit = 60;
    });
  }

  Widget _mobileCategoryTile(
    PipeBuyerShopCategory category,
    VoidCallback onTap,
  ) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              shopDepartmentPicture(category, width: 80, height: 56),
              const SizedBox(height: 5),
              ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: MediaQuery.textScalerOf(context).scale(14) * 2.5,
                ),
                child: Center(
                  child: Text(
                    category.shortLabel,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.25,
                      color: MarketplaceActionTile.navy,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _mobileCategoryGrid(List<Widget> tiles) => Container(
    decoration: BoxDecoration(
      color: MarketplaceActionTile.navy,
      borderRadius: BorderRadius.circular(18),
    ),
    padding: const EdgeInsets.all(8),
    child: LayoutBuilder(
      builder: (context, box) {
        final cols =
            box.maxWidth < 310 ||
                MediaQuery.textScalerOf(context).scale(14) > 19
            ? 2
            : 3;
        return Column(
          children: [
            for (var start = 0; start < tiles.length; start += cols) ...[
              if (start > 0) const SizedBox(height: 6),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var col = 0; col < cols; col++) ...[
                      if (col > 0) const SizedBox(width: 6),
                      Expanded(
                        child: start + col < tiles.length
                            ? tiles[start + col]
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        );
      },
    ),
  );

  Future<void> _openBrands() async {
    final generation = _loadGeneration;
    final next = await chooseShopBrands(
      context,
      _availableBrands,
      _selectedBrands,
    );
    if (next != null && mounted && _loadGeneration == generation) {
      setState(() {
        _selectedBrands = next;
        _visibleLimit = 60;
      });
    }
  }

  Future<void> _openMobileFilters() async {
    var category = _selectedCategoryCode;
    var subcategory = _selectedSubcategory;
    var brands = {..._selectedBrands};
    var source = _selectedSource?.code ?? '';
    var sort = _sortBy;
    var savedOnly = _savedOnly;
    final generation = _loadGeneration;
    final apply = await showModalBottomSheet<bool>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: _kStoreCanvas,
      builder: (sheet) => StatefulBuilder(
        builder: (context, update) {
          final products = _products.where(
            (p) =>
                (category.isEmpty || p.categoryCode == category) &&
                (subcategory.isEmpty || p.subcategory == subcategory),
          );
          return FractionallySizedBox(
            heightFactor: .9,
            child: Column(
              children: [
                ListTile(
                  title: const Text(
                    'Filters',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22),
                  ),
                  trailing: CloseButton(onPressed: () => Navigator.pop(sheet)),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    children: [
                      shopCountryStrip(_countryLabel),
                      const ListTile(title: Text('Sort by')),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          for (final (key, label) in const [
                            ('featured', 'Best match'),
                            ('newest', 'Newest'),
                            ('price_asc', 'Lowest price'),
                            ('price_desc', 'Highest price'),
                          ])
                            if (key != 'newest' || _hasListingDates)
                              ChoiceChip(
                                label: Text(label),
                                selected: key == sort,
                                onSelected: (_) => update(() => sort = key),
                              ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Card(
                        child: Column(
                          children: [
                            ListTile(
                              leading: const Icon(Icons.grid_view_rounded),
                              title: const Text('Category'),
                              subtitle: Text(
                                subcategory.isNotEmpty
                                    ? subcategory
                                    : _mobileShopCategory(
                                            category,
                                          )?.shortLabel ??
                                          'All Categories',
                              ),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () async {
                                final next = await chooseShopDepartment(
                                  context,
                                  countryLabel: _countryLabel,
                                );
                                if (next != null && context.mounted)
                                  update(() {
                                    category = next.$1;
                                    subcategory = next.$2;
                                    brands = {};
                                    source = '';
                                  });
                              },
                            ),
                            ListTile(
                              leading: const Icon(Icons.sell_outlined),
                              title: const Text('Brand'),
                              subtitle: Text(
                                brands.isEmpty
                                    ? 'All Brands'
                                    : brands.join(', '),
                              ),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () async {
                                final next = await chooseShopBrands(
                                  context,
                                  products
                                      .map((p) => p.brand)
                                      .where((b) => b.trim().isNotEmpty),
                                  brands,
                                );
                                if (next != null && context.mounted)
                                  update(() => brands = next);
                              },
                            ),
                            ExpansionTile(
                              leading: const Icon(Icons.storefront),
                              title: const Text('Store'),
                              subtitle: Text(
                                source.isEmpty
                                    ? 'All Stores'
                                    : PipeBuyerShopSourceType.fromCode(
                                        source,
                                      ).label,
                              ),
                              children: [
                                for (final value in [
                                  '',
                                  ...products
                                      .map((p) => p.sourceType.code)
                                      .toSet(),
                                ])
                                  ListTile(
                                    title: Text(
                                      value.isEmpty
                                          ? 'All Stores'
                                          : PipeBuyerShopSourceType.fromCode(
                                              value,
                                            ).label,
                                    ),
                                    trailing: source == value
                                        ? const Icon(Icons.check)
                                        : null,
                                    onTap: () => update(() => source = value),
                                  ),
                              ],
                            ),
                            SwitchListTile(
                              title: const Text('Saved only'),
                              value: savedOnly,
                              onChanged: (v) => update(() => savedOnly = v),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        OutlinedButton(
                          onPressed: () => update(() {
                            category = '';
                            subcategory = '';
                            brands = {};
                            source = '';
                            sort = 'featured';
                            savedOnly = false;
                          }),
                          child: const Text('Reset'),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton(
                            onPressed: () => Navigator.pop(sheet, true),
                            child: const Text('Show results'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
    if (!mounted || apply != true || generation != _loadGeneration) return;
    setState(() {
      _selectedCategoryCode = category;
      _selectedSubcategory = subcategory;
      _selectedBrands = brands;
      _selectedSource = source.isEmpty
          ? null
          : PipeBuyerShopSourceType.fromCode(source);
      _sortBy = sort;
      _savedOnly = savedOnly;
      _visibleLimit = 60;
    });
  }

  Widget _buildMobileStore(List<PipeBuyerShopProduct> results) {
    final category = _mobileShopCategory(_selectedCategoryCode);
    return Scaffold(
      backgroundColor: _kStoreCanvas,
      appBar: AppBar(
        title: PipeBuyerBrandTitle(
          title: 'Shop Tools',
          onHome: () => MarketplaceNavigation.goHome(context),
        ),
        titleTextStyle: Theme.of(context).textTheme.titleLarge?.copyWith(color: MarketplaceActionTile.navy,fontWeight: FontWeight.w800),
        iconTheme: const IconThemeData(color: MarketplaceActionTile.navy),
        actionsIconTheme: const IconThemeData(color: MarketplaceActionTile.navy),
        backgroundColor: Colors.white,
        foregroundColor: MarketplaceActionTile.navy,
        actions: [
          IconButton(
            tooltip: 'Filters',
            onPressed: _openMobileFilters,
            icon: const Icon(Icons.tune),
          ),
        ],
        leading: BackButton(
          onPressed: () {
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            } else {
              MarketplaceNavigation.goToAccount(context);
            }
          },
        ),
      ),
      bottomNavigationBar: const ShopNavigationBar(),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 18),
          children: [
            shopCountryStrip(_countryLabel),
            const SizedBox(height: 8),
            TextField(
              controller: _searchController,
              onChanged: (_) => setState(() => _visibleLimit = 60),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: 'Search tools',
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        onPressed: () => setState(() {
                          _searchController.clear();
                          _visibleLimit = 60;
                        }),
                        icon: const Icon(Icons.close),
                      ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Categories',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                ),
                TextButton.icon(
                  onPressed: _openMobileCategories,
                  icon: const Icon(Icons.apps),
                  label: Text('View all ${shopDepartments.length}'),
                ),
              ],
            ),
            if (category != null ||
                _selectedBrands.isNotEmpty ||
                _selectedSource != null ||
                _savedOnly)
              Wrap(
                spacing: 8,
                children: [
                  if (category != null)
                    InputChip(
                      label: Text(
                        _selectedSubcategory.isEmpty
                            ? category.shortLabel
                            : _selectedSubcategory,
                      ),
                      onDeleted: () => _selectMobileCategory(''),
                    ),
                  for (final brand in _selectedBrands)
                    InputChip(
                      label: Text(brand),
                      onDeleted: () =>
                          setState(() => _selectedBrands.remove(brand)),
                    ),
                  if (_selectedSource != null)
                    InputChip(
                      label: Text(_selectedSource!.label),
                      onDeleted: () => setState(() => _selectedSource = null),
                    ),
                  if (_savedOnly)
                    InputChip(
                      label: const Text('Saved only'),
                      onDeleted: () => setState(() => _savedOnly = false),
                    ),
                ],
              ),
            if (category == null && _searchController.text.trim().isEmpty) ...[
              const SizedBox(height: 8),
              _mobileCategoryGrid([
                for (final c in shopDepartments.take(6))
                  _mobileCategoryTile(c, () => _selectMobileCategory(c.code)),
              ]),
            ],
            const SizedBox(height: 8),
            MarketplaceMobileHome.tileGrid(context, [
              OutlinedButton.icon(
                icon: const Icon(Icons.sell_outlined),
                label: const Text('Brand'),
                onPressed: _openBrands,
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.sort),
                label: Text(switch (_sortBy) {
                  'newest' => 'Newest',
                  'price_asc' => 'Lowest price',
                  'price_desc' => 'Highest price',
                  _ => 'Sort by',
                }),
                onPressed: _openMobileFilters,
              ),
            ]),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text('${results.length} local products'),
            ),
            if (results.isEmpty)
              _buildEmptyResultsCard(context)
            else
              _buildProductGrid(
                context,
                results.take(_visibleLimit).toList(),
                mobile: true,
              ),
            if (results.length > _visibleLimit)
              TextButton(
                onPressed: () => setState(() => _visibleLimit += 60),
                child: const Text('See more products'),
              ),
            _buildSuggestProductBanner(context),
            _buildStoreFooter(context),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => _buildStore(
      context,
      compact: MarketplaceAdaptiveLayout.usesPhoneLayout(constraints.maxWidth),
    ),
  );

  Widget _buildStore(BuildContext context, {required bool compact}) {
    final filtered = _filteredProducts;
    final hasActiveFilters =
        _searchController.text.trim().isNotEmpty ||
        _selectedCategoryCode.isNotEmpty ||
        _selectedSubcategory.isNotEmpty ||
        _selectedBrands.isNotEmpty ||
        _selectedSource != null ||
        _savedOnly;

    if (!_settings.storeEnabled) {
      return Scaffold(
        backgroundColor: _kStoreCanvas,
        appBar: AppBar(
          backgroundColor: _kShopeeOrange,
          foregroundColor: Colors.white,
          title: const Text('Pipe Buyer Store'),
          bottom: const PipeBuyerGlobalHubBar(
            currentHub: PipeBuyerGlobalHub.shopStore,
          ),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.storefront_outlined,
                      size: 46,
                      color: PipeBuyerColors.muted,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Pipe Buyer Store is refreshing inventory',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Check back shortly for updated industrial tools, welding gear, and jobsite supplies.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: PipeBuyerColors.muted),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: () => _openProductSuggestionDialog(),
                      icon: const Icon(Icons.lightbulb_outline_rounded),
                      label: const Text('Suggest a Product'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    if (compact) {
      return _buildMobileStore(filtered);
    }

    return Scaffold(
      backgroundColor: _kStoreCanvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const PipeBuyerGlobalHubBar(
              currentHub: PipeBuyerGlobalHub.shopStore,
            ),
            _buildShopeeHeader(context),
            Expanded(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1320),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 36),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildPromoBannerSection(context),
                        const SizedBox(height: 14),
                        _buildCategoriesGridCard(context),
                        const SizedBox(height: 14),
                        _buildSortAndFilterBar(
                          context,
                          resultCount: filtered.length,
                          hasActiveFilters: hasActiveFilters,
                        ),
                        const SizedBox(height: 12),
                        if (filtered.isEmpty)
                          _buildEmptyResultsCard(context)
                        else ...[
                          _buildProductGrid(
                            context,
                            filtered
                                .take(_visibleLimit)
                                .toList(growable: false),
                          ),
                          if (filtered.length > _visibleLimit) ...[
                            const SizedBox(height: 18),
                            Center(
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  setState(() => _visibleLimit += 60);
                                },
                                style: OutlinedButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 24,
                                    vertical: 12,
                                  ),
                                ),
                                icon: const Icon(Icons.expand_more_rounded),
                                label: Text(
                                  'See More Products (${filtered.length - _visibleLimit} more)',
                                ),
                              ),
                            ),
                          ],
                        ],
                        const SizedBox(height: 22),
                        _buildSuggestProductBanner(context),
                        const SizedBox(height: 18),
                        _buildStoreFooter(context),
                        const SizedBox(height: 18),
                        const PipeBuyerSiteFooter(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShopeeHeader(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isCompact = screenWidth < 760;
    final canPop = Navigator.of(context).canPop();
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: <Color>[
            _kShopeeOrangeDark,
            _kShopeeOrange,
            Color(0xFFF9683A)
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Color(0x1F0F172A),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1320),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              14,
              isCompact ? 8 : 6,
              14,
              isCompact ? 10 : 10,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Top utility strip (Country selector + Suggest Item + Saved + Seller Center)
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _HeaderUtilityChip(
                      label: _countryLabel,
                      selected: true,
                      onTap: () => _hydrateStore(requestPermission: true),
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        InkWell(
                          key: const Key('shop_suggest_product_top_button'),
                          borderRadius: BorderRadius.circular(999),
                          onTap: () => _openProductSuggestionDialog(),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: .18),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.lightbulb_outline_rounded,
                                  size: 14,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 5),
                                Flexible(
                                  child: Text(
                                    isCompact
                                        ? 'Suggest an Item'
                                        : 'Know a helpful product not listed? Let us know!',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (_settings.vendorApplicationsOpen && !isCompact)
                          InkWell(
                            borderRadius: BorderRadius.circular(999),
                            onTap: () => _openVendorApply(),
                            child: const Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 3,
                              ),
                              child: Text(
                                'Sell on Store',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                // Main Shopee-style Brand + Wide Search Input + Wishlist Bar
                if (isCompact) ...[
                  Row(
                    children: [
                      if (canPop)
                        IconButton(
                          tooltip: 'Back',
                          visualDensity: VisualDensity.compact,
                          onPressed: () => Navigator.of(context).maybePop(),
                          icon: const Icon(
                            Icons.arrow_back_rounded,
                            color: Colors.white,
                          ),
                        ),
                      const Icon(
                        Icons.shopping_bag_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                      const SizedBox(width: 7),
                      const Expanded(
                        child: Text(
                          'Pipe Buyer Store',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                      _SavedHeartButton(
                        count: _products
                            .where((p) => _savedIds.contains(p.id))
                            .length,
                        selected: _savedOnly,
                        onTap: () => setState(() => _savedOnly = !_savedOnly),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  _buildSearchBox(),
                ] else ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      if (canPop)
                        Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: IconButton(
                            tooltip: 'Back',
                            onPressed: () => Navigator.of(context).maybePop(),
                            icon: const Icon(
                              Icons.arrow_back_rounded,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: _clearAllFilters,
                        child: const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 4,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.shopping_bag_rounded,
                                color: Colors.white,
                                size: 28,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Pipe Buyer Store',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 21,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -0.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 22),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildSearchBox(),
                            const SizedBox(height: 5),
                            SizedBox(
                              height: 18,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: _trendingKeywords.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(width: 12),
                                itemBuilder: (context, i) {
                                  final kw = _trendingKeywords[i];
                                  return InkWell(
                                    onTap: () => setState(() {
                                      _searchController.text = kw;
                                    }),
                                    child: Text(
                                      kw,
                                      style: TextStyle(
                                        color:
                                            Colors.white.withValues(alpha: .92),
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      _SavedHeartButton(
                        count: _products
                            .where((p) => _savedIds.contains(p.id))
                            .length,
                        selected: _savedOnly,
                        onTap: () => setState(() => _savedOnly = !_savedOnly),
                      ),
                    ],
                  ),
                ],
                if (_loadingLive)
                  const Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: LinearProgressIndicator(
                      minHeight: 2,
                      color: Colors.white,
                      backgroundColor: Colors.white24,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBox() {
    return Container(
      height: 42,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.only(left: 12, right: 4),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              textInputAction: TextInputAction.search,
              style: const TextStyle(
                color: PipeBuyerColors.ink,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                hintText:
                    'Search tools, pipe wrenches, welding hoods, rigging chains, PPE...',
                hintStyle: const TextStyle(
                  color: PipeBuyerColors.muted,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        tooltip: 'Clear search',
                        visualDensity: VisualDensity.compact,
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                        icon: const Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: PipeBuyerColors.muted,
                        ),
                      )
                    : null,
              ),
            ),
          ),
          SizedBox(
            height: 34,
            width: 52,
            child: FilledButton(
              onPressed: () => setState(() {}),
              style: FilledButton.styleFrom(
                backgroundColor: _kShopeeOrange,
                foregroundColor: Colors.white,
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              child: const Icon(Icons.search_rounded, size: 19),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPromoBannerSection(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 860;

        final mainBanner = Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: <Color>[
                Color(0xFF0F172A),
                Color(0xFF1E293B),
                Color(0xFF3B1D14),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: _kShopeeOrange,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text(
                  'FIELD-PROVEN JOBSITE DEALS',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Shop Pipefitting, Welding, Power Tools, Rigging & Safety Gear',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'Top-rated industrial equipment & jobsite essentials from trusted trade brands.',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: .82),
                  fontSize: 12.5,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _featuredBrandPills.where((e) => _products.any((p) => p.brand.toLowerCase() == e.$2.toLowerCase())).map((entry) {
                  final isSelected =
                      _selectedBrands.any((name) => name.toLowerCase() == entry.$2.toLowerCase());
                  return InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () => setState(() {
                      _selectedBrands = isSelected ? {} : {entry.$2};
                      _visibleLimit = 60;
                    }),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? _kShopeeOrange
                            : Colors.white.withValues(alpha: .12),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: isSelected
                              ? _kShopeeOrange
                              : Colors.white.withValues(alpha: .24),
                        ),
                      ),
                      child: Text(
                        entry.$1,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  );
                }).toList(growable: false),
              ),
            ],
          ),
        );

        final suggestCard = InkWell(
          key: const Key('shop_suggest_product_hero_card'),
          borderRadius: BorderRadius.circular(10),
          onTap: () => _openProductSuggestionDialog(),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: <Color>[Color(0xFFFFF4EE), Color(0xFFFFE5D8)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: _kShopeeOrange.withValues(alpha: .35),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: _kShopeeOrange,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.add_shopping_cart_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Know a helpful product not listed?',
                        style: TextStyle(
                          color: PipeBuyerColors.ink,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w900,
                          height: 1.2,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Let us know! Tap here to suggest tools or gear ->',
                        style: TextStyle(
                          color: _kShopeeOrangeDark,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );

        final topRatedCard = InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => setState(() {
            _sortBy = 'featured';
            _selectedCategoryCode = '';
            _selectedSubcategory = '';
          }),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: PipeBuyerColors.line),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.workspace_premium_rounded,
                    color: Color(0xFFD97706),
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Crew-Tested Top Picks',
                        style: TextStyle(
                          color: PipeBuyerColors.ink,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Verified quality & fast doorstep delivery',
                        style: TextStyle(
                          color: PipeBuyerColors.muted,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );

        if (!wide) {
          return Column(
            children: [
              mainBanner,
              const SizedBox(height: 8),
              suggestCard,
            ],
          );
        }

        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(flex: 7, child: mainBanner),
              const SizedBox(width: 10),
              Expanded(
                flex: 4,
                child: Column(
                  children: [
                    Expanded(child: topRatedCard),
                    const SizedBox(height: 8),
                    Expanded(child: suggestCard),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCategoriesGridCard(BuildContext context) {
    final countsByCat = <String, int>{};
    var totalCountryEligible = 0;
    for (final p in _products) {
      totalCountryEligible += 1;
      countsByCat[p.categoryCode] = (countsByCat[p.categoryCode] ?? 0) + 1;
    }

    final subcategories = _selectedCategoryCode.isEmpty
        ? const <String>[]
        : PipeBuyerShopTaxonomy.subcategoriesForCategory(_selectedCategoryCode);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: PipeBuyerColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'CATEGORIES',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.6,
                      color: PipeBuyerColors.muted,
                    ),
                  ),
                ),
                if (_selectedCategoryCode.isNotEmpty)
                  InkWell(
                    onTap: () => setState(() {
                      _selectedCategoryCode = '';
                      _selectedSubcategory = '';
                    }),
                    child: const Text(
                      'View All Categories',
                      style: TextStyle(
                        color: _kShopeeOrange,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const Divider(height: 1),
          LayoutBuilder(
            builder: (context, constraints) {
              final tileCount = PipeBuyerShopTaxonomy.categories.length + 1;
              final wide = constraints.maxWidth >= 920;
              final tileWidth = wide
                  ? constraints.maxWidth / tileCount
                  : (constraints.maxWidth /
                          (constraints.maxWidth >= 560 ? 5 : 3))
                      .clamp(98.0, 160.0);

              final tiles = <Widget>[
                _ShopeeCategoryTile(
                  width: tileWidth,
                  label: 'All Products',
                  count: totalCountryEligible,
                  icon: Icons.grid_view_rounded,
                  accentColor: _kShopeeOrange,
                  selected: _selectedCategoryCode.isEmpty,
                  onTap: () => setState(() {
                    _selectedCategoryCode = '';
                    _selectedSubcategory = '';
                    _visibleLimit = 60;
                  }),
                ),
                ...PipeBuyerShopTaxonomy.categories.map(
                  (cat) => _ShopeeCategoryTile(
                    width: tileWidth,
                    label: cat.shortLabel,
                    count: countsByCat[cat.code] ?? 0,
                    icon: cat.icon,
                    accentColor: cat.accentColor,
                    selected: _selectedCategoryCode == cat.code,
                    onTap: () => setState(() {
                      _selectedCategoryCode =
                          _selectedCategoryCode == cat.code ? '' : cat.code;
                      _selectedSubcategory = '';
                      _visibleLimit = 60;
                    }),
                  ),
                ),
              ];

              return Wrap(children: tiles);
            },
          ),
          if (subcategories.isNotEmpty) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: const Text(
                          'All Subcategories',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        selected: _selectedSubcategory.isEmpty,
                        selectedColor: const Color(0xFFFFEDE8),
                        visualDensity: VisualDensity.compact,
                        onSelected: (_) =>
                            setState(() => _selectedSubcategory = ''),
                      ),
                    ),
                    ...subcategories.map((sub) {
                      final active = _selectedSubcategory.toLowerCase() ==
                          sub.toLowerCase();
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(
                            sub,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight:
                                  active ? FontWeight.w800 : FontWeight.w600,
                            ),
                          ),
                          selected: active,
                          selectedColor: const Color(0xFFFFEDE8),
                          visualDensity: VisualDensity.compact,
                          onSelected: (_) => setState(
                            () => _selectedSubcategory = active ? '' : sub,
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSortAndFilterBar(
    BuildContext context, {
    required int resultCount,
    required bool hasActiveFilters,
  }) {
    final brands = _availableBrands;

    final sortTabs = <(String, String)>[
      ('featured', 'Top Picks'),
      if (_hasListingDates) ('newest', 'Newest'),
      ('popular', 'Popular'),
      ('price_asc', 'Price: Low to High'),
      ('price_desc', 'Price: High to Low'),
    ];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: PipeBuyerColors.line),
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text(
                'Sort by',
                style: TextStyle(
                  fontSize: 12.5,
                  color: PipeBuyerColors.muted,
                  fontWeight: FontWeight.w700,
                ),
              ),
              ...sortTabs.map((tab) {
                final active = _sortBy == tab.$1;
                return InkWell(
                  borderRadius: BorderRadius.circular(5),
                  onTap: () => setState(() => _sortBy = tab.$1),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: active ? _kShopeeOrange : _kStoreCanvas,
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(
                      tab.$2,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: active ? Colors.white : PipeBuyerColors.ink,
                      ),
                    ),
                  ),
                );
              }),
              if (brands.isNotEmpty)
                OutlinedButton.icon(
                  onPressed: _openBrands,
                  icon: const Icon(Icons.sell_outlined),
                  label: Text(
                    _selectedBrands.isEmpty
                        ? 'All Brands'
                        : _selectedBrands.join(', '),
                  ),
                ),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (hasActiveFilters)
                TextButton.icon(
                  onPressed: _clearAllFilters,
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.restart_alt_rounded, size: 16),
                  label: const Text('Reset'),
                ),
              Text(
                '$resultCount product${resultCount == 1 ? '' : 's'}',
                style: const TextStyle(
                  fontSize: 12,
                  color: PipeBuyerColors.muted,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyResultsCard(BuildContext context) {
    if (_loadingLive)
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: CircularProgressIndicator(),
        ),
      );
    final missing = _regionCode.isEmpty;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            Icon(
              missing ? Icons.location_searching : Icons.inventory_2_outlined,
              size: 32,
            ),
            const SizedBox(height: 8),
            Text(
              missing
                  ? 'Use your location to shop'
                  : 'No matching products in your country',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            if (missing)
              const Padding(
                padding: EdgeInsets.all(8),
                child: Text(
                  'Enable location for Pipe Buyer, then try again.',
                  textAlign: TextAlign.center,
                ),
              ),
            if (missing)
              FilledButton(
                onPressed: () => _hydrateStore(requestPermission: true),
                child: const Text('Use my location'),
              )
            else
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                children: [
                  OutlinedButton(
                    onPressed: _clearAllFilters,
                    child: const Text('Clear filters'),
                  ),
                  TextButton(
                    onPressed: () => _openProductSuggestionDialog(
                      initialName: _searchController.text.trim(),
                    ),
                    child: const Text('Suggest a Product'),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildProductGrid(
    BuildContext context,
    List<PipeBuyerShopProduct> items, {
    bool mobile = false,
  }) {
    final textScale = MediaQuery.textScalerOf(context).scale(10) / 10.0;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final int columns;
        if (mobile) {
          columns = MarketplaceMobileHome.columns(context);
        } else if (width >= 1160) {
          columns = 5;
        } else if (width >= 880) {
          columns = 4;
        } else if (width >= 600) {
          columns = 3;
        } else if (width >= 380 && textScale <= 1.15) {
          columns = 2;
        } else {
          columns = 1;
        }
        const gap = 10.0;
        final cardWidth = (width - (gap * (columns - 1))) / columns;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: items
              .map((product) {
                final isSaved = _savedIds.contains(product.id);
                return SizedBox(
                  width: cardWidth,
                  child: _ShopProductCard(
                    product: product,
                    mobile: mobile,
                    regionCode: _regionCode,
                    saved: isSaved,
                    onToggleSave: () => _toggleSave(product),
                    onOpenDetails: () =>
                        _showProductDetailsSheet(context, product),
                    onBuy: () =>
                        _buyOrOpenPartner(product, placement: 'store_grid'),
                  ),
                );
              })
              .toList(growable: false),
        );
      },
    );
  }

  Widget _buildSuggestProductBanner(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _kShopeeOrange.withValues(alpha: .30)),
      ),
      child: Wrap(
        spacing: 16,
        runSpacing: 12,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFEDE8),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.lightbulb_outline_rounded,
                  color: _kShopeeOrange,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              const Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Know a helpful product not listed? Let us know!',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w900,
                        color: PipeBuyerColors.ink,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Share tools, welding supplies, rigging gear, or shop equipment your crew relies on and we will look into adding it.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: PipeBuyerColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          FilledButton.icon(
            key: const Key('shop_suggest_product_footer_button'),
            onPressed: () => _openProductSuggestionDialog(),
            style: FilledButton.styleFrom(
              backgroundColor: _kShopeeOrange,
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.send_rounded, size: 16),
            label: const Text('Suggest a Product'),
          ),
        ],
      ),
    );
  }

  Widget _buildStoreFooter(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Wrap(
        spacing: 12,
        runSpacing: 6,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 920),
            child: Text(
              _settings.disclosureText,
              style: const TextStyle(
                fontSize: 11,
                color: PipeBuyerColors.muted,
                height: 1.35,
              ),
            ),
          ),
          Wrap(
            spacing: 8,
            children: [
              TextButton(
                onPressed: () => _showDisclosureDialog(context),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
                child: const Text(
                  'Store Info',
                  style: TextStyle(fontSize: 11.5),
                ),
              ),
              if (_settings.vendorApplicationsOpen)
                TextButton(
                  onPressed: () => _openVendorApply(),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  child: const Text(
                    'Become a Seller',
                    style: TextStyle(fontSize: 11.5),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  void _showDisclosureDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        scrollable: true,
        backgroundColor: _kStoreCanvas,
        icon: const Icon(
          Icons.storefront,
          size: 34,
          color: MarketplaceActionTile.orange,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text('About Pipe Buyer Store'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Orders open directly on Amazon or the verified retail storefront so you receive full manufacturer warranties, fast shipping, and buyer protection.',
                style: TextStyle(height: 1.45),
              ),
              const SizedBox(height: 12),
              Text(
                _settings.disclosureText,
                style: const TextStyle(
                  color: PipeBuyerColors.muted,
                  fontSize: 12.5,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                _settings.priceDisclaimerText,
                style: const TextStyle(
                  color: PipeBuyerColors.muted,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showProductDetailsSheet(
    BuildContext context,
    PipeBuyerShopProduct product,
  ) {
    if (!_products.any((p) => p.id == product.id)) return;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => ValueListenableBuilder<String>(
        valueListenable: _detailCountry,
        builder: (sheetContext, country, _) {
          if (!_products.any((p) => p.id == product.id))
            return SafeArea(
              child: ListTile(
                title: const Text(
                  'This offer is unavailable in the current location.',
                ),
                trailing: CloseButton(
                  onPressed: () => Navigator.pop(sheetContext),
                ),
              ),
            );
          return SafeArea(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.86,
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Product details',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      trailing: CloseButton(
                        onPressed: () => Navigator.pop(sheetContext),
                      ),
                    ),
                    shopCountryStrip(_countryLabel),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFEDE8),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            product.brand,
                            style: const TextStyle(
                              color: _kShopeeOrangeDark,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            product.category.shortLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: PipeBuyerColors.muted,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(sheetContext).pop(),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      height: 230,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: PipeBuyerColors.line),
                      ),
                      child: product.imageUrl.trim().isNotEmpty
                          ? CachedNetworkImage(
                              imageUrl: product.imageUrl.trim(),
                              fit: BoxFit.contain,
                              placeholder: (_, __) => Center(
                                child: shopArtwork(
                                  product.effectiveIconAsset,
                                  product.category.icon,
                                  76,
                                ),
                              ),
                              errorWidget: (_, __, ___) => Center(
                                child: shopArtwork(
                                  product.effectiveIconAsset,
                                  product.category.icon,
                                  76,
                                ),
                              ),
                            )
                          : Center(
                              child: shopArtwork(
                                product.effectiveIconAsset,
                                product.category.icon,
                                76,
                              ),
                            ),
                    ),
                    const SizedBox(height: 14),
                    if (product.priceDisplay.isNotEmpty) ...[
                      Text(
                        product.priceDisplay,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          color: _kShopeeOrange,
                        ),
                      ),
                      const SizedBox(height: 6),
                    ],
                    Text(
                      product.title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        height: 1.28,
                      ),
                    ),
                    if (product.subcategory.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        product.subcategory,
                        style: const TextStyle(
                          color: PipeBuyerColors.muted,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    if (product.description.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(
                        product.description,
                        style: const TextStyle(fontSize: 13.5, height: 1.45),
                      ),
                    ],
                    if (product.highlights.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      const Text(
                        'Product Specifications',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ...product.highlights.map(
                        (spec) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.check_circle_rounded,
                                size: 16,
                                color: PipeBuyerColors.success,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  spec,
                                  style: const TextStyle(fontSize: 13),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: _kShopeeOrange,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          _buyOrOpenPartner(product, placement: 'store_detail');
                        },
                        icon: const Icon(Icons.shopping_cart_checkout_rounded),
                        label: Text(
                          product.sourceType ==
                                      PipeBuyerShopSourceType.amazonAffiliate &&
                                  _regionCode == 'CA'
                              ? 'Buy on Amazon.ca'
                              : product.effectiveCtaLabel,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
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
    );
  }
}

class PipeBuyerProductSuggestionDialog extends StatefulWidget {
  const PipeBuyerProductSuggestionDialog({
    super.key,
    required this.client,
    this.initialProductName = '',
    this.initialCategoryCode = 'power_hand_tools',
  });

  final PipeBuyerShopClient client;
  final String initialProductName;
  final String initialCategoryCode;

  @override
  State<PipeBuyerProductSuggestionDialog> createState() =>
      _PipeBuyerProductSuggestionDialogState();
}

class _PipeBuyerProductSuggestionDialogState
    extends State<PipeBuyerProductSuggestionDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _urlController;
  late final TextEditingController _notesController;
  late final TextEditingController _submitterNameController;
  late final TextEditingController _emailController;
  late String _categoryCode;
  bool _submitting = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialProductName);
    _urlController = TextEditingController();
    _notesController = TextEditingController();
    _submitterNameController = TextEditingController(
      text: widget.client.currentUserDisplayName,
    );
    _emailController = TextEditingController(
      text: widget.client.currentUserEmail,
    );
    _categoryCode =
        PipeBuyerShopTaxonomy.categoryByCode(widget.initialCategoryCode) != null
            ? widget.initialCategoryCode
            : 'power_hand_tools';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _urlController.dispose();
    _notesController.dispose();
    _submitterNameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _errorText = null;
    });
    try {
      await widget.client.submitProductSuggestion(
        productName: _nameController.text,
        productUrl: _urlController.text,
        categoryCode: _categoryCode,
        notes: _notesController.text,
        submitterName: _submitterNameController.text,
        contactEmail: _emailController.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _errorText = err.toString().replaceFirst('Bad state: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: _kStoreCanvas,
      insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: const Row(
        children: [
          Icon(Icons.lightbulb_outline_rounded, color: _kShopeeOrange),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Suggest a Helpful Product',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Know a helpful product, tool, or piece of gear not listed yet? Let us know and our Store team will review it!',
                  style: TextStyle(
                    fontSize: 13,
                    color: PipeBuyerColors.muted,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  key: const Key('suggest_product_name_field'),
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Product / Tool Name & Brand *',
                    hintText: 'e.g., Klein Tools 935DAG Digital Angle Gauge',
                  ),
                  validator: (val) {
                    if (val == null || val.trim().length < 3) {
                      return 'Enter the product or tool name.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.grid_view_rounded),
                    title: const Text('Category'),
                    subtitle: Text(
                      PipeBuyerShopTaxonomy.categoryByCode(
                            _categoryCode,
                          )?.shortLabel ??
                          'Choose category',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () async {
                      final next = await chooseShopDepartment(
                        context,
                        categoryOnly: true,
                      );
                      if (next != null && mounted)
                        setState(() => _categoryCode = next.$1);
                    },
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('suggest_product_url_field'),
                  controller: _urlController,
                  decoration: const InputDecoration(
                    labelText: 'Product Link (Optional)',
                    hintText: 'https://www.amazon.com/... or brand website',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('suggest_product_notes_field'),
                  controller: _notesController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Why do you recommend it? (Optional)',
                    hintText: 'Helpful notes, model number, or field use...',
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _submitterNameController,
                        decoration: const InputDecoration(
                          labelText: 'Your Name (Optional)',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'Email (Optional)',
                        ),
                      ),
                    ),
                  ],
                ),
                if (_errorText != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    _errorText!,
                    style: const TextStyle(
                      color: PipeBuyerColors.danger,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton.icon(
          key: const Key('suggest_product_submit_button'),
          style: FilledButton.styleFrom(
            backgroundColor: _kShopeeOrange,
            foregroundColor: Colors.white,
          ),
          onPressed: _submitting ? null : _submit,
          icon: _submitting
              ? const SizedBox(
                  width: 15,
                  height: 15,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.send_rounded, size: 16),
          label: const Text('Send Suggestion'),
        ),
      ],
    );
  }
}

class _HeaderUtilityChip extends StatelessWidget {
  const _HeaderUtilityChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.white.withValues(alpha: .16),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? _kShopeeOrangeDark : Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _SavedHeartButton extends StatelessWidget {
  const _SavedHeartButton({
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.white.withValues(alpha: .16),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              selected ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              size: 19,
              color: selected ? _kShopeeOrange : Colors.white,
            ),
            const SizedBox(width: 5),
            Text(
              'Saved ($count)',
              style: TextStyle(
                color: selected ? _kShopeeOrangeDark : Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShopeeCategoryTile extends StatelessWidget {
  const _ShopeeCategoryTile({
    required this.width,
    required this.label,
    required this.count,
    required this.icon,
    required this.accentColor,
    required this.selected,
    required this.onTap,
  });

  final double width;
  final String label;
  final int count;
  final IconData icon;
  final Color accentColor;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        width: width,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFFFF5F2) : Colors.white,
          border: Border(
            right: const BorderSide(color: Color(0xFFF1F5F9)),
            bottom: BorderSide(
              color: selected ? _kShopeeOrange : const Color(0xFFF1F5F9),
              width: selected ? 2.5 : 1,
            ),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: selected
                    ? _kShopeeOrange.withValues(alpha: .14)
                    : accentColor.withValues(alpha: .10),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 21,
                color: selected ? _kShopeeOrange : accentColor,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              label,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                height: 1.2,
                fontWeight: selected ? FontWeight.w900 : FontWeight.w700,
                color: selected ? _kShopeeOrangeDark : PipeBuyerColors.ink,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '$count items',
              style: const TextStyle(
                fontSize: 10,
                color: PipeBuyerColors.muted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShopProductCard extends StatelessWidget {
  const _ShopProductCard({
    required this.product,
    this.mobile = false,
    required this.regionCode,
    required this.saved,
    required this.onToggleSave,
    required this.onOpenDetails,
    required this.onBuy,
  });

  final PipeBuyerShopProduct product;
  final bool mobile;
  final String regionCode;
  final bool saved;
  final VoidCallback onToggleSave;
  final VoidCallback onOpenDetails;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context) {
    final fallbackArtwork = Center(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: shopArtwork(
          product.effectiveIconAsset,
          product.category.icon,
          68,
        ),
      ),
    );

    final ctaText =
        product.sourceType == PipeBuyerShopSourceType.amazonAffiliate &&
            regionCode == 'CA'
        ? 'Amazon.ca'
        : product.effectiveCtaLabel;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(mobile ? 16 : 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(mobile ? 16 : 8),
        onTap: onOpenDetails,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(mobile ? 16 : 8),
            border: Border.all(color: const Color(0xFFE5E7EB)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Clean white Shopee/Amazon square-feel product image showcase
              SizedBox(
                height: mobile ? 126 : 176,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: product.imageUrl.trim().isNotEmpty
                            ? CachedNetworkImage(
                                imageUrl: product.imageUrl.trim(),
                                fit: BoxFit.contain,
                                placeholder: (_, __) => fallbackArtwork,
                                errorWidget: (_, __, ___) => fallbackArtwork,
                              )
                            : fallbackArtwork,
                      ),
                    ),
                    if (!mobile &&
                        (product.featured ||
                            product.badgeText.trim().isNotEmpty))
                      Positioned(
                        left: 0,
                        top: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: const BoxDecoration(
                            color: _kShopeeOrange,
                            borderRadius: BorderRadius.horizontal(
                              right: Radius.circular(4),
                            ),
                          ),
                          child: Text(
                            product.badgeText.trim().isNotEmpty
                                ? product.badgeText.trim()
                                : 'Top Pick',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                    Positioned(
                      right: 4,
                      top: 4,
                      child: Material(
                        color: Colors.white.withValues(alpha: .9),
                        shape: const CircleBorder(),
                        child: IconButton(
                          tooltip: saved ? 'Saved' : 'Save item',
                          visualDensity: VisualDensity.compact,
                          onPressed: onToggleSave,
                          icon: Icon(
                            saved
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            size: 18,
                            color: saved
                                ? _kShopeeOrange
                                : PipeBuyerColors.muted,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: Color(0xFFF1F5F9)),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 9, 10, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: PipeBuyerColors.ink,
                        height: 1.28,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${product.brand} • ${product.category.shortLabel}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: PipeBuyerColors.muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Expanded(
                          child: Text(
                            product.priceDisplay.isNotEmpty
                                ? product.priceDisplay
                                : 'View Price',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                              color: _kShopeeOrange,
                            ),
                          ),
                        ),
                        if (!mobile)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  product.sourceType ==
                                      PipeBuyerShopSourceType.amazonAffiliate
                                  ? const Color(0xFFFFFBEB)
                                  : const Color(0xFFECFDF5),
                              borderRadius: BorderRadius.circular(5),
                              border: Border.all(
                                color:
                                    product.sourceType ==
                                        PipeBuyerShopSourceType.amazonAffiliate
                                    ? const Color(0xFFFDE68A)
                                    : const Color(0xFFA7F3D0),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  product.sourceType ==
                                          PipeBuyerShopSourceType
                                              .amazonAffiliate
                                      ? Icons.shopping_bag_outlined
                                      : Icons.verified_outlined,
                                  size: 11,
                                  color:
                                      product.sourceType ==
                                          PipeBuyerShopSourceType
                                              .amazonAffiliate
                                      ? const Color(0xFFB45309)
                                      : const Color(0xFF047857),
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  product.sourceType ==
                                          PipeBuyerShopSourceType
                                              .amazonAffiliate
                                      ? 'Amazon'
                                      : 'Partner',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color:
                                        product.sourceType ==
                                            PipeBuyerShopSourceType
                                                .amazonAffiliate
                                        ? const Color(0xFFB45309)
                                        : const Color(0xFF047857),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (mobile)
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: onBuy,
                          style: FilledButton.styleFrom(
                            backgroundColor: MarketplaceActionTile.orange,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(48, 44),
                          ),
                          icon: const Icon(
                            Icons.shopping_bag_outlined,
                            size: 18,
                          ),
                          label: const Text('Buy'),
                        ),
                      )
                    else
                      SizedBox(
                        width: double.infinity,
                        height: 36,
                        child: FilledButton(
                          onPressed: onBuy,
                          style: FilledButton.styleFrom(
                            backgroundColor: _kShopeeOrange,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                          child: Text(
                            ctaText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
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
      ),
    );
  }
}
