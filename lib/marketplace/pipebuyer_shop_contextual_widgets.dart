import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../core/accessibility/pipe_status_feedback.dart';
import '../core/design/pipe_buyer_theme.dart';
import 'marketplace_mobile_home.dart';
import 'marketplace_navigation.dart';
import 'pipebuyer_shop_client.dart';
import 'pipebuyer_shop_store_page.dart';
import 'pipebuyer_shop_taxonomy.dart';

const Color _kShopeeAccent = Color(0xFFEE4D2D);

class PipeBuyerHomeShopShowcase extends StatefulWidget {
  const PipeBuyerHomeShopShowcase({
    super.key,
    this.client,
    this.wrapCategories = false,
  });

  final PipeBuyerShopClient? client;
  final bool wrapCategories;

  @override
  State<PipeBuyerHomeShopShowcase> createState() =>
      _PipeBuyerHomeShopShowcaseState();
}

class _PipeBuyerHomeShopShowcaseState extends State<PipeBuyerHomeShopShowcase>
    with WidgetsBindingObserver {
  late final PipeBuyerShopClient _client;
  PipeBuyerShopSettings _settings = const PipeBuyerShopSettings();
  List<PipeBuyerShopProduct> _products = const <PipeBuyerShopProduct>[];
  String _regionCode = '';
  int _generation = 0;

  List<Widget> _categoryChips(BuildContext context) => [
        for (final cat in PipeBuyerShopTaxonomy.categories)
          ActionChip(
            avatar: Icon(cat.icon, size: 15, color: cat.accentColor),
            label: Text(cat.shortLabel,
                style: const TextStyle(
                    fontSize: 11.5, fontWeight: FontWeight.w700)),
            onPressed: () => MarketplaceNavigation.openShopStore(
              context,
              initialCategoryCode: cat.code,
            ),
          ),
      ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _client = widget.client ?? PipeBuyerShopClient();
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      ++_generation;
      setState(() {
        _products = [];
        _regionCode = '';
      });
    } else if (state == AppLifecycleState.resumed) {
      _load();
    }
  }

  Future<void> _load() async {
    final generation = ++_generation;
    final region = await _client.resolveShopCountry();
    final snap = await _client.loadStoreCatalog();
    if (!mounted || generation != _generation) return;
    setState(() {
      _regionCode = region;
      _settings = snap.settings;
      _products = snap.products
          .where((p) => p.hasLocalOffer(region, snap.settings))
          .toList();
    });
  }

  Future<void> _openSuggestDialog() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => PipeBuyerProductSuggestionDialog(client: _client),
    );
    if (ok == true && mounted) {
      PipeFeedback.show(
        context,
        message: 'Thanks! Your product suggestion has been sent to our Store.',
        tone: PipeStatusTone.success,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_settings.storeEnabled) return const SizedBox.shrink();
    final featured = _products
        .where((p) => p.status == 'active')
        .take(4)
        .toList(growable: false);
    if (featured.isEmpty)
      return ListTile(
        leading: const Icon(Icons.handyman_outlined),
        title: const Text('Shop Tools'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => MarketplaceNavigation.openShopStore(context),
      );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: PipeBuyerColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFEDE8),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text(
                      'PIPE BUYER STORE',
                      style: TextStyle(
                        color: _kShopeeAccent,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.9,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Shop Tools, Welding, Rigging & Jobsite Gear',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  OutlinedButton.icon(
                    onPressed: _openSuggestDialog,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(60, 38),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    icon: const Icon(Icons.lightbulb_outline_rounded, size: 16),
                    label: const Text(
                      'Suggest an Item',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: () =>
                        MarketplaceNavigation.openShopStore(context),
                    style: FilledButton.styleFrom(
                      backgroundColor: _kShopeeAccent,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(60, 38),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    icon: const Icon(Icons.shopping_bag_outlined, size: 16),
                    label: const Text(
                      'Visit Store',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (widget.wrapCategories)
            MarketplaceMobileHome.tileGrid(context, [
              for (final category in PipeBuyerShopTaxonomy.categories)
                MobileHomeTile(
                    label: category.shortLabel,
                    leading: Icon(category.icon, color: category.accentColor),
                    onTap: () => MarketplaceNavigation.openShopStore(context,
                        initialCategoryCode: category.code)),
            ])
          else
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: _categoryChips(context)
                    .map((chip) => Padding(
                        padding: const EdgeInsets.only(right: 8), child: chip))
                    .toList(),
              ),
            ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final cols = widget.wrapCategories
                  ? MarketplaceMobileHome.columns(context)
                  : constraints.maxWidth >= 980
                      ? 4
                      : constraints.maxWidth >= 340
                          ? 2
                          : 1;
              const gap = 10.0;
              final itemWidth =
                  (constraints.maxWidth - (gap * (cols - 1))) / cols;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: featured
                    .map((item) {
                      return SizedBox(
                        width: itemWidth,
                        child: _CompactStorefrontTile(
                          mobileGrid: widget.wrapCategories,
                          product: item,
                          onTap: () => _client.openLocalProductLink(
                            product: item,
                            settings: _settings,
                            regionCode: _regionCode,
                            placement: 'home_showcase',
                          ),
                        ),
                      );
                    })
                    .toList(growable: false),
              );
            },
          ),
        ],
      ),
    );
  }
}

