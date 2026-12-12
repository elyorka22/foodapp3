import 'package:socket_io_client/socket_io_client.dart' as io;

import '../config/app_config.dart';

/// Socket.IO client for `namespace: /orders` (see backend OrdersGateway).
///
/// Tracking still polls HTTP. This socket wakes the screen when the status changes.
abstract class OrdersSocketService {
  Future<void> connect({String? authToken});
  Future<void> joinOrder(String trackingToken);
  void onOrderUpdated(void Function(Map<String, dynamic> payload) handler);
  Future<void> disconnect();
}

class OrdersSocketServiceStub implements OrdersSocketService {
  io.Socket? _socket;
  String? _token;
  void Function(Map<String, dynamic> payload)? _handler;

  @override
  Future<void> connect({String? authToken}) async {
    await disconnect();
    final socket = io.io(
      ordersSocketUrl,
      io.OptionBuilder().setTransports(['websocket']).enableAutoConnect().build(),
    );
    socket.on('orderUpdated', (data) {
      final handler = _handler;
      if (handler == null || data is! Map) return;
      handler(Map<String, dynamic>.from(data));
    });
    socket.onConnect((_) {
      final token = _token;
      if (token != null && token.isNotEmpty) {
        socket.emit('joinOrder', token);
      }
    });
    _socket = socket;
  }

  @override
  Future<void> joinOrder(String trackingToken) async {
    _token = trackingToken;
    final socket = _socket;
    if (socket != null && socket.connected) {
      socket.emit('joinOrder', trackingToken);
    }
  }

  @override
  void onOrderUpdated(void Function(Map<String, dynamic> payload) handler) {
    _handler = handler;
  }

  @override
  Future<void> disconnect() async {
    _socket?.dispose();
    _socket = null;
    _token = null;
  }
}

String get ordersSocketUrl => '${AppConfig.normalizedWsBaseUrl}/orders';
