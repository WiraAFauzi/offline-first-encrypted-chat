import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class NotificationService {
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> initialize() async {
    await _requestPermission();
    await _setupTokenHandling();
    _listenForeground();
  }

  // ===============================
  // PERMISSION (Android 13+)
  // ===============================

  Future<void> _requestPermission() async {
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    debugPrint(
      "Notification permission: ${settings.authorizationStatus}",
    );
  }

  // ===============================
  // TOKEN HANDLING
  // ===============================

  Future<void> _setupTokenHandling() async {
    final token = await _messaging.getToken();

    if (token == null) {
      debugPrint("FCM token is null.");
      return;
    }

    debugPrint("FCM TOKEN:");
    debugPrint(token);

    await _saveTokenToFirestore(token);

    // 🔄 Listen for token refresh
    _messaging.onTokenRefresh.listen((newToken) async {
      debugPrint("FCM TOKEN REFRESHED:");
      debugPrint(newToken);

      await _saveTokenToFirestore(newToken);
    });
  }

  Future<void> _saveTokenToFirestore(String token) async {
    await _firestore.collection('fcm_tokens').doc(token).set({
      'createdAt': FieldValue.serverTimestamp(),
    });

    debugPrint("FCM token saved to Firestore.");
  }

  // ===============================
  // FOREGROUND LISTENER
  // ===============================

  void _listenForeground() {
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      debugPrint("Foreground notification received:");
      debugPrint("Title: ${message.notification?.title}");
      debugPrint("Body: ${message.notification?.body}");
      debugPrint("Data: ${message.data}");
    });
  }
}