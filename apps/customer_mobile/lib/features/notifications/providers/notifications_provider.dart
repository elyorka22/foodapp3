import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/dio_client.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/local_notification_store.dart';
import '../data/notifications_repository.dart';

final notificationsRepositoryProvider = Provider<NotificationsRepository>((ref) {
  return NotificationsRepository(ref.watch(dioProvider));
});

final notificationsListProvider = FutureProvider.autoDispose<List<NotificationItem>>((ref) async {
  final local = await LocalNotificationStore.read();
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return local;

  try {
    final remote = await ref.watch(notificationsRepositoryProvider).fetchList();
    final remoteIds = remote.map((item) => item.id).toSet();
    return [
      ...remote,
      for (final item in local)
        if (!remoteIds.contains(item.id)) item,
    ];
  } catch (_) {
    return local;
  }
});

final notificationsUnreadProvider = FutureProvider.autoDispose<int>((ref) async {
  final local = await LocalNotificationStore.read();
  final localUnread = local.where((item) => !item.isRead).length;
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return localUnread;

  try {
    final remoteUnread =
        await ref.watch(notificationsRepositoryProvider).fetchUnreadCount();
    final remote = await ref.watch(notificationsRepositoryProvider).fetchList();
    final remoteIds = remote.map((item) => item.id).toSet();
    final extra = local
        .where((item) => !item.isRead && !remoteIds.contains(item.id))
        .length;
    return remoteUnread + extra;
  } catch (_) {
    return localUnread;
  }
});
