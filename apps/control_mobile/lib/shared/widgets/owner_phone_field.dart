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
