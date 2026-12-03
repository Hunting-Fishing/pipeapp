import 'dart:async';
import 'dart:ui' as ui;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import '../core/accessibility/pipe_status_feedback.dart';
import '../core/design/pipe_buyer_modern_cards.dart';
import '../core/design/pipe_buyer_theme.dart';
import 'industrial_icon_assets.dart';
import 'marketplace_account_role_switcher.dart';
import 'marketplace_auth_page.dart';
import 'marketplace_avatar_image.dart';
import 'marketplace_location.dart';
import 'marketplace_location_picker.dart';
import 'marketplace_navigation.dart';
import 'marketplace_primary_community_selector.dart';
import 'marketplace_profile_community.dart';
import 'marketplace_profile_feedback.dart';
import 'marketplace_profile_repository.dart';
import 'marketplace_profile_tags.dart';
import 'marketplace_service_area.dart';
import 'open_address_autocomplete.dart';
import 'profile_photo_picker.dart';
import 'profile_photo_uploader.dart';
import 'regional_phone_field.dart';

enum ProfileDraftSaveState {
  idle,
  saving,
  saved,
  localSaved,
}

class MarketplaceProfileStepSpec {
  const MarketplaceProfileStepSpec({
    required this.stepNumber,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.isComplete,
  });

  final int stepNumber;
  final String title;
  final String subtitle;
  final IconData icon;
  final bool isComplete;
}

/// Mobile-signup-style interactive step tabs (Step 1, Step 2, Step 3) with
/// live completion checkmarks and responsive layout for phone and desktop.
class MarketplaceProfileStepTabs extends StatelessWidget {
  const MarketplaceProfileStepTabs({
    super.key,
    required this.steps,
    required this.currentStep,
    required this.onStepSelected,
  });

