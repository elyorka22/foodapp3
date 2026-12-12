import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_strings.dart';
import 'providers/cart_provider.dart';

/// Asks before a new place wipes dishes already in the cart.
Future<bool> confirmCartForBusiness(
  BuildContext context,
  WidgetRef ref,
  String businessId,
) async {
  final cart = ref.read(cartProvider.notifier);
  if (!cart.replacesCart(businessId)) return true;
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text(AppStrings.replaceCartTitle),
      content: const Text(AppStrings.replaceCartBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text(AppStrings.replaceCartNo),
        ),
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          child: const Text(AppStrings.replaceCartYes),
        ),
      ],
    ),
  );
  if (ok != true) return false;
  cart.clear();
  return true;
}
