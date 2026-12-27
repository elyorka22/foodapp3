import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/l10n/app_strings.dart';

/// Owner login: +998 is fixed, the field holds the next 9 digits.
class OwnerPhoneField extends StatelessWidget {
  const OwnerPhoneField({
    super.key,
    required this.controller,
    this.enabled = true,
  });

  final TextEditingController controller;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      enabled: enabled,
      keyboardType: TextInputType.number,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(9),
      ],
      decoration: const InputDecoration(
        labelText: AppStrings.ownerLogin,
        prefixText: '+998 ',
        hintText: AppStrings.ownerPhoneHint,
        counterText: '',
      ),
    );
  }
}

/// Returns +998 and 9 digits, or null when the field is empty or incomplete.
String? ownerPhoneFromDigits(String raw) {
  final digits = raw.replaceAll(RegExp(r'\D'), '');
  if (digits.isEmpty || digits.length != 9) return null;
  return '+998$digits';
}

/// Last 9 digits of a stored owner login, or empty when it is not a +998 phone.
String ownerDigitsFromLogin(String? login) {
  final digits = (login ?? '').replaceAll(RegExp(r'\D'), '');
  if (digits.length == 12 && digits.startsWith('998')) {
    return digits.substring(3);
  }
  if (digits.length == 9) return digits;
  return '';
}
