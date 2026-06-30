import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:gabonai/core/routes/app_router.dart';
import 'package:gabonai/core/utils/date_utils.dart' as utils;
import 'package:gabonai/data/models/conversation_model.dart';
import 'package:gabonai/services/auth_service.dart';
import 'package:gabonai/services/peer_messaging_service.dart';

/// Liste des discussions privées, façon WhatsApp.
/// Appui long → mode sélection multiple avec suppression (soft delete).
class ConversationsListScreen extends StatefulWidget {
  const ConversationsListScreen({super.key});

  @override
  State<ConversationsListScreen> createState() =>
      _ConversationsListScreenState();
}

class _ConversationsListScreenState extends State<ConversationsListScreen> {
  final Set<String> _selected = {};
  bool _selectionMode = false;

  void _toggleSelection(String id) {
    setState(() {
      if (_selected.contains(id)) {
        _selected.remove(id);
        if (_selected.isEmpty) _selectionMode = false;
      } else {
        _selected.add(id);
      }
    });
  }

  void _enterSelection(String id) {
    setState(() {
      _selectionMode = true;
      _selected.add(id);
    });
  }

  void _clearSelection() {
    setState(() {
      _selected.clear();
      _selectionMode = false;
    });
  }

  Future<void> _confirmDelete(String currentUserId) async {
    final count = _selected.length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer la discussion'),
        content: Text(
          count > 1
              ? 'Supprimer ces $count discussions ? Elles resteront visibles '
                  'pour les autres participants.'
              : 'Supprimer cette discussion ? Elle restera visible pour '
                  'l\'autre participant.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final service = context.read<PeerMessagingService>();
    await service.deleteConversations(_selected.toList(), currentUserId);
    _clearSelection();
  }

  @override
  Widget build(BuildContext context) {
    final authService = context.watch<AuthService>();
    final currentUserId = authService.currentUser?.id ?? '';
    final service = context.read<PeerMessagingService>();
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: _selectionMode
          ? AppBar(
              leading: IconButton(
                icon: const Icon(Icons.close),
                onPressed: _clearSelection,
              ),
              title: Text('${_selected.length} sélectionnée(s)'),
              actions: [
                IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _confirmDelete(currentUserId),
                ),
              ],
            )
          : AppBar(title: const Text('Messages')),
      body: currentUserId.isEmpty
          ? const Center(child: Text('Connectez-vous pour voir vos messages'))
          : StreamBuilder<List<ConversationModel>>(
              stream: service.getConversationsStream(currentUserId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final conversations = snapshot.data ?? [];
                if (conversations.isEmpty) {
                  return _EmptyState(colorScheme: colorScheme);
                }
                return ListView.separated(
                  itemCount: conversations.length,
                  separatorBuilder: (_, __) => const Divider(height: 1, indent: 80),
                  itemBuilder: (context, index) {
                    final conv = conversations[index];
                    return _ConversationTile(
                      conversation: conv,
                      currentUserId: currentUserId,
                      selected: _selected.contains(conv.id),
                      selectionMode: _selectionMode,
                      onTap: () {
                        if (_selectionMode) {
                          _toggleSelection(conv.id);
                        } else {
                          context.push(AppRoutes.conversationPath(conv.id));
                        }
                      },
                      onLongPress: () => _enterSelection(conv.id),
                    );
                  },
                );
              },
            ),
    );
  }
}

class _ConversationTile extends StatelessWidget {
  final ConversationModel conversation;
  final String currentUserId;
  final bool selected;
  final bool selectionMode;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const _ConversationTile({
    required this.conversation,
    required this.currentUserId,
    required this.selected,
    required this.selectionMode,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final otherName = conversation.otherUserName(currentUserId);
    final unread = conversation.unreadFor(currentUserId);
    final hasUnread = unread > 0;
    final isLastFromMe = conversation.lastSenderId == currentUserId;

    final preview = conversation.lastMessage.isEmpty
        ? 'Démarrez la conversation'
        : (isLastFromMe ? 'Vous : ${conversation.lastMessage}' : conversation.lastMessage);

    return ListTile(
      selected: selected,
      selectedTileColor: colorScheme.primaryContainer.withValues(alpha: 0.3),
      onTap: onTap,
      onLongPress: onLongPress,
      leading: Stack(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: colorScheme.primaryContainer,
            backgroundImage: conversation.listingImageUrl != null
                ? NetworkImage(conversation.listingImageUrl!)
                : null,
            child: conversation.listingImageUrl == null
                ? Text(
                    otherName.isNotEmpty ? otherName[0].toUpperCase() : '?',
                    style: TextStyle(
                      color: colorScheme.onPrimaryContainer,
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                    ),
                  )
                : null,
          ),
          if (selectionMode)
            Positioned(
              right: 0,
              bottom: 0,
              child: Icon(
                selected ? Icons.check_circle : Icons.circle_outlined,
                color: selected ? colorScheme.primary : colorScheme.outline,
                size: 20,
              ),
            ),
        ],
      ),
      title: Text(
        otherName,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontWeight: hasUnread ? FontWeight.bold : FontWeight.w600,
        ),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '📌 ${conversation.listingTitle}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              color: colorScheme.primary,
            ),
          ),
          Text(
            preview,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: hasUnread
                  ? colorScheme.onSurface
                  : colorScheme.onSurfaceVariant,
              fontWeight: hasUnread ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
        ],
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            utils.DateUtils.formatConversationTimestamp(
                conversation.lastMessageUpdatedAt),
            style: TextStyle(
              fontSize: 11,
              color: hasUnread ? colorScheme.primary : colorScheme.onSurfaceVariant,
              fontWeight: hasUnread ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          const SizedBox(height: 4),
          if (hasUnread)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: colorScheme.primary,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                unread > 99 ? '99+' : '$unread',
                style: TextStyle(
                  color: colorScheme.onPrimary,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            )
          else
            const SizedBox(height: 18),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final ColorScheme colorScheme;
  const _EmptyState({required this.colorScheme});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.forum_outlined,
                size: 72, color: colorScheme.outline),
            const SizedBox(height: 16),
            Text(
              'Aucune discussion',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'Contactez un offreur depuis une annonce pour démarrer une conversation.',
              textAlign: TextAlign.center,
              style: TextStyle(color: colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
