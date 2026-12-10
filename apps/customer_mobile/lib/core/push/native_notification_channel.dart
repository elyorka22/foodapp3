import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Must match backend FCM `android.notification.channelId`.
const foodAppNotificationChannelId = 'foodapp_default';
const foodAppNotificationChannelName = 'FoodApp bildirishnomalar';

const foodAppAndroidNotificationChannel = AndroidNotificationChannel(
  foodAppNotificationChannelId,
  foodAppNotificationChannelName,
  description: 'Buyurtma va aksiya xabarlari',
  importance: Importance.max,
  playSound: true,
  enableVibration: true,
  showBadge: true,
);

const foodAppAndroidNotificationIcon = '@drawable/ic_stat_foodapp';

const foodAppAndroidNotificationDetails = AndroidNotificationDetails(
  foodAppNotificationChannelId,
  foodAppNotificationChannelName,
  icon: foodAppAndroidNotificationIcon,
  largeIcon: DrawableResourceAndroidBitmap(foodAppAndroidNotificationIcon),
  importance: Importance.max,
  priority: Priority.max,
  playSound: true,
  enableVibration: true,
  visibility: NotificationVisibility.public,
  category: AndroidNotificationCategory.message,
  ticker: 'FoodApp',
);
