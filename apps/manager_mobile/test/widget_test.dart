import 'package:flutter_test/flutter_test.dart';
import 'package:manager_mobile/shared/models/auth_model.dart';
import 'package:manager_mobile/shared/models/order_model.dart';

void main() {
  test('StaffOrderModel parses next status', () {
    final order = StaffOrderModel(
      id: '1',
      orderNumber: '100',
      status: 'PENDING',
      total: 50000,
    );
    expect(order.nextStatus, 'ACCEPTED');
    expect(order.canRequestCourier, false);
  });

  test('AuthUserModel accepts only a platform manager', () {
    const manager = AuthUserModel(
      id: '2',
      fullName: 'Manager',
      role: 'MANAGER',
    );
    const owner = AuthUserModel(
      id: '1',
      fullName: 'Owner',
      role: 'BUSINESS',
    );
    expect(manager.isManager, true);
    expect(owner.isManager, false);
    expect(manager.homeRoute, '/manager');
  });
}
