import 'package:flutter/material.dart';
import 'sized_net_image.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/format_sum.dart';
import '../../core/utils/image_url.dart';
import '../../core/utils/restaurant_card_meta.dart';
import '../../shared/models/restaurant_model.dart';

/// Compact restaurant row: logo, name, time and minimum order.
class RestaurantListCard extends StatelessWidget {
  const RestaurantListCard({
    super.key,
    required this.restaurant,
    required this.onTap,
  });

  final RestaurantModel restaurant;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final delivery = restaurantDeliveryLabel(restaurant);
    final minOrder = restaurant.minOrderAmount;
    final description = restaurant.description?.trim() ?? '';
    final meta = [
      delivery,
      if (minOrder != null) '${formatSum(minOrder)}dan',
    ].join(' · ');

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _Logo(restaurant: restaurant),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    restaurant.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.subtitle.copyWith(
                      fontWeight: FontWeight.w800,
                      fontSize: 20,
                      height: 1.15,
                    ),
                  ),
                  if (description.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                        fontSize: 16,
                        height: 1.25,
                      ),
                    ),
                  ],
                  if (restaurant.isOpen == false) ...[
                    const SizedBox(height: 4),
                    Text(
                      AppStrings.closed,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.danger,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                  ],
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(
                        Icons.bolt_rounded,
                        size: 18,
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
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo({required this.restaurant});

  final RestaurantModel restaurant;

  @override
  Widget build(BuildContext context) {
    final resolved = resolveImageUrl(restaurant.logoUrl);
    final letter = restaurant.name.isNotEmpty ? restaurant.name[0].toUpperCase() : 'R';
    final fallback = ColoredBox(
      color: _tileColor(restaurant.name),
      child: Center(
        child: Text(
          letter,
          style: AppTypography.subtitle.copyWith(
            color: Colors.white,
            fontSize: 22,
          ),
        ),
      ),
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        width: 150,
        height: 95,
        child: resolved == null || resolved.isEmpty
            ? fallback
            : SizedNetImage(
                url: resolved,
                logicalWidth: 150,
                fallback: fallback,
              ),
      ),
    );
  }
}

Color _tileColor(String name) {
  const colors = [
    Color(0xFF16A34A),
    Color(0xFF1D4ED8),
    Color(0xFFDC2626),
    Color(0xFFEA580C),
    Color(0xFF0F766E),
    Color(0xFF7C3AED),
  ];
  var hash = 0;
  for (final code in name.codeUnits) {
    hash = (hash + code) % colors.length;
  }
  return colors[hash];
}
