import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/realtime/orders_socket_service.dart';
import '../../../core/utils/order_error.dart';
import '../../checkout/data/orders_repository.dart';
import '../models/order_tracking_snapshot.dart';
import '../../../shared/models/order_track_model.dart';

/// Polls the order, slower after two minutes. A socket update skips the wait.
final orderTrackingProvider = StreamProvider.autoDispose
    .family<OrderTrackingSnapshot, String>((ref, trackingToken) async* {
  final repo = ref.watch(ordersRepositoryProvider);
  final started = DateTime.now();
  final socket = OrdersSocketServiceStub();
  var wake = Completer<void>();
  OrderTrackModel? pushed;
  OrderTrackModel? lastOrder;

  void takePush(Map<String, dynamic> payload) {
    try {
      pushed = OrderTrackModel.fromJson(payload);
    } catch (_) {
      return;
    }
    if (!wake.isCompleted) wake.complete();
  }

  await socket.connect();
  socket.onOrderUpdated(takePush);
  await socket.joinOrder(trackingToken);
  ref.onDispose(() {
    socket.disconnect();
  });

  while (true) {
    if (pushed != null) {
      final next = pushed!;
      lastOrder = next;
      pushed = null;
      yield OrderTrackingSnapshot(order: next);
      if (_isTerminal(next.status)) break;
    } else {
      try {
        final order = await repo.trackOrder(trackingToken);
        lastOrder = order;
        yield OrderTrackingSnapshot(order: order);
        if (_isTerminal(order.status)) break;
      } catch (e) {
        if (isOrderMissingError(e)) rethrow;
        if (lastOrder != null) {
          yield OrderTrackingSnapshot(
            order: lastOrder,
            isStale: true,
            pollError: e.toString(),
          );
        } else {
          rethrow;
        }
      }
    }

    final elapsed = DateTime.now().difference(started);
    final interval = elapsed < const Duration(minutes: 2)
        ? const Duration(seconds: 5)
        : const Duration(seconds: 15);
    await Future.any<void>([
      Future<void>.delayed(interval),
      wake.future,
    ]);
    if (wake.isCompleted) wake = Completer<void>();
  }
});

bool _isTerminal(String status) =>
    status == 'DELIVERED' || status == 'CANCELLED';
