import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gabonai/data/models/listing_model.dart';
import 'package:gabonai/data/models/user_model.dart';
import 'package:gabonai/services/api/firebase/firebase_service.dart';
import 'package:gabonai/services/notification/local_notification_service.dart';
import 'package:gabonai/services/notification/firebase_messaging_service.dart';

/// Unified Notification Service that handles all app notifications
/// Combines Firebase Cloud Messaging and Local Notifications
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final LocalNotificationService _localNotificationService = LocalNotificationService();
  final FirebaseMessagingService _firebaseMessagingService = FirebaseMessagingService();

  /// Initialize all notification services
  Future<void> initialize() async {
    // Initialize local notifications
    await _localNotificationService.initialize();
    
    // Initialize Firebase Messaging
    await _firebaseMessagingService.initialize();
    
    debugPrint('NotificationService initialized');
  }

  /// Save FCM token for the current user (call after login)
  Future<void> saveUserToken(String userId) async {
    await _firebaseMessagingService.saveTokenToFirestore(userId);
  }

  /// Subscribe user to notification topics based on their role
  Future<void> subscribeUserToTopics(UserRole role) async {
    // All users subscribe to 'all_users' topic for new posts
    await _firebaseMessagingService.subscribeToTopic('all_users');
    
    // Admins subscribe to 'admin' topic
    if (role == UserRole.admin) {
      await _firebaseMessagingService.subscribeToTopic('admin');
    }
    
    debugPrint('User subscribed to notification topics based on role: $role');
  }

  /// Unsubscribe from notification topics (call on logout)
  Future<void> unsubscribeFromTopics(UserRole role) async {
    await _firebaseMessagingService.unsubscribeFromTopic('all_users');
    
    if (role == UserRole.admin) {
      await _firebaseMessagingService.unsubscribeFromTopic('admin');
    }
  }

  // ==================== NOTIFICATION TRIGGERS ====================

  /// Notify admin when a new listing/announce is published
  /// This is called when a user creates a new listing
  Future<void> notifyAdminNewListing({
    required ListingModel listing,
    required String creatorName,
  }) async {
    try {
      // Show local notification to admin (if admin is using the app)
      await _localNotificationService.showNewListingNotification(
        listingTitle: listing.title,
        creatorName: creatorName,
        category: listing.category.displayName,
      );

      // Get all admin users and send FCM notifications
      final adminUsers = await _getAdminUsers();
      for (final admin in adminUsers) {
        if (admin['fcmToken'] != null) {
          // In production, you'd use Firebase Admin SDK or Cloud Functions
          // to send push notifications to specific tokens
          debugPrint('Would send FCM to admin: ${admin['email']}');
        }
      }

      // Also send via topic (admins subscribe to 'admin' topic)
      await _firebaseMessagingService.notifyAdminUsers(
        title: '📢 Nouvelle annonce en attente',
        body: '${listing.title} - ${listing.category.displayName}',
        data: {
          'type': 'new_listing',
          'listingId': listing.id,
          'creatorId': listing.creatorId,
        },
      );

      debugPrint('Admin notified about new listing: ${listing.title}');
    } catch (e) {
      debugPrint('Error notifying admin about new listing: $e');
    }
  }

  /// Notify user when their listing is approved
  Future<void> notifyUserListingApproved({
    required ListingModel listing,
    required String userToken,
  }) async {
    try {
      // Show local notification
      await _localNotificationService.showListingApprovedNotification(
        listingTitle: listing.title,
      );

      // In production, send FCM to user's token
      debugPrint('Would send FCM to user for approval notification');
      
      // Save notification to Firestore for the user
      await _saveNotificationToFirestore(
        userId: listing.creatorId,
        type: NotificationType.listingApproved,
        title: '✅ Annonce approuvée',
        body: 'Votre annonce "${listing.title}" a été approuvée.',
        relatedId: listing.id,
      );

      debugPrint('User notified about listing approval: ${listing.title}');
    } catch (e) {
      debugPrint('Error notifying user about listing approval: $e');
    }
  }

  /// Notify user when their listing is rejected
  Future<void> notifyUserListingRejected({
    required ListingModel listing,
    String? rejectionReason,
    required String userToken,
  }) async {
    try {
      // Show local notification
      await _localNotificationService.showListingRejectedNotification(
        listingTitle: listing.title,
        reason: rejectionReason,
      );

      // In production, send FCM to user's token
      debugPrint('Would send FCM to user for rejection notification');

      // Save notification to Firestore for the user
      await _saveNotificationToFirestore(
        userId: listing.creatorId,
        type: NotificationType.listingRejected,
        title: '❌ Annonce rejetée',
        body: rejectionReason != null
            ? 'Votre annonce "${listing.title}" a été rejetée: $rejectionReason'
            : 'Votre annonce "${listing.title}" a été rejetée.',
        relatedId: listing.id,
      );

      debugPrint('User notified about listing rejection: ${listing.title}');
    } catch (e) {
      debugPrint('Error notifying user about listing rejection: $e');
    }
  }

  /// Notify all users when a new approved listing is published
  /// This is called when admin approves a listing
  Future<void> notifyAllUsersNewPost({
    required ListingModel listing,
  }) async {
    try {
      // Show local notification
      await _localNotificationService.showNewPostNotification(
        listingTitle: listing.title,
        category: listing.category.displayName,
        location: listing.location,
      );

      // Subscribe all users to 'all_users' topic and send notification
      // In production, this would be handled by a Cloud Function
      // when the listing is approved
      debugPrint('Would send FCM to all_users topic for new approved listing');

      // Note: The actual FCM sending to all users should be done via
      // Firebase Cloud Functions triggered by the listing approval
      // See: https://firebase.google.com/docs/functions/firestore-events

      debugPrint('All users notified about new post: ${listing.title}');
    } catch (e) {
      debugPrint('Error notifying all users about new post: $e');
    }
  }

  // ==================== FIRESTORE HELPERS ====================

  /// Get all admin users from Firestore
  Future<List<Map<String, dynamic>>> _getAdminUsers() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: 'admin')
          .get();
      
      return snapshot.docs.map((doc) => {'Uid': doc.id, ...doc.data()}).toList();
    } catch (e) {
      debugPrint('Error getting admin users: $e');
      return [];
    }
  }

  /// Get user by ID
  Future<Map<String, dynamic>?> _getUserById(String userId) async {
    try {
      return await FirestoreService.getUser(userId);
    } catch (e) {
      debugPrint('Error getting user: $e');
      return null;
    }
  }

  /// Save notification to Firestore for user history
  Future<void> _saveNotificationToFirestore({
    required String userId,
    required NotificationType type,
    required String title,
    required String body,
    String? relatedId,
  }) async {
    try {
      await FirebaseFirestore.instance.collection('notifications').add({
        'userId': userId,
        'type': type.name,
        'title': title,
        'body': body,
        'relatedId': relatedId,
        'isRead': false,
        'createdAt': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      debugPrint('Error saving notification to Firestore: $e');
    }
  }

  /// Get notifications for a user
  Future<List<Map<String, dynamic>>> getUserNotifications(String userId) async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('notifications')
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .get();
      
      return snapshot.docs.map((doc) => {'Nid': doc.id, ...doc.data()}).toList();
    } catch (e) {
      debugPrint('Error getting user notifications: $e');
      return [];
    }
  }

  /// Mark notification as read
  Future<void> markNotificationAsRead(String notificationId) async {
    try {
      await FirebaseFirestore.instance
          .collection('notifications')
          .doc(notificationId)
          .update({'isRead': true});
    } catch (e) {
      debugPrint('Error marking notification as read: $e');
    }
  }

  /// Delete FCM token on logout
  Future<void> deleteToken() async {
    await _firebaseMessagingService.deleteToken();
  }
}

/// Notification types
enum NotificationType {
  newListing,
  listingApproved,
  listingRejected,
  newPost,
}

/// Extension for notification type display
extension NotificationTypeExtension on NotificationType {
  String get displayName {
    switch (this) {
      case NotificationType.newListing:
        return 'Nouvelle annonce';
      case NotificationType.listingApproved:
        return 'Annonce approuvée';
      case NotificationType.listingRejected:
        return 'Annonce rejetée';
      case NotificationType.newPost:
        return 'Nouvelle publication';
    }
  }
}

