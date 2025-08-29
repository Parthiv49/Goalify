import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:goalify/services/ai_service.dart';

class FirebaseMsg {
  final msgService = FirebaseMessaging.instance;
  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  static final AIService _aiService = AIService();

  static Future<void> initFCM() async {
    final msgService = FirebaseMessaging.instance;
    await msgService.requestPermission();
    var token = await msgService.getToken();
    print("Token: $token");

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const InitializationSettings initializationSettings =
        InitializationSettings(android: initializationSettingsAndroid);
    await _localNotifications.initialize(initializationSettings);

    FirebaseMessaging.onBackgroundMessage(handleNotification);
    FirebaseMessaging.onMessage.listen(handleNotification);
  }

  static Future<void> handleNotification(RemoteMessage msg) async {
    final goalCategory = msg.data['category'] ?? 'General';
    final motivationalQuote =
        await _aiService.getMotivationalQuote(goalCategory);

    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
      'goalify_channel',
      'Goalify Notifications',
      channelDescription: 'Notifications for Goalify app',
      importance: Importance.max,
      priority: Priority.high,
      showWhen: false,
    );
    const NotificationDetails platformChannelSpecifics =
        NotificationDetails(android: androidPlatformChannelSpecifics);
    await _localNotifications.show(
      0,
      msg.notification?.title ?? 'Goalify',
      motivationalQuote,
      platformChannelSpecifics,
    );
  }
}
