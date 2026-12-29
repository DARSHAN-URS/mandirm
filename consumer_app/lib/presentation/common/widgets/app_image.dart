import 'dart:convert';
import 'dart:typed_data';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import '../../../core/constants/app_constants.dart';

/// Universal image widget that loads images from:
/// 1. Base64 data URLs (`data:image/...;base64,...`) uploaded via admin panel
/// 2. Core branding assets bundled offline (splash, login header, logos)
/// 3. CDN URLs (`https://www.mandirm.in/images/...`) with disk & memory caching
/// 4. Local bundled asset fallback when offline
class AppImage extends StatelessWidget {
  final String? assetPath;
  final String? imageUrl;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  final Color? color;
  final BlendMode? colorBlendMode;
  final Widget? placeholder;
  final Widget? errorWidget;
  final Alignment alignment;

  static const Set<String> _localBrandingAssets = {
    AppConstants.logoAsset,
    AppConstants.flameLogoAsset,
    AppConstants.splashBackgroundAsset,
    AppConstants.loginTopHeaderAsset,
    'assets/images/app_icon.png',
    'assets/images/app_icon_foreground.png',
    'assets/images/splash_bg_clean.jpg',
    'assets/images/splash_5304.png',
    'assets/images/splash_5306.png',
    'assets/images/IMG_4911.png',
    'assets/images/login_top_header.jpg',
    AppConstants.pkgBasicAsset,
    AppConstants.pkgSpecialAsset,
    AppConstants.pkgCompleteAsset,
    AppConstants.pkgJointFamilyAsset,
    AppConstants.pujaBookingBannerAsset,
    AppConstants.pujaStoreBannerAsset,
    AppConstants.chadhawaBannerAsset,
  };

  const AppImage({
    super.key,
    this.assetPath,
    this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.color,
    this.colorBlendMode,
    this.placeholder,
    this.errorWidget,
    this.alignment = Alignment.center,
  }) : assert(assetPath != null || imageUrl != null, 'Either assetPath or imageUrl must be provided');

  /// Convenience constructor for local asset paths that resolve via CDN + disk cache
  const AppImage.asset(
    String path, {
    Key? key,
    double? width,
    double? height,
    BoxFit fit = BoxFit.cover,
    BorderRadius? borderRadius,
    Color? color,
    BlendMode? colorBlendMode,
    Widget? placeholder,
    Widget? errorWidget,
    Alignment alignment = Alignment.center,
  }) : this(
          key: key,
          assetPath: path,
          width: width,
          height: height,
          fit: fit,
          borderRadius: borderRadius,
          color: color,
          colorBlendMode: colorBlendMode,
          placeholder: placeholder,
          errorWidget: errorWidget,
          alignment: alignment,
        );

  /// Convenience constructor for explicit network/CDN URLs with optional fallback asset
  const AppImage.network(
    String url, {
    Key? key,
    String? fallbackAsset,
    double? width,
    double? height,
    BoxFit fit = BoxFit.cover,
    BorderRadius? borderRadius,
    Color? color,
    BlendMode? colorBlendMode,
    Widget? placeholder,
    Widget? errorWidget,
    Alignment alignment = Alignment.center,
  }) : this(
          key: key,
          imageUrl: url,
          assetPath: fallbackAsset,
          width: width,
          height: height,
          fit: fit,
          borderRadius: borderRadius,
          color: color,
          colorBlendMode: colorBlendMode,
          placeholder: placeholder,
          errorWidget: errorWidget,
          alignment: alignment,
        );

