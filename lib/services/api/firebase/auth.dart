import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart';


class Auth {
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;

  User? get currentUser => _firebaseAuth.currentUser;

  Stream<User?> get authStateChanges => _firebaseAuth.authStateChanges();

  //   LOGIN WITH EMAIL-PASSWORD
  Future<void> loginWithEmailAndPassword(String email, String password) async {
    try {
      await _firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
    } catch (e) {
      print(e);
    }
  }

  //   LOGOUT
  Future<void> logout() async {
    try {
      await _firebaseAuth.signOut();
    } catch (e) {
      print(e);
    }
  }

  //   CREATE USER WITH EMAIL-PASSWORD
  Future<void> createUserWithEmailAndPassword(
    String email,
    String password,
  ) async {
    try {
      await _firebaseAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
    } catch (e) {
      print(e);
    }
  }

  Future<void> ensureInitialized() {
    return GoogleSignInPlatform.instance.init(const InitParameters());
  }

  //   SIGN IN WITH GOOGLE
  Future<void> signInWithGoogle(BuildContext context) async {
    try {
      await ensureInitialized(); // tout soit chargé !

      // authentication
      final AuthenticationResults result = await GoogleSignInPlatform.instance
          .authenticate(const AuthenticateParameters());

      // recuperer ce jeton id
      final String? idToken = result.authenticationTokens.idToken;

      if (idToken != null) {
        // connecté !
        // recuperer toutes les informations de l'utilisateur
        final OAuthCredential credential = GoogleAuthProvider.credential(
          idToken: idToken,
        );

        UserCredential userCredential = await FirebaseAuth.instance
            .signInWithCredential(credential);
        final firebaseUser = userCredential.user;

        if (firebaseUser != null) {
          // message d'erreur
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                "Connecté avec Google ! ${firebaseUser.displayName ?? firebaseUser.email}",
              ),
            ),
          );
          // Navigator.of(context).pushReplacement(
          //   MaterialPageRoute(builder: (context) => RedirectionPage()),
          // );
        }
      } else {
        // message d'erreur
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Erreur lors de la récuperation du token Google"),
          ),
        );
      }
    } on GoogleSignInException catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Erreur signin : $e")));
    } on FirebaseAuthException catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Erreur firebase auth : $e")));
    }
  }

  //   FORGOT PASSWORD
  Future<void> forgotPassword(String email) async {
    try {
      await _firebaseAuth.sendPasswordResetEmail(email: email);
    } catch (e) {
      print(e);
    }
  }

  //   DELETE USER
  Future<void> deleteUser() async {
    try {
      await _firebaseAuth.currentUser!.delete();
    } catch (e) {
      print(e);
    }
  }

  //   UPDATE PASSWORD
  Future<void> updatePassword(String password) async {
    try {
      await _firebaseAuth.currentUser!.updatePassword(password);
    } catch (e) {
      print(e);
    }
  }

  //   UPDATE DISPLAY NAME
  Future<void> updateDisplayName(String displayName) async {
    try {
      await _firebaseAuth.currentUser!.updateDisplayName(displayName);
    } catch (e) {
      print(e);
    }
  }
}