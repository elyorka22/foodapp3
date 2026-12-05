import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/food_app_button.dart';
import 'phone_otp_screen.dart';

class RegisterScreen extends StatelessWidget {
  const RegisterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PhoneOtpScreen(
      title: AppStrings.register,
      askName: true,
      footer: Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Column(
          children: [
            Text(
              AppStrings.haveAccountQuestion,
              textAlign: TextAlign.center,
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            FoodAppButton(
              label: AppStrings.login,
              variant: FoodAppButtonVariant.secondary,
              onPressed: () => context.pushReplacement('/profile/login'),
            ),
          ],
        ),
      ),
    );
  }
}
