import 'package:flutter/material.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/format_sum.dart';
import '../../core/utils/image_url.dart';
import '../../shared/models/restaurant_model.dart';
import 'menu_product_image.dart';
import 'product_favorite_button.dart';

final _weightPattern = RegExp(
  r'(\d+(?:[.,]\d+)?)\s*(?:g|г|kg|кг|ml|мл|l|л)\b',
  caseSensitive: false,
);

String? parseProductWeight(String? description) {
  if (description == null || description.isEmpty) return null;
  final match = _weightPattern.firstMatch(description);
  return match?.group(0)?.replaceAll(',', '.');
}

class MenuProductCard extends StatelessWidget {
  const MenuProductCard({
    super.key,
    required this.product,
    required this.quantity,
    required this.disabled,
    required this.onAdd,
    required this.onRemove,
    required this.onOpenDetails,
    required this.businessId,
    this.showCartButton = true,
    this.placeName,
  });

  final ProductModel product;
  final int quantity;
  final bool disabled;
  final VoidCallback onAdd;
  final VoidCallback onRemove;
  final VoidCallback? onOpenDetails;
  final String businessId;
  final bool showCartButton;
  final String? placeName;

  @override
  Widget build(BuildContext context) {
    final price = product.price.toDouble();
    final compare = product.comparePrice?.toDouble();
    final hasDiscount = compare != null && compare > price;
    final discountAmount = hasDiscount ? compare - price : null;
    final description = product.description?.trim();
    final weight = parseProductWeight(description);
    final imageUrl = resolveImageUrl(product.imageUrl);
    final chooseSize = product.sizes.length >= 2;
    num shownPrice = product.price;
    if (chooseSize) {
      shownPrice = product.sizes.first.price;
      for (final size in product.sizes) {
        if (size.price < shownPrice) shownPrice = size.price;
      }
    }

    final card = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AspectRatio(
          aspectRatio: 1,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: imageUrl != null
                    ? MenuProductImage(imageUrl: imageUrl)
                    : ColoredBox(
                        color: AppColors.border,
                        child: Center(
                          child: Text(
                            '🍽',
                            style: AppTypography.display.copyWith(fontSize: 32),
                          ),
                        ),
                      ),
              ),
              Positioned(
                right: 8,
                top: 8,
                child: ProductFavoriteButton(
                  productId: product.id,
                  businessId: businessId,
                ),
              ),
              if (discountAmount != null && discountAmount > 0)
                Positioned(
                  left: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.success,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '−${formatSum(discountAmount)}',
                      style: AppTypography.caption.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ),
              if (showCartButton)
                Positioned(
                  right: 8,
                  bottom: 8,
                  child: chooseSize || quantity == 0
                      ? _AddButton(disabled: disabled, onTap: onAdd)
                      : _QtyControls(
                          quantity: quantity,
                          disabled: disabled,
                          onAdd: onAdd,
                          onRemove: onRemove,
                        ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Material(
          color: const Color(0xFFE4E4E7),
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onOpenDetails,
            child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.subtitle.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (placeName != null && placeName!.trim().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      placeName!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                if (chooseSize)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      AppStrings.chooseSize,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  )
                else if (description != null && description.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      description,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                        height: 1.3,
                      ),
                    ),
                  )
                else if (weight != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      weight,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ),
                const SizedBox(height: 4),
                Text.rich(
                  TextSpan(
                    text: chooseSize
                        ? '${formatSum(shownPrice)} ${AppStrings.priceFrom}'
                        : formatSum(product.price),
                    children: [
                      if (product.saleUnit != null &&
                          product.saleUnit!.isNotEmpty &&
                          product.saleUnit != 'dona')
                        TextSpan(
                          text: ' / ${product.saleUnit}',
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.textMuted,
                            fontWeight: FontWeight.w500,
                            fontSize: 12,
                          ),
                        ),
                    ],
                  ),
                  style: AppTypography.subtitle.copyWith(
                    color: AppColors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (hasDiscount)
                  Text(
                    formatSum(compare),
                    style: AppTypography.bodySmall.copyWith(
                      decoration: TextDecoration.lineThrough,
                      decorationColor: const Color(0xFFFF6A00),
                      color: const Color(0xFFFF6A00),
                      fontSize: 13,
                    ),
                  ),
              ],
            ),
            ),
          ),
        ),
      ],
    );
    if (showCartButton || onOpenDetails == null) return card;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onOpenDetails,
        borderRadius: BorderRadius.circular(16),
        child: card,
      ),
    );
  }
}

void _tapAdd(
  BuildContext context, {
  required bool disabled,
  required VoidCallback onTap,
}) {
  if (!disabled) {
    onTap();
    return;
  }
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(content: Text(AppStrings.restaurantClosed)),
  );
}

class _AddButton extends StatelessWidget {
  const _AddButton({required this.disabled, required this.onTap});

  final bool disabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: disabled ? const Color(0xFFD4D4D8) : AppColors.primary,
      elevation: disabled ? 0 : 2,
      shadowColor: AppColors.primary.withValues(alpha: 0.35),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () => _tapAdd(context, disabled: disabled, onTap: onTap),
        child: const SizedBox(
          width: 36,
          height: 36,
          child: Icon(Icons.add, color: Colors.white, size: 22),
        ),
      ),
    );
  }
}

class _QtyControls extends StatelessWidget {
  const _QtyControls({
    required this.quantity,
    required this.disabled,
    required this.onAdd,
    required this.onRemove,
  });

  final int quantity;
  final bool disabled;
  final VoidCallback onAdd;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 2,
      shadowColor: Colors.black26,
      borderRadius: BorderRadius.circular(24),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: () => _tapAdd(context, disabled: disabled, onTap: onRemove),
            icon: Icon(Icons.remove, size: 20, color: disabled ? const Color(0xFFA1A1AA) : null),
          ),
          Text('$quantity', style: AppTypography.subtitle.copyWith(fontSize: 14)),
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: () => _tapAdd(context, disabled: disabled, onTap: onAdd),
            icon: Icon(Icons.add, size: 20, color: disabled ? const Color(0xFFA1A1AA) : null),
          ),
        ],
      ),
    );
  }
}
