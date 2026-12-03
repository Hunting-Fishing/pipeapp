import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:pipe_app/marketplace/marketplace_avatar_image.dart';
import 'package:pipe_app/marketplace/marketplace_location.dart';
import 'package:pipe_app/marketplace/marketplace_profile_gate.dart';
import 'package:pipe_app/marketplace/marketplace_profile_page.dart';
import 'package:pipe_app/marketplace/marketplace_profile_repository.dart';

void main() {
  group('MarketplaceAvatarImage URL classification', () {
    test('distinguishes Firebase Storage URLs from Google OAuth avatar URLs',
        () {
      expect(
        MarketplaceAvatarImage.isFirebaseStorageUrl(
          'https://firebasestorage.googleapis.com/v0/b/pipebuyer.appspot.com/o/profile_photos%2Fu1%2Favatar.jpg?alt=media',
        ),
        isTrue,
      );
      expect(
        MarketplaceAvatarImage.isFirebaseStorageUrl(
          'https://pipebuyer-5c77f.firebasestorage.app/v0/b/pipebuyer-5c77f/o/avatar.png',
        ),
        isTrue,
      );
      expect(
        MarketplaceAvatarImage.isFirebaseStorageUrl(
          'gs://pipebuyer-5c77f.appspot.com/profile_photos/u1/avatar.jpg',
        ),
        isTrue,
      );
      expect(
        MarketplaceAvatarImage.isFirebaseStorageUrl(
          'https://lh3.googleusercontent.com/a/ACg8ocJoanGadinAvatar=s96-c',
        ),
        isFalse,
      );
      expect(MarketplaceAvatarImage.isFirebaseStorageUrl(''), isFalse);
    });
  });

  group('evaluateMarketplaceProfileStatus', () {
    test(
      'flags Google sign-up user with only display name (25%) as incomplete starting at Step 2',
      () {
        final status = evaluateMarketplaceProfileStatus(
          const {
            'accountType': 'personal',
            'display_name': 'Joan Gadin',
            'photo_url':
                'https://lh3.googleusercontent.com/a/ACg8ocJoanAvatar=s96-c',
            'profileComplete': false,
            'profileCompletion': 25,
          },
          publicSellerDoc: const {
            'displayName': 'Joan Gadin',
            'description': 'Marketplace member',
          },
        );

        expect(status.isComplete, isFalse);
        expect(status.accountType, 'personal');
        expect(status.completionPercent, 25);
        expect(status.recommendedInitialStep, 1); // Step 2 (0-indexed)
        expect(
          status.missingItems.map((item) => item.label).toList(),
          [
            'Phone number',
            'Primary community or operating area',
            'About you',
          ],
        );
        expect(
          status.missingItems.map((item) => item.stepNumber).toList(),
          [2, 2, 3],
        );
      },
    );

    test('marks personal profile complete once all 3 steps are filled', () {
      final status = evaluateMarketplaceProfileStatus(
        const {
          'accountType': 'personal',
          'display_name': 'Joan Gadin',
          'pendingPhoneE164': '+17805550199',
          'baseCommunity': 'Grande Prairie, AB',
          'sellerBio': 'Surplus pumps, valves, and oilfield equipment.',
          'profileComplete': true,
          'profileCompletion': 100,
        },
      );

      expect(status.isComplete, isTrue);
      expect(status.completionPercent, 100);
      expect(status.missingItems, isEmpty);
    });

    test('evaluates business profile requirements across Steps 1, 2, and 3',
        () {
      final incomplete = evaluateMarketplaceProfileStatus(
        const {
          'accountType': 'business',
          'businessName': 'Peace Country Tubulars',
          'profileDraft': {'step': 1, 'publicPhone': '+17805550122'},
        },
        publicBusinessDoc: const {
          'publicName': 'Peace Country Tubulars',
        },
      );

      expect(incomplete.isComplete, isFalse);
      expect(incomplete.accountType, 'business');
      expect(incomplete.hasSavedDraft, isTrue);
      expect(
          incomplete.recommendedInitialStep, 0); // Legal name missing in Step 1
      expect(
        incomplete.missingItems.map((item) => item.label),
        containsAll(<String>[
          'Legal business name',
          'Business phone number',
          'Operating service area',
          'Business or yard address',
          'Company summary',
        ]),
      );

      final complete = evaluateMarketplaceProfileStatus(
        const {
          'accountType': 'business',
          'profileComplete': true,
          'profileCompletion': 100,
        },
        publicBusinessDoc: const {
          'publicName': 'Peace Country Tubulars',
          'publicPhone': '+17805550122',
          'serviceAreaLabel': 'Alberta & Northeast BC',
          'description': 'New & inspected OCTG, line pipe, and pump skids.',
        },
        privateBusinessDoc: const {
          'legalName': 'Peace Country Tubulars Inc.',
          'privateAddress': '10420 96 Ave, Grande Prairie, AB',
        },
      );

      expect(complete.isComplete, isTrue);
      expect(complete.completionPercent, 100);
      expect(complete.missingItems, isEmpty);
    });
  });

  group('Live draft JSON round-trip serialization', () {
    test(
        'preserves GeoPoint and Timestamp values in MarketplaceLocation draft maps',
        () {
      const location = MarketplaceLocation(
        point: LatLng(55.1707, -118.7886),
        visibility: LocationVisibility.approximate,
        publicName: 'Grande Prairie, AB',
        address: 'Grande Prairie, AB, Canada',
        nearestTown: 'Grande Prairie',
        region: 'AB',
        country: 'Canada',
      );
      final ts = Timestamp.fromMillisecondsSinceEpoch(1762500000000);
      final roundTripped = MarketplaceProfileRepository.roundTripDraftJson({
        'accountType': 'personal',
        'step': 1,
        'displayName': 'Joan Gadin',
        'phone': '+17805550199',
        'primaryCommunity': location.toDraftMap(),
        'savedAt': ts,
      });

      expect(roundTripped['displayName'], 'Joan Gadin');
      expect(roundTripped['step'], 1);
      expect(roundTripped['savedAt'], isA<Timestamp>());
      expect(
        (roundTripped['savedAt'] as Timestamp).millisecondsSinceEpoch,
        1762500000000,
      );
      final community =
          roundTripped['primaryCommunity'] as Map<String, dynamic>;
      expect(community['exactGeoPoint'], isA<GeoPoint>());
      final restoreLoc = MarketplaceLocation.fromPrivateData(community);
      expect(restoreLoc.point.latitude, closeTo(55.1707, 0.0001));
      expect(restoreLoc.point.longitude, closeTo(-118.7886, 0.0001));
      expect(restoreLoc.publicName, 'Grande Prairie, AB');
    });
  });

  group('MarketplaceProfileRequirementDialog & Step Tabs widgets', () {
    testWidgets(
      'shows missing steps, saved draft pill, and opens profile setup on confirm',
      (tester) async {
        final readiness = evaluateMarketplaceProfileStatus(
          const {
            'accountType': 'personal',
            'display_name': 'Joan Gadin',
            'profileDraft': {'step': 1},
          },
        );
        bool? dialogResult;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () async {
                    dialogResult = await showDialog<bool>(
                      context: context,
                      builder: (_) => MarketplaceProfileRequirementDialog(
                        action: MarketplaceProfileGateAction.createListing,
                        readiness: readiness,
                      ),
                    );
                  },
                  child: const Text('Try list item'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Try list item'));
        await tester.pumpAndSettle();

        expect(
          find.text('Complete your profile before listing'),
          findsOneWidget,
        );
        expect(find.text('25%'), findsOneWidget);
        expect(find.text('Live draft saved'), findsOneWidget);
        expect(find.text('Phone number'), findsOneWidget);
        expect(
          find.text('Primary community or operating area'),
          findsOneWidget,
        );
        expect(find.text('About you'), findsOneWidget);
        expect(find.text('Resume profile setup'), findsOneWidget);

        await tester.tap(
          find.byKey(const Key('profile-requirement-continue-button')),
        );
        await tester.pumpAndSettle();

        expect(dialogResult, isTrue);
      },
    );

    testWidgets(
      'MarketplaceProfileStepTabs and StepFooter navigate Step 1 -> Step 2 -> Step 3 with live draft badge',
      (tester) async {
        var currentStep = 0;
        var savedFinal = false;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  return Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        MarketplaceProfileStepTabs(
                          currentStep: currentStep,
                          onStepSelected: (index) =>
                              setState(() => currentStep = index),
                          steps: const [
                            MarketplaceProfileStepSpec(
                              stepNumber: 1,
                              title: 'Account & Identity',
                              subtitle: 'Photo & name',
                              icon: Icons.badge_outlined,
                              isComplete: true,
                            ),
                            MarketplaceProfileStepSpec(
                              stepNumber: 2,
                              title: 'Phone & Area',
                              subtitle: 'Contact & community',
                              icon: Icons.location_on_outlined,
                              isComplete: false,
                            ),
                            MarketplaceProfileStepSpec(
                              stepNumber: 3,
                              title: 'About & Specialties',
                              subtitle: 'Bio & tags',
                              icon: Icons.workspace_premium_outlined,
                              isComplete: false,
                            ),
                          ],
                        ),
                        MarketplaceProfileStepFooter(
                          currentStep: currentStep,
                          totalSteps: 3,
                          saving: false,
                          finalSaveLabel: 'Save personal profile',
                          draftState: ProfileDraftSaveState.saved,
                          lastSavedAt: DateTime(2026, 11, 7, 14, 5),
                          onBack: () => setState(() => currentStep--),
                          onNext: () => setState(() => currentStep++),
                          onSaveProfile: () =>
                              setState(() => savedFinal = true),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        );

        expect(find.byKey(const Key('profile-step-tabs')), findsOneWidget);
        expect(find.text('Draft saved live • 14:05'), findsOneWidget);
        expect(find.text('Continue to Step 2'), findsOneWidget);

        await tester.tap(find.text('Continue to Step 2'));
        await tester.pumpAndSettle();
        expect(currentStep, 1);
        expect(find.text('Continue to Step 3'), findsOneWidget);

        await tester.tap(find.byKey(const Key('profile-step-tab-3')));
        await tester.pumpAndSettle();
        expect(currentStep, 2);
        expect(find.text('Save personal profile'), findsOneWidget);

        await tester.tap(find.text('Save personal profile'));
        await tester.pumpAndSettle();
        expect(savedFinal, isTrue);
      },
    );
  });

  group('Owner listing view, storefront artwork & gate wiring contracts', () {
    test(
        'key marketplace files wire owner controls, media fallback, and profile gates',
        () {
      final marketplaceSource = File(
        'lib/marketplace/oil_gas_marketplace.dart',
      ).readAsStringSync();
      expect(marketplaceSource, contains('bool get _isOwner'));
      expect(marketplaceSource, contains('YOUR LISTING'));
      expect(marketplaceSource, contains('_uploadOwnerListingPhotos'));
      expect(
          marketplaceSource, contains('MarketplaceProfileGate.ensureComplete'));

      final publicProfileSource = File(
        'lib/marketplace/marketplace_public_profile_page.dart',
      ).readAsStringSync();
      expect(publicProfileSource, contains('MarketplaceListingMedia('));
      expect(publicProfileSource, contains('Complete your seller profile'));
      expect(publicProfileSource,
          contains("isOwnListing ? 'Manage listing' : 'View'"));

      final authSource = File(
        'lib/marketplace/marketplace_auth_page.dart',
      ).readAsStringSync();
      expect(
        authSource,
        contains('MarketplaceProfileRepository.ensureAuthUserSeeded'),
      );
      expect(authSource, contains('MarketplaceProfilePage(onboarding: true'));
    });
  });
}
