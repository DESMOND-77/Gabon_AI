import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart';

/// Firebase Firestore CRUD operations for category, chats, and users collections
class FirestoreService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ==================== CATEGORY COLLECTION ====================

  /// Create a new category document
  /// Returns the generated document ID
  static Future<String?> createCategory(Map<String, dynamic> data) async {
    try {
      final docRef = await _firestore.collection('category').add(data);
      return docRef.id;
    } catch (e) {
      debugPrint('Error creating category: $e');
      rethrow;
    }
  }

  /// Get a single category by ID
  static Future<Map<String, dynamic>?> getCategory(String id) async {
    try {
      final doc = await _firestore.collection('category').doc(id).get();
      if (!doc.exists) return null;
      return {'Fid': doc.id, ...doc.data()!};
    } catch (e) {
      debugPrint('Error getting category: $e');
      rethrow;
    }
  }

  /// Get all categories
  static Future<List<Map<String, dynamic>>> getAllCategories() async {
    try {
      final snapshot = await _firestore.collection('category').get();
      return snapshot.docs
          .map((doc) => {'Fid': doc.id, ...doc.data()})
          .toList();
    } catch (e) {
      debugPrint('Error getting all categories: $e');
      rethrow;
    }
  }

  /// Update a category by ID
  static Future<bool> updateCategory(
      String id, Map<String, dynamic> data) async {
    try {
      await _firestore.collection('category').doc(id).update(data);
      return true;
    } catch (e) {
      debugPrint('Error updating category: $e');
      rethrow;
    }
  }

  /// Delete a category by ID
  static Future<bool> deleteCategory(String id) async {
    try {
      await _firestore.collection('category').doc(id).delete();
      return true;
    } catch (e) {
      debugPrint('Error deleting category: $e');
      rethrow;
    }
  }

  /// Stream temps réel sur la collection category.
  /// Émet une nouvelle liste à chaque modification Firestore.
  static Stream<List<Map<String, dynamic>>> getCategoryStream() {
    return _firestore.collection('category').snapshots().map(
          (snapshot) => snapshot.docs
              .map((doc) => {'Fid': doc.id, ...doc.data()})
              .toList(),
        );
  }

  // ==================== CHATS COLLECTION ====================

  /// Create a new chat document
  /// Returns the generated document ID
  static Future<String?> createChat(Map<String, dynamic> data) async {
    try {
      final docRef = await _firestore.collection('chats').add(data);
      return docRef.id;
    } catch (e) {
      debugPrint('Error creating chat: $e');
      rethrow;
    }
  }

  /// Get a single chat by ID
  static Future<Map<String, dynamic>?> getChat(String id) async {
    try {
      final doc = await _firestore.collection('chats').doc(id).get();
      if (!doc.exists) return null;
      return {'Cid': doc.id, ...doc.data()!};
    } catch (e) {
      debugPrint('Error getting chat: $e');
      rethrow;
    }
  }

  /// Get all chats
  static Future<List<Map<String, dynamic>>> getAllChats() async {
    try {
      final snapshot = await _firestore.collection('chats').get();
      return snapshot.docs
          .map((doc) => {'Cid': doc.id, ...doc.data()})
          .toList();
    } catch (e) {
      debugPrint('Error getting all chats: $e');
      rethrow;
    }
  }

  /// Get chats filtered by userId
  static Future<List<Map<String, dynamic>>> getChatsByUserId(
      String userId) async {
    try {
      final snapshot = await _firestore
          .collection('chats')
          .where('userId', isEqualTo: userId)
          .get();
      return snapshot.docs
          .map((doc) => {'Cid': doc.id, ...doc.data()})
          .toList();
    } catch (e) {
      debugPrint('Error getting chats by userId: $e');
      rethrow;
    }
  }

  /// Update a chat by ID
  static Future<bool> updateChat(String id, Map<String, dynamic> data) async {
    try {
      await _firestore.collection('chats').doc(id).update(data);
      return true;
    } catch (e) {
      debugPrint('Error updating chat: $e');
      rethrow;
    }
  }

  /// Delete a chat by ID
  static Future<bool> deleteChat(String id) async {
    try {
      await _firestore.collection('chats').doc(id).delete();
      return true;
    } catch (e) {
      debugPrint('Error deleting chat: $e');
      rethrow;
    }
  }

  // ==================== USERS COLLECTION ====================

  /// Crée ou remplace un document utilisateur.
  /// [uid] doit être le Firebase Auth UID pour que les règles Firestore
  /// puissent retrouver le document via request.auth.uid.
  static Future<String> createUser(Map<String, dynamic> data,
      {required String uid}) async {
    try {
      await _firestore.collection('users').doc(uid).set(data);
      return uid;
    } catch (e) {
      debugPrint('Error creating user: $e');
      rethrow;
    }
  }

  /// Get a single user by ID
  static Future<Map<String, dynamic>?> getUser(String id) async {
    try {
      final doc = await _firestore.collection('users').doc(id).get();
      if (!doc.exists) return null;
      return {'Uid': doc.id, ...doc.data()!};
    } catch (e) {
      debugPrint('Error getting user: $e');
      rethrow;
    }
  }

  /// Get all users
  static Future<List<Map<String, dynamic>>> getAllUsers() async {
    try {
      final snapshot = await _firestore.collection('users').get();
      return snapshot.docs
          .map((doc) => {'Uid': doc.id, ...doc.data()})
          .toList();
    } catch (e) {
      debugPrint('Error getting all users: $e');
      rethrow;
    }
  }

  /// Get user by email (query)
  static Future<Map<String, dynamic>?> getUserByEmail(String email) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .where('email', isEqualTo: email)
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) return null;
      final doc = snapshot.docs.first;
      debugPrint(doc.id);
      return {'Ud': doc.id, ...doc.data()};
    } catch (e) {
      debugPrint('Error getting user by email: $e');
      rethrow;
    }
  }

  /// Update a user by ID
  static Future<bool> updateUser(String id, Map<String, dynamic> data) async {
    try {
      await _firestore.collection('users').doc(id).update(data);
      return true;
    } catch (e) {
      debugPrint('Error updating user: $e');
      rethrow;
    }
  }

  /// Delete a user by ID
  static Future<bool> deleteUser(String id) async {
    try {
      await _firestore.collection('users').doc(id).delete();
      return true;
    } catch (e) {
      debugPrint('Error deleting user: $e');
      rethrow;
    }
  }
}

