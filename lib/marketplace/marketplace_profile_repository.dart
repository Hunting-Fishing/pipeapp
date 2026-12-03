import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'marketplace_account_role_switcher.dart';
import 'marketplace_location.dart';
import 'marketplace_profile_community.dart';
import 'regional_phone_field.dart';

class MarketplaceProfileRepository {
  MarketplaceProfileRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  static String localDraftKeyForUid(String uid) =>
      'pipebuyer.profile_draft.$uid';

  String get _uid {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) throw StateError('Sign in to save a profile.');
    return uid;
  }

  /// Ensures a newly signed-up or federated (Google) user has both a valid
  /// `users/{uid}` document and a seeded `public_seller_profiles/{uid}` (or
  /// `public_business_profiles/{uid}`) projection so their display name and
  /// OAuth avatar render immediately across listings and storefronts.
  ///
  /// Returns `true` if the user's marketplace profile is already complete.
  static Future<bool> ensureAuthUserSeeded(
    User user, {
    FirebaseFirestore? firestore,
    String preferredAccountType = 'personal',
    String? displayNameOverride,
    String? businessName,
    String? pendingPhoneE164,
    String? fallbackEmail,
  }) async {
    final db = firestore ?? FirebaseFirestore.instance;
    final uid = user.uid;
    final cleanAccountType =
        preferredAccountType == 'business' ? 'business' : 'personal';
    final resolvedName = (displayNameOverride ?? user.displayName ?? '').trim();
    final resolvedPhoto = (user.photoURL ?? '').trim();
    final resolvedEmail = (user.email ?? fallbackEmail ?? '').trim();
    final resolvedPhone = normalizePhoneNumber(
      pendingPhoneE164 ?? user.phoneNumber ?? '',
    );

    final userRef = db.collection('users').doc(uid);
    final sellerRef = db.collection('public_seller_profiles').doc(uid);
    final businessRef = db.collection('public_business_profiles').doc(uid);
    final privateBusinessRef = db.collection('business_private').doc(uid);

    final snapshots = await Future.wait([
      userRef.get(),
      sellerRef.get(),
    ]);
    final userSnapshot = snapshots[0];
    final sellerSnapshot = snapshots[1];
    final existingUser = userSnapshot.data() ?? const <String, dynamic>{};
    final existingSeller = sellerSnapshot.data() ?? const <String, dynamic>{};

    final batch = db.batch();
    var hasWrites = false;

    if (!userSnapshot.exists) {
      batch.set(userRef, {
        'uid': uid,
        'email': resolvedEmail,
        'display_name': resolvedName,
        if (resolvedPhoto.isNotEmpty) 'photo_url': resolvedPhoto,
        if (resolvedPhone.isNotEmpty) 'pendingPhoneE164': resolvedPhone,
        'accountType': cleanAccountType,
        'roleVersion': 0,
        'signupRegion': 'unknown',
        'profileComplete': false,
        'profileCompletion': resolvedName.isNotEmpty ? 25 : 0,
        'accountVerified': false,
        'userScore': 70,
        'userScoreStanding': 'new',
        'created_time': FieldValue.serverTimestamp(),
      });
      hasWrites = true;
    } else {
      final userPatch = <String, dynamic>{};
      final currentAccountType = '${existingUser['accountType'] ?? ''}'.trim();
      if (currentAccountType != 'personal' &&
          currentAccountType != 'business') {
        userPatch['accountType'] = 'personal';
      }
      if ('${existingUser['display_name'] ?? ''}'.trim().isEmpty &&
          resolvedName.isNotEmpty) {
        userPatch['display_name'] = resolvedName;
      }
      if ('${existingUser['photo_url'] ?? ''}'.trim().isEmpty &&
          resolvedPhoto.isNotEmpty) {
        userPatch['photo_url'] = resolvedPhoto;
      }
      if ('${existingUser['email'] ?? ''}'.trim().isEmpty &&
          resolvedEmail.isNotEmpty) {
        userPatch['email'] = resolvedEmail;
      }
      if (userPatch.isNotEmpty) {
        userPatch['accountType'] =
            userPatch['accountType'] ?? currentAccountType;
        batch.set(userRef, userPatch, SetOptions(merge: true));
        hasWrites = true;
      }
    }

    final effectiveAccountType = userSnapshot.exists
        ? ('${existingUser['accountType'] ?? ''}'.trim() == 'business'
            ? 'business'
            : 'personal')
        : cleanAccountType;

    if (effectiveAccountType == 'business') {
      final cleanBizName = (businessName ?? '').trim();
      if (!userSnapshot.exists && cleanBizName.isNotEmpty) {
        batch.set(
          businessRef,
          {
            'ownerUid': uid,
            'publicName': cleanBizName,
            if (resolvedPhoto.isNotEmpty) 'photoUrl': resolvedPhoto,
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        );
        batch.set(
          privateBusinessRef,
          {
            'ownerUid': uid,
            'memberUids': [uid],
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        );
        hasWrites = true;
      }
    } else {
      final sellerPatch = <String, dynamic>{};
      final existingSellerName =
          '${existingSeller['displayName'] ?? ''}'.trim();
      final existingSellerPhoto = '${existingSeller['photoUrl'] ?? ''}'.trim();
      final fallbackName =
          '${existingUser['display_name'] ?? resolvedName}'.trim();
      final fallbackPhoto =
          '${existingUser['photo_url'] ?? resolvedPhoto}'.trim();

      if (!sellerSnapshot.exists) {
        sellerPatch['ownerUid'] = uid;
        if (fallbackName.isNotEmpty) sellerPatch['displayName'] = fallbackName;
        if (fallbackPhoto.isNotEmpty) sellerPatch['photoUrl'] = fallbackPhoto;
        sellerPatch['createdAt'] = FieldValue.serverTimestamp();
        sellerPatch['updatedAt'] = FieldValue.serverTimestamp();
      } else {
        if (existingSellerName.isEmpty && fallbackName.isNotEmpty) {
          sellerPatch['displayName'] = fallbackName;
        }
        if (existingSellerPhoto.isEmpty && fallbackPhoto.isNotEmpty) {
          sellerPatch['photoUrl'] = fallbackPhoto;
        }
        if (sellerPatch.isNotEmpty) {
          sellerPatch['ownerUid'] = uid;
          sellerPatch['updatedAt'] = FieldValue.serverTimestamp();
        }
      }
      if (sellerPatch.isNotEmpty) {
        batch.set(sellerRef, sellerPatch, SetOptions(merge: true));
        hasWrites = true;
      }
    }

    if (hasWrites) {
      await batch.commit();
    }

    if (!userSnapshot.exists) return false;
    return existingUser['profileComplete'] == true ||
        ((existingUser['profileCompletion'] as num?)?.toInt() ?? 0) >= 100;
  }

  Future<Map<String, dynamic>> loadPersonal() async =>
      (await _firestore.collection('users').doc(_uid).get()).data() ?? {};

  Future<Map<String, dynamic>> loadPublicSeller() async =>
      (await _firestore.collection('public_seller_profiles').doc(_uid).get())
          .data() ??
      {};

  static dynamic _encodeDraftJson(dynamic value) {
    if (value is GeoPoint) {
      return <String, dynamic>{
        '__geo__': true,
        'lat': value.latitude,
        'lng': value.longitude,
      };
    }
    if (value is Timestamp) {
      return <String, dynamic>{
        '__ts__': value.millisecondsSinceEpoch,
      };
    }
    if (value is FieldValue) return null;
    if (value is Map) {
      return <String, dynamic>{
        for (final entry in value.entries)
          if (entry.value is! FieldValue)
            '${entry.key}': _encodeDraftJson(entry.value),
      };
    }
    if (value is Iterable) {
      return value
          .where((item) => item is! FieldValue)
          .map(_encodeDraftJson)
          .toList();
    }
    return value;
  }

  static dynamic _decodeDraftJson(dynamic value) {
    if (value is Map) {
      if (value['__geo__'] == true &&
          value['lat'] is num &&
          value['lng'] is num) {
        return GeoPoint(
          (value['lat'] as num).toDouble(),
          (value['lng'] as num).toDouble(),
        );
      }
      if (value['__ts__'] is num) {
        return Timestamp.fromMillisecondsSinceEpoch(
          (value['__ts__'] as num).toInt(),
        );
      }
      return <String, dynamic>{
        for (final entry in value.entries)
          '${entry.key}': _decodeDraftJson(entry.value),
      };
    }
    if (value is Iterable) {
      return value.map(_decodeDraftJson).toList();
    }
    return value;
  }

  @visibleForTesting
  static Map<String, dynamic> roundTripDraftJson(Map<String, dynamic> draft) {
    final raw = jsonEncode(_encodeDraftJson(draft));
    final decoded = _decodeDraftJson(jsonDecode(raw));
    return Map<String, dynamic>.from(decoded as Map);
  }

  Future<Map<String, dynamic>?> loadLocalDraft() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(localDraftKeyForUid(uid));
      if (raw == null || raw.trim().isEmpty) return null;
      final decoded = _decodeDraftJson(jsonDecode(raw));
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    } catch (_) {}
    return null;
  }

  Future<void> saveLocalDraft(Map<String, dynamic> draft) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        localDraftKeyForUid(uid),
        jsonEncode(_encodeDraftJson(draft)),
      );
    } catch (_) {}
  }

  Future<void> clearLocalDraft() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(localDraftKeyForUid(uid));
    } catch (_) {}
  }

  /// Persists in-progress profile fields live as a draft in both local storage
  /// and Firestore (`users/{uid}.profileDraft`), plus safe public display name
  /// and avatar fields, without prematurely marking an incomplete profile as
  /// `profileComplete: true`.
  Future<void> saveLiveDraft({
    required String accountType,
    required int step,
    required int completion,
    required Map<String, dynamic> draftPayload,
    String photoUrl = '',
  }) async {
    final cleanAccountType =
        accountType == 'business' ? 'business' : 'personal';
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final fullLocalDraft = <String, dynamic>{
      ...draftPayload,
      'accountType': cleanAccountType,
      'step': step,
      'completion': completion.clamp(0, 100),
      if (photoUrl.trim().isNotEmpty) 'photoUrl': photoUrl.trim(),
      'updatedAtMs': nowMs,
    };
    await saveLocalDraft(fullLocalDraft);

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    final userRef = _firestore.collection('users').doc(uid);
    final sellerRef = _firestore.collection('public_seller_profiles').doc(uid);
    final displayName = '${draftPayload['displayName'] ?? ''}'.trim();
    final phoneRaw = '${draftPayload['phone'] ?? ''}'.trim();
    final normalizedPhone = normalizePhoneNumber(phoneRaw);
    final verifiedPhone = normalizePhoneNumber(
      FirebaseAuth.instance.currentUser?.phoneNumber ?? '',
    );
    final personalBio = '${draftPayload['personalBio'] ?? ''}'.trim();
    final preferredContact =
        '${draftPayload['preferredContact'] ?? 'In-app message'}'.trim();
    final cleanPhoto = photoUrl.trim();

    await _firestore.runTransaction((transaction) async {
      final userSnapshot = await transaction.get(userRef);
      final userValues = <String, dynamic>{
        'uid': uid,
        'accountType': cleanAccountType,
        'profileDraft': fullLocalDraft,
        'profileDraftStep': step,
        'profileDraftUpdatedAt': FieldValue.serverTimestamp(),
        'profileCompletion': completion.clamp(0, 100),
        'profileCompletionUpdatedAt': FieldValue.serverTimestamp(),
      };
      if (cleanAccountType == 'personal') {
        if (displayName.isNotEmpty) {
          userValues['display_name'] = displayName;
        }
        if (personalBio.isNotEmpty) {
          userValues['sellerBio'] = personalBio;
        }
        if (preferredContact.isNotEmpty) {
          userValues['preferredContact'] = preferredContact;
        }
        if (normalizedPhone.length >= 8 && normalizedPhone != verifiedPhone) {
          userValues['pendingPhoneE164'] = normalizedPhone;
        }
      }
      if (cleanPhoto.startsWith('http')) {
        userValues['photo_url'] = cleanPhoto;
      }
      if (!userSnapshot.exists) {
        userValues.addAll({
          'userScore': 70,
          'accountVerified': false,
          'profileComplete': false,
        });
      }
      transaction.set(userRef, userValues, SetOptions(merge: true));

      if (cleanAccountType == 'personal' &&
          (displayName.isNotEmpty || cleanPhoto.startsWith('http'))) {
        transaction.set(
          sellerRef,
          {
            'ownerUid': uid,
            if (displayName.isNotEmpty) 'displayName': displayName,
            if (cleanPhoto.startsWith('http')) 'photoUrl': cleanPhoto,
            if (personalBio.isNotEmpty) 'description': personalBio,
            'updatedAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        );
      }
    });
  }

  Future<void> requestRoleSync(String accountType) =>
      _firestore.collection('users').doc(_uid).set({
        'accountType': accountType,
        'roleSyncRequestedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

  Future<void> changeAccountType(String accountType) {
    if (accountType != 'personal' && accountType != 'business') {
      throw ArgumentError.value(accountType, 'accountType');
    }
    final uid = _uid;
    final userRef = _firestore.collection('users').doc(uid);
    return _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(userRef);
      final values = <String, dynamic>{
        'accountType': accountType,
        'profileComplete': false,
        'roleVersion': 0,
        'accountTypeChangedAt': FieldValue.serverTimestamp(),
        'roleSyncRequestedAt': FieldValue.serverTimestamp(),
      };
      if (!snapshot.exists) {
        values.addAll({
          'uid': uid,
          'userScore': 70,
          'accountVerified': false,
        });
      }
      transaction.set(userRef, values, SetOptions(merge: true));
    });
  }

  Future<void> updateProfileCompletion(int completion) {
    final uid = _uid;
    final userRef = _firestore.collection('users').doc(uid);
    return _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(userRef);
      final existingType = '${snapshot.data()?['accountType'] ?? ''}'.trim();
      final values = <String, dynamic>{
        'accountType': existingType == 'business' ? 'business' : 'personal',
        'profileCompletion': completion.clamp(0, 100),
        'profileCompletionUpdatedAt': FieldValue.serverTimestamp(),
      };
      if (!snapshot.exists) {
        values.addAll({
          'uid': uid,
          'userScore': 70,
          'accountVerified': false,
          'profileComplete': false,
        });
      }
      transaction.set(userRef, values, SetOptions(merge: true));
    });
  }

  Future<void> saveAvatarUrl(String photoUrl) async {
    final batch = _firestore.batch();
    batch.set(
        _firestore.collection('public_seller_profiles').doc(_uid),
        {
          'ownerUid': _uid,
          'photoUrl': photoUrl,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true));
    batch.set(
        _firestore.collection('public_business_profiles').doc(_uid),
        {
          'ownerUid': _uid,
          'photoUrl': photoUrl,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true));
    await batch.commit();
    try {
      await _firestore.collection('users').doc(_uid).set({
        'photo_url': photoUrl,
        'profileUpdatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } on FirebaseException {
      // Legacy user documents may not yet satisfy the current private-profile
      // schema. The public marketplace avatar has still saved successfully.
    }
    try {
      await FirebaseAuth.instance.currentUser?.updatePhotoURL(photoUrl);
    } on FirebaseAuthException {
      // Firestore is the marketplace source of truth. An auth-profile refresh
      // can fail for an older session without invalidating the saved avatar.
    }
  }

  Future<String> loadPublicAvatarUrl() async {
    final profile =
        await _firestore.collection('public_seller_profiles').doc(_uid).get();
    return '${profile.data()?['photoUrl'] ?? ''}'.trim();
  }

  Future<List<Map<String, dynamic>>> loadSavedLocations() async {
    final snapshot = await _firestore
        .collection('users')
        .doc(_uid)
        .collection('saved_locations')
        .orderBy('createdAt')
        .get();
    return snapshot.docs.map((doc) => {'id': doc.id, ...doc.data()}).toList();
  }

  Future<void> saveLocation({
    required Map<String, dynamic> location,
    required String purpose,
    String? id,
  }) async {
    final ref = _firestore
        .collection('users')
        .doc(_uid)
        .collection('saved_locations')
        .doc(id);
    await ref.set({
      ...location,
      'ownerUid': _uid,
      'purpose': purpose,
      'notifyNearby': purpose == 'observed_interest',
      'notifyRadiusKm': 50,
      'updatedAt': FieldValue.serverTimestamp(),
      if (id == null) 'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> deleteLocation(String id) => _firestore
      .collection('users')
      .doc(_uid)
      .collection('saved_locations')
      .doc(id)
      .delete();

  Future<void> savePersonal(
    Map<String, dynamic> values, {
    required MarketplaceLocation primaryCommunity,
    String? photoUrl,
  }) async {
    final uid = _uid;
    final phone = normalizePhoneNumber('${values['phone_number'] ?? ''}');
    final verifiedPhone = normalizePhoneNumber(
        FirebaseAuth.instance.currentUser?.phoneNumber ?? '');
    final normalizedCommunity =
        normalizePrimaryCommunityLocation(primaryCommunity);
    final publicCommunity = primaryCommunityPublicData(normalizedCommunity);
    final cleanPhoto =
        (photoUrl ?? FirebaseAuth.instance.currentUser?.photoURL ?? '').trim();
    values = {...values}
      ..remove('phone_number')
      ..remove('phoneE164');
    final userRef = _firestore.collection('users').doc(uid);
    final publicRef = _firestore.collection('public_seller_profiles').doc(uid);
    await _firestore.runTransaction((transaction) async {
      final userSnapshot = await transaction.get(userRef);
      final userValues = <String, dynamic>{
        ...values,
        'uid': uid,
        'accountType': 'personal',
        if (cleanPhoto.startsWith('http')) 'photo_url': cleanPhoto,
        'baseCommunity': primaryCommunityLabel(normalizedCommunity),
        'primaryCommunityLocation':
            primaryCommunityPrivateData(normalizedCommunity, uid),
        'profileUpdatedAt': FieldValue.serverTimestamp(),
        if (userSnapshot.exists) 'profileDraft': FieldValue.delete(),
      };
      if (!userSnapshot.exists) {
        userValues.addAll({
          'userScore': 70,
          'accountVerified': false,
        });
      }
      if (phone.isNotEmpty && phone != verifiedPhone) {
        userValues['pendingPhoneE164'] = phone;
      } else if (userSnapshot.exists) {
        userValues['pendingPhoneE164'] = FieldValue.delete();
      }
      transaction.set(userRef, userValues, SetOptions(merge: true));
      transaction.set(
          publicRef,
          {
            'ownerUid': uid,
            'displayName': values['display_name'],
            if (cleanPhoto.startsWith('http')) 'photoUrl': cleanPhoto,
            'description': values['sellerBio'],
            'baseCommunity': primaryCommunityLabel(normalizedCommunity),
            'primaryCommunity': publicCommunity,
            'primaryCommunityGeoPoint': publicCommunity['publicGeoPoint'],
            'primaryCommunityTown': publicCommunity['nearestTown'],
            'primaryCommunityRegion': publicCommunity['region'],
            'primaryCommunityCountry': publicCommunity['country'],
            'updatedAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true));
    });
    try {
      final nextDisplayName = '${values['display_name'] ?? ''}'.trim();
      if (nextDisplayName.isNotEmpty &&
          FirebaseAuth.instance.currentUser?.displayName != nextDisplayName) {
        await FirebaseAuth.instance.currentUser
            ?.updateDisplayName(nextDisplayName);
      }
    } catch (_) {}
    await clearLocalDraft();
  }

  Future<Map<String, dynamic>> loadPublicBusiness() async =>
      (await _firestore.collection('public_business_profiles').doc(_uid).get())
          .data() ??
      {};

  Future<Map<String, dynamic>> loadPrivateBusiness() async =>
      (await _firestore.collection('business_private').doc(_uid).get())
          .data() ??
      {};

  Future<void> saveBusiness(
    Map<String, dynamic> values, {
    String businessProfileId = 'primary',
    String? photoUrl,
  }) async {
    final uid = _uid;
    final cleanProfileId =
        businessProfileId.trim().isEmpty ? 'primary' : businessProfileId.trim();
    final cleanPhoto = (photoUrl ?? '').trim();
    final publicRef =
        _firestore.collection('public_business_profiles').doc(uid);
    final privateRef = _firestore.collection('business_private').doc(uid);
    final userRef = _firestore.collection('users').doc(uid);
    await _firestore.runTransaction((transaction) async {
      final userSnapshot = await transaction.get(userRef);
      final existingUser = userSnapshot.data() ?? const <String, dynamic>{};
      final existingRoster = existingUser['businessProfiles'];
      final nextRoster = existingRoster is Map
          ? Map<String, dynamic>.from(existingRoster)
          : <String, dynamic>{};
      nextRoster[cleanProfileId] = <String, dynamic>{
        'id': cleanProfileId,
        'publicName': values['publicName'],
        'legalName': values['legalName'],
        'publicPhone': values['publicPhone'],
        'publicEmail': values['publicEmail'],
        'website': values['website'],
        'serviceArea': values['serviceArea'],
        'serviceAreaLabel': values['serviceAreaLabel'],
        'serviceCountryCodes': values['serviceCountryCodes'],
        'serviceRegionKeys': values['serviceRegionKeys'],
        'servicePlaceKeys': values['servicePlaceKeys'],
        'privateAddress': values['privateAddress'],
        'yardLocation': values['yardLocation'],
        'description': values['description'],
      };
      transaction.set(
        publicRef,
        {
          'publicName': values['publicName'],
          'publicPhone': values['publicPhone'],
          'publicEmail': values['publicEmail'],
          'website': values['website'],
          'serviceArea': values['serviceArea'],
          'serviceAreaLabel': values['serviceAreaLabel'],
          'serviceCountryCodes': values['serviceCountryCodes'],
          'serviceRegionKeys': values['serviceRegionKeys'],
          'servicePlaceKeys': values['servicePlaceKeys'],
          'description': values['description'],
          if (cleanPhoto.startsWith('http')) 'photoUrl': cleanPhoto,
          'ownerUid': uid,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
      transaction.set(
        privateRef,
        {
          'legalName': values['legalName'],
          'privateAddress': values['privateAddress'],
          'yardLocation': values['yardLocation'],
          'ownerUid': uid,
          'memberUids': FieldValue.arrayUnion([uid]),
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
      final userValues = <String, dynamic>{
        'uid': uid,
        'accountType': 'business',
        'activeBusinessProfileId': cleanProfileId,
        'businessProfiles': nextRoster,
        'businessName': values['publicName'],
        'displayName': values['publicName'],
        'display_name': values['publicName'],
        if (cleanPhoto.startsWith('http')) 'photo_url': cleanPhoto,
        'businessProfileComplete': true,
        'profileComplete': true,
        'profileCompletion': values['profileCompletion'],
        'profileUpdatedAt': FieldValue.serverTimestamp(),
        if (userSnapshot.exists) 'profileDraft': FieldValue.delete(),
      };
      if (!userSnapshot.exists) {
        userValues.addAll({
          'userScore': 70,
          'accountVerified': false,
        });
      }
      transaction.set(userRef, userValues, SetOptions(merge: true));
    });
    await clearLocalDraft();
  }

  Future<void> activateBusinessProfile(
    MarketplaceBusinessProfileEntry entry,
  ) async {
    final uid = _uid;
    final cleanId = entry.id.trim().isEmpty ? 'primary' : entry.id.trim();
    final userRef = _firestore.collection('users').doc(uid);
    final publicRef =
        _firestore.collection('public_business_profiles').doc(uid);
    final privateRef = _firestore.collection('business_private').doc(uid);
    await _firestore.runTransaction((transaction) async {
      final userSnapshot = await transaction.get(userRef);
      final existingUser = userSnapshot.data() ?? const <String, dynamic>{};
      final existingRoster = existingUser['businessProfiles'];
      final nextRoster = existingRoster is Map
          ? Map<String, dynamic>.from(existingRoster)
          : <String, dynamic>{};
      nextRoster[cleanId] = entry.toMap();

      if (entry.hasContent) {
        transaction.set(
          publicRef,
          {
            'publicName': entry.publicName,
            'publicPhone': entry.publicPhone,
            'publicEmail': entry.publicEmail,
            'website': entry.website,
            'serviceArea': entry.serviceArea,
            'serviceAreaLabel': entry.serviceAreaLabel,
            'serviceCountryCodes': entry.serviceCountryCodes,
            'serviceRegionKeys': entry.serviceRegionKeys,
            'servicePlaceKeys': entry.servicePlaceKeys,
            'description': entry.description,
            'ownerUid': uid,
            'updatedAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        );
        transaction.set(
          privateRef,
          {
            'legalName': entry.legalName,
            'privateAddress': entry.privateAddress,
            'yardLocation': entry.yardLocation,
            'ownerUid': uid,
            'memberUids': FieldValue.arrayUnion([uid]),
            'updatedAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        );
      }

      final userValues = <String, dynamic>{
        'accountType': 'business',
        'activeBusinessProfileId': cleanId,
        'businessProfiles': nextRoster,
        if (entry.publicName.trim().isNotEmpty)
          'businessName': entry.publicName.trim(),
        'profileComplete': entry.hasContent,
        'roleVersion': 0,
        'accountTypeChangedAt': FieldValue.serverTimestamp(),
        'roleSyncRequestedAt': FieldValue.serverTimestamp(),
      };
      if (!userSnapshot.exists) {
        userValues.addAll({
          'uid': uid,
          'userScore': 70,
          'accountVerified': false,
        });
      }
      transaction.set(userRef, userValues, SetOptions(merge: true));
    });
  }
}