  final List<MarketplaceProfileStepSpec> steps;
  final int currentStep;
  final ValueChanged<int> onStepSelected;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 520;
          return Container(
            key: const Key('profile-step-tabs'),
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: PipeBuyerColors.line),
            ),
            child: Row(
              children: [
                for (var index = 0; index < steps.length; index++) ...[
                  if (index > 0) const SizedBox(width: 6),
                  Expanded(
                    child: _StepTabPill(
                      spec: steps[index],
                      selected: index == currentStep,
                      compact: compact,
                      onTap: () => onStepSelected(index),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      );
}

class _StepTabPill extends StatelessWidget {
  const _StepTabPill({
    required this.spec,
    required this.selected,
    required this.compact,
    required this.onTap,
  });

  final MarketplaceProfileStepSpec spec;
  final bool selected;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final badgeColor = spec.isComplete
        ? PipeBuyerColors.success
        : selected
            ? PipeBuyerColors.orange
            : const Color(0xFFCBD5E1);
    final badgeTextColor =
        spec.isComplete || selected ? Colors.white : PipeBuyerColors.ink;

    return Material(
      color: selected ? Colors.white : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      elevation: selected ? 1.5 : 0,
      shadowColor: const Color(0x1F000000),
      child: InkWell(
        key: Key('profile-step-tab-${spec.stepNumber}'),
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 8 : 12,
            vertical: compact ? 9 : 11,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: selected
                ? Border.all(color: PipeBuyerColors.orange, width: 1.5)
                : null,
          ),
          child: Row(
            mainAxisAlignment:
                compact ? MainAxisAlignment.center : MainAxisAlignment.start,
            children: [
              Container(
                width: compact ? 22 : 26,
                height: compact ? 22 : 26,
                decoration: BoxDecoration(
                  color: badgeColor,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: spec.isComplete
                    ? Icon(
                        Icons.check_rounded,
                        size: compact ? 14 : 16,
                        color: Colors.white,
                      )
                    : Text(
                        '${spec.stepNumber}',
                        style: TextStyle(
                          fontSize: compact ? 11 : 12,
                          fontWeight: FontWeight.w900,
                          color: badgeTextColor,
                        ),
                      ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Step ${spec.stepNumber}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.3,
                        color: selected
                            ? PipeBuyerColors.orangePressed
                            : PipeBuyerColors.muted,
                      ),
                    ),
                    Text(
                      spec.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: compact ? 11.5 : 13,
                        fontWeight: FontWeight.w900,
                        color: PipeBuyerColors.ink,
                      ),
                    ),
                    if (!compact)
                      Text(
                        spec.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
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
    );
  }
}

class MarketplaceProfileDraftStatusBadge extends StatelessWidget {
  const MarketplaceProfileDraftStatusBadge({
    super.key,
    required this.state,
    this.savedAt,
    this.darkSurface = false,
  });

  final ProfileDraftSaveState state;
  final DateTime? savedAt;
  final bool darkSurface;

  @override
  Widget build(BuildContext context) {
    final (icon, label, fg, bg) = switch (state) {
      ProfileDraftSaveState.saving => (
          Icons.sync_rounded,
          'Saving draft live…',
          darkSurface ? Colors.white : PipeBuyerColors.industrialBlue,
          darkSurface
              ? Colors.white.withValues(alpha: 0.14)
              : const Color(0xFFEFF6FF),
        ),
      ProfileDraftSaveState.saved => (
          Icons.cloud_done_outlined,
          savedAt == null
              ? 'Draft saved live'
              : 'Draft saved live • ${_hhMm(savedAt!)}',
          darkSurface ? const Color(0xFF86EFAC) : const Color(0xFF15803D),
          darkSurface
              ? const Color(0xFF15803D).withValues(alpha: 0.25)
              : const Color(0xFFEAF8F1),
        ),
      ProfileDraftSaveState.localSaved => (
          Icons.save_outlined,
          'Draft saved on device',
          darkSurface ? const Color(0xFFFDE68A) : const Color(0xFFB45309),
          darkSurface
              ? const Color(0xFFB45309).withValues(alpha: 0.25)
              : const Color(0xFFFFFBEB),
        ),
      ProfileDraftSaveState.idle => (
          Icons.bolt_rounded,
          'Auto-saves live as you type',
          darkSurface ? Colors.white70 : PipeBuyerColors.muted,
          darkSurface
              ? Colors.white.withValues(alpha: 0.10)
              : const Color(0xFFF1F5F9),
        ),
    };

    return Container(
      key: const Key('profile-live-draft-badge'),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _hhMm(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}

class MarketplaceProfileStepFooter extends StatelessWidget {
  const MarketplaceProfileStepFooter({
    super.key,
    required this.currentStep,
    required this.totalSteps,
    required this.saving,
    required this.finalSaveLabel,
    required this.draftState,
    this.lastSavedAt,
    required this.onBack,
    required this.onNext,
    required this.onSaveProfile,
  });

  final int currentStep;
  final int totalSteps;
  final bool saving;
  final String finalSaveLabel;
  final ProfileDraftSaveState draftState;
  final DateTime? lastSavedAt;
  final VoidCallback onBack;
  final VoidCallback onNext;
  final VoidCallback onSaveProfile;

  @override
  Widget build(BuildContext context) {
    final isFirst = currentStep <= 0;
    final isLast = currentStep >= totalSteps - 1;
    final nextStepNumber = currentStep + 2;

    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: PipeBuyerColors.line),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stacked = constraints.maxWidth < 580;
          final backBtn = isFirst
              ? null
              : OutlinedButton.icon(
                  key: const Key('profile-step-back-button'),
                  onPressed: saving ? null : onBack,
                  icon: const Icon(Icons.arrow_back_rounded, size: 18),
                  label: Text('Step $currentStep'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(110, 48),
                  ),
                );

          final primaryBtn = isLast
              ? FilledButton.icon(
                  key: const Key('profile-final-save-button'),
                  onPressed: saving ? null : onSaveProfile,
                  style: FilledButton.styleFrom(
                    backgroundColor: PipeBuyerColors.orange,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(210, 50),
                  ),
                  icon: saving
                      ? const SizedBox.square(
                          dimension: 17,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check_circle_outline),
                  label: Text(saving ? 'Saving profile…' : finalSaveLabel),
                )
              : FilledButton.icon(
                  key: const Key('profile-step-next-button'),
                  onPressed: saving ? null : onNext,
                  style: FilledButton.styleFrom(
                    backgroundColor: PipeBuyerColors.orange,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(190, 50),
                  ),
                  icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                  label: Text('Continue to Step $nextStepNumber'),
                );

          if (stacked) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: MarketplaceProfileDraftStatusBadge(
                    state: draftState,
                    savedAt: lastSavedAt,
                  ),
                ),
                const SizedBox(height: 10),
                primaryBtn,
                if (backBtn != null) ...[
                  const SizedBox(height: 8),
                  backBtn,
                ],
              ],
            );
          }

          return Row(
            children: [
              if (backBtn != null) ...[
                backBtn,
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: MarketplaceProfileDraftStatusBadge(
                    state: draftState,
                    savedAt: lastSavedAt,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              primaryBtn,
            ],
          );
        },
      ),
    );
  }
}

class MarketplaceProfilePage extends StatefulWidget {
  const MarketplaceProfilePage({
    super.key,
    this.onboarding = false,
    this.requireCompletion = false,
    this.initialAccountType = 'personal',
    this.initialStep,
  });

  final bool onboarding;
  final bool requireCompletion;
  final String initialAccountType;
  final int? initialStep;

  @override
  State<MarketplaceProfilePage> createState() => _MarketplaceProfilePageState();
}

IconData _preferredContactIcon(String value) => switch (value) {
      'In-app message' => Icons.chat_bubble_outline,
      'Phone' => Icons.phone_outlined,
      'Email' => Icons.email_outlined,
      'Text message' => Icons.sms_outlined,
      _ => Icons.contact_phone_outlined,
    };

class _MarketplaceProfilePageState extends State<MarketplaceProfilePage>
    with WidgetsBindingObserver {
  final _repo = MarketplaceProfileRepository();
  final _personalKey = GlobalKey<FormState>();
  final _businessKey = GlobalKey<FormState>();
  final _displayName = TextEditingController();
  final _phone = TextEditingController();
  final _community = TextEditingController();
  final _personalBio = TextEditingController();
  final _businessName = TextEditingController();
  final _legalBusinessName = TextEditingController();
  final _businessPhone = TextEditingController();
  final _businessEmail = TextEditingController();
  final _website = TextEditingController();
  final _serviceArea = TextEditingController();
  final _businessAddress = TextEditingController();
  final _businessBio = TextEditingController();
  final _personalScroll = ScrollController();
  final _businessScroll = ScrollController();
  final _displayNameKey = GlobalKey();
  final _phoneKey = GlobalKey();
  final _communityKey = GlobalKey();
  final _personalBioKey = GlobalKey();
  final _businessNameKey = GlobalKey();
  final _legalNameKey = GlobalKey();
  final _businessPhoneKey = GlobalKey();
  final _businessEmailKey = GlobalKey();
  final _websiteKey = GlobalKey();
  final _serviceAreaKey = GlobalKey();
  final _businessAddressKey = GlobalKey();
  final _businessBioKey = GlobalKey();

  bool _loading = true;
  bool _saving = false;
  bool _didAttemptSave = false;
  bool _uploadingAvatar = false;
  bool _avatarTransferStarted = false;
  double _avatarUploadProgress = 0;
  String _avatarUploadStage = '';
  String _photoUrl = '';
  Uint8List? _avatarBytes;
  String _preferredContact = 'In-app message';
  String _accountType = 'personal';
  String _accountEmail = '';
  String _activeBusinessProfileId = 'primary';
  List<MarketplaceBusinessProfileEntry> _businessProfiles = const [];
  List<MarketplaceWebsiteRoleEntry> _websiteRoles = const [];
  MarketplaceServiceArea? _serviceAreaSelection;
  MarketplaceLocation? _primaryCommunityLocation;
  MarketplaceLocation? _businessYardLocation;
  Timer? _draftDebounce;
  ProfileDraftSaveState _draftSaveState = ProfileDraftSaveState.idle;
  DateTime? _lastDraftSavedAt;
  int _currentStep = 0;
  bool _showSavedLocations = false;
  List<Map<String, dynamic>> _savedLocations = const [];
  StreamSubscription<User?>? _authSubscription;
  final List<String> _loadIssues = [];
  bool _loadInProgress = false;
  bool _profileSourceLoaded = false;
  bool _profileAlreadyComplete = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _accountType =
        widget.initialAccountType == 'business' ? 'business' : 'personal';
    if (widget.initialStep != null) {
      _currentStep = widget.initialStep!.clamp(0, 2);
    }
    _authSubscription = FirebaseAuth.instance.authStateChanges().listen((user) {
      if (!mounted) return;
      if (user == null) {
        setState(() => _loading = false);
      } else {
        _load();
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      if (_draftDebounce?.isActive == true) {
        _draftDebounce?.cancel();
        unawaited(_flushLiveDraft());
      }
    }
  }

  Future<void> _load() async {
    if (_loadInProgress) return;
    _loadInProgress = true;
    try {
      await _loadProfileData();
    } finally {
      _loadInProgress = false;
    }
  }

  Future<void> _loadProfileData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    Map<String, dynamic>? personal;
    Map<String, dynamic>? publicSeller;
    Map<String, dynamic>? publicBusiness;
    Map<String, dynamic>? privateBusiness;
    Map<String, dynamic>? localDraft;
    _loadIssues.clear();
    try {
      final tokenResult = await user.getIdTokenResult(true);
      _websiteRoles = resolveWebsiteRolesFromClaims(tokenResult.claims);
    } catch (_) {
      try {
        final fallbackToken = await user.getIdTokenResult();
        _websiteRoles = resolveWebsiteRolesFromClaims(fallbackToken.claims);
      } catch (_) {
        _loadIssues.add('Secure account session');
      }
    }
    try {
      personal = await _repo.loadPersonal();
      _profileSourceLoaded = true;
    } catch (_) {
      _loadIssues.add('Personal details');
    }
    try {
      publicSeller = await _repo.loadPublicSeller();
    } catch (_) {
      _loadIssues.add('Public seller profile');
    }
    try {
      publicBusiness = await _repo.loadPublicBusiness();
    } catch (_) {
      _loadIssues.add('Business details');
    }
    try {
      privateBusiness = await _repo.loadPrivateBusiness();
    } catch (_) {
      _loadIssues.add('Private business details');
    }
    try {
      _savedLocations = await _repo.loadSavedLocations();
    } catch (_) {
      _savedLocations = const [];
      _loadIssues.add('Saved locations');
    }
    try {
      localDraft = await _repo.loadLocalDraft();
    } catch (_) {
      localDraft = null;
    }

    if (personal != null) {
      _profileAlreadyComplete = personal['profileComplete'] == true;
      _accountType = '${personal['accountType'] ?? widget.initialAccountType}';
      if (_accountType != 'business') _accountType = 'personal';
      _accountEmail = '${personal['email'] ?? user.email ?? ''}';
      _displayName.text =
          '${personal['display_name'] ?? publicSeller?['displayName'] ?? user.displayName ?? ''}'
              .trim();
      _phone.text =
          '${personal['pendingPhoneE164'] ?? personal['verifiedPhoneE164'] ?? personal['phone_number'] ?? user.phoneNumber ?? ''}'
              .trim();
      _community.text =
          '${personal['baseCommunity'] ?? publicSeller?['baseCommunity'] ?? ''}'
              .trim();
      final primaryCommunity = personal['primaryCommunityLocation'];
      if (primaryCommunity is Map) {
        try {
          _primaryCommunityLocation = normalizePrimaryCommunityLocation(
            MarketplaceLocation.fromPrivateData(
              Map<String, dynamic>.from(primaryCommunity),
            ),
          );
          _community.text = primaryCommunityLabel(_primaryCommunityLocation!);
        } catch (_) {
          _loadIssues.add('Primary community map');
        }
      }
      _personalBio.text =
          '${personal['sellerBio'] ?? publicSeller?['description'] ?? ''}'
              .trim();
      if (_personalBio.text.toLowerCase() == 'marketplace member') {
        _personalBio.clear();
      }
      _preferredContact = '${personal['preferredContact'] ?? 'In-app message'}';
    } else {
      _accountEmail = user.email ?? _accountEmail;
      _displayName.text =
          '${publicSeller?['displayName'] ?? user.displayName ?? _displayName.text}'
              .trim();
      if (publicSeller != null) {
        _community.text =
            '${publicSeller['baseCommunity'] ?? _community.text}'.trim();
        _personalBio.text =
            '${publicSeller['description'] ?? _personalBio.text}'.trim();
      }
    }

    final avatarUrl = _safeMediaUrl(
      personal?['photo_url'] ??
          publicBusiness?['photoUrl'] ??
          publicSeller?['photoUrl'] ??
          user.photoURL,
    );
    if (avatarUrl.isNotEmpty) _photoUrl = avatarUrl;

    _syncLoadedBusinessRoster(
      personal: personal,
      publicBusiness: publicBusiness,
      privateBusiness: privateBusiness,
    );

    // Overlay live saved draft (choosing newest between local & Firestore draft).
    final remoteDraft = personal?['profileDraft'] is Map
        ? Map<String, dynamic>.from(personal!['profileDraft'] as Map)
        : null;
    final activeDraft = _pickNewestDraft(localDraft, remoteDraft);
    if (activeDraft != null &&
        (!_profileAlreadyComplete || localDraft != null)) {
      _applyDraftOverlay(activeDraft);
      _draftSaveState = ProfileDraftSaveState.saved;
      final savedMs = (activeDraft['updatedAtMs'] as num?)?.toInt();
      if (savedMs != null && savedMs > 0) {
        _lastDraftSavedAt = DateTime.fromMillisecondsSinceEpoch(savedMs);
      }
    }

    if (widget.initialStep != null) {
      _currentStep = widget.initialStep!.clamp(0, 2);
    } else if (activeDraft != null && activeDraft['step'] is num) {
      _currentStep = (activeDraft['step'] as num).toInt().clamp(0, 2);
    } else if (widget.onboarding) {
      _currentStep = 0;
    }

    _showSavedLocations = _savedLocations.isNotEmpty;

    if (_profileSourceLoaded) {
      unawaited(
        _repo.updateProfileCompletion(_profileCompletion).catchError((_) {}),
      );
      if (user.displayName != null || user.photoURL != null) {
        unawaited(
          MarketplaceProfileRepository.ensureAuthUserSeeded(
            user,
            preferredAccountType: _accountType,
          ).catchError((_) => false),
        );
      }
    }
    if ((personal?['roleVersion'] as num?)?.toInt() != 1) {
      _repo.requestRoleSync(_accountType).catchError((_) {});
    }
    if (mounted) setState(() => _loading = false);

    if (_photoUrl.isNotEmpty &&
        MarketplaceAvatarImage.isFirebaseStorageUrl(_photoUrl)) {
      try {
        final bytes = await FirebaseStorage.instance
            .refFromURL(_photoUrl)
            .getData(10 * 1024 * 1024);
        if (mounted) setState(() => _avatarBytes = bytes);
      } catch (_) {
        if (mounted) setState(() => _avatarBytes = null);
      }
    } else if (mounted) {
      setState(() => _avatarBytes = null);
    }
  }

  Map<String, dynamic>? _pickNewestDraft(
    Map<String, dynamic>? localDraft,
    Map<String, dynamic>? remoteDraft,
  ) {
    if (localDraft == null) return remoteDraft;
    if (remoteDraft == null) return localDraft;
    final localMs = (localDraft['updatedAtMs'] as num?)?.toInt() ?? 0;
    final remoteMs = (remoteDraft['updatedAtMs'] as num?)?.toInt() ?? 0;
    return localMs >= remoteMs ? localDraft : remoteDraft;
  }

  void _applyDraftOverlay(Map<String, dynamic> draft) {
    final draftType = '${draft['accountType'] ?? ''}'.trim();
    if (draftType == 'personal' || draftType == 'business') {
      _accountType = draftType;
    }
    final draftName = '${draft['displayName'] ?? ''}'.trim();
    if (draftName.isNotEmpty) _displayName.text = draftName;

    final draftPhone = '${draft['phone'] ?? ''}'.trim();
    if (draftPhone.isNotEmpty) _phone.text = draftPhone;

    final draftCommunityQuery = '${draft['communityQuery'] ?? ''}'.trim();
    if (draftCommunityQuery.isNotEmpty) _community.text = draftCommunityQuery;

    final draftCommunityMap = draft['primaryCommunityLocation'];
    if (draftCommunityMap is Map) {
      try {
        _primaryCommunityLocation = normalizePrimaryCommunityLocation(
          MarketplaceLocation.fromPrivateData(
            Map<String, dynamic>.from(draftCommunityMap),
          ),
        );
        _community.text = primaryCommunityLabel(_primaryCommunityLocation!);
      } catch (_) {}
    }

    final draftBio = '${draft['personalBio'] ?? ''}'.trim();
    if (draftBio.isNotEmpty) _personalBio.text = draftBio;

    final draftContact = '${draft['preferredContact'] ?? ''}'.trim();
    if (const {'In-app message', 'Phone', 'Email', 'Text message'}
        .contains(draftContact)) {
      _preferredContact = draftContact;
    }

    final draftBizName = '${draft['businessName'] ?? ''}'.trim();
    if (draftBizName.isNotEmpty) _businessName.text = draftBizName;

    final draftLegal = '${draft['legalBusinessName'] ?? ''}'.trim();
    if (draftLegal.isNotEmpty) _legalBusinessName.text = draftLegal;

    final draftBizPhone = '${draft['businessPhone'] ?? ''}'.trim();
    if (draftBizPhone.isNotEmpty) _businessPhone.text = draftBizPhone;

    final draftBizEmail = '${draft['businessEmail'] ?? ''}'.trim();
    if (draftBizEmail.isNotEmpty) _businessEmail.text = draftBizEmail;

    final draftWebsite = '${draft['website'] ?? ''}'.trim();
    if (draftWebsite.isNotEmpty) _website.text = draftWebsite;

    final draftAddress = '${draft['businessAddress'] ?? ''}'.trim();
    if (draftAddress.isNotEmpty) _businessAddress.text = draftAddress;

    final draftBizBio = '${draft['businessBio'] ?? ''}'.trim();
    if (draftBizBio.isNotEmpty) _businessBio.text = draftBizBio;

    final draftServiceArea = draft['serviceArea'];
    if (draftServiceArea is Map) {
      try {
        _serviceAreaSelection = MarketplaceServiceArea.fromMap(
          Map<String, dynamic>.from(draftServiceArea),
        );
        _serviceArea.text = _serviceAreaSelection!.summary;
      } catch (_) {}
    }

    final draftYard = draft['businessYardLocation'];
    if (draftYard is Map) {
      try {
        _businessYardLocation = MarketplaceLocation.fromPrivateData(
          Map<String, dynamic>.from(draftYard),
        );
      } catch (_) {}
    }

    final draftPhoto = _safeMediaUrl(draft['photoUrl']);
    if (draftPhoto.isNotEmpty && _photoUrl.isEmpty) {
      _photoUrl = draftPhoto;
    }
  }

  Map<String, dynamic> _buildDraftPayload() => <String, dynamic>{
        'displayName': _displayName.text.trim(),
        'phone': _phone.text.trim(),
        'communityQuery': _community.text.trim(),
        if (_primaryCommunityLocation != null)
          'primaryCommunityLocation': _primaryCommunityLocation!.toDraftMap(),
        'personalBio': _personalBio.text.trim(),
        'preferredContact': _preferredContact,
        'businessName': _businessName.text.trim(),
        'legalBusinessName': _legalBusinessName.text.trim(),
        'businessPhone': _businessPhone.text.trim(),
        'businessEmail': _businessEmail.text.trim(),
        'website': _website.text.trim(),
        if (_serviceAreaSelection != null)
          'serviceArea': _serviceAreaSelection!.toMap(),
        'serviceAreaLabel': _serviceArea.text.trim(),
        'businessAddress': _businessAddress.text.trim(),
        if (_businessYardLocation != null)
          'businessYardLocation': _businessYardLocation!.toDraftMap(),
        'businessBio': _businessBio.text.trim(),
      };

  void _syncLoadedBusinessRoster({
    required Map<String, dynamic>? personal,
    required Map<String, dynamic>? publicBusiness,
    required Map<String, dynamic>? privateBusiness,
  }) {
    final byId = <String, MarketplaceBusinessProfileEntry>{};
    final rawRoster = personal?['businessProfiles'];
    if (rawRoster is Map) {
      for (final item in rawRoster.entries) {
        if (item.value is Map) {
          final entry = MarketplaceBusinessProfileEntry.fromMap(
            '${item.key}',
            Map<String, dynamic>.from(item.value as Map),
          );
          byId[entry.id] = entry;
        }
      }
    }
    final mergedPrimaryMap = <String, dynamic>{
      ...?publicBusiness,
      ...?privateBusiness,
    };
    final primaryFallback =
        MarketplaceBusinessProfileEntry.fromMap('primary', mergedPrimaryMap);
    if (!byId.containsKey('primary') && primaryFallback.hasContent) {
      byId['primary'] = primaryFallback;
    }
    final requestedId =
        '${personal?['activeBusinessProfileId'] ?? 'primary'}'.trim();
    _activeBusinessProfileId = requestedId.isEmpty
        ? 'primary'
        : (byId.containsKey(requestedId) || byId.isEmpty
            ? requestedId
            : byId.keys.first);
    _businessProfiles = byId.values.toList(growable: false);
    final activeEntry = byId[_activeBusinessProfileId] ?? primaryFallback;
    _applyBusinessEntryToForm(activeEntry, recordLoadIssues: true);
  }

  void _applyBusinessEntryToForm(
    MarketplaceBusinessProfileEntry entry, {
    bool recordLoadIssues = false,
  }) {
    _businessName.text = entry.publicName;
    _legalBusinessName.text = entry.legalName;
    _businessPhone.text = entry.publicPhone;
    _businessEmail.text = entry.publicEmail;
    _website.text = entry.website;
    _businessAddress.text = entry.privateAddress;
    _businessBio.text = entry.description;
    _serviceAreaSelection = null;
    if (entry.serviceArea != null) {
      try {
        _serviceAreaSelection =
            MarketplaceServiceArea.fromMap(entry.serviceArea!);
        _serviceArea.text = _serviceAreaSelection!.summary;
      } catch (_) {
        _serviceArea.text = entry.serviceAreaLabel;
        if (recordLoadIssues) _loadIssues.add('Service-area map');
      }
    } else {
      _serviceArea.text = entry.serviceAreaLabel;
    }
    _businessYardLocation = null;
    if (entry.yardLocation != null) {
      try {
        _businessYardLocation =
            MarketplaceLocation.fromPrivateData(entry.yardLocation!);
      } catch (_) {
        if (recordLoadIssues) _loadIssues.add('Yard map pin');
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_draftDebounce?.isActive == true) {
      _draftDebounce?.cancel();
      unawaited(_flushLiveDraft());
    }
    _authSubscription?.cancel();
    _personalScroll.dispose();
    _businessScroll.dispose();
    for (final controller in [
      _displayName,
      _phone,
      _community,
      _personalBio,
      _businessName,
      _legalBusinessName,
      _businessPhone,
      _businessEmail,
      _website,
      _serviceArea,
      _businessAddress,
      _businessBio,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  bool get _isStep1Complete => _accountType == 'business'
      ? _businessName.text.trim().isNotEmpty &&
          _legalBusinessName.text.trim().isNotEmpty
      : _displayName.text.trim().isNotEmpty;

  bool get _isStep2Complete => _accountType == 'business'
      ? normalizePhoneNumber(_businessPhone.text).length >= 8 &&
          _serviceAreaSelection != null &&
          _businessAddress.text.trim().isNotEmpty
      : normalizePhoneNumber(_phone.text).length >= 8 &&
          _primaryCommunityLocation != null;

  bool get _isStep3Complete => _accountType == 'business'
      ? _businessBio.text.trim().isNotEmpty
      : _personalBio.text.trim().isNotEmpty;

  List<MarketplaceProfileStepSpec> get _stepSpecs {
    final business = _accountType == 'business';
    return [
      MarketplaceProfileStepSpec(
        stepNumber: 1,
        title: business ? 'Company & Logo' : 'Account & Name',
        subtitle: business ? 'Account type & brand' : 'Personal or business',
        icon: business ? Icons.business_outlined : Icons.badge_outlined,
        isComplete: _isStep1Complete,
      ),
      MarketplaceProfileStepSpec(
        stepNumber: 2,
        title: 'Phone & Area',
        subtitle: business ? 'Coverage & yard' : 'Phone & community',
        icon: Icons.location_on_outlined,
        isComplete: _isStep2Complete,
      ),
      MarketplaceProfileStepSpec(
        stepNumber: 3,
        title: 'About & Tags',
        subtitle: 'Summary & specialties',
        icon: Icons.workspace_premium_outlined,
        isComplete: _isStep3Complete,
      ),
    ];
  }

  void _selectStep(int nextStep) {
    final clamped = nextStep.clamp(0, 2);
    if (clamped == _currentStep) return;
    setState(() => _currentStep = clamped);
    _scheduleLiveDraftSave(immediate: true);
    final activeScroll =
        _accountType == 'business' ? _businessScroll : _personalScroll;
    if (activeScroll.hasClients) {
      activeScroll.animateTo(
        0,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _closeWithSavedDraft() async {
    _draftDebounce?.cancel();
    await _flushLiveDraft();
    if (!mounted) return;
    Navigator.of(context)
        .maybePop(_profileCompletion >= 100 && _profileAlreadyComplete);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(
        child: SizedBox.square(
          dimension: 38,
          child: CircularProgressIndicator(strokeWidth: 3),
        ),
      );
    }
    if (FirebaseAuth.instance.currentUser == null) {
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                        color: PipeBuyerColors.orangeSoft,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.lock_outline,
                        size: 30,
                        color: PipeBuyerColors.orange,
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Build your marketplace profile',
                      textAlign: TextAlign.center,
                      style:
                          TextStyle(fontSize: 21, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Sign in to manage your seller identity, service area and business information.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const MarketplaceAuthPage(),
                          ),
                        );
                        if (mounted) _load();
                      },
                      icon: const Icon(Icons.login_rounded),
                      label: const Text('Sign in or create account'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    final business = _accountType == 'business';
    final activeScroll = business ? _businessScroll : _personalScroll;
    final content = Scrollbar(
      controller: activeScroll,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final desktop = constraints.maxWidth >= 960;
          final identityPanel = Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                _accountTypeBanner(),
                _avatarSection(),
                const Divider(height: 1),
                _completionCard(),
              ],
            ),
          );
          final detailsPanel = Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _profileDetailsHeader(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                  child: MarketplaceProfileStepTabs(
                    steps: _stepSpecs,
                    currentStep: _currentStep,
                    onStepSelected: _selectStep,
                  ),
                ),
                business ? _businessStepForm() : _personalStepForm(),
              ],
            ),
          );
          return ListView(
            controller: activeScroll,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1180),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _profileHero(business),
                      if (_loadIssues.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        _profileLoadWarning(),
                      ],
                      const SizedBox(height: 14),
                      if (desktop)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(width: 320, child: identityPanel),
                            const SizedBox(width: 16),
                            Expanded(child: detailsPanel),
                          ],
                        )
                      else ...[
                        detailsPanel,
                        const SizedBox(height: 14),
                        identityPanel,
                      ],
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
    if (!widget.onboarding) return content;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Complete your profile'),
        automaticallyImplyLeading: true,
        leading: IconButton(
          tooltip: 'Save draft and go back',
          icon: const Icon(Icons.arrow_back),
          onPressed: _closeWithSavedDraft,
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: TextButton.icon(
              onPressed: _closeWithSavedDraft,
              icon: const Icon(Icons.cloud_done_outlined, size: 17),
              label: Text(
                widget.requireCompletion
                    ? 'Save draft & close'
                    : 'Save draft for later',
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(child: content),
    );
  }

  Widget _profileHero(bool business) {
    final name = (business ? _businessName.text : _displayName.text).trim();
    final location = business
        ? (_serviceAreaSelection?.summary ?? '').trim()
        : (_primaryCommunityLocation == null
            ? ''
            : primaryCommunityLabel(_primaryCommunityLocation!));
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [PipeBuyerColors.ink, PipeBuyerColors.graphite],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1C000000),
            blurRadius: 22,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 680;
          final artwork = IndustrialAssetIcon(
            label: business ? 'Business profile' : 'Seller profile',
            assetPath: business
                ? IndustrialIconAssets.industrialSite
                : IndustrialIconAssets.workerId,
            size: wide ? 104 : 76,
            borderRadius: 16,
            fallback: Icon(
              business ? Icons.business_outlined : Icons.person_outline,
              color: Colors.white70,
              size: wide ? 52 : 38,
            ),
          );
          final copy = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text(
                    'PIPE BUYER PROFILE',
                    style: TextStyle(
                      color: PipeBuyerColors.orange,
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.15,
                    ),
                  ),
                  MarketplaceProfileDraftStatusBadge(
                    state: _draftSaveState,
                    savedAt: _lastDraftSavedAt,
                    darkSurface: true,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                name.isEmpty
                    ? (business
                        ? 'Set up your company profile in 3 quick steps'
                        : 'Set up your seller profile in 3 quick steps')
                    : name,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -.35,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                widget.onboarding
                    ? 'Required once before publishing listings or messaging on Pipe Buyer. Everything you enter saves live automatically.'
                    : business
                        ? 'Manage your public company storefront and protected operating details.'
                        : 'Manage your public seller profile while keeping your phone and address protected.',
                style: const TextStyle(
                  color: Colors.white70,
                  height: 1.4,
                  fontSize: 13,
                ),
              ),
              if (location.isNotEmpty) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      color: PipeBuyerColors.orange,
                      size: 17,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        location,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          );
          if (!wide) {
            return copy;
          }
          return Row(
            children: [
              Expanded(child: copy),
              const SizedBox(width: 24),
              artwork,
            ],
          );
        },
      ),
    );
  }

  Widget _profileLoadWarning() => Card(
        margin: EdgeInsets.zero,
        color: const Color(0xFFFFF4E5),
        child: ListTile(
          leading: const Icon(
            Icons.sync_problem_outlined,
            color: Colors.deepOrange,
          ),
          title: const Text(
            'Some profile sections need to reload',
            style: TextStyle(fontWeight: FontWeight.w900),
          ),
          subtitle: Text(_loadIssues.join(', ')),
          trailing: TextButton(
            onPressed: () async {
              setState(() => _loading = true);
              await _load();
            },
            child: const Text('Retry'),
          ),
        ),
      );

  int get _profileCompletion {
    final fields = _accountType == 'business'
        ? [
            _businessName.text,
            _legalBusinessName.text,
            normalizePhoneNumber(_businessPhone.text).length >= 8
                ? 'phone'
                : '',
            _serviceAreaSelection == null ? '' : 'selected',
            _businessAddress.text,
            _businessBio.text,
          ]
        : [
            _displayName.text,
            normalizePhoneNumber(_phone.text).length >= 8 ? 'phone' : '',
            _primaryCommunityLocation == null ? '' : 'selected',
            _personalBio.text,
          ];
    return ((fields.where((value) => value.trim().isNotEmpty).length /
                fields.length) *
            100)
        .round();
  }

  String _safeMediaUrl(Object? value) {
    final url = '${value ?? ''}'.trim();
    if (url.isEmpty ||
        url.toLowerCase().contains('error') ||
        !(url.startsWith('https://') || url.startsWith('http://'))) {
      return '';
    }
    return url;
  }

  Widget _avatarSection({bool compactInline = false}) {
    final business = _accountType == 'business';
    final name = (business ? _businessName.text : _displayName.text).trim();
    final radius = BorderRadius.circular(17);
    final photo = _avatarBytes != null
        ? Image.memory(
            _avatarBytes!,
            key: ValueKey(_photoUrl),
            width: 74,
            height: 74,
            fit: BoxFit.cover,
            filterQuality: FilterQuality.high,
          )
        : _photoUrl.isEmpty
            ? Center(
                child: Text(
                  name.isEmpty ? '?' : name[0].toUpperCase(),
                  style: const TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              )
            : PipeBuyerCachedImage(
                key: ValueKey(_photoUrl),
                imageUrl: _photoUrl,
                width: 74,
                height: 74,
                fit: BoxFit.cover,
                filterQuality: FilterQuality.high,
                fallback: Center(
                  child: Text(name.isEmpty ? '?' : name[0].toUpperCase()),
                ),
              );
    final framedPhoto = Container(
      width: 80,
      height: 80,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Colors.white,
        shape: business ? BoxShape.rectangle : BoxShape.circle,
        borderRadius: business ? radius : null,
        border: Border.all(color: PipeBuyerColors.orange, width: 2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x18000000),
            blurRadius: 12,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: business
          ? ClipRRect(borderRadius: BorderRadius.circular(13), child: photo)
          : ClipOval(child: photo),
    );
    return Container(
      padding: EdgeInsets.all(compactInline ? 14 : 16),
      decoration: compactInline
          ? BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: PipeBuyerColors.line),
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              InkWell(
                borderRadius: business ? radius : null,
                customBorder: business ? null : const CircleBorder(),
                onTap: _photoUrl.isEmpty ? _chooseAvatar : _viewAvatar,
                child: framedPhoto,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      business ? 'Company logo / photo' : 'Profile photo',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      business
                          ? 'Shown on your public company profile and marketplace identity.'
                          : 'Shown with your listings, offers, and messages.',
                      style: const TextStyle(
                        fontSize: 12,
                        color: PipeBuyerColors.muted,
                      ),
                    ),
                    const SizedBox(height: 7),
                    OutlinedButton.icon(
                      onPressed: _uploadingAvatar ? null : _chooseAvatar,
                      icon: _uploadingAvatar
                          ? const SizedBox.square(
                              dimension: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.add_a_photo_outlined, size: 18),
                      label: Text(
                        _photoUrl.isEmpty
                            ? (business
                                ? 'Add company image'
                                : 'Add profile photo')
                            : 'Change image',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (_uploadingAvatar) ...[
            const SizedBox(height: 10),
            if (_avatarTransferStarted) ...[
              LinearProgressIndicator(value: _avatarUploadProgress),
              const SizedBox(height: 4),
            ],
            Text(
              _avatarUploadStage,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ],
        ],
      ),
    );
  }

  Widget _profileDetailsHeader() {
    final business = _accountType == 'business';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: PipeBuyerColors.line)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: PipeBuyerColors.orangeSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              business ? Icons.business_outlined : Icons.badge_outlined,
              color: PipeBuyerColors.orange,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  business
                      ? 'Company & marketplace setup'
                      : 'Seller profile setup',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  'Step ${_currentStep + 1} of 3 • Tap any step tab above or use Continue below',
                  style: const TextStyle(
                    fontSize: 12,
                    color: PipeBuyerColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _accountTypeQuickToggle() {
    final isBusiness = _accountType == 'business';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionLabel(
          Icons.swap_horiz_rounded,
          'Choose how you use Pipe Buyer',
          'You can switch between Personal and Business profiles anytime.',
        ),
        Row(
          children: [
            Expanded(
              child: _AccountModeOptionCard(
                key: const Key('profile-mode-personal'),
                icon: Icons.person_outline,
                title: 'Personal',
                subtitle: 'Individual buyer or seller',
                selected: !isBusiness,
                onTap: () => _quickSelectAccountType('personal'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _AccountModeOptionCard(
                key: const Key('profile-mode-business'),
                icon: Icons.business_center_outlined,
                title: 'Business',
                subtitle: 'Company, dealer or yard',
                selected: isBusiness,
                onTap: () => _quickSelectAccountType('business'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
      ],
    );
  }

  Future<void> _quickSelectAccountType(String targetType) async {
    if (_saving || targetType == _accountType) return;
    setState(() => _accountType = targetType);
    _scheduleLiveDraftSave(immediate: true);
    try {
      if (targetType == 'personal') {
        await _repo.changeAccountType('personal');
      } else {
        final existing = _businessProfiles.firstOrNull ??
            MarketplaceBusinessProfileEntry(
              id: 'primary',
              publicName: _businessName.text.trim(),
            );
        await _repo.activateBusinessProfile(existing);
      }
    } catch (_) {
      // Live draft still preserves the user's chosen account type locally.
    }
  }

  Widget _personalStepForm() => Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
        child: Form(
          key: _personalKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_currentStep == 0) ...[
                if (widget.onboarding)
                  const _CompletionNotice(
                    text:
                        'Step 1 of 3 — Confirm your account type, profile photo, and display name.',
                  ),
                _accountTypeQuickToggle(),
                _avatarSection(compactInline: true),
                const SizedBox(height: 14),
                _sectionLabel(
                  Icons.storefront_outlined,
                  'Public marketplace identity',
                  'This is the name shown on your listings, offers, and messages.',
                ),
                _field(
                  _displayName,
                  'Public display name *',
                  hint: 'Example: Joan Gadin or J. Gadin Oilfield',
                  required: true,
                  completionRequired: true,
                  fieldKey: _displayNameKey,
                ),
              ] else if (_currentStep == 1) ...[
                const _PrivacyNotice(
                  text:
                      'Your phone number and exact pin stay private unless you choose to share them with a buyer or seller.',
                ),
                _sectionLabel(
                  Icons.phone_iphone_rounded,
                  'Private contact number & preference',
                  'Used for account security and optional buyer communication.',
                ),
                Padding(
                  key: _phoneKey,
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _missingBorder(
                    _didAttemptSave &&
                        normalizePhoneNumber(_phone.text).length < 8,
                    RegionalPhoneField(
                      key: ValueKey('personal-phone-$_accountType'),
                      label: 'Phone number *',
                      initialValue: _phone.text,
                      onChanged: (value) {
                        _phone.text = value;
                        _profileFieldChanged();
                      },
                    ),
                  ),
                ),
                DropdownButtonFormField<String>(
                  initialValue: _preferredContact,
                  isExpanded: true,
                  decoration:
                      const InputDecoration(labelText: 'Preferred contact'),
                  items: const [
                    'In-app message',
                    'Phone',
                    'Email',
                    'Text message',
                  ]
                      .map(
                        (value) => DropdownMenuItem(
                          value: value,
                          child: MarketplaceFormOption(
                            label: value,
                            icon: _preferredContactIcon(value),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() => _preferredContact = value);
                    _scheduleLiveDraftSave();
                  },
                ),
                const SizedBox(height: 16),
                _sectionLabel(
                  Icons.map_outlined,
                  'Primary community or operating area *',
                  'Search your town/city or confirm a pin on the map so nearby listings and buyers match accurately.',
                ),
                _primaryCommunityField(),
              ] else ...[
                _sectionLabel(
                  Icons.notes_rounded,
                  'About you *',
                  'A short 1–2 sentence introduction builds immediate trust on your listings and messages.',
                ),
                _field(
                  _personalBio,
                  'About you (seller & buyer summary) *',
                  hint:
                      'Example: Grande Prairie equipment owner buying and selling surplus pumps, valves, and oilfield pipe.',
                  maxLines: 4,
                  minLines: 3,
                  required: true,
                  completionRequired: true,
                  fieldKey: _personalBioKey,
                ),
                const SizedBox(height: 8),
                _sectionLabel(
                  Icons.sell_outlined,
                  'Marketplace specialties (optional)',
                  'Select categories you buy, sell, rent, or service to boost discovery.',
                ),
                MarketplaceProfileTags(accountType: _accountType),
                const SizedBox(height: 12),
                _collapsibleSavedLocationsSection(),
              ],
              MarketplaceProfileStepFooter(
                currentStep: _currentStep,
                totalSteps: 3,
                saving: _saving,
                finalSaveLabel: widget.onboarding
                    ? 'Complete & save profile'
                    : 'Save personal profile',
                draftState: _draftSaveState,
                lastSavedAt: _lastDraftSavedAt,
                onBack: () => _selectStep(_currentStep - 1),
                onNext: _advancePersonalStep,
                onSaveProfile: _savePersonal,
              ),
            ],
          ),
        ),
      );

  void _advancePersonalStep() {
    if (_currentStep == 0 && _displayName.text.trim().isEmpty) {
      PipeFeedback.show(
        context,
        message: 'Enter your public display name before moving to Step 2.',
        tone: PipeStatusTone.warning,
      );
      return;
    }
    if (_currentStep == 1 &&
        (normalizePhoneNumber(_phone.text).length < 8 ||
            _primaryCommunityLocation == null)) {
      final missing = <String>[
        if (normalizePhoneNumber(_phone.text).length < 8) 'phone number',
        if (_primaryCommunityLocation == null)
          'primary community or operating area',
      ].join(' and ');
      PipeFeedback.show(
        context,
        message:
            'Tip: Confirm your $missing in Step 2 so your profile is ready to save on Step 3.',
        tone: PipeStatusTone.info,
      );
    }
    _selectStep(_currentStep + 1);
  }

  Widget _businessStepForm() => Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
        child: Form(
          key: _businessKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_currentStep == 0) ...[
                if (widget.onboarding)
                  const _CompletionNotice(
                    text:
                        'Step 1 of 3 — Confirm your business account, logo, and public/legal company names.',
                  ),
                _accountTypeQuickToggle(),
                _avatarSection(compactInline: true),
                const SizedBox(height: 14),
                _sectionLabel(
                  Icons.storefront_outlined,
                  'Company identity',
                  'Your public business name appears on listings; your legal name stays private.',
                ),
                _field(
                  _businessName,
                  'Public business name *',
                  hint: 'Example: Northern Basin Pipe & Supply',
                  required: true,
                  completionRequired: true,
                  fieldKey: _businessNameKey,
                ),
                _field(
                  _legalBusinessName,
                  'Legal business name (private) *',
                  hint: 'Example: 1234567 Alberta Ltd.',
                  required: true,
                  completionRequired: true,
                  fieldKey: _legalNameKey,
                ),
              ] else if (_currentStep == 1) ...[
                const _PrivacyNotice(
                  text:
                      'Legal name, billing details, and your private yard/office address are never shown on your public storefront.',
                ),
                _sectionLabel(
                  Icons.contact_phone_outlined,
                  'Business contact & website',
                  'Contact details buyers can reach when inquiring about inventory.',
                ),
                Padding(
                  key: _businessPhoneKey,
                  padding: const EdgeInsets.only(bottom: 11),
                  child: _missingBorder(
                    _didAttemptSave &&
                        normalizePhoneNumber(_businessPhone.text).length < 8,
                    RegionalPhoneField(
                      key: ValueKey('business-phone-$_activeBusinessProfileId'),
                      label: 'Business phone *',
                      initialValue: _businessPhone.text,
                      onChanged: (value) {
                        _businessPhone.text = value;
                        _profileFieldChanged();
                      },
                    ),
                  ),
                ),
                _field(
                  _businessEmail,
                  'Public business email (optional)',
                  keyboard: TextInputType.emailAddress,
                  fieldKey: _businessEmailKey,
                ),
                _field(
                  _website,
                  'Company website (optional)',
                  hint: 'https://yourcompany.com',
                  fieldKey: _websiteKey,
                ),
                const SizedBox(height: 6),
                _sectionLabel(
                  Icons.map_outlined,
                  'Operating service area & yard address *',
                  'Define where your company operates and your protected yard or office address.',
                ),
                Container(
                  key: _serviceAreaKey,
                  decoration: _missingDecoration(
                    _didAttemptSave && _serviceAreaSelection == null,
                  ),
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final selected = await MarketplaceServiceAreaPicker.show(
                        context,
                        _serviceAreaSelection,
                      );
                      if (selected == null || !mounted) return;
                      setState(() {
                        _serviceAreaSelection = selected;
                        _serviceArea.text = selected.summary;
                      });
                      _scheduleLiveDraftSave(immediate: true);
                    },
                    icon: const Icon(Icons.map_outlined),
                    label: Text(
                      _serviceAreaSelection?.summary ??
                          'Select operating service area on map *',
                    ),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(54),
                      alignment: Alignment.centerLeft,
                    ),
                  ),
                ),
                const SizedBox(height: 11),
                OutlinedButton.icon(
                  onPressed: () async {
                    final selected = await MarketplaceLocationPicker.show(
                      context,
                      _businessYardLocation,
                      title: 'Business or yard location',
                    );
                    if (selected == null || !mounted) return;
                    setState(() {
                      _businessYardLocation = selected;
                      _businessAddress.text = selected.address;
                      if (_serviceArea.text.isEmpty) {
                        _serviceArea.text = selected.publicName;
                      }
                    });
                    _scheduleLiveDraftSave(immediate: true);
                  },
                  icon: const Icon(Icons.edit_location_alt_outlined),
                  label: Text(
                    _businessYardLocation == null
                        ? 'Pin business or yard on map'
                        : 'Yard pin: ${_businessYardLocation!.publicName}',
                  ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    alignment: Alignment.centerLeft,
                  ),
                ),
                const SizedBox(height: 11),
                Padding(
                  padding: const EdgeInsets.only(bottom: 11),
                  child: OpenAddressAutocomplete(
                    initialValue: _businessAddress.text,
                    label: 'Search business or yard address (private)',
                    onSelected: (address) {
                      _businessAddress.text = address.label;
                      if (_serviceArea.text.isEmpty) {
                        _serviceArea.text = [address.city, address.region]
                            .where((part) => part.isNotEmpty)
                            .join(', ');
                      }
                      _profileFieldChanged();
                    },
                  ),
                ),
                _field(
                  _businessAddress,
                  'Formatted private address *',
                  required: true,
                  completionRequired: true,
                  fieldKey: _businessAddressKey,
                ),
              ] else ...[
                _sectionLabel(
                  Icons.description_outlined,
                  'Business description *',
                  'Tell buyers what equipment, pipe, rentals, or field services you provide.',
                ),
                _field(
                  _businessBio,
                  'Business description — what you sell, buy or service *',
                  hint:
                      'Example: Northern Alberta oilfield supplier specializing in inspected drill pipe, casing, pumps, hauling, and yard pickup.',
                  maxLines: 6,
                  minLines: 4,
                  maxLength: 800,
                  required: true,
                  completionRequired: true,
                  fieldKey: _businessBioKey,
                ),
                const SizedBox(height: 6),
                _sectionLabel(
                  Icons.sell_outlined,
                  'Marketplace specialties (optional)',
                  'Help buyers find your company by the products and services you work with.',
                ),
                MarketplaceProfileTags(accountType: _accountType),
                const SizedBox(height: 12),
                _collapsibleSavedLocationsSection(),
              ],
              MarketplaceProfileStepFooter(
                currentStep: _currentStep,
                totalSteps: 3,
                saving: _saving,
                finalSaveLabel: widget.onboarding
                    ? 'Complete & save business profile'
                    : 'Save business profile',
                draftState: _draftSaveState,
                lastSavedAt: _lastDraftSavedAt,
                onBack: () => _selectStep(_currentStep - 1),
                onNext: () => _selectStep(_currentStep + 1),
                onSaveProfile: _saveBusiness,
              ),
            ],
          ),
        ),
      );

  Widget _collapsibleSavedLocationsSection() => Container(
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: PipeBuyerColors.line),
        ),
        child: Column(
          children: [
            ListTile(
              onTap: () =>
                  setState(() => _showSavedLocations = !_showSavedLocations),
              leading: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: PipeBuyerColors.orangeSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.location_on_outlined,
                  color: PipeBuyerColors.orange,
                  size: 18,
                ),
              ),
              title: Text(
                _savedLocations.isEmpty
                    ? 'Saved yards & pickup locations (optional)'
                    : 'Saved yards & pickup locations (${_savedLocations.length})',
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 13.5,
                ),
              ),
              subtitle: const Text(
                'Pre-save private yards or remote lease sites for faster future listings.',
                style: TextStyle(fontSize: 11.5),
              ),
              trailing: Icon(
                _showSavedLocations
                    ? Icons.expand_less_rounded
                    : Icons.expand_more_rounded,
              ),
            ),
            if (_showSavedLocations)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                child: _savedLocationsSection(),
              ),
          ],
        ),
      );

  Future<void> _chooseAvatar() async {
    if (_uploadingAvatar) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sign in before adding a profile photo.')),
      );
      return;
    }
    setState(() {
      _uploadingAvatar = true;
      _avatarTransferStarted = false;
      _avatarUploadProgress = 0;
      _avatarUploadStage = 'Select a photo from your device';
    });
    try {
      final bytes = await pickProfilePhotoBytes();
      if (!mounted) return;
      if (bytes == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No profile photo was selected.')),
        );
        return;
      }
      if (bytes.length > 10 * 1024 * 1024) {
        throw StateError('Profile photos must be smaller than 10 MB.');
      }
      setState(() => _avatarUploadStage = 'Preparing photo preview');
      final cropped = await _prepareAvatar(bytes);
      if (cropped == null || !mounted) return;
      if (cropped.length > 10 * 1024 * 1024) {
        throw StateError(
          'The prepared profile photo is larger than 10 MB. Reduce the zoom or choose another image.',
        );
      }
      final url = await _uploadAvatarBytes(cropped);
      if (!mounted) return;
      setState(() {
        _avatarUploadStage = 'Saving photo to your profile';
        _avatarUploadProgress = 1;
      });
      await _repo.saveAvatarUrl(url);
      if (!mounted) return;
      setState(() {
        _photoUrl = url;
        _avatarBytes = cropped;
        _avatarUploadProgress = 1;
      });
      _scheduleLiveDraftSave(immediate: true);
      PipeFeedback.show(
        context,
        message: 'Profile photo updated.',
        tone: PipeStatusTone.success,
      );
    } on FirebaseException catch (error) {
      if (mounted) {
        PipeFeedback.show(
          context,
          message: _avatarFirebaseError(error),
          tone: PipeStatusTone.error,
        );
      }
    } on ProfilePhotoUploadException catch (error) {
      if (mounted) {
        PipeFeedback.show(
          context,
          message: _avatarTransportError(error),
          tone: PipeStatusTone.error,
        );
      }
    } on MissingPluginException {
      if (mounted) {
        PipeFeedback.show(
          context,
          message:
              'Photo chooser is unavailable. Refresh the app and try again.',
          tone: PipeStatusTone.error,
        );
      }
    } on PlatformException catch (error) {
      if (mounted) {
        PipeFeedback.show(
          context,
          message: error.code == 'photo_access_denied'
              ? 'Photo access was denied. Allow photo access and try again.'
              : 'The photo could not be opened. Please try another image.',
          tone: PipeStatusTone.error,
        );
      }
    } catch (error) {
      if (mounted) {
        final message = error is StateError
            ? error.message
            : _avatarTransferStarted
                ? 'The photo upload did not finish. Check your connection and try again.'
                : 'The profile photo could not be prepared. Please try another image.';
        PipeFeedback.show(
          context,
          message: message,
          tone: PipeStatusTone.error,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _uploadingAvatar = false;
          _avatarTransferStarted = false;
          _avatarUploadStage = '';
        });
      }
    }
  }

  Future<String> _uploadAvatarBytes(Uint8List bytes) async {
    final activeUser = FirebaseAuth.instance.currentUser;
    if (activeUser == null) {
      throw FirebaseException(
        plugin: 'firebase_storage',
        code: 'unauthenticated',
      );
    }
    ProfilePhotoUploadException? lastError;
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        final idToken = await activeUser.getIdToken(true);
        if (idToken == null || idToken.isEmpty) {
          throw const ProfilePhotoUploadException(
            'unauthenticated',
            'Your sign-in session could not be refreshed.',
          );
        }
        if (!mounted) throw StateError('Profile page was closed.');
        setState(() {
          _avatarTransferStarted = true;
          _avatarUploadProgress = 0;
          _avatarUploadStage = attempt == 0
              ? 'Starting secure upload'
              : 'Retrying secure upload';
        });
        return await uploadProfilePhoto(
          bytes: bytes,
          userId: activeUser.uid,
          idToken: idToken,
          storageBucket: FirebaseStorage.instance.ref().bucket,
          onProgress: (value) {
            if (!mounted) return;
            final progress = value.clamp(0.0, 1.0);
            setState(() {
              _avatarUploadProgress = progress;
              _avatarUploadStage =
                  'Uploading photo • ${(progress * 100).round()}%';
            });
          },
        );
      } on ProfilePhotoUploadException catch (error) {
        lastError = error;
        if (attempt == 1 || !_retryableAvatarError(error.code)) rethrow;
        if (mounted) {
          setState(() {
            _avatarUploadProgress = 0;
            _avatarUploadStage = 'Refreshing connection before retry';
          });
        }
      }
    }
    throw lastError ??
        const ProfilePhotoUploadException(
          'unknown',
          'The profile photo upload failed.',
        );
  }

  bool _retryableAvatarError(String code) => const {
        'unauthenticated',
        'unauthorized',
        'retry-limit-exceeded',
        'network-error',
        'timeout',
        'unknown',
      }.contains(code);

  String _avatarTransportError(ProfilePhotoUploadException error) {
    switch (error.code) {
      case 'unauthenticated':
      case '401':
        return 'Your sign-in session expired. Sign in again and retry the photo.';
      case 'unauthorized':
      case 'permission-denied':
      case '403':
        return 'Your account is not authorized to save this photo.';
      case 'network-error':
        return 'The browser could not reach photo storage. Check the connection and try again.';
      case 'timeout':
        return 'The photo upload timed out after 90 seconds. Check the connection and try again.';
      case 'quota-exceeded':
      case '429':
        return 'Profile photo storage is temporarily at capacity. Please try again later.';
      default:
        return '${error.message} (${error.code})';
    }
  }

  String _avatarFirebaseError(FirebaseException error) {
    switch (error.code) {
      case 'unauthenticated':
        return 'Your sign-in session expired. Sign in again and retry the photo.';
      case 'unauthorized':
      case 'permission-denied':
        return 'Your account is not authorized to save this photo. Refresh your sign-in and try again.';
      case 'quota-exceeded':
        return 'Profile photo storage is temporarily unavailable. Please try again later.';
      case 'retry-limit-exceeded':
      case 'canceled':
        return 'The photo upload was interrupted. Check your connection and try again.';
      default:
        return 'Profile photo upload failed (${error.code}). Please try again.';
    }
  }

  Future<Uint8List?> _prepareAvatar(Uint8List bytes) async {
    final previewKey = GlobalKey();
    final transform = TransformationController();
    var zoom = 1.0;
    void setZoom(double requested, StateSetter updateDialog) {
      final value = requested.clamp(.2, 4.0);
      final translation = transform.value.getTranslation();
      transform.value = Matrix4.identity()
        ..translateByDouble(translation.x, translation.y, 0, 1)
        ..scaleByDouble(value, value, value, 1);
      updateDialog(() => zoom = value);
    }

    final business = _accountType == 'business';
    return showDialog<Uint8List>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, updateDialog) => AlertDialog(
          title: Text(
            business
                ? 'Position your company image'
                : 'Position your profile photo',
          ),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  business
                      ? 'Drag and zoom the image to frame your company logo or yard photo. The rounded square below is exactly what will be saved.'
                      : 'Drag the photo itself to position it. Pinch or use the slider to shrink and enlarge it. The circle below is exactly what will be saved.',
                ),
                const SizedBox(height: 16),
                Container(
                  width: 244,
                  height: 244,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    shape: business ? BoxShape.rectangle : BoxShape.circle,
                    borderRadius: business ? BorderRadius.circular(28) : null,
                    color: PipeBuyerColors.orange,
                  ),
                  child: RepaintBoundary(
                    key: previewKey,
                    child: business
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(24),
                            child: ColoredBox(
                              color: const Color(0xFFFFF5ED),
                              child: InteractiveViewer(
                                transformationController: transform,
                                minScale: .2,
                                maxScale: 4,
                                boundaryMargin: const EdgeInsets.all(260),
                                onInteractionUpdate: (_) {
                                  final scale =
                                      transform.value.getMaxScaleOnAxis();
                                  updateDialog(
                                    () => zoom = scale.clamp(.2, 4),
                                  );
                                },
                                child: SizedBox.square(
                                  dimension: 236,
                                  child: Image.memory(
                                    bytes,
                                    fit: BoxFit.contain,
                                  ),
                                ),
                              ),
                            ),
                          )
                        : ClipOval(
                            child: ColoredBox(
                              color: const Color(0xFFFFF5ED),
                              child: InteractiveViewer(
                                transformationController: transform,
                                minScale: .2,
                                maxScale: 4,
                                boundaryMargin: const EdgeInsets.all(260),
                                onInteractionUpdate: (_) {
                                  final scale =
                                      transform.value.getMaxScaleOnAxis();
                                  updateDialog(
                                    () => zoom = scale.clamp(.2, 4),
                                  );
                                },
                                child: SizedBox.square(
                                  dimension: 236,
                                  child: Image.memory(
                                    bytes,
                                    fit: BoxFit.contain,
                                  ),
                                ),
                              ),
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    IconButton.filledTonal(
                      tooltip: 'Zoom out',
                      onPressed: () => setZoom(zoom - .1, updateDialog),
                      icon: const Icon(Icons.remove),
                    ),
                    Expanded(
                      child: Slider(
                        value: zoom,
                        min: .2,
                        max: 4,
                        label: '${zoom.toStringAsFixed(1)}×',
                        onChanged: (value) => setZoom(value, updateDialog),
                      ),
                    ),
                    IconButton.filledTonal(
                      tooltip: 'Zoom in',
                      onPressed: () => setZoom(zoom + .1, updateDialog),
                      icon: const Icon(Icons.add),
                    ),
                  ],
                ),
                Text(
                  '${zoom.toStringAsFixed(1)}× zoom',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                OutlinedButton.icon(
                  onPressed: () {
                    transform.value = Matrix4.identity();
                    updateDialog(() => zoom = 1);
                  },
                  icon: const Icon(Icons.fit_screen_outlined),
                  label: const Text('Fit whole photo'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Choose another'),
            ),
            FilledButton.icon(
              onPressed: () async {
                final boundary = previewKey.currentContext?.findRenderObject()
                    as RenderRepaintBoundary?;
                if (boundary == null) return;
                final image = await boundary.toImage(pixelRatio: 4);
                final data = await image.toByteData(
                  format: ui.ImageByteFormat.png,
                );
                if (dialogContext.mounted && data != null) {
                  Navigator.pop(dialogContext, data.buffer.asUint8List());
                }
              },
              icon: const Icon(Icons.check_circle_outline),
              label: const Text('Use this image'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _viewAvatar() => showDialog<void>(
        context: context,
        builder: (dialogContext) => Dialog(
          backgroundColor: Colors.transparent,
          child: Stack(
            alignment: Alignment.topRight,
            children: [
              InteractiveViewer(
                minScale: 1,
                maxScale: 4,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: _avatarBytes != null
                      ? Image.memory(_avatarBytes!, fit: BoxFit.contain)
                      : PipeBuyerCachedImage(
                          imageUrl: _photoUrl,
                          fit: BoxFit.contain,
                          fallback: const Material(
                            child: Padding(
                              padding: EdgeInsets.all(28),
                              child: Text(
                                'The profile photo could not be loaded.',
                              ),
                            ),
                          ),
                        ),
                ),
              ),
              IconButton.filled(
                tooltip: 'Close',
                onPressed: () => Navigator.pop(dialogContext),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
        ),
      );

  Widget _completionCard() {
    if (!_profileSourceLoaded) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(
              Icons.cloud_off_outlined,
              size: 18,
              color: PipeBuyerColors.warning,
            ),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Profile completion will appear when your saved profile finishes loading.',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      );
    }
    final completion = _profileCompletion;
    final missing = _missingProfileItems;
    final complete = completion >= 100;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: (complete
                          ? PipeBuyerColors.success
                          : PipeBuyerColors.orange)
                      .withValues(alpha: .10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  complete
                      ? Icons.verified_outlined
                      : Icons.fact_check_outlined,
                  color: complete
                      ? PipeBuyerColors.success
                      : PipeBuyerColors.orange,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Marketplace readiness',
                      style: TextStyle(fontWeight: FontWeight.w900),
                    ),
                    Text(
                      'Required before listing or messaging on listings.',
                      style: TextStyle(
                        fontSize: 11,
                        color: PipeBuyerColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '$completion%',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: completion / 100,
              minHeight: 9,
              color:
                  complete ? PipeBuyerColors.success : PipeBuyerColors.orange,
            ),
          ),
          if (missing.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Text(
              'Tap to jump to step',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 5),
            Wrap(
              spacing: 5,
              runSpacing: 5,
              children: missing
                  .map(
                    (item) => ActionChip(
                      avatar: const Icon(Icons.arrow_forward_rounded, size: 14),
                      label: Text('Step ${item.$3 + 1}: ${item.$1}'),
                      onPressed: () =>
                          _goToMissing(item.$2, stepIndex: item.$3),
                    ),
                  )
                  .toList(),
            ),
          ] else ...[
            const SizedBox(height: 10),
            const Row(
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  size: 16,
                  color: PipeBuyerColors.success,
                ),
                SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'All required fields filled — save on Step 3 to activate.',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: PipeBuyerColors.success,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  /// Tuple: `(label, GlobalKey, stepIndex)`.
  List<(String, GlobalKey, int)> get _missingProfileItems {
    if (_accountType == 'business') {
      return [
        if (_businessName.text.trim().isEmpty)
          ('Business name', _businessNameKey, 0),
        if (_legalBusinessName.text.trim().isEmpty)
          ('Legal name', _legalNameKey, 0),
        if (normalizePhoneNumber(_businessPhone.text).length < 8)
          ('Phone', _businessPhoneKey, 1),
        if (_serviceAreaSelection == null) ('Service area', _serviceAreaKey, 1),
        if (_businessAddress.text.trim().isEmpty)
          ('Address', _businessAddressKey, 1),
        if (_businessBio.text.trim().isEmpty)
          ('Description', _businessBioKey, 2),
      ];
    }
    return [
      if (_displayName.text.trim().isEmpty)
        ('Display name', _displayNameKey, 0),
      if (normalizePhoneNumber(_phone.text).length < 8) ('Phone', _phoneKey, 1),
      if (_primaryCommunityLocation == null)
        ('Primary community', _communityKey, 1),
      if (_personalBio.text.trim().isEmpty) ('About you', _personalBioKey, 2),
    ];
  }

  Future<void> _goToMissing(GlobalKey key, {int? stepIndex}) async {
    if (stepIndex != null && stepIndex != _currentStep) {
      setState(() => _currentStep = stepIndex.clamp(0, 2));
    }
    await Future<void>.delayed(const Duration(milliseconds: 120));
    if (!mounted) return;
    final target = key.currentContext;
    if (target != null && target.mounted) {
      await Scrollable.ensureVisible(
        target,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOut,
        alignment: .15,
      );
    }
  }

  Widget _accountTypeBanner() {
    final activeBizName = _businessName.text.trim();
    final title = _accountType == 'business'
        ? (activeBizName.isEmpty
            ? 'Business account'
            : 'Business • $activeBizName')
        : 'Personal account';
    final hasExtraBadges =
        _websiteRoles.isNotEmpty || _businessProfiles.length > 1;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: const BoxDecoration(color: PipeBuyerColors.orangeSoft),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  _accountType == 'business'
                      ? Icons.business_center_outlined
                      : Icons.person_outline,
                  color: PipeBuyerColors.orange,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                    Text(
                      _accountEmail.isEmpty ? 'Account email' : _accountEmail,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: PipeBuyerColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                key: const Key('profile-change-account-button'),
                onPressed: _saving ? null : _openAccountAndRoleSwitcher,
                child: const Text('Change'),
              ),
            ],
          ),
          if (hasExtraBadges) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (_businessProfiles.length > 1)
                  _accountBannerPill(
                    icon: Icons.business_outlined,
                    label: '${_businessProfiles.length} Businesses',
                    color: PipeBuyerColors.industrialBlue,
                  ),
                ..._websiteRoles.map(
                  (role) => _accountBannerPill(
                    icon: role.icon,
                    label: role.authorized
                        ? '${role.title} • Live'
                        : '${role.title} • 2FA Needed',
                    color: role.authorized
                        ? Colors.purple.shade800
                        : Colors.deepOrange.shade800,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _accountBannerPill({
    required IconData icon,
    required String label,
    required Color color,
  }) =>
      InkWell(
        onTap: _saving ? null : _openAccountAndRoleSwitcher,
        borderRadius: BorderRadius.circular(99),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: color.withValues(alpha: .35)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 13, color: color),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      );

  Future<void> _openAccountAndRoleSwitcher() async {
    final selection = await MarketplaceAccountRoleSwitcherDialog.show(
      context,
      activeAccountType: _accountType,
      activeBusinessProfileId: _activeBusinessProfileId,
      accountEmail: _accountEmail,
      personalDisplayName: _displayName.text.trim(),
      personalCommunity: _community.text.trim(),
      businessProfiles: _businessProfiles,
      websiteRoles: _websiteRoles,
    );
    if (selection == null || !mounted) return;

    if (selection.kind == MarketplaceAccountSwitcherActionKind.openRole) {
      final role = selection.role;
      if (role == null) return;
      if (!role.authorized) {
        PipeFeedback.show(
          context,
          message:
              '${role.title} is assigned to your account. Verify your phone and enable 2-step SMS in Verification & Security, then sign in with SMS to unlock it.',
          tone: PipeStatusTone.warning,
        );
        MarketplaceNavigation.openVerificationAndSecurity(context);
        return;
      }
      switch (role.target) {
        case MarketplaceWebsiteRoleTarget.adminPortal:
          MarketplaceNavigation.openAdminPortalTab(context);
        case MarketplaceWebsiteRoleTarget.shopAdmin:
          MarketplaceNavigation.openShopAdmin(context);
        case MarketplaceWebsiteRoleTarget.directoryAdmin:
          MarketplaceNavigation.openYellowPagesAdmin(context);
      }
      return;
    }

    setState(() => _saving = true);
    try {
      switch (selection.kind) {
        case MarketplaceAccountSwitcherActionKind.switchPersonal:
          await _repo.changeAccountType('personal');
          if (!mounted) return;
          setState(() => _accountType = 'personal');
          _scheduleLiveDraftSave(immediate: true);
          PipeFeedback.show(
            context,
            message: 'Switched to your Personal account.',
            tone: PipeStatusTone.success,
          );
        case MarketplaceAccountSwitcherActionKind.switchBusiness:
          final targetId = selection.businessProfileId.trim().isEmpty
              ? 'primary'
              : selection.businessProfileId.trim();
          final existing = _businessProfiles
              .where((item) => item.id == targetId)
              .firstOrNull;
          final entry =
              existing ?? MarketplaceBusinessProfileEntry(id: targetId);
          await _repo.activateBusinessProfile(entry);
          if (!mounted) return;
          setState(() {
            _accountType = 'business';
            _activeBusinessProfileId = entry.id;
            _applyBusinessEntryToForm(entry);
          });
          _scheduleLiveDraftSave(immediate: true);
          PipeFeedback.show(
            context,
            message: 'Switched to ${entry.displayTitle}.',
            tone: PipeStatusTone.success,
          );
        case MarketplaceAccountSwitcherActionKind.createBusiness:
          final newId = 'biz_${DateTime.now().millisecondsSinceEpoch}';
          final entry = MarketplaceBusinessProfileEntry(
            id: newId,
            publicName: selection.newBusinessName.trim(),
          );
          await _repo.activateBusinessProfile(entry);
          if (!mounted) return;
          setState(() {
            _accountType = 'business';
            _activeBusinessProfileId = entry.id;
            _businessProfiles = <MarketplaceBusinessProfileEntry>[
              ..._businessProfiles,
              entry,
            ];
            _applyBusinessEntryToForm(entry);
            _currentStep = 0;
          });
          _scheduleLiveDraftSave(immediate: true);
          PipeFeedback.show(
            context,
            message:
                'Created ${entry.displayTitle}. Complete Steps 1–3 below and save.',
            tone: PipeStatusTone.success,
          );
        case MarketplaceAccountSwitcherActionKind.openRole:
          break;
      }
    } catch (error) {
      if (mounted) {
        PipeFeedback.show(
          context,
          message: profileOperationErrorMessage(
            error,
            fallback:
                'The account selection could not be switched right now. Please try again.',
          ),
          tone: PipeStatusTone.error,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _primaryCommunityField() {
    final missing = _didAttemptSave && _primaryCommunityLocation == null;
    return Container(
      key: _communityKey,
      margin: const EdgeInsets.only(bottom: 11),
      decoration: _missingDecoration(missing),
      padding: const EdgeInsets.all(10),
      child: MarketplacePrimaryCommunitySelector(
        selected: _primaryCommunityLocation,
        initialQuery: _community.text,
        enabled: !_saving,
        onQueryChanged: _primaryCommunityQueryChanged,
        onSelected: _applyPrimaryCommunity,
      ),
    );
  }

  void _primaryCommunityQueryChanged(String query) {
    final selectedLabel = _primaryCommunityLocation == null
        ? ''
        : primaryCommunityLabel(_primaryCommunityLocation!);
    setState(() {
      _community.text = query;
      if (selectedLabel.isNotEmpty && query.trim() != selectedLabel) {
        _primaryCommunityLocation = null;
      }
    });
    _scheduleLiveDraftSave();
  }

  void _applyPrimaryCommunity(MarketplaceLocation selected) {
    final normalized = normalizePrimaryCommunityLocation(selected);
    setState(() {
      _primaryCommunityLocation = normalized;
      _community.text = primaryCommunityLabel(normalized);
    });
    _scheduleLiveDraftSave(immediate: true);
  }

  Widget _sectionLabel(IconData icon, String title, String subtitle) => Padding(
        padding: const EdgeInsets.fromLTRB(0, 4, 0, 11),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: PipeBuyerColors.orangeSoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 18, color: PipeBuyerColors.orange),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 11,
                      color: PipeBuyerColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _field(
    TextEditingController controller,
    String label, {
    String? hint,
    bool required = false,
    bool completionRequired = false,
    GlobalKey? fieldKey,
    int maxLines = 1,
    int? minLines,
    int? maxLength,
    TextInputType? keyboard,
  }) {
    final showMissingHighlight =
        _didAttemptSave && completionRequired && controller.text.trim().isEmpty;
    return Padding(
      key: fieldKey,
      padding: const EdgeInsets.only(bottom: 11),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        minLines: minLines,
        maxLength: maxLength,
        keyboardType: keyboard,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          helperText: maxLength == null
              ? null
              : 'Describe your products, services, customers and coverage area.',
          enabledBorder: showMissingHighlight
              ? OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: PipeBuyerColors.orange,
                    width: 1.8,
                  ),
                )
              : null,
        ),
        onChanged: (_) => _profileFieldChanged(),
        validator: required
            ? (v) => v == null || v.trim().isEmpty ? 'Required' : null
            : null,
      ),
    );
  }

  BoxDecoration? _missingDecoration(bool missing) => missing
      ? BoxDecoration(
          border: Border.all(color: PipeBuyerColors.orange, width: 1.8),
          borderRadius: BorderRadius.circular(12),
        )
      : BoxDecoration(
          border: Border.all(color: PipeBuyerColors.line),
          borderRadius: BorderRadius.circular(12),
        );

  Widget _missingBorder(bool missing, Widget child) => Container(
        decoration: missing
            ? BoxDecoration(
                border: Border.all(color: PipeBuyerColors.orange, width: 1.8),
                borderRadius: BorderRadius.circular(12),
              )
            : null,
        padding: missing ? const EdgeInsets.all(2) : EdgeInsets.zero,
        child: child,
      );

  Widget _savedLocationsSection() => Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_savedLocations.isEmpty)
              OutlinedButton.icon(
                onPressed: _addSavedLocation,
                icon: const Icon(Icons.add_location_alt_outlined),
                label: const Text('Add first saved location'),
              )
            else ...[
              ..._savedLocations.map((data) {
                final location = MarketplaceLocation.fromPrivateData(data);
                final purpose = '${data['purpose'] ?? 'saved_location'}';
                return Card(
                  child: ListTile(
                    leading: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: PipeBuyerColors.orangeSoft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        _locationPurposeIcon(purpose),
                        color: PipeBuyerColors.orange,
                        size: 19,
                      ),
                    ),
                    title: Text(
                      location.publicName,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    subtitle:
                        Text('${_purposeLabel(purpose)} • Private exact pin'),
                    onTap: () => _editSavedLocation(data, location),
                    trailing: IconButton(
                      tooltip: 'Remove location',
                      onPressed: () => _removeSavedLocation('${data['id']}'),
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ),
                );
              }),
              const SizedBox(height: 6),
              OutlinedButton.icon(
                onPressed: _addSavedLocation,
                icon: const Icon(Icons.add_location_alt_outlined),
                label: const Text('Add another location'),
              ),
            ],
          ],
        ),
      );

  Future<void> _addSavedLocation() async {
    final purpose = await showDialog<String>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: const Text('What kind of location is this?'),
        children: [
          _purposeOption(
            dialogContext,
            'business_yard',
            'Business yard or shop',
          ),
          _purposeOption(
            dialogContext,
            'remote_site',
            'Remote lease or work site',
          ),
          _purposeOption(dialogContext, 'storage', 'Storage or pipe location'),
          _purposeOption(
            dialogContext,
            'personal_sale_area',
            'Personal sale or pickup area',
          ),
          _purposeOption(
            dialogContext,
            'observed_interest',
            'Place where I saw something of interest',
          ),
        ],
      ),
    );
    if (purpose == null || !mounted) return;
    final location = await MarketplaceLocationPicker.show(
      context,
      null,
      title: 'Add ${_purposeLabel(purpose)}',
    );
    if (location == null || !mounted) return;
    try {
      await _repo.saveLocation(
        location: location.privateData(FirebaseAuth.instance.currentUser!.uid),
        purpose: purpose,
      );
      await _reloadSavedLocations();
      if (mounted) {
        PipeFeedback.show(
          context,
          message: 'Saved location added.',
          tone: PipeStatusTone.success,
        );
      }
    } catch (error) {
      if (mounted) {
        PipeFeedback.show(
          context,
          message: profileOperationErrorMessage(
            error,
            fallback:
                'This location could not be saved. Check your connection and try again.',
          ),
          tone: PipeStatusTone.error,
        );
      }
    }
  }

  Widget _purposeOption(BuildContext context, String value, String label) =>
      SimpleDialogOption(
        onPressed: () => Navigator.pop(context, value),
        child: Text(label),
      );

  Future<void> _editSavedLocation(
    Map<String, dynamic> data,
    MarketplaceLocation location,
  ) async {
    final updated = await MarketplaceLocationPicker.show(
      context,
      location,
      title: 'Move or edit saved location',
    );
    if (updated == null || !mounted) return;
    try {
      await _repo.saveLocation(
        id: '${data['id']}',
        location: updated.privateData(FirebaseAuth.instance.currentUser!.uid),
        purpose: '${data['purpose'] ?? 'saved_location'}',
      );
      await _reloadSavedLocations();
      if (mounted) {
        PipeFeedback.show(
          context,
          message: 'Saved location updated.',
          tone: PipeStatusTone.success,
        );
      }
    } catch (error) {
      if (mounted) {
        PipeFeedback.show(
          context,
          message: profileOperationErrorMessage(
            error,
            fallback:
                'This location could not be updated. Check your connection and try again.',
          ),
          tone: PipeStatusTone.error,
        );
      }
    }
  }

  Future<void> _removeSavedLocation(String id) async {
    try {
      await _repo.deleteLocation(id);
      await _reloadSavedLocations();
      if (mounted) {
        PipeFeedback.show(
          context,
          message: 'Saved location removed.',
          tone: PipeStatusTone.success,
        );
      }
    } catch (error) {
      if (mounted) {
        PipeFeedback.show(
          context,
          message: profileOperationErrorMessage(
            error,
            fallback: 'This location could not be removed. Please try again.',
          ),
          tone: PipeStatusTone.error,
        );
      }
    }
  }

  Future<void> _reloadSavedLocations() async {
    final values = await _repo.loadSavedLocations();
    if (mounted) {
      setState(() {
        _savedLocations = values;
        if (values.isNotEmpty) _showSavedLocations = true;
      });
    }
  }

  String _purposeLabel(String purpose) => switch (purpose) {
        'business_yard' => 'Business yard',
        'remote_site' => 'Remote site',
        'storage' => 'Storage / pipe location',
        'personal_sale_area' => 'Personal sale area',
        'observed_interest' => 'Observed interest',
        _ => 'Saved location',
      };

  IconData _locationPurposeIcon(String purpose) => switch (purpose) {
        'business_yard' => Icons.warehouse_outlined,
        'remote_site' => Icons.oil_barrel_outlined,
        'storage' => Icons.inventory_2_outlined,
        'personal_sale_area' => Icons.home_work_outlined,
        'observed_interest' => Icons.visibility_outlined,
        _ => Icons.location_on_outlined,
      };

  Future<bool> _validateProfile(GlobalKey<FormState> formKey) async {
    setState(() => _didAttemptSave = true);
    formKey.currentState?.validate();
    final missing = _missingProfileItems;
    if (missing.isEmpty) return true;
    PipeFeedback.show(
      context,
      message: incompleteProfileMessage(missing.map((item) => item.$1)),
      tone: PipeStatusTone.warning,
    );
    await _goToMissing(missing.first.$2, stepIndex: missing.first.$3);
    return false;
  }

  Future<void> _savePersonal() async {
    if (!await _validateProfile(_personalKey)) return;
    final primaryCommunity = _primaryCommunityLocation!;
    await _save(
      () => _repo.savePersonal(
        {
          'display_name': _displayName.text.trim(),
          'phone_number': _phone.text.trim(),
          'baseCommunity': primaryCommunityLabel(primaryCommunity),
          'sellerBio': _personalBio.text.trim(),
          'preferredContact': _preferredContact,
          'personalProfileComplete': true,
          'profileComplete': _accountType == 'personal',
          'profileCompletion': 100,
        },
        primaryCommunity: primaryCommunity,
        photoUrl: _photoUrl,
      ),
    );
  }

  Future<void> _saveBusiness() async {
    if (!await _validateProfile(_businessKey)) return;
    final cleanId = _activeBusinessProfileId.trim().isEmpty
        ? 'primary'
        : _activeBusinessProfileId.trim();
    final values = <String, dynamic>{
      'publicName': _businessName.text.trim(),
      'legalName': _legalBusinessName.text.trim(),
      'publicPhone': _businessPhone.text.trim(),
      'publicEmail': _businessEmail.text.trim(),
      'website': _website.text.trim(),
      'serviceArea': _serviceAreaSelection?.toMap(),
      'serviceAreaLabel': _serviceArea.text.trim(),
      'serviceCountryCodes':
          _serviceAreaSelection?.countryCodes ?? const <String>[],
      'serviceRegionKeys':
          _serviceAreaSelection?.regionKeys ?? const <String>[],
      'servicePlaceKeys': _serviceAreaSelection?.placeKeys ?? const <String>[],
      'privateAddress': _businessAddress.text.trim(),
      'yardLocation': _businessYardLocation
          ?.privateData(FirebaseAuth.instance.currentUser!.uid),
      'description': _businessBio.text.trim(),
      'businessProfileComplete': true,
      'profileCompletion': 100,
    };
    await _save(() async {
      await _repo.saveBusiness(
        values,
        businessProfileId: cleanId,
        photoUrl: _photoUrl,
      );
      final updated = MarketplaceBusinessProfileEntry.fromMap(cleanId, values);
      final next = <MarketplaceBusinessProfileEntry>[
        for (final item in _businessProfiles)
          if (item.id == cleanId) updated else item,
        if (_businessProfiles.every((item) => item.id != cleanId)) updated,
      ];
      if (mounted) {
        setState(() {
          _activeBusinessProfileId = cleanId;
          _businessProfiles = next;
        });
      }
    });
  }

  Future<void> _save(Future<void> Function() action) async {
    _draftDebounce?.cancel();
    setState(() => _saving = true);
    try {
      await action();
      if (mounted) {
        setState(() {
          _profileAlreadyComplete = true;
          _draftSaveState = ProfileDraftSaveState.saved;
          _lastDraftSavedAt = DateTime.now();
        });
        PipeFeedback.show(
          context,
          message: 'Profile completed and saved.',
          tone: PipeStatusTone.success,
        );
        if (widget.onboarding) {
          await Future<void>.delayed(const Duration(milliseconds: 350));
          if (mounted) Navigator.of(context).pop(true);
        }
      }
    } catch (error) {
      if (mounted) {
        PipeFeedback.show(
          context,
          message: profileOperationErrorMessage(
            error,
            fallback:
                'Your profile could not be saved right now. Your live draft is still safe.',
          ),
          tone: PipeStatusTone.error,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _profileFieldChanged() {
    setState(() {});
    _scheduleLiveDraftSave();
  }

  void _scheduleLiveDraftSave({bool immediate = false}) {
    _draftDebounce?.cancel();
    if (FirebaseAuth.instance.currentUser == null || !_profileSourceLoaded) {
      return;
    }
    if (mounted) {
      setState(() => _draftSaveState = ProfileDraftSaveState.saving);
    }
    if (immediate) {
      unawaited(_flushLiveDraft());
      return;
    }
    _draftDebounce = Timer(const Duration(milliseconds: 650), () {
      unawaited(_flushLiveDraft());
    });
  }

  Future<void> _flushLiveDraft() async {
    if (FirebaseAuth.instance.currentUser == null) return;
    final payload = _buildDraftPayload();
    final completion = _profileCompletion;
    try {
      await _repo.saveLiveDraft(
        accountType: _accountType,
        step: _currentStep,
        completion: completion,
        draftPayload: payload,
        photoUrl: _photoUrl,
      );
      if (mounted) {
        setState(() {
          _draftSaveState = ProfileDraftSaveState.saved;
          _lastDraftSavedAt = DateTime.now();
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _draftSaveState = ProfileDraftSaveState.localSaved);
      }
    }
  }
}

class _AccountModeOptionCard extends StatelessWidget {
  const _AccountModeOptionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: selected ? PipeBuyerColors.orangeSoft : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected ? PipeBuyerColors.orange : PipeBuyerColors.line,
                width: selected ? 1.8 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    icon,
                    color: selected
                        ? PipeBuyerColors.orange
                        : PipeBuyerColors.slate,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 13.5,
                              ),
                            ),
                          ),
                          if (selected) ...[
                            const SizedBox(width: 5),
                            const Icon(
                              Icons.check_circle_rounded,
                              size: 15,
                              color: PipeBuyerColors.orange,
                            ),
                          ],
                        ],
                      ),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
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
      );
}

class _CompletionNotice extends StatelessWidget {
  const _CompletionNotice({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF4E5),
          border: Border.all(color: const Color(0xFFFF9A36)),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.account_circle_outlined, color: Color(0xFFE56F00)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      );
}

class _PrivacyNotice extends StatelessWidget {
  const _PrivacyNotice({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: PipeBuyerColors.industrialBlue.withValues(alpha: .075),
          border: Border.all(
            color: PipeBuyerColors.industrialBlue.withValues(alpha: .16),
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.verified_user_outlined,
              color: PipeBuyerColors.industrialBlue,
            ),
            const SizedBox(width: 9),
            Expanded(child: Text(text, style: const TextStyle(fontSize: 12))),
          ],
        ),
      );
}
