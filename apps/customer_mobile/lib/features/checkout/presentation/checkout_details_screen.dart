import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/phone_util.dart';
import '../../../shared/widgets/checkout_dual_actions.dart';
import '../../../shared/widgets/checkout_promo_card.dart';
import '../../../shared/widgets/checkout_totals.dart';
import '../../../shared/widgets/customer_page.dart';
import '../../../shared/widgets/delivery_location_field.dart';
import '../../../shared/widgets/uz_phone_field.dart';
import '../../auth/providers/auth_provider.dart';
import '../../cart/providers/cart_provider.dart';
import '../providers/checkout_provider.dart';
import '../providers/checkout_state.dart';

class CheckoutDetailsScreen extends ConsumerStatefulWidget {
  const CheckoutDetailsScreen({super.key});

  @override
  ConsumerState<CheckoutDetailsScreen> createState() => _CheckoutDetailsScreenState();
}

class _CheckoutDetailsScreenState extends ConsumerState<CheckoutDetailsScreen> {
  late final TextEditingController _phone;
  late final TextEditingController _promo;
  var _initialized = false;

  @override
  void initState() {
    super.initState();
    _phone = TextEditingController();
    _promo = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final checkout = ref.read(checkoutProvider);
      if (checkout.isPickup) {
        ref.read(checkoutProvider.notifier).setFulfillment(FulfillmentMethod.delivery);
      }
      ref.read(checkoutProvider.notifier).refreshOffers();
    });
  }

  @override
  void dispose() {
    _phone.dispose();
    _promo.dispose();
    super.dispose();
  }

  bool _phoneReady() {
    return isValidUzPhone(normalizePhone(_phone.text));
  }

  Future<void> _calculateDelivery() async {
    if (!_phoneReady()) {
      ref.read(checkoutProvider.notifier).setError(AppStrings.checkoutEnterPhone);
      return;
    }
    ref.read(checkoutProvider.notifier)
      ..setPromoCode(_promo.text)
      ..setError(null);
    await ref.read(checkoutProvider.notifier).requestDeliveryQuote();
  }

  Future<void> _placeOrder() async {
    if (!_phoneReady()) {
      ref.read(checkoutProvider.notifier).setError(AppStrings.checkoutEnterPhone);
      return;
    }
    ref.read(checkoutProvider.notifier)
      ..setPromoCode(_promo.text)
      ..setError(null);
    final token = await ref.read(checkoutProvider.notifier).submitOrder();
    if (!mounted || token == null) return;
    if (token.isNotEmpty) {
      context.go('${AppRoutes.orderTrack}/$token');
    } else {
      context.go(AppRoutes.restaurants);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_initialized) {
      _initialized = true;
      final checkout = ref.read(checkoutProvider);
      final userPhone = ref.read(authStateProvider).valueOrNull?.phone;
      if (checkout.phone.isNotEmpty) {
        setUzPhoneController(_phone, checkout.phone);
      } else if (userPhone != null) {
        setUzPhoneController(_phone, userPhone);
        ref.read(checkoutProvider.notifier).setPhone(userPhone);
      }
      if (checkout.promoCode.isNotEmpty) {
        _promo.text = checkout.promoCode;
      }
    }

    final cart = ref.watch(cartProvider);
    final checkout = ref.watch(checkoutProvider);
    final businessId = ref.read(cartProvider.notifier).businessId;
    final subtotal = ref.read(cartProvider.notifier).total;
    final phoneValid = isValidUzPhone(normalizePhone(_phone.text));
    final busy = checkout.deliveryCalculating || checkout.placingOrder;
    final discount = checkout.promoDiscount + checkout.offerDiscount;
    final shownFee = checkout.freeDelivery ? 0 : checkout.deliveryFee;

    if (cart.isEmpty) {
      return CustomerPage(
        child: Column(
          children: [
            const SizedBox(height: 32),
            Text(AppStrings.cartEmpty, style: AppTypography.subtitle),
            const SizedBox(height: AppSpacing.lg),
            GestureDetector(
              onTap: () => context.go(AppRoutes.restaurants),
              child: Text(
                AppStrings.browseRestaurants,
                style: AppTypography.body.copyWith(color: AppColors.primary),
              ),
            ),
          ],
        ),
      );
    }

    return CustomerPage(
      title: AppStrings.checkoutStepDetails,
      subtitle: AppStrings.checkoutTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CheckoutPromoCard(
            controller: _promo,
            validating: checkout.validatingPromo,
            message: checkout.promoMessage,
            initialOpen: true,
            onApply: checkout.validatingPromo || businessId == null
                ? null
                : () {
                    ref.read(checkoutProvider.notifier).setPromoCode(_promo.text);
                    ref.read(checkoutProvider.notifier).applyPromo();
                  },
          ),
          const SizedBox(height: AppSpacing.lg),
          UzPhoneField(
            controller: _phone,
            hint: AppStrings.phonePlaceholder,
            onChanged: (value) {
              ref.read(checkoutProvider.notifier).setPhone(value);
              ref.read(checkoutProvider.notifier).setError(null);
            },
          ),
          const SizedBox(height: 8),
          Text(
            AppStrings.checkoutPhoneCourierHint,
            style: AppTypography.bodySmall.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: AppSpacing.lg),
          DeliveryLocationField(
            quoted: checkout.deliveryQuoted,
            busy: busy,
            onRecalculate: checkout.deliveryQuoted ? _calculateDelivery : null,
          ),
          if (checkout.deliveryQuoted) ...[
            const SizedBox(height: AppSpacing.lg),
            CustomerCard(
              child: CheckoutTotals(
                subtotal: subtotal,
                promoDiscount: discount,
                deliveryFee: shownFee,
              ),
            ),
          ],
          if (checkout.deliveryError != null && !checkout.deliveryQuoted) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              checkout.deliveryError!,
              style: AppTypography.bodySmall.copyWith(color: AppColors.danger),
            ),
          ],
          if (checkout.error != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              checkout.error!,
              style: AppTypography.bodySmall.copyWith(color: AppColors.danger),
            ),
          ],
          const SizedBox(height: AppSpacing.xxl),
          CheckoutDualActions(
            onSecondary: () {
              ref.read(checkoutProvider.notifier).clearAll();
              context.go(AppRoutes.cart);
            },
            onPrimary: () {
              if (checkout.deliveryQuoted) {
                _placeOrder();
              } else {
                _calculateDelivery();
              }
            },
            primaryLabel: checkout.placingOrder
                ? AppStrings.placingOrder
                : checkout.deliveryCalculating
                    ? AppStrings.deliveryCalculating
                    : checkout.deliveryQuoted
                        ? AppStrings.checkout
                        : AppStrings.calculateDeliveryPrice,
            primaryLoading: busy,
            primaryDisabled: !phoneValid,
          ),
        ],
      ),
    );
  }
}
