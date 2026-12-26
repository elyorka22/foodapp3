import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/image_url.dart';
import '../../core/utils/restaurant_card_meta.dart';
import '../models/business_model.dart';
import 'home_section_header.dart';
import 'sized_net_image.dart';

const _fallbacks = [
  Color(0xFF3F3F46),
  Color(0xFF52525B),
  Color(0xFF27272A),
  Color(0xFF1C1917),
];

/// Local shop row on the home screen. Same cards as the restaurant row.
class HomeLocalShopsCarousel extends StatelessWidget {
  const HomeLocalShopsCarousel({
    super.key,
    required this.stores,
    required this.seeAllRoute,
    this.isLoading = false,
    this.title,
  });

  final List<BusinessModel> stores;
  final String seeAllRoute;
  final bool isLoading;
  final String? title;

  @override
  Widget build(BuildContext context) {
    if (!isLoading && stores.isEmpty) return const SizedBox.shrink();

    final cardWidth = (MediaQuery.sizeOf(context).width * 0.72 - 6)
        .clamp(230.0, 280.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HomeSectionHeader(
          title: title ?? AppStrings.homeMoreServices,
          count: stores.length,
          onSeeAll: () => context.push(seeAllRoute),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: cardWidth / (16 / 9) + 72,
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
                    return _LocalShopCard(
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

class _LocalShopCard extends StatelessWidget {
  const _LocalShopCard({
    required this.store,
    required this.index,
    required this.width,
  });

  final BusinessModel store;
  final int index;
  final double width;

  @override
  Widget build(BuildContext context) {
    final imageUrl = resolveImageUrl(store.coverUrl);
    final delivery = businessDeliveryLabel(store);
    final minOrder = store.minOrderAmount;
    String? minLabel;
    if (minOrder != null && minOrder >= 0) {
      final amount = NumberFormat('#,###', 'uz_UZ').format(minOrder.round());
      minLabel = AppStrings.orderFromAmount(amount);
    }

    return GestureDetector(
      onTap: () => context.push(AppRoutes.storeDetail(store.slug)),
      child: SizedBox(
        width: width,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius:
                      BorderRadius.circular(AppSpacing.restaurantCardRadius),
                  border: Border.all(color: Colors.black.withValues(alpha: 0.04)),
                ),
                clipBehavior: Clip.antiAlias,
                child: imageUrl != null
                    ? SizedNetImage(
                        url: imageUrl,
                        logicalWidth: width,
                        fallback: _Fallback(name: store.name, index: index),
                      )
                    : _Fallback(name: store.name, index: index),
              ),
            ),
            const SizedBox(height: 8),
            Text(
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
                    minLabel == null ? delivery : '$delivery · $minLabel',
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
    return ColoredBox(
      color: _fallbacks[index % _fallbacks.length],
      child: Center(
        child: Text(
          name.isNotEmpty ? name[0].toUpperCase() : '?',
          style: AppTypography.display.copyWith(
            color: Colors.white.withValues(alpha: 0.4),
            fontSize: 40,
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
            aspectRatio: 16 / 9,
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius:
                    BorderRadius.circular(AppSpacing.restaurantCardRadius),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Container(height: 14, width: 110, color: AppColors.primarySoft),
          const SizedBox(height: 6),
          Container(height: 12, width: 90, color: AppColors.primarySoft),
        ],
      ),
    );
  }
}
