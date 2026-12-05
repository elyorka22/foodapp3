import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/public_settings_provider.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';

/// Active automatic offers. Promo codes are entered at checkout.
class PromotionsScreen extends ConsumerWidget {
  const PromotionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(publicSettingsProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.promotionsTitle, style: AppTypography.title),
      ),
      body: settings.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => const Padding(
          padding: EdgeInsets.all(AppSpacing.lg),
          child: Text(AppStrings.promotionsHint),
        ),
        data: (value) {
          final lines = <String>[
            if (value.freeDeliveryFrom > 0)
              '${value.freeDeliveryFrom} so‘mdan yetkazish bepul',
            if (value.firstOrderLabel.isNotEmpty) value.firstOrderLabel,
            if (value.happyHourLabel.isNotEmpty) value.happyHourLabel,
          ];
          if (lines.isEmpty) {
            return const Padding(
              padding: EdgeInsets.all(AppSpacing.lg),
              child: Text(AppStrings.promotionsHint),
            );
          }
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              for (final line in lines)
                Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    line,
                    style: AppTypography.subtitle.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
              Text(
                'Promo kodni buyurtma berishda kiriting. Kod va avtomatik chegirma birga qo‘shilmaydi.',
                style: AppTypography.bodySmall,
              ),
            ],
          );
        },
      ),
    );
  }
}
