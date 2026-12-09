import 'package:flutter/material.dart';

import '../../../core/l10n/app_strings.dart';
import 'phone_otp_screen.dart';

/// One phone screen for a new account and for an existing one.
class RegisterScreen extends StatelessWidget {
  const RegisterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PhoneOtpScreen(title: AppStrings.login);
  }
}
