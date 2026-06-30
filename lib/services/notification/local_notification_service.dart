import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/foundation.dart';

/// Service for handling local notifications using flutter_local_notifications
class LocalNotificationService {
  static final LocalNotificationService _instance = LocalNotificationService._internal();
  factory LocalNotificationService() => _instance;
  LocalNotificationService._internal();

  final FlutterLocalNotificationsPlugin _notificationsPlugin = FlutterLocalNotificationsPlugin();

  /// Initialize the local notification service
  Future<void> initialize() async {
    final AndroidInitializationSettings androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    final DarwinInitializationSettings iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

//     //android notification channel setup (for Android 8.0+)
//      final _androidChannel = const AndroidNotificationChannel(
//       'gabonai_channel', // id
//       'Gabon AI Notifications', // name
//       description: 'Notifications from Gabon AI app', // description
//       importance: Importance.max,
//     );
// // flag to track initialization status
// bool _isFlutterLocalNotificationInitialized = false;

// // counter for generation unique IDs
// int _notificationCounter = 0;




    final InitializationSettings initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notificationsPlugin.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    // Request permissions for Android 13+
    await _requestPermissions();
  }

  /// Request notification permissions
  Future<void> _requestPermissions() async {
    // Android 13+ requires POST_NOTIFICATIONS permission
    final androidPlugin = _notificationsPlugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin != null) {
      await androidPlugin.requestNotificationsPermission();
    }

    // iOS permissions
    final iosPlugin = _notificationsPlugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    if (iosPlugin != null) {
      await iosPlugin.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
    }
  }

  /// Handle notification tap
  void _onNotificationTapped(NotificationResponse response) {
    debugPrint('Local notification tapped: ${response.payload}');
    // Handle notification tap - navigate to specific screen based on payload
    // This can be extended to use GoRouter for navigation
  }

  /// Show a local notification
  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'gabonai_channel',
      'Gabon AI Notifications',
      channelDescription: 'Notifications from Gabon AI app',
      importance: Importance.high,
      priority: Priority.high,
      showWhen: true,
      enableVibration: true,
      playSound: true,
    );

    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const NotificationDetails notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notificationsPlugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: notificationDetails,
      payload: payload,
    );
  }

  /// Show notification for new listing (admin notification)
  Future<void> showNewListingNotification({
    required String listingTitle,
    required String creatorName,
    required String category,
  }) async {
    await showNotification(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: '📢 Nouvelle annonce',
      body: '$creatorName a publié une nouvelle annonce: $listingTitle ($category)',
      payload: 'new_listing',
    );
  }

  /// Show notification for listing approval
  Future<void> showListingApprovedNotification({
    required String listingTitle,
  }) async {
    await showNotification(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: '✅ Annonce approuvée',
      body: 'Votre annonce "$listingTitle" a été approuvée par l\'administrateur.',
      payload: 'listing_approved',
    );
  }

  /// Show notification for listing rejection
  Future<void> showListingRejectedNotification({
    required String listingTitle,
    String? reason,
  }) async {
    await showNotification(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: '❌ Annonce rejetée',
      body: reason != null 
          ? 'Votre annonce "$listingTitle" a été rejetée: $reason'
          : 'Votre annonce "$listingTitle" a été rejetée par l\'administrateur.',
      payload: 'listing_rejected',
    );
  }

  /// Show notification for new post (all users)
  Future<void> showNewPostNotification({
    required String listingTitle,
    required String category,
    required String location,
  }) async {
    await showNotification(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: '🆕 Nouvelle annonce disponible',
      body: '$listingTitle - $category à $location',
      payload: 'new_post',
    );
  }

  /// Cancel a specific notification
  Future<void> cancelNotification(int id) async {
    await _notificationsPlugin.cancel(id: id);
  }

  /// Cancel all notifications
  Future<void> cancelAllNotifications() async {
    await _notificationsPlugin.cancelAll();
  }
}

