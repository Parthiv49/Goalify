import 'package:firebase_messaging/firebase_messaging.dart';

class FirebaseMsg {
  final msgService = FirebaseMessaging.instance;

  static Future<void> initFCM() async {
    final msgService = FirebaseMessaging.instance;
    await msgService.requestPermission();
    var token = await msgService.getToken();
    print("Token: $token");

    FirebaseMessaging.onBackgroundMessage(handleNotification);
    FirebaseMessaging.onMessage.listen(handleNotification);
  }
}


Future<void> handleNotification(RemoteMessage msg) async {

}