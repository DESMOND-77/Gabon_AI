import 'package:flutter/material.dart';
import 'package:gabonai/presentation/screens/auth/login_screen.dart';
import 'package:gabonai/presentation/screens/home/home_screen.dart';
import 'package:gabonai/services/api/firebase/firebase_service.dart';

class RedirectionPage extends StatefulWidget {
  const RedirectionPage({super.key});

  @override
  State<RedirectionPage> createState() => _RedirectionPageState();
}

class _RedirectionPageState extends State<RedirectionPage> {
  final FirebaseAuthService _firebaseAuth = FirebaseAuthService();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: _firebaseAuth.authStateChanges,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        } else if (snapshot.hasError) {
          return const Center(child: Text('Something went wrong!'));
        } else if (snapshot.hasData) {
          return const HomeScreen();
        } else {
          return const LoginScreen();
        }
      },
    );
  }
}
