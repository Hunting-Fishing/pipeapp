import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';

import '../core/design/pipe_buyer_modern_cards.dart';
import '../core/design/pipe_buyer_theme.dart';

class MarketplaceAvatarImage extends StatelessWidget {
  const MarketplaceAvatarImage({
    super.key,
    required this.photoUrl,
    required this.size,
    required this.fallback,
    this.verified = false,
    this.business = false,
    this.borderColor,
  });

  final String photoUrl;
  final double size;
  final Widget fallback;
  final bool verified;
  final bool business;
  final Color? borderColor;

  static final Map<String, Uint8List> _byteCache = {};
  static final Map<String, Future<Uint8List?>> _requestCache = {};

  /// Returns true when [url] points to a Firebase Cloud Storage object that
  /// should be resolved through [FirebaseStorage.refFromURL]. External OAuth
  /// avatars (such as Google `lh3.googleusercontent.com` URLs) are loaded via
  /// standard HTTPS image caching instead.
  static bool isFirebaseStorageUrl(String url) {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return false;
    if (trimmed.startsWith('gs://')) return true;
    final uri = Uri.tryParse(trimmed);
    final host = (uri?.host ?? '').toLowerCase();
    return host == 'firebasestorage.googleapis.com' ||
        host.endsWith('.firebasestorage.app') ||
        host.endsWith('.appspot.com');
  }

  static Future<Uint8List?> loadBytes(String photoUrl) async {
    final trimmed = photoUrl.trim();
    if (!isFirebaseStorageUrl(trimmed)) return null;
    final cached = _byteCache[trimmed];
    if (cached != null) return cached;
    return _requestCache.putIfAbsent(trimmed, () => _download(trimmed));
  }

  static Future<Uint8List?> _download(String photoUrl) async {
    try {
      final bytes = await FirebaseStorage.instance
          .refFromURL(photoUrl)
          .getData(10 * 1024 * 1024)
          .timeout(const Duration(seconds: 12));
      if (bytes != null) _byteCache[photoUrl] = bytes;
      return bytes;
    } catch (_) {
      _requestCache.remove(photoUrl);
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final cleanUrl = photoUrl.trim();
    final ring = borderColor ??
        (verified
            ? PipeBuyerColors.success
            : business
                ? PipeBuyerColors.orange
                : Theme.of(context).dividerColor);
    final innerSize = (size - 4).clamp(0, size).toDouble();
    final businessRadius = BorderRadius.circular((size * .22).clamp(10, 18));

    Widget clipIdentity(Widget child) => business
        ? ClipRRect(borderRadius: businessRadius, child: child)
        : ClipOval(child: child);

    final fallbackSurface = _AvatarSurface(
      business: business,
      child: Center(child: fallback),
    );

    Widget buildAvatarContent() {
      if (cleanUrl.isEmpty ||
          (!cleanUrl.startsWith('https://') &&
              !cleanUrl.startsWith('http://') &&
              !cleanUrl.startsWith('gs://'))) {
        return fallbackSurface;
      }
      if (!isFirebaseStorageUrl(cleanUrl)) {
        return PipeBuyerCachedImage(
          key: ValueKey(cleanUrl),
          imageUrl: cleanUrl,
          width: innerSize,
          height: innerSize,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.high,
          fallback: fallbackSurface,
        );
      }
      return FutureBuilder<Uint8List?>(
        future: loadBytes(cleanUrl),
        builder: (context, snapshot) {
          final bytes = snapshot.data;
          if (bytes != null) {
            return Image.memory(
              bytes,
              key: ValueKey(cleanUrl),
              fit: BoxFit.cover,
              filterQuality: FilterQuality.high,
              gaplessPlayback: true,
            );
          }
          if (snapshot.connectionState != ConnectionState.done) {
            return _AvatarSurface(
              business: business,
              child: const Center(
                child: SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            );
          }
          if (cleanUrl.startsWith('https://') ||
              cleanUrl.startsWith('http://')) {
            return PipeBuyerCachedImage(
              key: ValueKey('net-$cleanUrl'),
              imageUrl: cleanUrl,
              width: innerSize,
              height: innerSize,
              fit: BoxFit.cover,
              filterQuality: FilterQuality.high,
              fallback: fallbackSurface,
            );
          }
          return fallbackSurface;
        },
      );
    }

    final frameDecoration = BoxDecoration(
      shape: business ? BoxShape.rectangle : BoxShape.circle,
      borderRadius: business ? businessRadius : null,
      color: Theme.of(context).cardColor,
      border: Border.all(color: ring, width: verified ? 2.5 : 1.5),
      boxShadow: const [
        BoxShadow(
          color: Color(0x16000000),
          blurRadius: 14,
          offset: Offset(0, 5),
        ),
      ],
    );

    return Semantics(
      image: true,
      label: business
          ? 'Business profile image${verified ? ', verified' : ''}'
          : 'User profile image${verified ? ', verified' : ''}',
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Center(
              child: Container(
                width: size,
                height: size,
                padding: const EdgeInsets.all(2),
                decoration: frameDecoration,
                child: clipIdentity(
                  SizedBox.square(
                    dimension: innerSize,
                    child: buildAvatarContent(),
                  ),
                ),
              ),
            ),
            if (business)
              Positioned(
                left: 5,
                top: 5,
                child: Container(
                  width: size >= 64 ? 22 : 18,
                  height: size >= 64 ? 22 : 18,
                  decoration: BoxDecoration(
                    color: const Color(0xE6111820),
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: Icon(
                    Icons.business_outlined,
                    color: PipeBuyerColors.orange,
                    size: size >= 64 ? 13 : 10,
                  ),
                ),
              ),
            if (verified)
              Positioned(
                right: -1,
                bottom: -1,
                child: Container(
                  width: size >= 56 ? 22 : 18,
                  height: size >= 56 ? 22 : 18,
                  decoration: BoxDecoration(
                    color: PipeBuyerColors.success,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x22000000),
                        blurRadius: 5,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.check_rounded,
                    color: Colors.white,
                    size: size >= 56 ? 14 : 11,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _AvatarSurface extends StatelessWidget {
  const _AvatarSurface({required this.business, required this.child});

  final bool business;
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: business
                ? const [
                    PipeBuyerColors.orangeSoft,
                    Color(0xFFFFF8F1),
                  ]
                : const [
                    Color(0xFFF1F4F7),
                    Color(0xFFE7EBF0),
                  ],
          ),
        ),
        child: child,
      );
}

class MarketplaceStorageMediaImage extends StatelessWidget {
  const MarketplaceStorageMediaImage({
    super.key,
    required this.url,
    required this.fit,
    required this.fallback,
  });

  final String url;
  final BoxFit fit;
  final Widget fallback;

  @override
  Widget build(BuildContext context) {
    final trimmed = url.trim();
    if (!MarketplaceAvatarImage.isFirebaseStorageUrl(trimmed) &&
        (trimmed.startsWith('https://') || trimmed.startsWith('http://'))) {
      return PipeBuyerCachedImage(
        key: ValueKey(trimmed),
        imageUrl: trimmed,
        fit: fit,
        filterQuality: FilterQuality.high,
        fallback: fallback,
      );
    }
    return FutureBuilder<Uint8List?>(
      future: MarketplaceAvatarImage.loadBytes(trimmed),
      builder: (context, snapshot) {
        final bytes = snapshot.data;
        if (bytes != null) {
          return AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: Image.memory(
              bytes,
              key: ValueKey(trimmed),
              fit: fit,
              filterQuality: FilterQuality.high,
              gaplessPlayback: true,
            ),
          );
        }
        if (snapshot.connectionState != ConnectionState.done) {
          return DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  PipeBuyerColors.ink,
                  PipeBuyerColors.graphite,
                ],
              ),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned(
                  right: -30,
                  top: -38,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Color(0x1FFF6A00),
                      shape: BoxShape.circle,
                    ),
                    child: SizedBox.square(dimension: 130),
                  ),
                ),
                const SizedBox.square(
                  dimension: 34,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    color: PipeBuyerColors.orange,
                  ),
                ),
              ],
            ),
          );
        }
        if (trimmed.startsWith('https://') || trimmed.startsWith('http://')) {
          return PipeBuyerCachedImage(
            key: ValueKey('net-media-$trimmed'),
            imageUrl: trimmed,
            fit: fit,
            filterQuality: FilterQuality.high,
            fallback: fallback,
          );
        }
        return fallback;
      },
    );
  }
}

