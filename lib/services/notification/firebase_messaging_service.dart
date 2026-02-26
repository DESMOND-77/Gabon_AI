import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:gabonai/services/api/firebase/firebase_service.dart';
import 'package:gabonai/services/auth_service.dart';
import 'package:gabonai/services/notification/local_notification_service.dart';

/// Service for handling Firebase Cloud Messaging (FCM)
class FirebaseMessagingService {
  static final FirebaseMessagingService _instance = FirebaseMessagingService._internal();
  factory FirebaseMessagingService() => _instance;
  FirebaseMessagingService._internal();

  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  final LocalNotificationService _localNotificationService = LocalNotificationService();

  /// Initialize Firebase Messaging service
  Future<void> initialize() async {
    // Request permission for notifications
    await _requestPermission();

    // Get the FCM token
    final token = await _getFCMToken();
    if (token != null) {
      debugPrint('FCM Token: $token');
      // Save token to Firestore (will be done in saveTokenToFirestore)
    }

    // Handle foreground messages
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

    // Handle when app is opened from notification
    FirebaseMessaging.onMessageOpenedApp.listen(_handleOnMessageOpenedApp);

    // Check if app was opened from a terminated state
    await _checkInitialMessage();
  }

  /// Request notification permission
  Future<void> _requestPermission() async {
    try {
      final settings = await _firebaseMessaging.requestPermission(
        alert: true,
        announcement: true,
        badge: true,
        carPlay: false,
        criticalAlert: false,
        provisional: false,
        sound: true,
      );
      
      debugPrint('Notification permission status: ${settings.authorizationStatus}');
    } catch (e) {
      debugPrint('Error requesting notification permission: $e');
    }
  }

  /// Get FCM token for this device
  Future<String?> _getFCMToken() async {
    try {
      final token = await _firebaseMessaging.getToken();
      return token;
    } catch (e) {
      debugPrint('Error getting FCM token: $e');
      return null;
    }
  }

  /// Save FCM token to Firestore for the current user
  Future<void> saveTokenToFirestore(String userId) async {
    try {
      final token = await _getFCMToken();
      if (token != null) {
        // Store token in Firestore user document
        await FirestoreService.updateUser(userId, {
          'Uid':userId,
          'fcmToken': token,
          'tokenUpdatedAt': DateTime.now().toIso8601String(),
        });
        debugPrint('FCM token saved to Firestore');
      }
    } catch (e) {
      debugPrint('Error saving FCM token: $e');
    }
  }

  /// Handle incoming messages when app is in foreground
  void _handleForegroundMessage(RemoteMessage message) async {
    debugPrint('Foreground message received: ${message.notification?.title}');

    final title = message.notification?.title ?? 'Notification';
    final body = message.notification?.body ?? '';
    final data = message.data;

    // Show local notification
    await _localNotificationService.showNotification(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: title,
      body: body,
      payload: data['type'] ?? 'foreground_message',
    );
  }

  /// Handle when user taps on notification and app is in background
  void _handleOnMessageOpenedApp(RemoteMessage message) async {
    debugPrint('Notification opened from background: ${message.notification?.title}');
    _handleNotificationTap(message.data);
  }

  /// Check for initial message (when app was launched from killed state)
  Future<void> _checkInitialMessage() async {
    try {
      final message = await _firebaseMessaging.getInitialMessage();
      if (message != null) {
        debugPrint('App launched from notification: ${message.notification?.title}');
        _handleNotificationTap(message.data);
      }
    } catch (e) {
      debugPrint('Error checking initial message: $e');
    }
  }

  /// Handle notification tap - navigate to appropriate screen
  void _handleNotificationTap(Map<String, dynamic> data) {
    final type = data['type'] as String?;
    
    switch (type) {
      case 'new_listing':
        // Navigate to admin dashboard or listings management
        debugPrint('Navigate to listing management');
        break;
      case 'listing_approved':
      case 'listing_rejected':
        // Navigate to user's listings
        debugPrint('Navigate to my listings');
        break;
      case 'new_post':
        // Navigate to feed
        debugPrint('Navigate to feed');
        break;
      default:
        debugPrint('Unknown notification type: $type');
    }
  }

  /// Subscribe user to a topic (e.g., 'all_users', 'admin')
  Future<void> subscribeToTopic(String topic) async {
    try {
      await _firebaseMessaging.subscribeToTopic(topic);
      debugPrint('Subscribed to topic: $topic');
    } catch (e) {
      debugPrint('Error subscribing to topic: $e');
    }
  }

  /// Unsubscribe from a topic
  Future<void> unsubscribeFromTopic(String topic) async {
    try {
      await _firebaseMessaging.unsubscribeFromTopic(topic);
      debugPrint('Unsubscribed from topic: $topic');
    } catch (e) {
      debugPrint('Error unsubscribing from topic: $e');
    }
  }

  /// Send notification to a specific user via FCM (using topic)
  /// Note: In production, you would use Firebase Admin SDK on your server
  /// or Cloud Functions to send to specific tokens
  Future<void> sendNotificationToTopic({
    required String topic,
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    // This would typically be handled by a Cloud Function or your backend
    // For now, we'll use local notification as a fallback
    debugPrint('Would send FCM notification to topic: $topic');
  }

  /// Send notification to admin users
  Future<void> notifyAdminUsers({
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    // In production, use Cloud Functions to send to all admins
    // For local notification (fallback)
    await _localNotificationService.showNotification(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: title,
      body: body,
      payload: data?['type'] ?? 'admin_notification',
    );
  }

  /// Delete FCM token (for logout or token refresh)
  Future<void> deleteToken() async {
    try {
      await _firebaseMessaging.deleteToken();
      debugPrint('FCM token deleted');
    } catch (e) {
      debugPrint('Error deleting FCM token: $e');
    }
  }
}

