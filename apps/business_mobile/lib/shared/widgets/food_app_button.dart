import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';

enum FoodAppButtonVariant { primary, secondary, danger }

class FoodAppButton extends StatelessWidget {
  const FoodAppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = FoodAppButtonVariant.primary,
    this.isLoading = false,
    this.compact = false,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final FoodAppButtonVariant variant;
  final bool isLoading;
  final bool compact;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !isLoading;
    final minHeight = variant == FoodAppButtonVariant.primary ? 60.0 : 56.0;
    final radius = BorderRadius.circular(AppSpacing.buttonRadius);
    final spinnerColor = variant == FoodAppButtonVariant.secondary
        ? AppColors.ink
        : variant == FoodAppButtonVariant.danger
            ? AppColors.danger
            : AppColors.onPrimary;

    final button = Opacity(
      opacity: enabled ? 1 : 0.4,
      child: Material(
        color: _background,
        borderRadius: radius,
        child: InkWell(
          onTap: enabled ? onPressed : null,
          borderRadius: radius,
          child: Container(
            constraints: BoxConstraints(minHeight: compact ? 48 : minHeight),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: radius,
              border: variant == FoodAppButtonVariant.danger
                  ? const Border.fromBorderSide(BorderSide(color: AppColors.danger, width: 1.5))
                  : null,
            ),
            alignment: Alignment.center,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isLoading) ...[
                  SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(strokeWidth: 2, color: spinnerColor),
                  ),
                  const SizedBox(width: 10),
                ] else if (icon != null) ...[
                  Icon(icon, color: _foreground, size: 20),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                    label,
                    style: AppTypography.button.copyWith(
                      color: _foreground,
                      fontSize: compact ? 16 : 18,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (compact) return button;
    return SizedBox(width: double.infinity, child: button);
  }

  Color get _background {
    switch (variant) {
      case FoodAppButtonVariant.primary:
        return AppColors.primary;
      case FoodAppButtonVariant.secondary:
        return AppColors.surface2;
      case FoodAppButtonVariant.danger:
        return AppColors.surface;
    }
  }

  Color get _foreground {
    switch (variant) {
      case FoodAppButtonVariant.primary:
        return AppColors.onPrimary;
      case FoodAppButtonVariant.danger:
        return AppColors.danger;
      case FoodAppButtonVariant.secondary:
        return AppColors.ink;
    }
  }
}
