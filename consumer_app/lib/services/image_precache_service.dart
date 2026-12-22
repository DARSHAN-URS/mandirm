import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../core/constants/app_constants.dart';

/// Warms up the CachedNetworkImage disk + memory cache in the background
/// right after login / HomeScreen launch so Store, Chadhawa, Astrologer,
/// and Puja top-section images render instantaneously.
class ImagePrecacheService {
  static bool _hasWarmedUp = false;

  static const List<String> _coreCdnAssets = [
    // Home & Pujas
    AppConstants.homeHeaderAsset,
    AppConstants.pujaHeroBgAsset,
    AppConstants.pujaGangaDiyaAsset,
    AppConstants.pujaGuruBrihaspatiAsset,
    AppConstants.pujaNavgrahaAsset,
    AppConstants.pujaDetailBannerAsset,
    AppConstants.pkgBasicAsset,
    AppConstants.pkgSpecialAsset,
    AppConstants.pkgCompleteAsset,
    AppConstants.pkgJointFamilyAsset,
    // Astrologer top banner & portraits
    AppConstants.astroHeroBannerAsset,
    AppConstants.astroRajeshAsset,
    AppConstants.astroShraddhaAsset,
    AppConstants.astroNishantAsset,
    AppConstants.astroShaktiAsset,
    '/images/astrologers/astro_ai_001.jpg',
    '/images/astrologers/astro_ai_002.jpg',
    '/images/astrologers/astro_ai_003.jpg',
    '/images/astrologers/astro_ai_004.jpg',
    '/images/astrologers/astro_ai_005.jpg',
    // Chadhawa top banner, categories & temples
    AppConstants.chadavaHeroBannerAsset,
    AppConstants.chadavaCatAllAsset,
    AppConstants.chadavaCatShivaAsset,
    AppConstants.chadavaCatVishnuAsset,
    AppConstants.chadavaCatHanumanAsset,
    AppConstants.chadavaCatDeviAsset,
    AppConstants.chadavaCatGaneshAsset,
    AppConstants.chadavaCatOtherAsset,
    AppConstants.chadavaTempleKashiAsset,
    AppConstants.chadavaTempleMahakalAsset,
    AppConstants.chadavaTempleTirupatiAsset,
    AppConstants.chadavaTempleSiddhivinayakAsset,
    AppConstants.chadavaTempleKedarnathAsset,
    // Puja Store top banner, categories, deities & festivals
    AppConstants.storeHeroCropAsset,
    AppConstants.catAllAsset,
    AppConstants.catIdolsAsset,
    AppConstants.catSamagriAsset,
    AppConstants.catYantraAsset,
    AppConstants.catDhoopAsset,
    AppConstants.catEssentialsAsset,
    AppConstants.catVratAsset,
    AppConstants.catBooksAsset,
    AppConstants.deityGaneshaAsset,
    AppConstants.deityKrishnaAsset,
    AppConstants.deityShivaAsset,
    AppConstants.deityLakshmiAsset,
    AppConstants.deityRudrakshaAsset,
    AppConstants.deitySamagriAsset,
    AppConstants.festNavratriAsset,
    AppConstants.festDiwaliAsset,
    AppConstants.festShivratriAsset,
  ];

  static Future<void> warmUp(BuildContext context, {List<String> extraUrls = const []}) async {
    if (!AppConstants.enableCdnImages) return;

    final urls = <String>{
      if (!_hasWarmedUp) ..._coreCdnAssets.map(AppConstants.cdnUrl),
      ...extraUrls
          .where((u) => u.trim().isNotEmpty && !u.startsWith('data:'))
          .map(AppConstants.cdnUrl),
    }.toList();

    _hasWarmedUp = true;
    if (urls.isEmpty) return;

    // Precache in small throttled batches so UI stays 60fps
    const batchSize = 6;
    for (var i = 0; i < urls.length; i += batchSize) {
      if (!context.mounted) return;
      final end = (i + batchSize < urls.length) ? i + batchSize : urls.length;
      final batch = urls.sublist(i, end);
      await Future.wait(
        batch.map(
          (url) => precacheImage(
            CachedNetworkImageProvider(url, maxWidth: 989),
            context,
          ).catchError((_) {}),
        ),
      );
    }
  }
}
