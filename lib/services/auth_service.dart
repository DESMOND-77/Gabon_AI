import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:gabonai/services/api/firebase/firebase_service.dart';
import 'package:gabonai/services/notification/notification_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:gabonai/data/models/user_model.dart';
import 'package:gabonai/core/constants/app_constants.dart';

class AuthService extends ChangeNotifier {
  UserModel? _currentUser;
  bool _isLoading = false;
  String? _msg;
  String? get msg => _msg;
  UserModel? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  bool get isLoggedIn => _currentUser != null;
  bool get isAdmin => _currentUser?.role == UserRole.admin;

  /// Le Firebase Auth UID en direct (== `request.auth.uid` dans les règles
  /// Firestore). À privilégier sur `currentUser.id` pour toute requête soumise
  /// aux règles de sécurité, car le profil mis en cache peut être obsolète.
  String? get firebaseUid =>
      _firebaseAuth.currentUser?.uid ?? _currentUser?.id;

  // Firebase Auth Service instance
  final FirebaseAuthService _firebaseAuth = FirebaseAuthService();

  AuthService();

  /// Initialize auth service - load cached user first, then verify with Firebase
  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();

    try {
      // First, try to load cached user from SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      final userJson = prefs.getString(AppConstants.cachedUser);

      if (userJson != null) {
        _currentUser = UserModel.fromJson(json.decode(userJson));
        debugPrint('Loaded user from cache: ${_currentUser?.email}');
      }

      // Listen to Firebase auth state changes to properly handle web/mobile sessions
      // This is especially important for web where page refresh resets the state
      _firebaseAuth.authStateChanges.listen((firebaseUser) async {
        if (firebaseUser != null) {
          // User is logged in with Firebase Auth, sync with Firestore
          debugPrint(
              'Firebase auth state changed: User logged in - ${firebaseUser.uid}');
          try {
            await _syncWithFirestore(firebaseUser.uid);
          } catch (e) {
            debugPrint('Failed to sync with Firestore: $e');
          }
        } else {
          // Firebase auth state is null - user is not logged in
          // Only clear local user if we're not in the middle of a login flow
          debugPrint('Firebase auth state: User not logged in');
          // Note: We don't clear _currentUser here to allow for offline/cached access
          // The Firebase check is additional verification
        }
      });

      // Also check current Firebase user immediately (for non-web platforms)
      final firebaseUser = _firebaseAuth.currentUser;
      if (firebaseUser != null) {
        // User is logged in with Firebase Auth, sync with Firestore
        try {
          await _syncWithFirestore(firebaseUser.uid);
        } catch (e) {
          debugPrint('Failed to sync with Firestore: $e');
        }
      } else {
        // For web: Check if we have a cached user but no Firebase session
        // This can happen after page refresh - we need to wait for auth state
        if (_currentUser != null) {
          debugPrint('Cached user exists but Firebase session not ready yet');
        }
      }
    } catch (e) {
      debugPrint('Failed to initialize auth: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Sync user data with Firestore
  Future<void> _syncWithFirestore(String firebaseUid) async {
    try {
      final firestoreUser = await FirestoreService.getUser(firebaseUid);
      if (firestoreUser != null) {
        _currentUser = UserModel.fromJson(firestoreUser);
        await _cacheUser(_currentUser!);
      }
    } catch (e) {
      debugPrint('Failed to sync with Firestore: $e');
    }
  }

  /// Cache user to SharedPreferences
  Future<void> _cacheUser(UserModel user) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
          AppConstants.cachedUser, json.encode(user.toJson()));
    } catch (e) {
      debugPrint('Failed to cache user: $e');
    }
  }

  /// Register a new user - creates Firebase Auth user and Firestore document
  Future<bool> register({
    required String email,
    required String password,
    required String fullName,
    String? phoneNumber,
  }) async {
    try {
      _isLoading = true;
      _msg = null;
      notifyListeners();

      // Check if user already exists in Firestore
      try {
        final existingUser = await FirestoreService.getUserByEmail(email);
        if (existingUser != null) {
          _msg = 'Cet email est déjà utilisé';
          return false;
        }
      } catch (e) {
        debugPrint('Error checking existing user: $e');
      }

      // Create user with Firebase Auth
      String? firebaseUid;
      try {
        final credential = await _firebaseAuth.createUserWithEmailAndPassword(
          email,
          password,
        );
        firebaseUid = credential?.user?.uid;
      } on FirebaseAuthException catch (e) {
        _msg = _getAuthErrorMessage(e.code);
        return false;
      }

      if (firebaseUid == null) {
        _msg = 'Erreur lors de la création du compte';
        return false;
      }

      // Le document Firestore utilise le Firebase Auth UID comme clé.
      // Cela est indispensable pour que les règles Firestore puissent
      // vérifier le rôle via request.auth.uid.
      final now = DateTime.now();
      final newUser = UserModel(
        uId: firebaseUid,
        id: firebaseUid,
        email: email,
        fullName: fullName,
        phoneNumber: phoneNumber,
        role: UserRole.user,
        fcmToken: '',
        tokenUpdatedAt: now,
        createdAt: now,
        updatedAt: now,
      );

      try {
        await FirestoreService.createUser(newUser.toJson(), uid: firebaseUid);
      } catch (e) {
        debugPrint('Failed to create user in Firestore: $e');
      }

      final userData = await FirestoreService.getUser(firebaseUid);
      _currentUser = userData != null
          ? UserModel.fromJson(userData)
          : newUser;

      await _cacheUser(_currentUser!);
      await _setupUserNotifications();
      return true;
    } catch (e) {
      debugPrint('Registration error: $e');
      _msg = 'Erreur lors de l\'inscription';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Login with email and password
  Future<bool> login({required String email, required String password}) async {
    try {
      _isLoading = true;
      _msg = null;
      notifyListeners();

      await _firebaseAuth.loginWithEmailAndPassword(email, password);
      final firebaseUid = _firebaseAuth.currentUser!.uid;

      // 1. Cherche d'abord le document par Firebase Auth UID (nouveau système).
      Map<String, dynamic>? userData =
          await FirestoreService.getUser(firebaseUid);

      if (userData == null) {
        // 2. Compte ancien (ID auto-généré) → migration automatique.
        final oldData = await FirestoreService.getUserByEmail(email);

        if (oldData != null) {
          // Recrée le document avec le Firebase Auth UID comme clé.
          // Le rôle (admin ou user) de l'ancien document est préservé.
          debugPrint('Migration du compte vers Firebase Auth UID…');
          final migrated = Map<String, dynamic>.from(oldData)
            ..remove('Uid')
            ..remove('Ud')
            ..['id'] = firebaseUid
            ..['uId'] = firebaseUid;

          try {
            await FirestoreService.createUser(migrated, uid: firebaseUid);
          } catch (e) {
            debugPrint('Erreur migration: $e');
          }
          userData = await FirestoreService.getUser(firebaseUid);

          // Si la migration a échoué (Firestore rules, réseau, etc.), on utilise
          // les données de l'ancien document pour ne pas bloquer la connexion.
          userData ??= Map<String, dynamic>.from(oldData)
            ..['id'] = firebaseUid
            ..['uId'] = firebaseUid;
        } else {
          // Aucun document Firestore → crée un profil minimal.
          debugPrint('Aucun profil Firestore, création…');
          final now = DateTime.now();
          final newUser = UserModel(
            uId: firebaseUid,
            id: firebaseUid,
            email: email,
            fullName:
                _firebaseAuth.currentUser?.displayName ?? 'Utilisateur',
            role: UserRole.user,
            fcmToken: '',
            tokenUpdatedAt: now,
            createdAt: now,
            updatedAt: now,
          );
          try {
            await FirestoreService.createUser(newUser.toJson(),
                uid: firebaseUid);
          } catch (e) {
            debugPrint('Erreur création profil: $e');
          }
          userData = await FirestoreService.getUser(firebaseUid);
          _currentUser = newUser;
        }
      }

      if (userData != null) {
        _currentUser = UserModel.fromJson(userData);
      }

      if (_currentUser == null) {
        _msg = 'Impossible de charger le profil utilisateur';
        return false;
      }

      await _cacheUser(_currentUser!);
      await _setupUserNotifications();
      return true;
    } on FirebaseAuthException catch (e) {
      _msg = _getAuthErrorMessage(e.code);
      return false;
    } catch (e) {
      debugPrint('Login error: $e');
      _msg = 'Erreur lors de la connexion';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Setup notifications for the logged in user
  Future<void> _setupUserNotifications() async {
    if (_currentUser == null) return;

    try {
      final notificationService = NotificationService();

      // Save FCM token to Firestore
      await notificationService.saveUserToken(_currentUser!.uId);

      // Subscribe to notification topics based on role
      await notificationService.subscribeUserToTopics(_currentUser!.role);

      debugPrint('User notifications setup completed');
    } catch (e) {
      debugPrint('Error setting up user notifications: $e');
    }
  }

  /// Logout - clear cache and sign out from Firebase
  Future<void> logout() async {
    try {
      await _firebaseAuth.logout();

      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(AppConstants.cachedUser);
      await prefs.remove(AppConstants.chatMessagesKey);
      await prefs.remove(AppConstants.listingsKey);
      await prefs.remove(AppConstants.cachedChats);
      await prefs.remove(AppConstants.chatMessagesKey);
      await prefs.clear();

      _currentUser = null;
      _msg = null;
      notifyListeners();
    } catch (e) {
      debugPrint('Logout error: $e');
    }
  }

  /// Get current user from cache
  UserModel? getCurrentUser() {
    return _currentUser;
  }

  /// Update user profile
  Future<bool> updateUser({
    String? fullName,
    String? phoneNumber,
  }) async {
    if (_currentUser == null) return false;

    try {
      _isLoading = true;
      notifyListeners();

      final updatedUser = _currentUser!.copyWith(
        fullName: fullName ?? _currentUser!.fullName,
        phoneNumber: phoneNumber ?? _currentUser!.phoneNumber,
        updatedAt: DateTime.now(),
      );

      // Update in Firestore
      try {
        await FirestoreService.updateUser(_currentUser!.id, {
          'fullName': updatedUser.fullName,
          'phoneNumber': updatedUser.phoneNumber,
          'updatedAt': updatedUser.updatedAt.toIso8601String(),
        });
      } catch (e) {
        debugPrint('Failed to update user in Firestore: $e');
      }

      // Update local cache
      _currentUser = updatedUser;
      await _cacheUser(updatedUser);

      return true;
    } catch (e) {
      debugPrint('Failed to update user: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Delete user account
  Future<bool> deleteAccount() async {
    if (_currentUser == null) return false;

    try {
      _isLoading = true;
      notifyListeners();

      // Delete from Firestore
      try {
        await FirestoreService.deleteUser(_currentUser!.id);
      } catch (e) {
        debugPrint('Failed to delete user from Firestore: $e');
      }

      // Delete from Firebase Auth
      try {
        await _firebaseAuth.deleteUser();
      } catch (e) {
        debugPrint('Failed to delete Firebase user: $e');
      }

      // Clear cache
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(AppConstants.cachedUser);

      _currentUser = null;

      return true;
    } catch (e) {
      debugPrint('Failed to delete account: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Send password reset email
  Future<bool> resetPassword(String email) async {
    try {
      await _firebaseAuth.sendPasswordResetEmail(email);
      return true;
    } on FirebaseAuthException catch (e) {
      debugPrint('Failed to send reset email: $e');
      _msg = _getAuthErrorMessage(e.code);
      return false;
    } catch (e) {
      debugPrint('Failed to send reset email: $e');
      _msg = 'Erreur lors de l\'envoi de l\'email de réinitialisation';
      return false;
    }
  }

  /// Change password for currently logged in user
  /// Note: This requires recent authentication. If user hasn't logged in recently,
  /// they may need to re-authenticate.
  Future<bool> changePassword(String newPassword) async {
    try {
      _isLoading = true;
      _msg = null;
      notifyListeners();

      await _firebaseAuth.updatePassword(newPassword);

      return true;
    } catch (e) {
      debugPrint('Failed to change password: $e');
      _msg =
          'Erreur lors du changement de mot de passe. Vous devrez peut-être vous reconnecter.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Get user by ID from Firestore
  Future<UserModel?> getUserById(String id) async {
    try {
      final userData = await FirestoreService.getUser(id);
      if (userData != null) {
        return UserModel.fromJson(userData);
      }
      return null;
    } catch (e) {
      debugPrint('Failed to get user: $e');
      return null;
    }
  }

  /// Get all users (admin only)
  Future<List<UserModel>> getAllUsers() async {
    try {
      final usersData = await FirestoreService.getAllUsers();
      return usersData.map((data) => UserModel.fromJson(data)).toList();
    } catch (e) {
      debugPrint('Failed to get all users: $e');
      return [];
    }
  }

  /// Convert Firebase Auth error code to user-friendly message
  String _getAuthErrorMessage(String code) {
    return switch (code) {
      'user-disabled' => 'Compte désactivé',
      'invalid-email' => 'Email invalide',
      'invalid-credential' => 'Email ou mot de passe incorrect',
      'wrong-password' => 'Mot de passe incorrect',
      'user-not-found' => 'Aucun compte trouvé avec cet email',
      'email-already-in-use' => 'Cet email est déjà utilisé',
      'weak-password' => 'Le mot de passe est trop faible',
      'operation-not-allowed' => 'Opération non autorisée',
      'network-request-failed' => 'Erreur de connexion réseau',
      'too-many-requests' => 'Trop de tentatives. Veuillez réessayer plus tard',
      'credential-already-in-use' =>
        'Ce compte est déjà utilisé par un autre utilisateur',
      'account-exists-with-different-credential' =>
        'Un compte existe avec ces identifiants différents',
      'requires-recent-login' =>
        'Veuillez vous reconnecter pour effectuer cette action',
      'popup-closed-by-user' => 'Authentification annulée par l\'utilisateur',
      'cancelled-popup-request' => 'Authentification annulée',
      _ => 'Erreur: $code',
    };
  }
}
