import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_app/core/design/pipe_buyer_theme.dart';
import 'package:pipe_app/marketplace/marketplace_auth_page.dart';
import 'package:pipe_app/marketplace/marketplace_mobile_welcome.dart';

Future<void> _open(WidgetTester tester,
    {Size size = const Size(390, 844),
    double scale = 1,
    bool enforced = true}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(MaterialApp(
    theme: PipeBuyerTheme.forPhone(PipeBuyerTheme.light()),
    builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(scale),
          padding: const EdgeInsets.only(top: 44, bottom: 34),
        ),
        child: child!),
    home: Builder(
        builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () =>
                    Navigator.of(context).push(MaterialPageRoute<bool>(
                  builder: (_) => MarketplaceAuthPage(enforced: enforced),
                )),
                child: const Text('Open'),
              ),
            )),
  ));
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String text) async {
  final button = find.text(text);
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

void main() {
  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    group(platform.name, () {
      void mobileTest(String description, WidgetTesterCallback body) {
        testWidgets(description, (tester) async {
          debugDefaultTargetPlatformOverride = platform;
          try {
            await body(tester);
          } finally {
            debugDefaultTargetPlatformOverride = null;
          }
        });
      }

      mobileTest('branded welcome opens both forms and protects the auth gate',
          (tester) async {
        await _open(tester);
        expect(
            find.image(const AssetImage(
                'assets/images/pipe_buyer_logo_transparent.png')),
            findsOneWidget);
        expect(find.text('Welcome to Pipe Buyer', findRichText: true),
            findsOneWidget);
        for (final label in [
          'Buy',
          'Sell',
          'Negotiate',
          'Dispatch',
          'Sign Up',
          'Sign In',
          'Continue with Google'
        ]) {
          expect(find.text(label), findsOneWidget);
        }
        expect(find.byType(TextFormField), findsNothing);
        expect(find.byIcon(Icons.close), findsNothing);
        expect(find.text('Continue with Apple'),
            platform == TargetPlatform.iOS ? findsOneWidget : findsNothing);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.byType(MarketplaceMobileWelcome), findsOneWidget);
        await _tap(tester, 'Sign Up');
        expect(find.text('Create personal account'), findsOneWidget);
        await _tap(tester, 'Business');
        expect(find.text('Public business name'), findsOneWidget);
        expect(find.text('Create business account'), findsOneWidget);
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
        await _tap(tester, 'Sign In');
        expect(find.text('Recover account'), findsOneWidget);
        expect(find.text('Remember me'), findsOneWidget);
        await _tap(tester, 'Sign in securely');
        expect(find.text('Enter a valid email address'), findsOneWidget);
        expect(find.text('Use at least 6 characters'), findsOneWidget);
        await tester.enterText(find.byType(TextFormField).last, 'example');
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        await _tap(tester, 'Sign In');
        expect(
            tester
                .widget<EditableText>(find.byType(EditableText).last)
                .controller
                .text,
            isEmpty);
        // A successful Firebase callback uses an explicit pop with a true result.
        Navigator.of(tester.element(find.byType(MarketplaceAuthPage)))
            .pop(true);
        await tester.pumpAndSettle();
        expect(find.text('Open'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      mobileTest('optional route can be closed', (tester) async {
        await _open(tester, enforced: false);
        await tester.tap(find.byIcon(Icons.close));
        await tester.pumpAndSettle();
        expect(find.text('Open'), findsOneWidget);
      });

      mobileTest('exposes Terms and Privacy links on Welcome and Sign Up',
          (tester) async {
        await _open(tester);
        expect(find.byKey(const Key('welcome-terms-link')), findsOneWidget);
        expect(find.byKey(const Key('welcome-privacy-link')), findsOneWidget);
        expect(
          find.text('Browse Services Directory first →'),
          findsOneWidget,
        );

        await _tap(tester, 'Sign Up');
        expect(find.text('Mobile number (optional)'), findsOneWidget);
        expect(find.text('At least 6 characters'), findsOneWidget);
        expect(find.byKey(const Key('signup-terms-link')), findsOneWidget);
        expect(find.byKey(const Key('signup-privacy-link')), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      for (final size in [const Size(320, 568), const Size(844, 390)]) {
        mobileTest('200% text keeps providers reachable on $size',
            (tester) async {
          await _open(tester, size: size, scale: 2);
          for (final label in [
            'Sign Up',
            'Sign In',
            if (platform == TargetPlatform.iOS) 'Continue with Apple',
            'Continue with Google'
          ]) {
            final text = find.text(label);
            await tester.ensureVisible(text);
            await tester.pumpAndSettle();
            expect(text.hitTestable(), findsOneWidget);
            final control = find.ancestor(
                of: text, matching: find.bySubtype<ButtonStyleButton>());
            expect(tester.getSize(control).height, greaterThanOrEqualTo(48));
            expect(tester.getSize(control).height,
                greaterThanOrEqualTo(tester.getSize(text).height));
          }
          expect(tester.takeException(), isNull);
        });
      }
    });
  }
  testWidgets('desktop still opens the email form directly', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    try {
      await _open(tester, size: const Size(1024, 768));
      expect(find.byType(MarketplaceMobileWelcome), findsNothing);
      expect(find.text('Sign in securely'), findsOneWidget);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
}
