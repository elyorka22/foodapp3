import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../core/utils/image_url.dart';

/// Loads a smaller server copy, then the original if that copy fails.
class SizedNetImage extends StatelessWidget {
  const SizedNetImage({
    super.key,
    required this.url,
    required this.logicalWidth,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.fallback,
  });

  final String? url;
  final double logicalWidth;
  final BoxFit fit;
  final Alignment alignment;
  final Widget? fallback;

  @override
  Widget build(BuildContext context) {
    final original = resolveImageUrl(url);
    if (original == null) {
      return fallback ?? const SizedBox.shrink();
    }
    final pixels = (logicalWidth * MediaQuery.devicePixelRatioOf(context))
        .round()
        .clamp(64, 960);
    final thumb = thumbImageUrl(original) ?? original;
    final media = displayImageUrl(original, width: pixels) ?? original;
    final empty = fallback ?? const SizedBox.shrink();

    Widget picture(String imageUrl, Widget onError) {
      return CachedNetworkImage(
        imageUrl: imageUrl,
        fit: fit,
        width: double.infinity,
        height: double.infinity,
        alignment: alignment,
        memCacheWidth: pixels,
        errorWidget: (_, __, ___) => onError,
      );
    }

    return picture(
      thumb,
      picture(media, picture(original, empty)),
    );
  }
}
