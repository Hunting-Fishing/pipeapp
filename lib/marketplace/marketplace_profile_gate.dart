import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../core/accessibility/pipe_status_feedback.dart';
import '../core/design/pipe_buyer_theme.dart';
import 'marketplace_auth_page.dart';
import 'marketplace_profile_page.dart';
import 'regional_phone_field.dart';

enum MarketplaceProfileGateAction {
  createListing,
  publishListing,
  messageSeller,
  respondWanted,
  makeOffer,
  requestLocation,
  placeBid,
}

class MarketplaceProfileMissingItem {
  const MarketplaceProfileMissingItem({
    required this.label,
    required this.stepNumber,
    required this.detail,
  });

  final String label;
  final int stepNumber;
  final String detail;
}

class MarketplaceProfileReadiness {
  const MarketplaceProfileReadiness({
    required this.isComplete,
    required this.accountType,
    required this.completionPercent,
    required this.missingItems,
    required this.hasSavedDraft,
  });

  final bool isComplete;
  final String accountType;
  final int completionPercent;
  final List<MarketplaceProfileMissingItem> missingItems;
  final bool hasSavedDraft;

  int get recommendedInitialStep {
    if (missingItems.isEmpty) return 0;
    return (missingItems.first.stepNumber - 1).clamp(0, 2);
  }
}

