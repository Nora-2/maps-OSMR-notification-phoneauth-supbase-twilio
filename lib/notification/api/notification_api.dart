import 'dart:convert';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:maps/core/Routing/router_name.dart';
import 'package:maps/main.dart'; // Ensure this is imported for navigatorKey

Future<void> handler(RemoteMessage message) async {
  print('Title (background):${message.notification!.title}');
  print('Body (background):${message.notification!.body}');

}

class FirebaseApi {
  final _firebasemessagnig = FirebaseMessaging.instance;
  final androidChannel = const AndroidNotificationChannel(
    'high_importance_channel', // id القناة (لازم يكون ثابت)
    'High Importance Notifications', // اسم القناة (بيظهر في إعدادات النظام)
    description: 'This channel is used for important notifications',
    importance: Importance.high, // importance لازم يكون High
  );
  final _localnotifications = FlutterLocalNotificationsPlugin();

  // New function to handle navigation from any notification source
  void handleNotificationNavigation(RemoteMessage? message) {
    if (message == null) {
      print('Received a null message, no navigation.');
      return;
    }
    print('Navigating to notification screen with message: ${message.messageId}');
    // Ensure the navigatorKey.currentState is not null before pushing
    if (navigatorKey.currentState != null) {
      navigatorKey.currentState!.pushNamed(
        notificationScreen,
        arguments: message,
      );
    } else {
      print('Navigator key state is null, cannot navigate.');
    }
  }

  Future initPushNotifications() async {
    await FirebaseMessaging.instance
        .setForegroundNotificationPresentationOptions(
            alert: true, badge: true, sound: true);

    // Only set one listener for onMessageOpenedApp
    FirebaseMessaging.onMessageOpenedApp.listen(handleNotificationNavigation);

    // Handle background messages
    FirebaseMessaging.onBackgroundMessage(handler);

    FirebaseMessaging.onMessage.listen((message) {
      final notification = message.notification;
      if (notification == null) return;
      _localnotifications.show(
          notification.hashCode,
          notification.title,
          notification.body,
          NotificationDetails(
            android: AndroidNotificationDetails(
              androidChannel.id,
              androidChannel.name,
              channelDescription: androidChannel.description,
              importance: Importance.high,
              priority: Priority.high,
              playSound: true,
            ),
          ),
          payload: jsonEncode(message.toMap()));
    });
  }

  Future<void> initLocalNotifications() async {
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings settings =
        InitializationSettings(android: androidSettings);

    await _localnotifications.initialize(
      settings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        if (response.payload != null) {
          final message = RemoteMessage.fromMap(jsonDecode(response.payload!));
          handleNotificationNavigation(message); // Use the centralized handler
        }
      },
    );
    final platform = _localnotifications.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await platform?.createNotificationChannel(androidChannel);
  }

  Future<void> initNotifications() async {
    await _firebasemessagnig.requestPermission();
    final FCMToken = await _firebasemessagnig.getToken();
    print('token: $FCMToken'); // Added 'token: ' for clarity
    initPushNotifications();
    initLocalNotifications();
  }
}