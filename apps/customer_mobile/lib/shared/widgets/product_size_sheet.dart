import 'package:flutter/material.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/format_sum.dart';
import '../models/restaurant_model.dart';
import 'food_app_bottom_sheet.dart';
import 'food_app_button.dart';

void openProductSizeSheet({
  required BuildContext context,
  required ProductModel product,
  required void Function(ProductSizeModel size, int quantity) onAdd,
}) {
  FoodAppBottomSheet.show<void>(
    context: context,
    title: product.name,
    child: ProductSizePicker(
      description: product.description,
      sizes: product.sizes,
      onAdd: onAdd,
    ),
  );
}

class ProductSizePicker extends StatefulWidget {
  const ProductSizePicker({
    super.key,
    required this.sizes,
    required this.onAdd,
    this.description,
  });

  final String? description;
  final List<ProductSizeModel> sizes;
  final void Function(ProductSizeModel size, int quantity) onAdd;

  @override
  State<ProductSizePicker> createState() => _ProductSizePickerState();
}

class _ProductSizePickerState extends State<ProductSizePicker> {
  late String _sizeId;
  int _quantity = 1;

  @override
  void initState() {
    super.initState();
    _sizeId = widget.sizes.first.id;
  }

  ProductSizeModel get _selected {
    for (final size in widget.sizes) {
      if (size.id == _sizeId) return size;
    }
    return widget.sizes.first;
  }

  @override
  Widget build(BuildContext context) {
    final selected = _selected;
    final note = widget.description?.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (note != null && note.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: Text(
              note,
              style: AppTypography.bodySmall.copyWith(color: AppColors.textSecondary),
            ),
          ),
        Text(AppStrings.chooseSize, style: AppTypography.subtitle),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final size in widget.sizes)
              _SizeChoice(
                size: size,
                selected: size.id == selected.id,
                onTap: () => setState(() => _sizeId = size.id),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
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
            Text(
              formatSum(selected.price * _quantity),
              style: AppTypography.subtitle.copyWith(fontWeight: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        FoodAppButton(
          label: AppStrings.addToCart,
          onPressed: () {
            widget.onAdd(selected, _quantity);
            Navigator.of(context).pop();
          },
        ),
      ],
    );
  }
}

class _SizeChoice extends StatelessWidget {
  const _SizeChoice({
    required this.size,
    required this.selected,
    required this.onTap,
  });

  final ProductSizeModel size;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final detail = size.detail?.trim();
    return Material(
      color: selected ? AppColors.primarySoft : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: selected ? AppColors.primary : AppColors.border),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                formatSum(size.price),
                style: AppTypography.subtitle.copyWith(fontWeight: FontWeight.w700),
              ),
              if (size.comparePrice != null && size.comparePrice! > size.price)
                Text(
                  formatSum(size.comparePrice),
                  style: AppTypography.caption.copyWith(
                    decoration: TextDecoration.lineThrough,
                    decorationColor: const Color(0xFFFF6A00),
                    color: const Color(0xFFFF6A00),
                  ),
                ),
              Text(
                detail != null && detail.isNotEmpty ? '${size.label} · $detail' : size.label,
                style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      ),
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