/// Pure, deterministic evaluation of whether a user's marketplace profile has
/// completed all required identity, phone, primary community / operating area,
/// and profile summary fields before listing or communicating on listings.
MarketplaceProfileReadiness evaluateMarketplaceProfileStatus(
  Map<String, dynamic> userDoc, {
  Map<String, dynamic> publicSellerDoc = const <String, dynamic>{},
  Map<String, dynamic> publicBusinessDoc = const <String, dynamic>{},
  Map<String, dynamic> privateBusinessDoc = const <String, dynamic>{},
  String? authDisplayName,
  String? authPhoneNumber,
}) {
  final accountType = '${userDoc['accountType'] ?? ''}'.trim() == 'business'
      ? 'business'
      : 'personal';
  final hasSavedDraft = userDoc['profileDraft'] is Map &&
      (userDoc['profileDraft'] as Map).isNotEmpty;

  final explicitlyComplete = userDoc['profileComplete'] == true ||
      ((userDoc['profileCompletion'] as num?)?.toInt() ?? 0) >= 100;

  if (accountType == 'business') {
    final publicName =
        '${publicBusinessDoc['publicName'] ?? userDoc['businessName'] ?? ''}'
            .trim();
    final legalName = '${privateBusinessDoc['legalName'] ?? ''}'.trim();
    final phone = normalizePhoneNumber(
      '${publicBusinessDoc['publicPhone'] ?? userDoc['pendingPhoneE164'] ?? userDoc['verifiedPhoneE164'] ?? authPhoneNumber ?? ''}',
    );
    final hasServiceArea = publicBusinessDoc['serviceArea'] is Map ||
        '${publicBusinessDoc['serviceAreaLabel'] ?? ''}'.trim().isNotEmpty;
    final privateAddress =
        '${privateBusinessDoc['privateAddress'] ?? ''}'.trim();
    final description = '${publicBusinessDoc['description'] ?? ''}'.trim();

    final missing = <MarketplaceProfileMissingItem>[
      if (publicName.isEmpty)
        const MarketplaceProfileMissingItem(
          label: 'Public business name',
          stepNumber: 1,
          detail: 'Add the company name buyers see on your listings.',
        ),
      if (legalName.isEmpty)
        const MarketplaceProfileMissingItem(
          label: 'Legal business name',
          stepNumber: 1,
          detail: 'Protected legal business name for account records.',
        ),
      if (phone.length < 8)
        const MarketplaceProfileMissingItem(
          label: 'Business phone number',
          stepNumber: 2,
          detail: 'Add your operating business phone number.',
        ),
      if (!hasServiceArea)
        const MarketplaceProfileMissingItem(
          label: 'Operating service area',
          stepNumber: 2,
          detail: 'Confirm the regions or communities your company serves.',
        ),
      if (privateAddress.isEmpty)
        const MarketplaceProfileMissingItem(
          label: 'Business or yard address',
          stepNumber: 2,
          detail: 'Protected yard or office address (never shown publicly).',
        ),
      if (description.isEmpty)
        const MarketplaceProfileMissingItem(
          label: 'Company summary',
          stepNumber: 3,
          detail: 'Briefly describe what you buy, sell, rent, or service.',
        ),
    ];

    if (explicitlyComplete && publicName.isNotEmpty && hasServiceArea) {
      return MarketplaceProfileReadiness(
        isComplete: true,
        accountType: 'business',
        completionPercent: 100,
        missingItems: const [],
        hasSavedDraft: hasSavedDraft,
      );
    }

    final totalRequired = 6;
    final completedCount = totalRequired - missing.length;
    final pct = ((completedCount / totalRequired) * 100).round().clamp(0, 100);
    return MarketplaceProfileReadiness(
      isComplete: missing.isEmpty,
      accountType: 'business',
      completionPercent: pct,
      missingItems: missing,
      hasSavedDraft: hasSavedDraft,
    );
  }

  // Personal account evaluation
  final displayName =
      '${userDoc['display_name'] ?? userDoc['displayName'] ?? publicSellerDoc['displayName'] ?? authDisplayName ?? ''}'
          .trim();
  final phone = normalizePhoneNumber(
    '${userDoc['pendingPhoneE164'] ?? userDoc['verifiedPhoneE164'] ?? userDoc['phone_number'] ?? authPhoneNumber ?? ''}',
  );
  final hasCommunity = userDoc['primaryCommunityLocation'] is Map ||
      publicSellerDoc['primaryCommunity'] is Map ||
      '${userDoc['baseCommunity'] ?? publicSellerDoc['baseCommunity'] ?? ''}'
          .trim()
          .isNotEmpty;
  final rawBio =
      '${userDoc['sellerBio'] ?? publicSellerDoc['description'] ?? ''}'.trim();
  final hasBio =
      rawBio.isNotEmpty && rawBio.toLowerCase() != 'marketplace member';

  final missing = <MarketplaceProfileMissingItem>[
    if (displayName.isEmpty)
      const MarketplaceProfileMissingItem(
        label: 'Public display name',
        stepNumber: 1,
        detail: 'Confirm the name shown on your listings and messages.',
      ),
    if (phone.length < 8)
      const MarketplaceProfileMissingItem(
        label: 'Phone number',
        stepNumber: 2,
        detail: 'Add your private contact phone number.',
      ),
    if (!hasCommunity)
      const MarketplaceProfileMissingItem(
        label: 'Primary community or operating area',
        stepNumber: 2,
        detail: 'Confirm your home community or operating area on the map.',
      ),
    if (!hasBio)
      const MarketplaceProfileMissingItem(
        label: 'About you',
        stepNumber: 3,
        detail: 'Add a short note on what you buy, sell, or work with.',
      ),
  ];

  if (explicitlyComplete &&
      displayName.isNotEmpty &&
      (phone.length >= 8 || hasCommunity)) {
    return MarketplaceProfileReadiness(
      isComplete: true,
      accountType: 'personal',
      completionPercent: 100,
      missingItems: const [],
      hasSavedDraft: hasSavedDraft,
    );
  }

  final totalRequired = 4;
  final completedCount = totalRequired - missing.length;
  final pct = ((completedCount / totalRequired) * 100).round().clamp(0, 100);
  return MarketplaceProfileReadiness(
    isComplete: missing.isEmpty,
    accountType: 'personal',
    completionPercent: pct,
    missingItems: missing,
    hasSavedDraft: hasSavedDraft,
  );
}

class MarketplaceProfileGate {
  const MarketplaceProfileGate._();

