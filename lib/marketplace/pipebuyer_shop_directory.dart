import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'marketplace_action_menu.dart';
import 'marketplace_navigation.dart';
import 'pipebuyer_shop_taxonomy.dart';

const shopDepartments = [
  ...PipeBuyerShopTaxonomy.categories,
  ...PipeBuyerShopTaxonomy.vendorApplicationExtraCategories,
];

String shopDepartmentGroup(String code) => switch (code) {
      'pipe_welding_fab' ||
      'power_hand_tools' ||
      'measuring_inspection' =>
        'Tools & workshop',
      'rigging_hauling_cargo' ||
      'ppe_fr_safety' ||
      'lighting_power_jobsite' =>
        'Jobsite & safety',
      _ => 'Fleet & field',
    };

Widget shopArtwork(String asset, IconData icon, double size) {
  if (asset.endsWith('.svg')) {
    return SvgPicture.asset(
      asset,
      height: size,
      width: size,
      fit: BoxFit.contain,
    );
  }
  return Icon(icon, size: size, color: MarketplaceActionTile.orange);
}

Widget shopDepartmentPicture(
  PipeBuyerShopCategory category, {
  required double width,
  required double height,
}) =>
    Image.asset(
      'assets/images/shop_departments/${category.code}.webp',
      width: width,
      height: height,
      fit: BoxFit.contain,
      excludeFromSemantics: true,
    );

Widget shopCountryStrip(String label) => Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
      decoration: BoxDecoration(
        color: MarketplaceActionTile.navy,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(Icons.my_location, color: Colors.white, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const Icon(Icons.lock_outline, color: Colors.white70, size: 16),
        ],
      ),
    );

Future<(String, String)?> chooseShopDepartment(
  BuildContext context, {
  String countryLabel = '',
  bool categoryOnly = false,
}) {
  var query = '';
  PipeBuyerShopCategory? selected;
  final available =
      categoryOnly ? PipeBuyerShopTaxonomy.categories : shopDepartments;
  return showModalBottomSheet<(String, String)>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: const Color(0xfff4f5f7),
    builder: (sheet) => StatefulBuilder(
      builder: (context, update) {
        final category = selected;
        final matches = available
            .where(
              (c) => [
                c.label,
                c.shortLabel,
                ...c.subcategories,
              ].join(' ').toLowerCase().contains(query),
            )
            .toList();
        final groups = <String, List<PipeBuyerShopCategory>>{};
        for (final c in matches) {
          groups.putIfAbsent(shopDepartmentGroup(c.code), () => []).add(c);
        }
        return FractionallySizedBox(
          heightFactor: .9,
          child: Column(
            children: [
              ListTile(
                leading: category == null
                    ? null
                    : BackButton(
                        onPressed: () => update(() => selected = null),
                      ),
                title: Text(
                  category?.shortLabel ?? 'All Categories',
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                trailing: CloseButton(onPressed: () => Navigator.pop(sheet)),
              ),
              if (countryLabel.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: shopCountryStrip(countryLabel),
                ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(14),
                  children: [
                    if (category == null) ...[
                      TextField(
                        onChanged: (v) =>
                            update(() => query = v.trim().toLowerCase()),
                        decoration: const InputDecoration(
                          hintText: 'Find a category',
                          prefixIcon: Icon(Icons.search),
                        ),
                      ),
                      if (query.isEmpty && !categoryOnly)
                        ListTile(
                          title: const Text('All Products'),
                          trailing: const Icon(Icons.apps),
                          onTap: () => Navigator.pop(sheet, ('', '')),
                        ),
                      for (final group in groups.entries) ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(6, 16, 4, 6),
                          child: Text(
                            group.key,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        Card(
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            children: [
                              for (final c in group.value)
                                ListTile(
                                  leading: shopDepartmentPicture(
                                    c,
                                    width: 52,
                                    height: 40,
                                  ),
                                  title: Text(c.shortLabel),
                                  trailing: const Icon(Icons.chevron_right),
                                  onTap: () {
                                    if (categoryOnly) {
                                      Navigator.pop(sheet, (c.code, ''));
                                    } else {
                                      update(() => selected = c);
                                    }
                                  },
                                ),
                            ],
                          ),
                        ),
                      ],
                      if (matches.isEmpty)
                        const ListTile(title: Text('No categories found')),
                    ] else
                      Card(
                        child: Column(
                          children: [
                            ListTile(
                              title: Text('All ${category.shortLabel}'),
                              leading: const Icon(Icons.apps),
                              onTap: () =>
                                  Navigator.pop(sheet, (category.code, '')),
                            ),
                            for (final sub in category.subcategories)
                              ListTile(
                                title: Text(sub),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: () =>
                                    Navigator.pop(sheet, (category.code, sub)),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}

Future<Set<String>?> chooseShopBrands(
  BuildContext context,
  Iterable<String> options,
  Set<String> current,
) {
  var query = '';
  final selected = {...current};
  final names = options.toSet().toList()
    ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  return showModalBottomSheet<Set<String>>(
    context: context,
    useSafeArea: true,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheet) => StatefulBuilder(
      builder: (context, update) {
        final visible = names.where(
          (name) => name.toLowerCase().contains(query),
        );
        final groups = <String, List<String>>{};
        for (final name in visible) {
          final family = name.split(' ').first;
          groups.putIfAbsent(family, () => []).add(name);
        }
        Widget row(String name) => CheckboxListTile(
              title: Text(name.isEmpty ? 'All Brands' : name),
              value: name.isEmpty ? selected.isEmpty : selected.contains(name),
              onChanged: (checked) => update(() {
                if (name.isEmpty) {
                  selected.clear();
                } else if (checked == true) {
                  selected.add(name);
                } else {
                  selected.remove(name);
                }
              }),
            );
        return FractionallySizedBox(
          heightFactor: .84,
          child: Column(
            children: [
              ListTile(
                title: const Text(
                  'Brands',
                  style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
                ),
                trailing: CloseButton(onPressed: () => Navigator.pop(sheet)),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: TextField(
                  onChanged: (v) =>
                      update(() => query = v.trim().toLowerCase()),
                  decoration: const InputDecoration(
                    hintText: 'Search brands or product lines',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(12),
                  children: [
                    if (query.isEmpty) row(''),
                    for (final entry in groups.entries)
                      if (entry.value.length == 1)
                        row(entry.value.single)
                      else
                        ExpansionTile(
                          key: ValueKey('${entry.key}:$query'),
                          title: Text(entry.key),
                          initiallyExpanded: query.isNotEmpty ||
                              entry.value.any(selected.contains),
                          children: entry.value.map(row).toList(),
                        ),
                    if (groups.isEmpty)
                      const ListTile(title: Text('No matching brands')),
                  ],
                ),
              ),
              SafeArea(
                  top: false,
                  child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                              onPressed: () => Navigator.pop(sheet, selected),
                              child: const Text('Apply brands'))))),
            ],
          ),
        );
      },
    ),
  );
}

class ShopNavigationBar extends StatelessWidget {
  const ShopNavigationBar({super.key});

  @override
  Widget build(BuildContext context) => NavigationBar(
        selectedIndex: 4,
        onDestinationSelected: (index) {
          MarketplaceNavigation.goToDestination(
            context,
            const [0, 1, 2, 4, 5][index],
          );
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.search), label: 'Browse'),
          NavigationDestination(
            icon: Icon(Icons.add_box_outlined),
            label: 'Sell',
          ),
          NavigationDestination(
            icon: Icon(Icons.forum_outlined),
            label: 'Messages',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            label: 'Account',
          ),
        ],
      );
}
