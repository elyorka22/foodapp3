/// Customer-facing order timeline — 3 stages only.
abstract final class OrderStatusSteps {
  static const steps = [
    OrderStep(
      id: 'establishment',
      backendStatuses: ['PENDING', 'ACCEPTED', 'PREPARING'],
      label: 'Restoran',
      iconName: 'store',
    ),
    OrderStep(
      id: 'courier',
      backendStatuses: [
        'COURIER_ASSIGNED',
        'ARRIVED_AT_RESTAURANT',
        'PICKED_UP',
        'DELIVERING',
      ],
      label: 'Kuryer',
      iconName: 'delivery',
    ),
    OrderStep(
      id: 'client',
      backendStatuses: ['DELIVERED'],
      label: 'Yetkazildi',
      iconName: 'home',
    ),
  ];

  static int activeIndex(String status) {
    if (status == 'CANCELLED') return -1;
    if (status == 'DELIVERED') return steps.length;
    for (var i = 0; i < steps.length; i++) {
      if (steps[i].backendStatuses.contains(status)) return i;
    }
    return 0;
  }

  static String headline(String status) {
    return switch (status) {
      'PENDING' => 'Kutilmoqda',
      'ACCEPTED' => 'Tasdiqlandi',
      'PREPARING' => 'Tayyorlanmoqda',
      'COURIER_ASSIGNED' => 'Kuryer yo‘lda',
      'ARRIVED_AT_RESTAURANT' => 'Kuryer restoranda',
      'PICKED_UP' => 'Olib ketildi',
      'DELIVERING' => 'Yetkazilmoqda',
      'DELIVERED' => 'Yetkazildi',
      'CANCELLED' => 'Bekor qilindi',
      _ => status,
    };
  }

  static String? statusHint(String status) {
    return switch (status) {
      'PENDING' => 'Buyurtma qabul qilindi',
      'ACCEPTED' => 'Tasdiqlandi',
      'PREPARING' => 'Tayyorlanmoqda',
      'COURIER_ASSIGNED' => 'Kuryer biriktirildi',
      'ARRIVED_AT_RESTAURANT' => 'Kuryer restoranda',
      'PICKED_UP' => 'Buyurtma olib ketildi',
      'DELIVERING' => "Yo'lda",
      'DELIVERED' => 'Yetkazildi',
      _ => null,
    };
  }

  static bool isTerminal(String status) =>
      status == 'DELIVERED' || status == 'CANCELLED';

  /// How full the 4-part orange bar is. 4 means every part is filled.
  static double progressFill(String status) {
    return switch (status) {
      'PENDING' => 0.45,
      'ACCEPTED' => 1,
      'PREPARING' => 1.55,
      'COURIER_ASSIGNED' => 2.2,
      'ARRIVED_AT_RESTAURANT' => 2.6,
      'PICKED_UP' => 3,
      'DELIVERING' => 3.45,
      'DELIVERED' => 4,
      _ => 0,
    };
  }
}

class OrderStep {
  const OrderStep({
    required this.id,
    required this.backendStatuses,
    required this.label,
    required this.iconName,
  });

  final String id;
  final List<String> backendStatuses;
  final String label;
  final String iconName;
}