  @override
  Widget build(BuildContext context) {
    final raw = (imageUrl ?? assetPath ?? '').trim();

    // 1. Detect and render Base64 Data URLs (e.g. uploaded from Admin Panel directly)
    if (raw.startsWith('data:image/') || (raw.startsWith('data:') && raw.contains(';base64,'))) {
      try {
        final commaIdx = raw.indexOf(',');
        if (commaIdx != -1) {
          final b64Str = raw.substring(commaIdx + 1).trim();
          final Uint8List bytes = base64Decode(b64Str);
          final imgWidget = Image.memory(
            bytes,
            width: width,
            height: height,
            fit: fit,
            color: color,
            colorBlendMode: colorBlendMode,
            alignment: alignment,
            errorBuilder: (_, __, ___) => errorWidget ?? _buildFallbackWidget(raw),
          );
          return _applyBorder(imgWidget);
        }
      } catch (e) {
        debugPrint('[AppImage] Notice: base64 decode exception: $e');
      }
    }

    // 2. Reject broken / local fake paths
    if (raw.contains('fakepath') ||
        raw.startsWith('C:\\') ||
        raw.startsWith('D:\\') ||
        raw.startsWith('file://') ||
        raw == 'null' ||
        raw == 'undefined' ||
        raw.isEmpty) {
      return _applyBorder(errorWidget ?? _buildFallbackWidget(raw));
    }

    // 3. Core branding assets stay offline-first from bundled assets
    if (_localBrandingAssets.contains(raw)) {
      final imgWidget = Image.asset(
        raw,
        width: width,
        height: height,
        fit: fit,
        color: color,
        colorBlendMode: colorBlendMode,
        alignment: alignment,
        errorBuilder: (_, __, ___) => errorWidget ?? _buildFallbackWidget(raw),
      );
      return _applyBorder(imgWidget);
    }

    // 4. Resolve all other assets & relative paths to CDN URL with disk/memory cache
    final targetUrl = _resolveUrl(raw);

    if (AppConstants.enableCdnImages &&
        targetUrl != null &&
        (targetUrl.startsWith('http://') || targetUrl.startsWith('https://'))) {
      final imgWidget = CachedNetworkImage(
        imageUrl: targetUrl,
        width: width,
        height: height,
        fit: fit,
        color: color,
        colorBlendMode: colorBlendMode,
        alignment: alignment,
        memCacheWidth: 720,
        maxWidthDiskCache: 989,
        fadeInDuration: const Duration(milliseconds: 120),
        fadeOutDuration: const Duration(milliseconds: 60),
        placeholder: (context, url) => placeholder ?? _buildShimmerPlaceholder(),
        errorWidget: (context, url, error) => errorWidget ?? _buildFallbackWidget(raw),
      );
      return _applyBorder(imgWidget);
    }

    // Fallback when CDN is disabled
    if (raw.startsWith('assets/')) {
      return _applyBorder(
        Image.asset(
          raw,
          width: width,
          height: height,
          fit: fit,
          color: color,
          colorBlendMode: colorBlendMode,
          alignment: alignment,
          errorBuilder: (_, __, ___) => errorWidget ?? _buildFallbackWidget(raw),
        ),
      );
    }

    return _applyBorder(errorWidget ?? _buildFallbackWidget(raw));
  }

  Widget _applyBorder(Widget widget) {
    if (borderRadius != null) {
      return ClipRRect(
        borderRadius: borderRadius!,
        child: widget,
      );
    }
    return widget;
  }

  String? _resolveUrl(String raw) {
    if (raw.isEmpty) return null;
    return AppConstants.cdnUrl(raw);
  }

  Widget _buildFallbackWidget(String raw) {
    if (raw.startsWith('assets/')) {
      return Image.asset(
        raw,
        width: width,
        height: height,
        fit: fit,
        color: color,
        colorBlendMode: colorBlendMode,
        alignment: alignment,
        errorBuilder: (_, __, ___) => _buildBundledAssetFallback(),
      );
    }
    return _buildBundledAssetFallback();
  }

  Widget _buildBundledAssetFallback() {
    if (assetPath != null && assetPath!.isNotEmpty && assetPath!.startsWith('assets/')) {
      return Image.asset(
        assetPath!,
        width: width,
        height: height,
        fit: fit,
        color: color,
        colorBlendMode: colorBlendMode,
        alignment: alignment,
        errorBuilder: (_, __, ___) => _buildDefaultPlaceholder(),
      );
    }
    return Image.asset(
      AppConstants.chadavaTempleKashiAsset,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (_, __, ___) => _buildDefaultPlaceholder(),
    );
  }

  Widget _buildShimmerPlaceholder() {
    return Shimmer.fromColors(
      baseColor: Colors.amber.shade100.withAlpha(120),
      highlightColor: Colors.amber.shade50.withAlpha(200),
      child: Container(
        width: width,
        height: height,
        color: Colors.white,
      ),
    );
  }

  Widget _buildDefaultPlaceholder() {
    return Container(
      width: width,
      height: height,
      color: const Color(0xFFFBF4E8),
      alignment: Alignment.center,
      child: Icon(
        Icons.temple_hindu_rounded,
        size: (width != null && width! < 40) ? 18 : 28,
        color: const Color(0xFF8B1E1E).withAlpha(150),
      ),
    );
  }
}
