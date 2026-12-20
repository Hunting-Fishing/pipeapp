import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';

import 'marketplace_action_menu.dart';
import 'marketplace_navigation.dart';

const _navy = Color(0xff10283e);
const _orange = Color(0xffc74a00);
const _ink = Color(0xff102033);

class MarketplaceMobileHome extends StatelessWidget {
  const MarketplaceMobileHome({
    super.key,
    required this.marketplaceEnabled,
    required this.dispatchEnabled,
    required this.onBrowse,
    required this.onList,
    required this.onDispatch,
    required this.onCategory,
  });

  static const featuredCategories = [
    'Pipe, Tubing & Materials',
    'Heavy Equipment',
    'Oil & Gas Equipment',
  ];

  final bool marketplaceEnabled;
  final bool dispatchEnabled;
  final VoidCallback onBrowse;
  final VoidCallback onList;
  final VoidCallback onDispatch;
  final ValueChanged<String> onCategory;

  static int columns(BuildContext context) {
    final media = MediaQuery.sizeOf(context);
    return MediaQuery.textScalerOf(context).scale(16) > 23 || media.width < 320
        ? 1
        : 2;
  }

  static Widget tileGrid(BuildContext context, List<Widget> tiles) =>
      AlignedGridView.count(
        crossAxisCount: columns(context),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        padding: EdgeInsets.zero,
        physics: const NeverScrollableScrollPhysics(),
        shrinkWrap: true,
        itemCount: tiles.length,
        itemBuilder: (_, index) => tiles[index],
      );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius:
              const BorderRadius.vertical(bottom: Radius.circular(16)),
          child: ColoredBox(
            color: _navy,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const DecoratedBox(
                  decoration: BoxDecoration(
                    image: DecorationImage(
                      image: AssetImage('assets/images/mobile_home_truck.webp'),
                      fit: BoxFit.cover,
                      colorFilter: ColorFilter.mode(
                        Color(0x5007121e),
                        BlendMode.darken,
                      ),
                    ),
                  ),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(20, 16, 20, 22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('PIPE BUYER WORKSPACE',
                            style: TextStyle(
                              color: Color(0xffffa45e),
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.8,
                              fontSize: 13,
                            )),
                        SizedBox(height: 4),
                        Text('Welcome back,\nPipe Buyer.',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 27,
                              height: 1.05,
                            )),
                      ],
                    ),
                  ),
                ),
                if (marketplaceEnabled)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 0, 10, 9),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          textInputAction: TextInputAction.search,
                          onSubmitted: (query) =>
                              MarketplaceNavigation.goToBrowseWithSearch(
                                  context, query.trim()),
                          style: const TextStyle(color: _ink),
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: Colors.white,
                            hintText: 'Search pipe and equipment',
                            hintStyle: const TextStyle(
                                fontSize: 14, color: Color(0xff4a5565)),
                            prefixIcon:
                                const Icon(Icons.search, color: _orange),
                            border: OutlineInputBorder(
                              borderSide: BorderSide.none,
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        tileGrid(context, [
                          _primary('Browse Inventory',
                              Icons.inventory_2_outlined, onBrowse,
                              featured: true),
                          _primary('Sell an Item', Icons.sell_outlined, onList),
                        ]),
                        const SizedBox(height: 10),
                        _pipeCard(context),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            children: [
              if (marketplaceEnabled) ...[
                tileGrid(context, [
                  _category(1, 'excavator'),
                  _category(2, 'generator'),
                ]),
                const SizedBox(height: 10),
              ],
              tileGrid(context, [
                _hubTile(
                  label: 'Services Directory',
                  artwork: 'pipe_buyer_action_service_search.webp',
                  icon: Icons.groups_outlined,
                  onTap: () => MarketplaceNavigation.openSearchServices(context),
                ),
                _hubTile(
                  label: 'Shop Tools & Gear',
                  artwork: 'pipe_buyer_action_shop.webp',
                  icon: Icons.shopping_bag_outlined,
                  onTap: () => MarketplaceNavigation.openShopStore(context),
                ),
                _hubTile(
                  label: 'Insurance',
                  artwork: 'pipe_buyer_action_insurance.webp',
                  icon: Icons.shield_outlined,
                  onTap: () => MarketplaceNavigation.openInsuranceHub(context),
                ),
                if (dispatchEnabled)
                  _hubTile(
                    label: 'Dispatch',
                    artwork: 'pipe_buyer_action_dispatch.webp',
                    icon: Icons.local_shipping_outlined,
                    onTap: onDispatch,
                  ),
                _hubTile(
                  label: 'Partner With Us',
                  artwork: 'pipe_buyer_action_partnerships.webp',
                  icon: Icons.handshake_outlined,
                  onTap: () => MarketplaceNavigation.openPartnerWithUs(context),
                ),
              ]),
            ],
          ),
        ),
      ],
    );
  }

  Widget _hubTile({
    required String label,
    required String artwork,
    required IconData icon,
    required VoidCallback onTap,
  }) =>
      MarketplaceActionTile(
        compact: true,
        action: MarketplaceMenuAction(
          label: label,
          asset: artwork,
          icon: icon,
          selected: false,
          onTap: onTap,
        ),
      );

  Widget _category(int index, String artwork) {
    final label = featuredCategories[index];
    return MobileHomeTile(
      label: label,
      leading: Image.asset('assets/images/mobile_home_$artwork.webp',
          width: 66,
          height: 52,
          fit: BoxFit.contain,
          excludeFromSemantics: true),
      onTap: () => onCategory(label),
    );
  }

  Widget _primary(String label, IconData icon, VoidCallback onTap,
      {bool featured = false}) {
    final foreground = featured ? Colors.white : _ink;
    return _HomeCard(
      background: featured ? _orange : Colors.white,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 32, color: featured ? Colors.white : _orange),
            const SizedBox(height: 5),
            Row(children: [
              Expanded(
                child: Text(label,
                    style: TextStyle(
                        color: foreground,
                        fontWeight: FontWeight.w900,
                        fontSize: 21,
                        height: 1.06)),
              ),
              const SizedBox(width: 4),
              Icon(Icons.arrow_forward,
                  color: featured ? Colors.white : _orange, size: 20),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _pipeCard(BuildContext context) {
    final label = featuredCategories.first;
    return _HomeCard(
      background: _navy,
      borderColor: const Color(0xffd8e6f2),
      onTap: () => onCategory(label),
      child: Stack(
        children: [
          if (columns(context) == 2)
            Positioned.fill(
              left: MediaQuery.sizeOf(context).width * 0.48,
              child: Image.asset('assets/images/mobile_home_pipes.webp',
                  fit: BoxFit.cover, excludeFromSemantics: true),
            ),
          Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: columns(context) == 2 ? 0.58 : 1,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label,
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 21,
                            height: 1.1)),
                    const SizedBox(height: 9),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          vertical: 7, horizontal: 12),
                      decoration: BoxDecoration(
                          color: _orange,
                          borderRadius: BorderRadius.circular(16)),
                      child: const Text('Browse Now →',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class MobileHomeTile extends StatelessWidget {
  const MobileHomeTile({
    super.key,
    required this.label,
    required this.leading,
    required this.onTap,
  });

  final String label;
  final Widget leading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => _HomeCard(
        background: Colors.white,
        borderColor: const Color(0xffd5dbe3),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(children: [
              leading,
              const SizedBox(width: 7),
              Expanded(
                child: Text(label,
                    style: const TextStyle(
                        color: _ink,
                        fontWeight: FontWeight.w800,
                        fontSize: 14)),
              ),
            ]),
          ),
        ),
      );
}

class _HomeCard extends StatelessWidget {
  const _HomeCard({
    required this.background,
    required this.onTap,
    required this.child,
    this.borderColor = Colors.transparent,
  });

  final Color background;
  final Color borderColor;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => Material(
        color: background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: borderColor),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: child),
      );
}
