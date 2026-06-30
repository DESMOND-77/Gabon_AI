import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:gabonai/core/routes/app_router.dart';
import 'package:gabonai/services/api/firebase/firebase_service.dart';
import 'package:gabonai/services/notification/local_notification_service.dart';

class FirebaseMessagingService {
  static final FirebaseMessagingService _instance =
      FirebaseMessagingService._internal();
  factory FirebaseMessagingService() => _instance;
  FirebaseMessagingService._internal();

  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  final LocalNotificationService _localNotifications =
      LocalNotificationService();

  // Conservé en mémoire pour rafraîchir le token sans repasser par AuthService.
  String? _currentUserId;

  void setCurrentUser(String? userId) {
    _currentUserId = userId;
  }

  Future<void> initialize() async {
    await _requestPermission();

    // Foreground : le système n'affiche pas de bandeau — on le fait nous-mêmes.
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

    // Background : l'utilisateur tape la notification depuis le tiroir.
    FirebaseMessaging.onMessageOpenedApp.listen(_handleOnMessageOpenedApp);

    // App lancée depuis l'état tué via un tap sur notification.
    await _checkInitialMessage();

    // Rafraîchissement automatique du token FCM côté Firebase.
    _firebaseMessaging.onTokenRefresh.listen(_onTokenRefresh);
  }

  Future<void> _requestPermission() async {
    try {
      final settings = await _firebaseMessaging.requestPermission(
        alert: true,
        announcement: true,
        badge: true,
        carPlay: true,
        criticalAlert: true,
        provisional: true,
        sound: true,
      );
      debugPrint(
          'Permission notification: ${settings.authorizationStatus}');
    } catch (e) {
      debugPrint('Erreur permission notification: $e');
    }
  }

  Future<String?> _getFCMToken() async {
    try {
      return await _firebaseMessaging.getToken();
    } catch (e) {
      debugPrint('Erreur récupération token FCM: $e');
      return null;
    }
  }

  /// Sauvegarde le token FCM dans le document Firestore de l'utilisateur.
  Future<void> saveTokenToFirestore(String userId) async {
    try {
      _currentUserId = userId;
      final token = await _getFCMToken();
      if (token == null) return;

      await FirestoreService.updateUser(userId, {
        'fcmToken': token,
        'tokenUpdatedAt': DateTime.now().toIso8601String(),
      });
      debugPrint('Token FCM sauvegardé pour $userId');
    } catch (e) {
      debugPrint('Erreur sauvegarde token FCM: $e');
    }
  }

  /// Appelé automatiquement par Firebase quand le token est regénéré.
  Future<void> _onTokenRefresh(String newToken) async {
    debugPrint('Token FCM rafraîchi');
    if (_currentUserId == null) return;
    try {
      await FirestoreService.updateUser(_currentUserId!, {
        'fcmToken': newToken,
        'tokenUpdatedAt': DateTime.now().toIso8601String(),
      });
      debugPrint('Nouveau token FCM sauvegardé pour $_currentUserId');
    } catch (e) {
      debugPrint('Erreur sauvegarde token FCM rafraîchi: $e');
    }
  }

  void _handleForegroundMessage(RemoteMessage message) async {
    debugPrint('FCM [foreground]: ${message.notification?.title}');
    final title = message.notification?.title ?? 'Notification';
    final body = message.notification?.body ?? '';

    await _localNotifications.showNotification(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: title,
      body: body,
      payload: message.data['type'] ?? 'foreground_message',
    );
  }

  void _handleOnMessageOpenedApp(RemoteMessage message) {
    debugPrint('FCM [background tap]: ${message.notification?.title}');
    _handleNotificationTap(message.data);
  }

  Future<void> _checkInitialMessage() async {
    try {
      final message = await _firebaseMessaging.getInitialMessage();
      if (message != null) {
        debugPrint('FCM [cold start tap]: ${message.notification?.title}');
        // Petit délai pour laisser le router s'initialiser avant de naviguer.
        await Future.delayed(const Duration(milliseconds: 500));
        _handleNotificationTap(message.data);
      }
    } catch (e) {
      debugPrint('Erreur vérification message initial: $e');
    }
  }

  /// Navigation réelle vers l'écran approprié selon le type de notification.
  ///
  /// Index des onglets (utilisateur) : 0=Chat 1=Annonces 2=Messages 3=Publier 4=Profil
  /// Index des onglets (admin)        : 0=Chat 1=Annonces 2=Messages 3=Publier 4=Admin 5=Profil
  void _handleNotificationTap(Map<String, dynamic> data) {
    final type = data['type'] as String?;

    // AppRouter.router est disponible dès que createRouter() a été appelé dans
    // MaterialApp.router. Le délai dans _checkInitialMessage couvre le cold start.
    try {
      switch (type) {
        case 'new_listing':
          // Nouvelle annonce en attente → onglet Admin (index 4 pour un admin)
          AppRouter.router.go(AppRoutes.home, extra: 4);
        case 'listing_approved':
        case 'listing_rejected':
          // Statut de l'annonce → onglet Annonces (index 1)
          AppRouter.router.go(AppRoutes.home, extra: 1);
        case 'new_post':
          // Nouvelle annonce approuvée → onglet Annonces (index 1)
          AppRouter.router.go(AppRoutes.home, extra: 1);
        case 'peer_chat':
          // Nouveau message privé → ouvre directement la conversation, ou à
          // défaut l'onglet Messages (index 2).
          final conversationId = data['conversationId'] as String?;
          if (conversationId != null && conversationId.isNotEmpty) {
            AppRouter.router.go(AppRoutes.conversationPath(conversationId));
          } else {
            AppRouter.router.go(AppRoutes.home, extra: 2);
          }
        default:
          AppRouter.router.go(AppRoutes.home);
      }
    } catch (e) {
      debugPrint('Erreur navigation notification: $e');
    }
  }

  Future<void> subscribeToTopic(String topic) async {
    try {
      await _firebaseMessaging.subscribeToTopic(topic);
      debugPrint('Abonné au topic: $topic');
    } catch (e) {
      debugPrint('Erreur abonnement topic $topic: $e');
    }
  }

  Future<void> unsubscribeFromTopic(String topic) async {
    try {
      await _firebaseMessaging.unsubscribeFromTopic(topic);
      debugPrint('Désabonné du topic: $topic');
    } catch (e) {
      debugPrint('Erreur désabonnement topic $topic: $e');
    }
  }

  Future<void> notifyAdminUsers({
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    await _localNotifications.showNotification(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: title,
      body: body,
      payload: data?['type'] ?? 'admin_notification',
    );
  }

  Future<void> deleteToken() async {
    try {
      await _firebaseMessaging.deleteToken();
      _currentUserId = null;
      debugPrint('Token FCM supprimé');
    } catch (e) {
      debugPrint('Erreur suppression token FCM: $e');
    }
  }
}
