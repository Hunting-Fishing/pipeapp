import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_app/marketplace/marketplace_account_hub.dart';
import 'package:pipe_app/marketplace/marketplace_action_menu.dart';

void main() {
  testWidgets('phone account navigation exposes Settings and all sections', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const sections = [
      Tab(icon: Icon(Icons.dashboard_outlined), text: 'Overview'),
      Tab(icon: Icon(Icons.badge_outlined), text: 'Profile'),
      Tab(
        icon: Icon(Icons.verified_user_outlined),
        text: 'Verification & Security',
      ),
      Tab(icon: Icon(Icons.inventory_2_outlined), text: 'Listings'),
      Tab(icon: Icon(Icons.forum_outlined), text: 'Messages'),
      Tab(icon: Icon(Icons.notifications_outlined), text: 'Notifications'),
      Tab(icon: Icon(Icons.settings_outlined), text: 'Settings'),
      Tab(icon: Icon(Icons.admin_panel_settings), text: 'Admin portal'),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: DefaultTabController(
          length: sections.length,
          child: Builder(
            builder: (context) {
              final controller = DefaultTabController.of(context);
              return MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: const TextScaler.linear(1.4)),
                child: Scaffold(
                  body: Column(
                    children: [
                      MarketplaceAccountSectionBar(
                        controller: controller,
                        sections: sections,
                        settingsIndex: 6,
                        onSelected: controller.animateTo,
                      ),
                      Expanded(
                        child: TabBarView(
                          controller: controller,
                          children: [
                            for (final section in sections)
                              Center(child: Text('${section.text} content')),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );

    final settings = find.widgetWithText(OutlinedButton, 'Settings');
    expect(tester.getSize(settings).height, greaterThanOrEqualTo(48));
    await tester.tap(settings);
    await tester.pumpAndSettle();
    expect(find.text('Settings content'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Account sections'));
    await tester.pumpAndSettle();
    final selected = find.descendant(
      of: find.byType(BottomSheet),
      matching: find.text('Settings'),
    );
    final sectionList = find.descendant(
      of: find.byType(BottomSheet),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(selected, 100, scrollable: sectionList);
    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byIcon(Icons.check_circle_rounded),
      ),
      findsOneWidget,
    );
    final profile = find.descendant(
      of: find.byType(BottomSheet),
      matching: find.text('Profile'),
    );
    await tester.scrollUntilVisible(profile, -100, scrollable: sectionList);
    await tester.tap(profile);
    await tester.pumpAndSettle();
    expect(find.text('Profile content'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
