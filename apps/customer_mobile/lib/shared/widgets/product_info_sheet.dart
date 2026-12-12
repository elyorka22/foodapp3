import 'package:flutter/material.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/format_sum.dart';
import '../models/restaurant_model.dart';
import 'food_app_bottom_sheet.dart';
import 'food_app_button.dart';

void openProductInfoSheet({
  required BuildContext context,
  required ProductModel product,
  required bool disabled,
  required void Function(int quantity) onAdd,
}) {
  FoodAppBottomSheet.show<void>(
    context: context,
    title: product.name,
    child: ProductInfoSheet(
      product: product,
      disabled: disabled,
      onAdd: onAdd,
    ),
  );
}

class ProductInfoSheet extends StatefulWidget {
  const ProductInfoSheet({
    super.key,
    required this.product,
    required this.disabled,
    required this.onAdd,
  });

  final ProductModel product;
  final bool disabled;
  final void Function(int quantity) onAdd;

  @override
  State<ProductInfoSheet> createState() => _ProductInfoSheetState();
}

class _ProductInfoSheetState extends State<ProductInfoSheet> {
  int _quantity = 1;

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final note = product.description?.trim() ?? '';
    final price = product.price;
    final compare = product.comparePrice;
    final hasDiscount = compare != null && compare > price;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (note.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: Text(
              note,
              style: AppTypography.bodySmall.copyWith(color: AppColors.textSecondary),
            ),
          ),
        Row(
          children: [
            _RoundButton(
              icon: Icons.remove,
              onTap: _quantity > 1 ? () => setState(() => _quantity -= 1) : null,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text('$_quantity', style: AppTypography.subtitle),
            ),
            _RoundButton(
              icon: Icons.add,
              onTap: _quantity < 99 ? () => setState(() => _quantity += 1) : null,
            ),
            const Spacer(),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  formatSum(price * _quantity),
                  style: AppTypography.subtitle.copyWith(fontWeight: FontWeight.w700),
                ),
                if (hasDiscount)
                  Text(
                    formatSum(compare * _quantity),
                    style: AppTypography.caption.copyWith(
                      decoration: TextDecoration.lineThrough,
                      decorationColor: const Color(0xFFFF6A00),
                      color: const Color(0xFFFF6A00),
                    ),
                  ),
              ],
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        FoodAppButton(
          label: AppStrings.addToCart,
          onPressed: widget.disabled
              ? null
              : () {
                  widget.onAdd(_quantity);
                  Navigator.of(context).pop();
                },
        ),
      ],
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: const CircleBorder(side: BorderSide(color: AppColors.border)),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(icon, color: onTap == null ? AppColors.textMuted : AppColors.textPrimary),
        ),
      ),
    );
  }
}