class MarketplaceUserAvatar extends StatefulWidget {
  const MarketplaceUserAvatar({
    super.key,
    required this.userUid,
    required this.size,
    required this.fallback,
    this.photoUrl = '',
    this.verified = false,
    this.business = false,
  });

  final String userUid;
  final double size;
  final Widget fallback;
  final String photoUrl;
  final bool verified;
  final bool business;

  @override
  State<MarketplaceUserAvatar> createState() => _MarketplaceUserAvatarState();
}

class _MarketplaceUserAvatarState extends State<MarketplaceUserAvatar> {
  late Future<String> _photoUrlFuture;

  @override
  void initState() {
    super.initState();
    _photoUrlFuture = _photoUrl();
  }

  @override
  void didUpdateWidget(covariant MarketplaceUserAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.userUid != widget.userUid ||
        oldWidget.photoUrl != widget.photoUrl) {
      _photoUrlFuture = _photoUrl();
    }
  }

  Future<String> _photoUrl() async {
    final directUrl = widget.photoUrl.trim();
    if (directUrl.startsWith('http')) return directUrl;
    if (widget.userUid.isEmpty) return '';
    final authUser = FirebaseAuth.instance.currentUser;
    if (authUser?.uid == widget.userUid &&
        (authUser?.photoURL ?? '').trim().startsWith('http')) {
      return authUser!.photoURL!.trim();
    }
    final firestore = FirebaseFirestore.instance;
    final profiles = await Future.wait([
      firestore
          .collection('public_business_profiles')
          .doc(widget.userUid)
          .get()
          .timeout(const Duration(seconds: 6))
          .then<Map<String, dynamic>?>((value) => value.data())
          .catchError((_) => null),
      firestore
          .collection('public_seller_profiles')
          .doc(widget.userUid)
          .get()
          .timeout(const Duration(seconds: 6))
          .then<Map<String, dynamic>?>((value) => value.data())
          .catchError((_) => null),
    ]);
    for (final profile in profiles) {
      final url =
          '${profile?['photoUrl'] ?? profile?['avatarUrl'] ?? profile?['photo_url'] ?? ''}'
              .trim();
      if (url.startsWith('http')) return url;
    }
    try {
      final listingSnap = await firestore
          .collection('public_listings')
          .where('sellerUid', isEqualTo: widget.userUid)
          .limit(1)
          .get()
          .timeout(const Duration(seconds: 5));
      if (listingSnap.docs.isNotEmpty) {
        final listingPhoto =
            '${listingSnap.docs.first.data()['sellerPhotoUrl'] ?? ''}'.trim();
        if (listingPhoto.startsWith('http')) return listingPhoto;
      }
    } catch (_) {}
    return '';
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<String>(
        future: _photoUrlFuture,
        builder: (context, snapshot) => MarketplaceAvatarImage(
          photoUrl: snapshot.data ?? widget.photoUrl,
          size: widget.size,
          fallback: widget.fallback,
          verified: widget.verified,
          business: widget.business,
        ),
      );
}
