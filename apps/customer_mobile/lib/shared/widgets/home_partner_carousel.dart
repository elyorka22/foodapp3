import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/image_url.dart';
import '../models/business_model.dart';
import 'home_section_header.dart';

const _fallbacks = [
  Color(0xFF3F3F46),
  Color(0xFF52525B),
  Color(0xFF27272A),
  Color(0xFF1C1917),
];

/// Flower and gift rows on the home screen. Same cards as the restaurant row.
class HomePartnerCarousel extends StatelessWidget {
  const HomePartnerCarousel({
    super.key,
    required this.title,
    required this.seeAllRoute,
    required this.stores,
    this.isLoading = false,
  });

  final String title;
  final String seeAllRoute;
  final List<BusinessModel> stores;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    if (!isLoading && stores.isEmpty) return const SizedBox.shrink();

    final cardWidth = (MediaQuery.sizeOf(context).width * 0.52 - 6)
        .clamp(176.0, 196.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HomeSectionHeader(
          title: title,
          count: stores.length,
          onSeeAll: () => context.push(seeAllRoute),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: cardWidth / (5 / 4) + 72,
          child: isLoading
              ? ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: 3,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (_, __) => _Skeleton(width: cardWidth),
                )
              : ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: stores.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (context, index) {
                    return _PartnerCard(
                      store: stores[index],
                      index: index,
                      width: cardWidth,
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _PartnerCard extends StatelessWidget {
  const _PartnerCard({
    required this.store,
    required this.index,
    required this.width,
  });

  final BusinessModel store;
  final int index;
  final double width;

  @override
  Widget build(BuildContext context) {
    final imageUrl = resolveImageUrl(store.coverUrl ?? store.logoUrl);
    final rating = store.averageRating;
    final ratingLabel = rating?.toStringAsFixed(1).replaceAll('.', ',');
    final minutes = store.deliveryMinutes;
    final time = minutes != null && minutes > 0 ? '$minutes daq' : null;
    String? minLabel;
    final minOrder = store.minOrderAmount;
    if (minOrder != null && minOrder >= 0) {
      final amount = NumberFormat('#,###', 'uz_UZ').format(minOrder.round());
      minLabel = AppStrings.orderFromAmount(amount);
    }
    final meta = [time, minLabel].whereType<String>().join(' · ');

    return GestureDetector(
      onTap: () => context.push(AppRoutes.storeDetail(store.slug)),
      child: SizedBox(
        width: width,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 5 / 4,
              child: Container(
                decoration: BoxDecoration(
                  color: _fallbacks[index % _fallbacks.length],
                  borderRadius:
                      BorderRadius.circular(AppSpacing.restaurantCardRadius),
                  border: Border.all(color: Colors.black.withValues(alpha: 0.04)),
                ),
                clipBehavior: Clip.antiAlias,
                child: imageUrl != null
                    ? CachedNetworkImage(
                        imageUrl: imageUrl,
                        fit: BoxFit.cover,
                        errorWidget: (_, __, ___) =>
                            _Fallback(name: store.name, index: index),
                      )
                    : _Fallback(name: store.name, index: index),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    store.name.toUpperCase(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.subtitle.copyWith(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                      height: 1.15,
                    ),
                  ),
                ),
                if (ratingLabel != null) ...[
                  const SizedBox(width: 6),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.star_rounded, size: 14, color: AppColors.star),
                      const SizedBox(width: 2),
                      Text(
                        ratingLabel,
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
            if (meta.isNotEmpty) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(
                    Icons.directions_walk,
                    size: 14,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      meta,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Fallback extends StatelessWidget {
  const _Fallback({required this.name, required this.index});

  final String name;
  final int index;

  @override
  Widget build(BuildContext context) {
    final letter = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
    return ColoredBox(
      color: _fallbacks[index % _fallbacks.length],
      child: Center(
        child: Text(
          letter,
          style: AppTypography.title.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton({required this.width});

  final double width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 5 / 4,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xFFF4F4F5),
                borderRadius:
                    BorderRadius.circular(AppSpacing.restaurantCardRadius),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            height: 14,
            width: width * 0.7,
            decoration: BoxDecoration(
              color: const Color(0xFFF4F4F5),
              borderRadius: BorderRadius.circular(6),
            ),
          ),
        ],
      ),
    );
  }
}
