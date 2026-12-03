import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_app/core/design/pipe_buyer_theme.dart';
import 'package:pipe_app/marketplace/marketplace_home_hero_assets.dart';
import 'package:pipe_app/marketplace/marketplace_home_welcome.dart';

Future<void> _pumpAndCaptureHero(
  WidgetTester tester, {
  required Size surfaceSize,
  required String expectedBackground,
  required String outputName,
}) async {
  await tester.binding.setSurfaceSize(surfaceSize);
  addTearDown(() => tester.binding.setSurfaceSize(null));

  final boundaryKey = GlobalKey();

  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: RepaintBoundary(
          key: boundaryKey,
          child: SingleChildScrollView(
            child: SizedBox(
              width: surfaceSize.width,
              child: const MarketplaceHomeDiscoveryHero(
                name: 'Staging Demo Business',
                accountType: 'business',
              ),
            ),
          ),
        ),
      ),
    ),
  );

  // Image decoding and RepaintBoundary.toImage use real asynchronous work.
  // Keep those operations outside the widget-test fake clock so visual
  // evidence generation cannot stall the entire Flutter test suite.
  await tester.runAsync(() async {
    await precacheImage(
      AssetImage(expectedBackground),
      boundaryKey.currentContext!,
    );
  });
  await tester.pump();

  expect(tester.takeException(), isNull);
  expect(find.text('PIPE BUYER WORKSPACE'), findsOneWidget);
  expect(
    find.text(
      'Welcome back, Staging Demo Business. Keep your next deal moving.',
    ),
    findsOneWidget,
  );
  expect(find.text('Business account'), findsNothing);
  expect(find.text('30-day listing lifecycle'), findsNothing);
  expect(find.text('Pipe & tubing'), findsNothing);
  expect(find.text('Browse inventory'), findsOneWidget);
  expect(find.text('Sell something'), findsOneWidget);
  expect(find.text('Request service'), findsOneWidget);
  expect(find.text('Post wanted / RFQ'), findsOneWidget);
  expect(find.text('Verified Businesses'), findsOneWidget);

  final assetNames = tester
      .widgetList<Image>(find.byType(Image))
      .map((image) => image.image)
      .whereType<AssetImage>()
      .map((provider) => provider.assetName)
      .toSet();

  expect(assetNames, contains(expectedBackground));
  if (expectedBackground == MarketplaceHomeHeroAssets.desktopBackground) {
    expect(
      assetNames,
      isNot(contains(MarketplaceHomeHeroAssets.mobileBackground)),
    );
  } else {
    expect(
      assetNames,
      isNot(contains(MarketplaceHomeHeroAssets.desktopBackground)),
    );
  }

  final boundary =
      boundaryKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
  final bytes = await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1);
    try {
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      return byteData?.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  });
  expect(bytes, isNotNull);

  final directory = Directory('build/acceptance');
  directory.createSync(recursive: true);
  File('${directory.path}/$outputName').writeAsBytesSync(bytes!);
}

void main() {
  testWidgets('phone shortcuts fit two across and keep their tap actions', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.runAsync(() async {
      await Future.wait([
        (FontLoader('PlusJakartaSans')
              ..addFont(
                  rootBundle.load('assets/fonts/PlusJakartaSans-Regular.ttf'))
              ..addFont(
                  rootBundle.load('assets/fonts/PlusJakartaSans-Medium.ttf'))
              ..addFont(rootBundle
                  .load('assets/fonts/PlusJakartaSans-ExtraBold.ttf')))
            .load(),
        (FontLoader('MaterialIcons')
              ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
            .load(),
        (FontLoader('packages/lucide_icons_flutter/Lucide')
              ..addFont(rootBundle
                  .load('packages/lucide_icons_flutter/assets/lucide.ttf')))
            .load(),
      ]);
    });

    final preview = GlobalKey();
    var openedBrowse = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: PipeBuyerTheme.forPhone(PipeBuyerTheme.light()),
        home: Scaffold(
          appBar: AppBar(title: const Text('Pipe Buyer')),
          body: SingleChildScrollView(
            child: RepaintBoundary(
              key: preview,
              child: ColoredBox(
                color: PipeBuyerColors.canvas,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: MarketplaceHomeIntentActions(
                    onBrowse: () => openedBrowse = true,
                    onSell: () {},
                    onDispatch: () {},
                    onSearchServices: () {},
                    onListServices: () {},
                    onWanted: () {},
                    onCommercialInsurance: () {},
                    onPartnerWithUs: () {},
                    onShopStore: () {},
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    final expectedAssets = [
      'browse',
      'sell',
      'service_search',
      'list_services',
      'dispatch',
      'wanted',
      'insurance',
      'partnerships',
      'shop',
    ].map((action) => 'assets/images/pipe_buyer_action_$action.webp').toList();
    await tester.runAsync(() async {
      for (final asset in expectedAssets) {
        await precacheImage(
          AssetImage(asset),
          preview.currentContext!,
          onError: (error, _) => fail('Could not load $asset ($error)'),
        );
      }
    });
    await tester.pump();

    final browse = find.text('Browse inventory');
    final sell = find.text('Sell something');
    expect(find.text('Quick actions'), findsOneWidget);
    expect(tester.getTopLeft(browse).dy, tester.getTopLeft(sell).dy);
    expect(tester.getTopLeft(browse).dx, lessThan(tester.getTopLeft(sell).dx));
    final actualAssets = tester
        .widgetList<Image>(find.byType(Image))
        .map((image) => image.image)
        .whereType<AssetImage>()
        .map((provider) => provider.assetName);
    expect(actualAssets, unorderedEquals(expectedAssets));
    await tester.tap(browse);
    await tester.pumpAndSettle();
    expect(openedBrowse, isTrue);
    expect(tester.takeException(), isNull);

    final boundary =
        preview.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final bytes = await tester.runAsync(() async {
      final image = await boundary.toImage();
      try {
        return (await image.toByteData(format: ui.ImageByteFormat.png))
            ?.buffer
            .asUint8List();
      } finally {
        image.dispose();
      }
    });
    expect(bytes, isNotNull);
    final directory = Directory('build/acceptance');
    directory.createSync(recursive: true);
    File('${directory.path}/pipe-buyer-mobile-quick-actions.png')
        .writeAsBytesSync(bytes!);
  });

  testWidgets(
    'desktop marketplace hero uses landscape campaign background',
    (tester) async {
      await _pumpAndCaptureHero(
        tester,
        surfaceSize: const Size(1440, 1000),
        expectedBackground: MarketplaceHomeHeroAssets.desktopBackground,
        outputName: 'marketplace-home-hero-desktop-1440x1000.png',
      );
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  testWidgets(
    'mobile marketplace hero uses portrait campaign background',
    (tester) async {
      await _pumpAndCaptureHero(
        tester,
        surfaceSize: const Size(390, 844),
        expectedBackground: MarketplaceHomeHeroAssets.mobileBackground,
        outputName: 'marketplace-home-hero-mobile-390x844.png',
      );
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
