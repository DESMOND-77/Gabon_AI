import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:gabonai/core/utils/date_utils.dart' as utils;
import 'package:gabonai/data/models/conversation_model.dart';
import 'package:gabonai/data/models/peer_message_model.dart';
import 'package:gabonai/services/auth_service.dart';
import 'package:gabonai/services/peer_messaging_service.dart';

/// Écran de chat privé acheteur <-> vendeur pour une annonce donnée.
///
/// Ne reçoit que [conversationId] : tout le contexte (annonce, interlocuteur)
/// est lu en continu depuis le document de conversation, ce qui permet aussi
/// l'ouverture directe depuis une notification push (deep link).
class PeerChatScreen extends StatefulWidget {
  final String conversationId;

  const PeerChatScreen({super.key, required this.conversationId});

  @override
  State<PeerChatScreen> createState() => _PeerChatScreenState();
}

class _PeerChatScreenState extends State<PeerChatScreen> {
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  late final PeerMessagingService _service;
  String _currentUserId = '';
  bool _markedRead = false;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _service = context.read<PeerMessagingService>();
    _currentUserId = context.read<AuthService>().currentUser?.id ?? '';
    _markRead();
  }

  void _markRead() {
    if (_currentUserId.isEmpty) return;
    _service.markAsRead(widget.conversationId, _currentUserId);
    _markedRead = true;
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom({bool animate = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      final target = _scrollController.position.maxScrollExtent;
      if (animate) {
        _scrollController.animateTo(
          target,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      } else {
        _scrollController.jumpTo(target);
      }
    });
  }

  Future<void> _send(ConversationModel conversation) async {
    final text = _textController.text.trim();
    if (text.isEmpty || _sending) return;

    setState(() => _sending = true);
    _textController.clear();
    try {
      await _service.sendMessage(
        conversationId: widget.conversationId,
        text: text,
        senderId: _currentUserId,
        participants: conversation.participantIds,
      );
      _scrollToBottom();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Échec de l\'envoi du message')),
        );
        _textController.text = text;
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<ConversationModel?>(
      stream: _service.getConversationStream(widget.conversationId),
      builder: (context, convSnap) {
        final conversation = convSnap.data;
        return Scaffold(
          appBar: AppBar(
            title: Text(
              conversation?.otherUserName(_currentUserId) ?? 'Discussion',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          body: conversation == null
              ? const Center(child: CircularProgressIndicator())
              : Column(
                  children: [
                    _ListingHeader(conversation: conversation),
                    Expanded(child: _buildMessages(conversation)),
                    _buildInputBar(conversation),
                  ],
                ),
        );
      },
    );
  }

  Widget _buildMessages(ConversationModel conversation) {
    return StreamBuilder<List<PeerMessageModel>>(
      stream: _service.getMessagesStream(widget.conversationId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final messages = snapshot.data ?? [];

        // Marque lu dès qu'un message arrive (et n'avait pas déjà été fait).
        if (!_markedRead && conversation.unreadFor(_currentUserId) > 0) {
          _markRead();
        }
        _scrollToBottom(animate: false);

        if (messages.isEmpty) {
          return const Center(
            child: Text('Aucun message. Dites bonjour 👋'),
          );
        }

        return ListView.builder(
          controller: _scrollController,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          itemCount: messages.length,
          itemBuilder: (context, index) {
            final msg = messages[index];
            final isMe = msg.senderId == _currentUserId;
            final showDateSeparator = index == 0 ||
                !_sameDay(messages[index - 1].createdAt, msg.createdAt);

            return Column(
              children: [
                if (showDateSeparator)
                  _DateSeparator(date: msg.createdAt),
                _MessageBubble(message: msg, isMe: isMe),
              ],
            );
          },
        );
      },
    );
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  Widget _buildInputBar(ConversationModel conversation) {
    final colorScheme = Theme.of(context).colorScheme;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: _textController,
                minLines: 1,
                maxLines: 5,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: 'Votre message…',
                  filled: true,
                  fillColor: colorScheme.surfaceContainerHighest,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            CircleAvatar(
              radius: 24,
              backgroundColor: colorScheme.primary,
              child: IconButton(
                icon: _sending
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: colorScheme.onPrimary,
                        ),
                      )
                    : Icon(Icons.send, color: colorScheme.onPrimary),
                onPressed: _sending ? null : () => _send(conversation),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bandeau contextuel rappelant l'annonce en haut de la discussion.
class _ListingHeader extends StatelessWidget {
  final ConversationModel conversation;
  const _ListingHeader({required this.conversation});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      color: colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(8),
                image: conversation.listingImageUrl != null
                    ? DecorationImage(
                        image: NetworkImage(conversation.listingImageUrl!),
                        fit: BoxFit.cover,
                      )
                    : null,
              ),
              child: conversation.listingImageUrl == null
                  ? Icon(Icons.shopping_bag_outlined,
                      color: colorScheme.onPrimaryContainer)
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    conversation.listingTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  if (conversation.listingPrice != null)
                    Text(
                      utils.DateUtils.formatCurrency(conversation.listingPrice),
                      style: TextStyle(
                        color: colorScheme.secondary,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DateSeparator extends StatelessWidget {
  final DateTime date;
  const _DateSeparator({required this.date});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            utils.DateUtils.formatDateSeparator(date),
            style: TextStyle(
              fontSize: 12,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final PeerMessageModel message;
  final bool isMe;
  const _MessageBubble({required this.message, required this.isMe});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final bubbleColor =
        isMe ? colorScheme.primary : colorScheme.surfaceContainerHighest;
    final textColor =
        isMe ? colorScheme.onPrimary : colorScheme.onSurface;

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        margin: const EdgeInsets.symmetric(vertical: 3),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: bubbleColor,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isMe ? 16 : 4),
            bottomRight: Radius.circular(isMe ? 4 : 16),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              message.text,
              style: TextStyle(color: textColor, fontSize: 15),
            ),
            const SizedBox(height: 2),
            Text(
              utils.DateUtils.formatMessageTime(message.createdAt),
              style: TextStyle(
                fontSize: 10,
                color: textColor.withValues(alpha: 0.7),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