  static Future<MarketplaceProfileReadiness> loadCurrentReadiness({
    FirebaseFirestore? firestore,
    User? userOverride,
  }) async {
    final user = userOverride ?? FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const MarketplaceProfileReadiness(
        isComplete: false,
        accountType: 'personal',
        completionPercent: 0,
        missingItems: [],
        hasSavedDraft: false,
      );
    }
    final db = firestore ?? FirebaseFirestore.instance;
    final uid = user.uid;
    final results = await Future.wait([
      db
          .collection('users')
          .doc(uid)
          .get()
          .then<Map<String, dynamic>>((d) => d.data() ?? const {})
          .catchError((_) => const <String, dynamic>{}),
      db
          .collection('public_seller_profiles')
          .doc(uid)
          .get()
          .then<Map<String, dynamic>>((d) => d.data() ?? const {})
          .catchError((_) => const <String, dynamic>{}),
      db
          .collection('public_business_profiles')
          .doc(uid)
          .get()
          .then<Map<String, dynamic>>((d) => d.data() ?? const {})
          .catchError((_) => const <String, dynamic>{}),
      db
          .collection('business_private')
          .doc(uid)
          .get()
          .then<Map<String, dynamic>>((d) => d.data() ?? const {})
          .catchError((_) => const <String, dynamic>{}),
    ]);
    return evaluateMarketplaceProfileStatus(
      results[0],
      publicSellerDoc: results[1],
      publicBusinessDoc: results[2],
      privateBusinessDoc: results[3],
      authDisplayName: user.displayName,
      authPhoneNumber: user.phoneNumber,
    );
  }

  /// Ensures the user is signed in AND has completed their required marketplace
  /// profile before listing an item or communicating on listings.
  ///
  /// When incomplete, displays a structured popup modal explaining what steps
  /// remain and opens the step-by-step `MarketplaceProfilePage` (with live
  /// draft auto-save). Returns `true` once the profile is complete.
  static Future<bool> ensureComplete(
    BuildContext context, {
    required MarketplaceProfileGateAction action,
  }) async {
    if (FirebaseAuth.instance.currentUser == null) {
      await Navigator.of(context).push(
        MaterialPageRoute<bool>(builder: (_) => const MarketplaceAuthPage()),
      );
      if (!context.mounted || FirebaseAuth.instance.currentUser == null) {
        return false;
      }
    }

    final readiness = await loadCurrentReadiness();
    if (readiness.isComplete) return true;
    if (!context.mounted) return false;

    final openSetup = await showDialog<bool>(
          context: context,
          barrierDismissible: true,
          builder: (_) => MarketplaceProfileRequirementDialog(
            action: action,
            readiness: readiness,
          ),
        ) ??
        false;

    if (!openSetup || !context.mounted) return false;

    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => MarketplaceProfilePage(
          onboarding: true,
          requireCompletion: true,
          initialAccountType: readiness.accountType,
          initialStep: readiness.recommendedInitialStep,
        ),
      ),
    );

    if (!context.mounted) return false;
    final afterSetup = await loadCurrentReadiness();
    if (!context.mounted) return afterSetup.isComplete;
    if (afterSetup.isComplete) return true;

    PipeFeedback.show(
      context,
      message:
          'Your profile draft was saved live. Finish the remaining steps to ${_actionVerb(action)}.',
      tone: PipeStatusTone.info,
    );
    return false;
  }

  static String _actionVerb(MarketplaceProfileGateAction action) =>
      switch (action) {
        MarketplaceProfileGateAction.createListing ||
        MarketplaceProfileGateAction.publishListing =>
          'publish listings',
        MarketplaceProfileGateAction.messageSeller => 'message sellers',
        MarketplaceProfileGateAction.respondWanted => 'respond to wanted ads',
        MarketplaceProfileGateAction.makeOffer => 'submit offers',
        MarketplaceProfileGateAction.requestLocation =>
          'request pickup locations',
        MarketplaceProfileGateAction.placeBid => 'participate in timed buying',
      };
}

