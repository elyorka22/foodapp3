import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/food_app_button.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: Text(AppStrings.login, style: AppTypography.title),
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FoodAppButton(
              label: AppStrings.createAccount,
              onPressed: () => context.push('/profile/register'),
            ),
            const SizedBox(height: AppSpacing.md),
            FoodAppButton(
              label: AppStrings.alreadyHaveAccount,
              variant: FoodAppButtonVariant.secondary,
              onPressed: () => context.push('/profile/register'),
            ),
          ],
        ),
      ),
    );
  }
}
