import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../settings/data/settings_repository.dart';
import '../data/orders_repository.dart';
import '../../../shared/models/order_model.dart';

const _pollInterval = Duration(seconds: 15);
const _retryPause = Duration(seconds: 3);

bool _isTransientNetworkError(Object error) {
  if (error is! DioException) return false;
  switch (error.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.connectionError:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
    case DioExceptionType.unknown:
      return true;
    case DioExceptionType.badResponse:
      final code = error.response?.statusCode ?? 0;
      return code >= 500;
    default:
      return false;
  }
}

Future<List<StaffOrderModel>> _loadOrders(
  OrdersRepository repo, {
  String? statusGroup,
}) async {
  Object? lastError;
  for (var attempt = 0; attempt < 3; attempt++) {
    try {
      return await repo.fetchOrders(statusGroup: statusGroup);
    } catch (error) {
      lastError = error;
      final canRetry = _isTransientNetworkError(error) && attempt < 2;
      if (!canRetry) rethrow;
      await Future<void>.delayed(Duration(milliseconds: 400 * (attempt + 1)));
    }
  }
  throw lastError ?? Exception('So\'rov bajarilmadi');
}

/// Keeps asking for orders. A dropped connection does not freeze the screen:
/// the last successful list stays, and a failed first load is tried again.
Stream<List<StaffOrderModel>> _pollOrders(
  Ref ref,
  Future<List<StaffOrderModel>> Function() load,
) {
  final controller = StreamController<List<StaffOrderModel>>();
  var closed = false;
  ref.onDispose(() {
    closed = true;
    if (!controller.isClosed) {
      controller.close();
    }
  });

  Future<void> run() async {
    var hasOrders = false;
    while (!closed) {
      try {
        final orders = await load();
        if (closed || controller.isClosed) return;
        hasOrders = true;
        controller.add(orders);
        await Future<void>.delayed(_pollInterval);
      } catch (error, stack) {
        if (closed || controller.isClosed) return;
        if (!hasOrders) {
          controller.addError(error, stack);
        }
        await Future<void>.delayed(_retryPause);
      }
    }
  }

  run();
  return controller.stream;
}

@Deprecated('Use managerOpenOrdersPollingProvider or managerClosedOrdersPollingProvider')
final orderFilterProvider = StateProvider<String?>((ref) => null);

@Deprecated('Use managerOpenOrdersPollingProvider')
final ordersPollingProvider = StreamProvider.autoDispose<List<StaffOrderModel>>((ref) {
  return _pollOrders(ref, () {
    return _loadOrders(ref.read(ordersRepositoryProvider), statusGroup: 'open');
  });
});

/// Manager: orders awaiting accept or courier dispatch.
final managerOpenOrdersPollingProvider =
    StreamProvider.autoDispose<List<StaffOrderModel>>((ref) {
  return _pollOrders(ref, () {
    return _loadOrders(ref.read(ordersRepositoryProvider), statusGroup: 'open');
  });
});

/// Manager: processed orders (courier called or finished).
final managerClosedOrdersPollingProvider =
    StreamProvider.autoDispose<List<StaffOrderModel>>((ref) {
  return _pollOrders(ref, () {
    return _loadOrders(ref.read(ordersRepositoryProvider), statusGroup: 'closed');
  });
});

/// All restaurant orders — filtered on the client for open/closed tabs.
final restaurantAllOrdersPollingProvider =
    StreamProvider.autoDispose<List<StaffOrderModel>>((ref) {
  return _pollOrders(ref, () {
    return _loadOrders(ref.read(ordersRepositoryProvider));
  });
});

final openOrdersPollingProvider =
    Provider.autoDispose<AsyncValue<List<StaffOrderModel>>>((ref) {
  return ref.watch(restaurantAllOrdersPollingProvider).whenData(
        (orders) => orders.where((o) => o.isOpenForRestaurant).toList(),
      );
});

final closedOrdersPollingProvider =
    Provider.autoDispose<AsyncValue<List<StaffOrderModel>>>((ref) {
  return ref.watch(restaurantAllOrdersPollingProvider).whenData(
        (orders) => orders.where((o) => o.isClosedForRestaurant).toList(),
      );
});

@Deprecated('Use openOrdersPollingProvider')
final newOrdersPollingProvider = openOrdersPollingProvider;

@Deprecated('Use closedOrdersPollingProvider')
final historyOrdersPollingProvider = closedOrdersPollingProvider;

final restaurantOrderProvider =
    FutureProvider.autoDispose.family<StaffOrderModel, String>((ref, orderId) async {
  return ref.read(ordersRepositoryProvider).fetchOrder(orderId);
});

final dispatchModeProvider = FutureProvider.autoDispose<String>((ref) async {
  return ref.read(settingsRepositoryProvider).fetchCourierDispatchMode();
});
