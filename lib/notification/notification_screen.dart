import 'package:flutter/material.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

class NotificationScreen extends StatelessWidget {
  final RemoteMessage? message; // Keep this for direct initial push

  const NotificationScreen({super.key, this.message});

  @override
  Widget build(BuildContext context) {
    // Try to get message from arguments first, then fallback to the direct message
    final RemoteMessage? receivedMessage =
        (ModalRoute.of(context)?.settings.arguments as RemoteMessage?) ?? message;

    String notificationTitle = 'No Notification';
    String notificationBody = 'No body';

    if (receivedMessage?.notification != null) {
      notificationTitle = receivedMessage!.notification!.title ?? 'No Title';
      notificationBody = receivedMessage.notification!.body ?? 'No Body';
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notification Details'),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              notificationTitle,
              style: Theme.of(context).textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            Text(
              notificationBody,
              style: Theme.of(context).textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
            if (receivedMessage?.data != null && receivedMessage!.data.isNotEmpty) ...[
              const SizedBox(height: 20),
              Text(
                'Data Payload:',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Text(
                  receivedMessage.data.toString(),
                  textAlign: TextAlign.center,
                ),
              ),
            ]
          ],
        ),
      ),
    );
  }
}