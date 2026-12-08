import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/screen_header.dart';
import '../../auth/providers/auth_provider.dart';
import '../../restaurant/data/restaurant_repository.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).valueOrNull;
    final restaurant = user?.isRestaurant == true
        ? ref.watch(_myRestaurantProvider)
        : const AsyncValue.data(null);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xxl),
        child: ListView(
            children: [
              const ScreenHeader(
                padded: false,
                title: AppStrings.profile,
                subtitle: AppStrings.appTagline,
              ),
              const SizedBox(height: AppSpacing.lg),
              Center(
                child: CircleAvatar(
                  radius: 40,
                  backgroundColor: AppColors.primarySoft,
                  child: Text(
                    (user?.fullName ?? '?').characters.first.toUpperCase(),
                    style: AppTypography.title.copyWith(
                      color: AppColors.primary,
                      fontSize: 28,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                user?.fullName ?? '—',
                textAlign: TextAlign.center,
                style: AppTypography.title,
              ),
              const SizedBox(height: 4),
              Text(
                user?.isRestaurant == true
                    ? AppStrings.restaurantPanel
                    : AppStrings.managerPanel,
                textAlign: TextAlign.center,
                style: AppTypography.bodySmall,
              ),
              if (user?.phone != null) ...[
                const SizedBox(height: 4),
                Text(
                  user!.phone!,
                  textAlign: TextAlign.center,
                  style: AppTypography.body,
                ),
              ],
              const SizedBox(height: AppSpacing.xxl),
              if (user?.isRestaurant == true)
                restaurant.when(
                  data: (r) => r != null
                      ? AppCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(r.name, style: AppTypography.subtitle),
                              if (r.phone != null) ...[
                                const SizedBox(height: 4),
                                Text(r.phone!, style: AppTypography.bodySmall),
                              ],
                              if (r.branchAddress != null) ...[
                                const SizedBox(height: 4),
                                Text(r.branchAddress!, style: AppTypography.caption),
                              ],
                            ],
                          ),
                        )
                      : const SizedBox.shrink(),
                  loading: () => const SizedBox.shrink(),
                  error: (_, __) => const SizedBox.shrink(),
                ),
              if (user?.isRestaurant == true) ...[
                const SizedBox(height: AppSpacing.md),
                _OwnerLink(Icons.storefront_outlined, AppColors.primaryTint, AppColors.primary, AppStrings.placeCard, () => context.push(AppRoutes.ownerPlace)),
                _OwnerLink(Icons.schedule, AppColors.saffronTint, AppColors.saffron, AppStrings.schedule, () => context.push(AppRoutes.ownerSchedule)),
                _OwnerLink(Icons.payments_outlined, AppColors.greenTint, AppColors.green, AppStrings.money, () => context.push(AppRoutes.ownerMoney)),
                _OwnerLink(Icons.star_outline, AppColors.saffronTint, AppColors.saffronInk, AppStrings.reviews, () => context.push(AppRoutes.ownerReviews)),
                _OwnerLink(Icons.group_outlined, AppColors.tealTint, AppColors.teal, AppStrings.staff, () => context.push(AppRoutes.ownerStaff)),
              ],
              const SizedBox(height: AppSpacing.lg),
              _OwnerLink(Icons.notifications_none, AppColors.primaryTint, AppColors.primary, AppStrings.notifications, () => context.push(AppRoutes.notifications)),
              const SizedBox(height: AppSpacing.lg),
              TextButton(
                onPressed: () async {
                  await ref.read(authStateProvider.notifier).logout();
                  if (context.mounted) context.go(AppRoutes.login);
                },
                child: Text(AppStrings.logout, style: AppTypography.subtitle.copyWith(color: AppColors.danger)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OwnerLink extends StatelessWidget {
  const _OwnerLink(this.icon, this.tint, this.color, this.label, this.onTap);

  final IconData icon;
  final Color tint;
  final Color color;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
          child: SizedBox(
            height: 64,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(color: tint, shape: BoxShape.circle),
                    child: Icon(icon, color: color, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Text(label, style: AppTypography.body)),
                  const Icon(Icons.chevron_right, color: AppColors.ink3),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final _myRestaurantProvider = FutureProvider.autoDispose((ref) async {
  return ref.watch(restaurantRepositoryProvider).fetchMyRestaurant();
});