/// Firebase Authentication Service
class FirebaseAuthService {
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;

  Stream<User?> get authStateChanges => _firebaseAuth.authStateChanges();

  /// Get current Firebase user
  User? get currentUser => _firebaseAuth.currentUser;

  /// LOGIN with email and password
  Future<UserCredential?> loginWithEmailAndPassword(
      String email, String password) async {
    try {
      return await _firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
    } catch (e) {
      debugPrint("Firebase login error: $e");
      rethrow;
    }
  }

  /// Create user with email and password
  Future<UserCredential?> createUserWithEmailAndPassword(
    String email,
    String password,
  ) async {
    try {
      return await _firebaseAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
    } catch (e) {
      debugPrint("Firebase create user error: $e");
      rethrow;
    }
  }

  /// LOGOUT
  Future<void> logout() async {
    try {
      await _firebaseAuth.signOut();
    } catch (e) {
      debugPrint("Firebase logout error: $e");
      rethrow;
    }
  }

  /// FORGOT PASSWORD
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _firebaseAuth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (e) {
      debugPrint("$e");
    } catch (e) {
      debugPrint("Firebase forgotPassword error: $e");
      rethrow;
    }
  }

  /// DELETE USER
  Future<void> deleteUser() async {
    try {
      await _firebaseAuth.currentUser?.delete();
    } catch (e) {
      debugPrint("Firebase deleteUser error: $e");
      rethrow;
    }
  }

  /// UPDATE PASSWORD
  Future<void> updatePassword(String password) async {
    try {
      await _firebaseAuth.currentUser?.updatePassword(password);
    } catch (e) {
      debugPrint("Firebase updatePassword error: $e");
      rethrow;
    }
  }

  /// UPDATE DISPLAY NAME
  Future<void> updateDisplayName(String displayName) async {
    try {
      await _firebaseAuth.currentUser?.updateDisplayName(displayName);
    } catch (e) {
      debugPrint("Firebase updateDisplayName error: $e");
      rethrow;
    }
  }

  /// SIGN IN WITH GOOGLE
  Future<void> signInWithGoogle(BuildContext context) async {
    try {
      await GoogleSignInPlatform.instance.init(const InitParameters());

      final AuthenticationResults result = await GoogleSignInPlatform.instance
          .authenticate(const AuthenticateParameters());

      final String? idToken = result.authenticationTokens.idToken;

      if (idToken != null) {
        final OAuthCredential credential = GoogleAuthProvider.credential(
          idToken: idToken,
        );

        UserCredential userCredential =
            await FirebaseAuth.instance.signInWithCredential(credential);
        final firebaseUser = userCredential.user;

        if (firebaseUser != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                "Connecté avec Google ! ${firebaseUser.displayName ?? firebaseUser.email}",
              ),
            ),
          );
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Erreur lors de la récuperation du token Google"),
          ),
        );
      }
    } on GoogleSignInException catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Erreur signin : $e")));
    } on FirebaseAuthException catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Erreur firebase auth : $e")));
    }
  }

  /// Ensure Google Sign-In is initialized
  Future<void> ensureInitialized() {
    return GoogleSignInPlatform.instance.init(const InitParameters());
  }
}
