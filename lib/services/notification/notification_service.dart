import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:gabonai/data/models/user_model.dart';
import 'package:gabonai/services/notification/firebase_messaging_service.dart';
import 'package:gabonai/services/notification/local_notification_service.dart';

/// Façade singleton qui coordonne FCM et les notifications locales.
///
/// Règle de notification (qui notifie qui) :
///   - Nouvelle annonce créée  → Cloud Function [onNewListing] → topic "admin"
///   - Annonce approuvée       → Cloud Function [onListingStatusUpdate]
///                                → token créateur + topic "all_users"
///   - Annonce rejetée         → Cloud Function [onListingStatusUpdate]
///                                → token créateur
///
/// Le client ne déclenche JAMAIS de notification vers d'autres appareils.
/// Il se contente de s'abonner aux topics, de gérer les messages entrants
/// et de sauvegarder / lire l'historique des notifications Firestore.
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final LocalNotificationService _local = LocalNotificationService();
  final FirebaseMessagingService _fcm = FirebaseMessagingService();

  Future<void> initialize() async {
    await _local.initialize();
    await _fcm.initialize();
    debugPrint('NotificationService initialisé');
  }

  /// Sauvegarde le token FCM et mémorise l'userId pour les rafraîchissements.
  Future<void> saveUserToken(String userId) async {
    await _fcm.saveTokenToFirestore(userId);
  }

  /// Abonnements aux topics selon le rôle.
  ///
  /// - Admin   → topic "admin" uniquement.
  ///             Il ne doit PAS être dans "all_users" pour ne pas recevoir
  ///             ses propres approbations.
  /// - User    → topic "all_users" uniquement.
  Future<void> subscribeUserToTopics(UserRole role) async {
    if (role == UserRole.admin) {
      await _fcm.subscribeToTopic('admin');
    } else {
      await _fcm.subscribeToTopic('all_users');
    }
    debugPrint('Topics souscrits pour le rôle: $role');
  }

  /// Désabonnement à appeler au logout.
  Future<void> unsubscribeFromTopics(UserRole role) async {
    if (role == UserRole.admin) {
      await _fcm.unsubscribeFromTopic('admin');
    } else {
      await _fcm.unsubscribeFromTopic('all_users');
    }
  }

  /// Efface le token FCM et l'userId mémorisé (logout).
  Future<void> onLogout() async {
    _fcm.setCurrentUser(null);
    await _fcm.deleteToken();
  }

  // ── Historique des notifications (Firestore) ────────────────────────────────

  /// Récupère l'historique des notifications de l'utilisateur.
  Future<List<Map<String, dynamic>>> getUserNotifications(
      String userId) async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('notifications')
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .get();
      return snapshot.docs
          .map((doc) => {'Nid': doc.id, ...doc.data()})
          .toList();
    } catch (e) {
      debugPrint('getUserNotifications: $e');
      return [];
    }
  }

  /// Marque une notification comme lue.
  Future<void> markNotificationAsRead(String notificationId) async {
    try {
      await FirebaseFirestore.instance
          .collection('notifications')
          .doc(notificationId)
          .update({'isRead': true});
    } catch (e) {
      debugPrint('markNotificationAsRead: $e');
    }
  }
}
