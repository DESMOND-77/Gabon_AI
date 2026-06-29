import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:gabonai/services/auth_service.dart';
import 'package:gabonai/presentation/screens/home/feed_screen.dart';
import 'package:gabonai/presentation/screens/home/chat_screen.dart';
import 'package:gabonai/presentation/screens/home/create_listing_screen.dart';
import 'package:gabonai/presentation/screens/home/profile_screen.dart';
import 'package:gabonai/presentation/screens/admin/admin_screen.dart';

class HomeScreen extends StatefulWidget {
  final int initialTab;

  const HomeScreen({super.key, this.initialTab = 0});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late int _selectedIndex;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialTab;
  }

  @override
  Widget build(BuildContext context) {
    final authService = context.watch<AuthService>();
    final colorScheme = Theme.of(context).colorScheme;

    final screens = authService.isAdmin
        ? [
            const ChatScreen(),
            const FeedScreen(),
            const CreateListingScreen(),
            const AdminScreen(),
            const ProfileScreen(),
          ]
        : [
            const ChatScreen(),
            const FeedScreen(),
            const CreateListingScreen(),
            const ProfileScreen(),
          ];

    final navItems = authService.isAdmin
        ? [
            const BottomNavigationBarItem(icon: Icon(Icons.chat_bubble_outline), activeIcon: Icon(Icons.chat_bubble), label: 'Chat IA'),
            const BottomNavigationBarItem(icon: Icon(Icons.announcement_outlined), activeIcon: Icon(Icons.announcement), label: 'Annonces'),
            const BottomNavigationBarItem(icon: Icon(Icons.add_circle_outline), activeIcon: Icon(Icons.add_circle), label: 'Publier'),
            const BottomNavigationBarItem(icon: Icon(Icons.admin_panel_settings_outlined), activeIcon: Icon(Icons.admin_panel_settings), label: 'Admin'),
            const BottomNavigationBarItem(icon: Icon(Icons.person_outline), activeIcon: Icon(Icons.person), label: 'Profil'),
          ]
        : [
            const BottomNavigationBarItem(icon: Icon(Icons.chat_bubble_outline), activeIcon: Icon(Icons.chat_bubble), label: 'Chat IA'),
            const BottomNavigationBarItem(icon: Icon(Icons.announcement_outlined), activeIcon: Icon(Icons.announcement), label: 'Annonces'),
            const BottomNavigationBarItem(icon: Icon(Icons.add_circle_outline), activeIcon: Icon(Icons.add_circle), label: 'Publier'),
            const BottomNavigationBarItem(icon: Icon(Icons.person_outline), activeIcon: Icon(Icons.person), label: 'Profil'),
          ];

    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: screens,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: colorScheme.outline.withValues(alpha: 0.2),
              width: 1,
            ),
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: (index) => setState(() => _selectedIndex = index),
          type: BottomNavigationBarType.fixed,
          selectedItemColor: colorScheme.primary,
          unselectedItemColor: colorScheme.onSurfaceVariant,
          selectedFontSize: 12,
          unselectedFontSize: 12,
          items: navItems,
        ),
      ),
    );
  }
}

