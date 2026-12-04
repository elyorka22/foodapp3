import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'notifications_repository.dart';

/// Pushes that arrived on this phone. Guests can read them without an account.
class LocalNotificationStore {
  static const _key = 'foodapp_device_notifications';
  static const _max = 50;

  static Future<List<NotificationItem>> read() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return [];

    final decoded = jsonDecode(raw);
    if (decoded is! List) return [];

    final items = <NotificationItem>[];
    for (final row in decoded) {
      if (row is! Map) continue;
      final map = Map<String, dynamic>.from(row);
      final id = map['id']?.toString() ?? '';
      if (id.isEmpty) continue;
      items.add(
        NotificationItem(
          id: id,
          title: map['title']?.toString() ?? '',
          body: map['body']?.toString() ?? '',
          type: map['type']?.toString() ?? 'SYSTEM',
          isRead: map['isRead'] == true,
          createdAt: map['createdAt']?.toString() ?? '',
          route: map['route']?.toString(),
        ),
      );
    }
    return items;
  }

  static Future<void> addFromPush({
    required String title,
    required String body,
    required Map<String, dynamic> data,
  }) async {
    var id = data['notificationId']?.toString() ?? '';
    if (id.isEmpty || id == 'broadcast' || id == 'guest') {
      id = DateTime.now().millisecondsSinceEpoch.toString();
    }

    final items = await read();
    if (items.any((item) => item.id == id)) return;

    items.insert(
      0,
      NotificationItem(
        id: id,
        title: title,
        body: body,
        type: data['type']?.toString() ?? 'SYSTEM',
        isRead: false,
        createdAt: DateTime.now().toIso8601String(),
        route: data['route']?.toString(),
      ),
    );
    if (items.length > _max) {
      items.removeRange(_max, items.length);
    }
    await _write(items);
  }

  static Future<void> markRead(String id) async {
    final items = await read();
    final next = [
      for (final item in items)
        if (item.id == id) item.copyWith(isRead: true) else item,
    ];
    await _write(next);
  }

  static Future<void> markAllRead() async {
    final items = await read();
    await _write([
      for (final item in items) item.copyWith(isRead: true),
    ]);
  }

  static Future<void> _write(List<NotificationItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    final rows = [
      for (final item in items)
        {
          'id': item.id,
          'title': item.title,
          'body': item.body,
          'type': item.type,
          'isRead': item.isRead,
          'createdAt': item.createdAt,
          'route': item.route,
        },
    ];
    await prefs.setString(_key, jsonEncode(rows));
  }
}
