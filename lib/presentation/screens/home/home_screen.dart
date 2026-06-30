import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:gabonai/services/auth_service.dart';
import 'package:gabonai/services/peer_messaging_service.dart';
import 'package:gabonai/data/models/conversation_model.dart';
import 'package:gabonai/presentation/screens/home/feed_screen.dart';
import 'package:gabonai/presentation/screens/home/chat_screen.dart';
import 'package:gabonai/presentation/screens/home/create_listing_screen.dart';
import 'package:gabonai/presentation/screens/home/profile_screen.dart';
import 'package:gabonai/presentation/screens/messaging/conversations_list_screen.dart';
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
    final currentUserId = authService.currentUser?.id ?? '';

    // Onglets (l'onglet Messages est inséré à l'index 2) :
    //   User  : 0 Chat IA · 1 Annonces · 2 Messages · 3 Publier · 4 Profil
    //   Admin : 0 Chat IA · 1 Annonces · 2 Messages · 3 Publier · 4 Admin · 5 Profil
    final screens = authService.isAdmin
        ? const [
            ChatScreen(),
            FeedScreen(),
            ConversationsListScreen(),
            CreateListingScreen(),
            AdminScreen(),
            ProfileScreen(),
          ]
        : const [
            ChatScreen(),
            FeedScreen(),
            ConversationsListScreen(),
            CreateListingScreen(),
            ProfileScreen(),
          ];

    final messagesNavItem = BottomNavigationBarItem(
      icon: _MessagesIcon(
        currentUserId: currentUserId,
        icon: Icons.forum_outlined,
      ),
      activeIcon: _MessagesIcon(
        currentUserId: currentUserId,
        icon: Icons.forum,
      ),
      label: 'Messages',
    );

    final navItems = authService.isAdmin
        ? [
            const BottomNavigationBarItem(icon: Icon(Icons.chat_bubble_outline), activeIcon: Icon(Icons.chat_bubble), label: 'Chat IA'),
            const BottomNavigationBarItem(icon: Icon(Icons.announcement_outlined), activeIcon: Icon(Icons.announcement), label: 'Annonces'),
            messagesNavItem,
            const BottomNavigationBarItem(icon: Icon(Icons.add_circle_outline), activeIcon: Icon(Icons.add_circle), label: 'Publier'),
            const BottomNavigationBarItem(icon: Icon(Icons.admin_panel_settings_outlined), activeIcon: Icon(Icons.admin_panel_settings), label: 'Admin'),
            const BottomNavigationBarItem(icon: Icon(Icons.person_outline), activeIcon: Icon(Icons.person), label: 'Profil'),
          ]
        : [
            const BottomNavigationBarItem(icon: Icon(Icons.chat_bubble_outline), activeIcon: Icon(Icons.chat_bubble), label: 'Chat IA'),
            const BottomNavigationBarItem(icon: Icon(Icons.announcement_outlined), activeIcon: Icon(Icons.announcement), label: 'Annonces'),
            messagesNavItem,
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

/// Icône de l'onglet Messages avec un badge du total de messages non lus.
class _MessagesIcon extends StatelessWidget {
  final String currentUserId;
  final IconData icon;

  const _MessagesIcon({required this.currentUserId, required this.icon});

  @override
  Widget build(BuildContext context) {
    if (currentUserId.isEmpty) return Icon(icon);

    final service = context.read<PeerMessagingService>();
    return StreamBuilder<List<ConversationModel>>(
      stream: service.getConversationsStream(currentUserId),
      builder: (context, snapshot) {
        final total = (snapshot.data ?? [])
            .fold<int>(0, (sum, c) => sum + c.unreadFor(currentUserId));
        if (total == 0) return Icon(icon);
        return Badge(
          label: Text(total > 99 ? '99+' : '$total'),
          child: Icon(icon),
        );
      },
    );
  }
}