class PipeBuyerContextualShopCard extends StatefulWidget {
  const PipeBuyerContextualShopCard({
    super.key,
    required this.marketplaceCategory,
    this.client,
  });

  final String marketplaceCategory;
  final PipeBuyerShopClient? client;

  @override
  State<PipeBuyerContextualShopCard> createState() =>
      _PipeBuyerContextualShopCardState();
}

class _PipeBuyerContextualShopCardState
    extends State<PipeBuyerContextualShopCard>
    with WidgetsBindingObserver {
  late final PipeBuyerShopClient _client;
  PipeBuyerShopSettings _settings = const PipeBuyerShopSettings();
  List<PipeBuyerShopProduct> _catalog = const <PipeBuyerShopProduct>[];
  String _regionCode = '';
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _client = widget.client ?? PipeBuyerShopClient();
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      ++_generation;
      setState(() {
        _catalog = [];
        _regionCode = '';
      });
    } else if (state == AppLifecycleState.resumed) {
      _load();
    }
  }

  Future<void> _load() async {
    final generation = ++_generation;
    final region = await _client.resolveShopCountry();
    final snap = await _client.loadStoreCatalog();
    if (!mounted || generation != _generation) return;
    setState(() {
      _regionCode = region;
      _settings = snap.settings;
      _catalog = snap.products
          .where((p) => p.hasLocalOffer(region, snap.settings))
          .toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_settings.storeEnabled) return const SizedBox.shrink();
    final shopCat = PipeBuyerShopTaxonomy.categoryForMarketplaceCategory(
      widget.marketplaceCategory,
    );
    final items = PipeBuyerShopTaxonomy.contextualProductsForMarketplace(
      widget.marketplaceCategory,
      catalog: _catalog,
      limit: 2,
    );
    if (items.isEmpty) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: PipeBuyerColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.shopping_bag_outlined,
                size: 18,
                color: _kShopeeAccent,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  'Recommended ${shopCat.shortLabel} Gear',
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 13.5,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => MarketplaceNavigation.openShopStore(
                  context,
                  initialCategoryCode: shopCat.code,
                ),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
                child: const Text(
                  'View Store',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: _kShopeeAccent,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ...items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: InkWell(
                borderRadius: BorderRadius.circular(9),
                onTap: () => _client.openLocalProductLink(
                  product: item,
                  settings: _settings,
                  regionCode: _regionCode,
                  placement: 'listing_contextual',
                ),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFAFAFC),
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: PipeBuyerColors.line),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(7),
                          border: Border.all(color: const Color(0xFFF1F5F9)),
                        ),
                        child: item.imageUrl.trim().isNotEmpty
                            ? CachedNetworkImage(
                                imageUrl: item.imageUrl.trim(),
                                fit: BoxFit.contain,
                                placeholder: (_, __) => SvgPicture.asset(
                                  item.effectiveIconAsset,
                                  fit: BoxFit.contain,
                                ),
                                errorWidget: (_, __, ___) => SvgPicture.asset(
                                  item.effectiveIconAsset,
                                  fit: BoxFit.contain,
                                ),
                              )
                            : SvgPicture.asset(
                                item.effectiveIconAsset,
                                fit: BoxFit.contain,
                                placeholderBuilder: (_) => Icon(
                                  item.category.icon,
                                  size: 20,
                                  color: _kShopeeAccent,
                                ),
                              ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              item.priceDisplay.isNotEmpty
                                  ? '${item.priceDisplay} • ${item.brand}'
                                  : item.brand,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: _kShopeeAccent,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: PipeBuyerColors.slate,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CompactStorefrontTile extends StatelessWidget {
  const _CompactStorefrontTile({
    required this.product,
    required this.mobileGrid,
    required this.onTap,
  });

  final bool mobileGrid;
  final PipeBuyerShopProduct product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fallback = SvgPicture.asset(
      product.effectiveIconAsset,
      height: 54,
      fit: BoxFit.contain,
      placeholderBuilder: (_) => Icon(
        product.category.icon,
        size: 28,
        color: product.category.accentColor,
      ),
    );

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFE5E7EB)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                height: mobileGrid ? 88 : 128,
                padding: const EdgeInsets.all(10),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(9)),
                ),
                child: product.imageUrl.trim().isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: product.imageUrl.trim(),
                        fit: BoxFit.contain,
                        placeholder: (_, __) => Center(child: fallback),
                        errorWidget: (_, __, ___) => Center(child: fallback),
                      )
                    : Center(child: fallback),
              ),
              const Divider(height: 1, color: Color(0xFFF1F5F9)),
              Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.title,
                      maxLines: mobileGrid ? null : 2,
                      overflow: mobileGrid
                          ? TextOverflow.visible
                          : TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 6),
                    if (mobileGrid)
                      Text(
                          product.priceDisplay.isNotEmpty
                              ? product.priceDisplay
                              : product.brand,
                          style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              color: _kShopeeAccent))
                    else
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              product.priceDisplay.isNotEmpty
                                  ? product.priceDisplay
                                  : product.brand,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                                color: _kShopeeAccent,
                              ),
                            ),
                          ),
                          const Text(
                            'Shop ->',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: PipeBuyerColors.slate,
                            ),
                          ),
                        ],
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