class MarketplaceProfileRequirementDialog extends StatelessWidget {
  const MarketplaceProfileRequirementDialog({
    super.key,
    required this.action,
    required this.readiness,
  });

  final MarketplaceProfileGateAction action;
  final MarketplaceProfileReadiness readiness;

  String get _title => switch (action) {
        MarketplaceProfileGateAction.createListing ||
        MarketplaceProfileGateAction.publishListing =>
          'Complete your profile before listing',
        MarketplaceProfileGateAction.makeOffer =>
          'Complete your profile before making an offer',
        MarketplaceProfileGateAction.placeBid =>
          'Complete your profile to place timed offers',
        MarketplaceProfileGateAction.requestLocation =>
          'Complete your profile to request locations',
        MarketplaceProfileGateAction.respondWanted =>
          'Complete your profile to respond to wanted ads',
        MarketplaceProfileGateAction.messageSeller =>
          'Complete your profile to message on listings',
      };

  String get _subtitle => switch (action) {
        MarketplaceProfileGateAction.createListing ||
        MarketplaceProfileGateAction.publishListing =>
          'Buyers need to see a real seller identity and operating area on every listing. Complete the quick 3-step setup first — your progress saves automatically as a live draft.',
        _ =>
          'Pipe Buyer requires a completed profile (name, phone number, and primary community or operating area) before messaging or negotiating on listings. Your progress saves live as you type.',
      };

  @override
  Widget build(BuildContext context) {
    final pct = readiness.completionPercent;
    return AlertDialog(
      key: const Key('profile-completion-requirement-dialog'),
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      titlePadding: const EdgeInsets.fromLTRB(22, 22, 22, 8),
      contentPadding: const EdgeInsets.fromLTRB(22, 8, 22, 14),
      actionsPadding: const EdgeInsets.fromLTRB(18, 4, 18, 18),
      title: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: PipeBuyerColors.orangeSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.assignment_ind_outlined,
              color: PipeBuyerColors.orange,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _title,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w900,
                height: 1.2,
              ),
            ),
          ),
        ],
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _subtitle,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: PipeBuyerColors.slate,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: PipeBuyerColors.line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'Profile readiness',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 13,
                          ),
                        ),
                        const Spacer(),
                        if (readiness.hasSavedDraft)
                          Container(
                            margin: const EdgeInsets.only(right: 8),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEAF8F1),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: const Text(
                              'Live draft saved',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF15803D),
                              ),
                            ),
                          ),
                        Text(
                          '$pct%',
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            color: PipeBuyerColors.orangePressed,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: (pct / 100).clamp(0.06, 1.0),
                        minHeight: 8,
                        backgroundColor: const Color(0xFFE2E8F0),
                        color: PipeBuyerColors.orange,
                      ),
                    ),
                    if (readiness.missingItems.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      const Text(
                        'Required before continuing:',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: PipeBuyerColors.muted,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ...readiness.missingItems.map(
                        (item) => Padding(
                          padding: const EdgeInsets.only(bottom: 7),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: PipeBuyerColors.orangeSoft,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  'Step ${item.stepNumber}',
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w900,
                                    color: PipeBuyerColors.orangePressed,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.label,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                    Text(
                                      item.detail,
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: PipeBuyerColors.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 10),
              const Row(
                children: [
                  Icon(
                    Icons.lock_outline,
                    size: 15,
                    color: PipeBuyerColors.industrialBlue,
                  ),
                  SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Your phone number and exact address stay private unless you choose to share them.',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: PipeBuyerColors.muted,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Not now'),
        ),
        FilledButton.icon(
          key: const Key('profile-requirement-continue-button'),
          style: FilledButton.styleFrom(
            backgroundColor: PipeBuyerColors.orange,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          ),
          onPressed: () => Navigator.of(context).pop(true),
          icon: const Icon(Icons.arrow_forward_rounded, size: 18),
          label: Text(
            readiness.hasSavedDraft
                ? 'Resume profile setup'
                : 'Complete profile now',
          ),
        ),
      ],
    );
  }
}
