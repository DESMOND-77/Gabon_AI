import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:gabonai/services/chat_service.dart';
import 'package:gabonai/data/models/chat_message_model.dart';
import 'package:gabonai/core/theme/app_spacing.dart';
import 'package:gabonai/core/theme/app_typography.dart';
import 'package:gabonai/core/utils/date_utils.dart' as utils;
import 'package:flutter/services.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  late final ChatService _chatService;

  @override
  void dispose() {
    _chatService.removeListener(_onMessagesChanged);
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    // read the ChatService once and attach a listener to scroll when messages change
    _chatService = context.read<ChatService>();
    _chatService.addListener(_onMessagesChanged);
    // ensure we scroll to bottom after first frame (saut instantané)
    WidgetsBinding.instance
        .addPostFrameCallback((_) => _scrollToBottom(animate: false));
    Future.microtask(
      () => Provider.of<ChatService>(context, listen: false).loadChatSessions(),
    );
    // Future.microtask(
    //   () => Provider.of<ChatService>(context, listen: false).loadMessages(),
    // );
  }

  void _onMessagesChanged() {
    // wait a frame to ensure the list has been laid out, then scroll
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Auto-scroll vers le bas. [animate] = false pour un saut instantané
  /// (ouverture / premier chargement), true pour les nouveaux messages.
  void _scrollToBottom({bool animate = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      final target = _scrollController.position.maxScrollExtent;
      if (animate) {
        _scrollController.animateTo(
          target,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      } else {
        _scrollController.jumpTo(target);
      }
    });
  }

  Future<void> _sendMessage() async {
    if (_messageController.text.trim().isEmpty) return;

    final chatService = context.read<ChatService>();
    final message = _messageController.text.trim();
    _messageController.clear();

    await chatService.sendMessage(message);
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    final chatService = context.watch<ChatService>();
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.smart_toy,
                  size: 20, color: colorScheme.onPrimaryContainer),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Assistant IA', style: TextStyle(fontSize: 16)),
                  Text('En ligne',
                      style:
                          TextStyle(fontSize: 12, fontWeight: FontWeight.w400)),
                ],
              ),
            ),
          ],
        ),
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'clear') {
                showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Effacer la conversation'),
                    content: const Text(
                        'Voulez-vous vraiment effacer tous les messages?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Annuler'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Effacer'),
                      ),
                    ],
                  ),
                ).then((confirm) {
                  if (confirm == true && mounted) {
                    chatService.clearChat();
                  }
                });
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'clear',
                child: Text('Effacer la conversation'),
              ),
            ],
          ),
          // IconButton(
          //   icon: const Icon(Icons.delete_outline),
          //   onPressed: () async {
          //     final confirm = await showDialog<bool>(
          //       context: context,
          //       builder: (context) => AlertDialog(
          //         title: const Text('Effacer la conversation'),
          //         content: const Text(
          //             'Voulez-vous vraiment effacer tous les messages?'),
          //         actions: [
          //           TextButton(
          //             onPressed: () => Navigator.pop(context, false),
          //             child: const Text('Annuler'),
          //           ),
          //           TextButton(
          //             onPressed: () => Navigator.pop(context, true),
          //             child: const Text('Effacer'),
          //           ),
          //         ],
          //       ),
          //     );
          //     if (confirm == true && mounted) {
          //       await chatService.clearChat();
          //     }
          //   },
          // ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: chatService.messages.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.chat_bubble_outline,
                            size: 64,
                            color: colorScheme.primary.withValues(alpha: 0.3)),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'Commencez une conversation',
                          style: context.textStyles.titleMedium
                              ?.withColor(colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    controller: _scrollController,
                    padding: AppSpacing.paddingMd,
                    itemCount: chatService.messages.length,
                    itemBuilder: (context, index) {
                      final message = chatService.messages[index];
                      // Regroupement : on insère un séparateur de date dès que
                      // le message change de jour par rapport au précédent.
                      final showDateSeparator = index == 0 ||
                          !_isSameDay(
                            chatService.messages[index - 1].timestamp,
                            message.timestamp,
                          );
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (showDateSeparator)
                            _DateSeparator(date: message.timestamp),
                          _MessageBubble(message: message),
                        ],
                      );
                    },
                  ),
          ),
          if (chatService.isLoading)
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Row(
                children: [
                  const SizedBox(width: 16),
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text('L\'assistant écrit...',
                      style: context.textStyles.bodySmall
                          ?.withColor(colorScheme.onSurfaceVariant)),
                ],
              ),
            ),
          Container(
            padding: AppSpacing.paddingMd,
            decoration: BoxDecoration(
              color: colorScheme.surface,
              border: Border(
                top: BorderSide(
                  color: colorScheme.outline.withValues(alpha: 0.2),
                  width: 1,
                ),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    decoration: const InputDecoration(
                      hintText: 'Posez votre question...',
                      border: OutlineInputBorder(),
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                    maxLines: null,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Container(
                  decoration: BoxDecoration(
                    color: colorScheme.primary,
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.send, color: Colors.white),
                    onPressed: _sendMessage,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Séparateur de date centré dans le flux de messages :
/// "Aujourd'hui" · "Hier" · "Lundi" · "12 juin 2025".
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
            style: context.textStyles.labelSmall
                ?.withColor(colorScheme.onSurfaceVariant),
          ),
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final ChatMessageModel message;

  const _MessageBubble({required this.message});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isUser = message.sender == ChatMessageSender.user;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser) ...[
            Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.smart_toy,
                  size: 14, color: colorScheme.onPrimaryContainer),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment:
                  isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onLongPress: () async {
                    final chatService = context.read<ChatService>();
                    showModalBottomSheet<void>(
                      context: context,
                      builder: (ctx) => SafeArea(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ListTile(
                              leading: const Icon(Icons.copy),
                              title: const Text('Copier'),
                              onTap: () {
                                Clipboard.setData(
                                    ClipboardData(text: message.content));
                                Navigator.pop(ctx);
                                ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                        content: Text('Message copié')));
                              },
                            ),
                            ListTile(
                              leading: const Icon(Icons.edit),
                              title: const Text('Éditer'),
                              onTap: () {
                                Navigator.pop(ctx);
                                showDialog<void>(
                                  context: context,
                                  builder: (dctx) {
                                    final controller = TextEditingController(
                                        text: message.content);
                                    return AlertDialog(
                                      title: const Text('Éditer le message'),
                                      content: TextField(
                                        controller: controller,
                                        maxLines: null,
                                        decoration: const InputDecoration(
                                            border: OutlineInputBorder()),
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () => Navigator.pop(dctx),
                                          child: const Text('Annuler'),
                                        ),
                                        TextButton(
                                          onPressed: () async {
                                            final updated =
                                                controller.text.trim();
                                            if (updated.isEmpty) return;
                                            final ok =
                                                await chatService.editMessage(
                                                    message.id, updated);
                                            Navigator.pop(dctx);
                                            if (ok) {
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(const SnackBar(
                                                      content: Text(
                                                          'Message modifié')));
                                            }
                                          },
                                          child: const Text('Enregistrer'),
                                        ),
                                      ],
                                    );
                                  },
                                );
                              },
                            ),
                            ListTile(
                              leading: const Icon(Icons.delete_outline),
                              title: const Text('Supprimer'),
                              onTap: () async {
                                Navigator.pop(ctx);
                                final confirm = await showDialog<bool>(
                                  context: context,
                                  builder: (c) => AlertDialog(
                                    title: const Text('Supprimer le message'),
                                    content: const Text(
                                        'Voulez-vous vraiment supprimer ce message ?'),
                                    actions: [
                                      TextButton(
                                          onPressed: () =>
                                              Navigator.pop(c, false),
                                          child: const Text('Annuler')),
                                      TextButton(
                                          onPressed: () =>
                                              Navigator.pop(c, true),
                                          child: const Text('Supprimer')),
                                    ],
                                  ),
                                );
                                if (confirm == true) {
                                  final removed = await chatService
                                      .deleteMessage(message.id);
                                  if (removed) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                            content: Text('Message supprimé')));
                                  }
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: isUser
                          ? colorScheme.primary
                          : colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(16),
                        topRight: const Radius.circular(16),
                        bottomLeft: Radius.circular(isUser ? 16 : 4),
                        bottomRight: Radius.circular(isUser ? 4 : 16),
                      ),
                    ),
                    child: _MessageContent(
                      content: message.content,
                      style: context.textStyles.bodyMedium?.copyWith(
                            color: isUser
                                ? colorScheme.onPrimary
                                : colorScheme.onSurface,
                            height: 1.4,
                          ) ??
                          const TextStyle(),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  utils.DateUtils.formatMessageTime(message.timestamp),
                  style: context.textStyles.labelSmall
                      ?.withColor(colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          if (isUser) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: colorScheme.primary.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.person, size: 18, color: colorScheme.primary),
            ),
          ],
        ],
      ),
    );
  }
}

class _MessageContent extends StatelessWidget {
  final String content;
  final TextStyle style;

  const _MessageContent({required this.content, required this.style});
  List<InlineSpan> _parseMarkdownToSpans(
    String input,
    TextStyle baseStyle,
    BuildContext context,
  ) {
    final List<InlineSpan> spans = [];

    // Capture fenced code blocks, inline code, bold, italic, etc.
    final pattern = RegExp(
      r'(```[\s\S]*?```)|(`[^`]*`)|(\*\*[^*]+\*\*)|(\*[^*]+\*)|(__[^_]+__)|(_[^_]+_)',
      multiLine: true,
    );

    int currentIndex = 0;

    for (final match in pattern.allMatches(input)) {
      if (match.start > currentIndex) {
        spans.add(
          TextSpan(
            text: input.substring(currentIndex, match.start),
            style: baseStyle,
          ),
        );
      }

      final matchText = match[0]!;

      // Fenced code block: render like a ChatGPT-style code block
      if (matchText.startsWith('```') && matchText.endsWith('```')) {
        final code = matchText.substring(3, matchText.length - 3).trimRight();

        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: Container(
              width: double.infinity,
              margin: const EdgeInsets.symmetric(vertical: 8),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Theme.of(context)
                    .colorScheme
                    .surfaceContainerHighest
                    .withAlpha(30),
                borderRadius: BorderRadius.circular(8),
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Text(
                  code,
                  style: baseStyle.copyWith(
                    fontFamily: 'monospace',
                  ),
                ),
              ),
            ),
          ),
        );
      }

      // Inline code: `code`
      else if (matchText.startsWith('`') && matchText.endsWith('`')) {
        final code = matchText.substring(1, matchText.length - 1);

        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1.5),
              decoration: BoxDecoration(
                color: Theme.of(context)
                    .colorScheme
                    .surfaceContainerHighest
                    .withAlpha(40),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                code,
                style: baseStyle.copyWith(
                  fontFamily: 'monospace',
                ),
              ),
            ),
          ),
        );
      }

      // **bold**
      else if (matchText.startsWith('**') && matchText.endsWith('**')) {
        final inner = matchText.substring(2, matchText.length - 2);
        spans.add(
          TextSpan(
            text: inner,
            style: baseStyle.copyWith(fontWeight: FontWeight.w700),
          ),
        );
      }

      // *italic*
      else if (matchText.startsWith('*') && matchText.endsWith('*')) {
        final inner = matchText.substring(1, matchText.length - 1);
        spans.add(
          TextSpan(
            text: inner,
            style: baseStyle.copyWith(fontStyle: FontStyle.italic),
          ),
        );
      }

      // __bold__
      else if (matchText.startsWith('__') && matchText.endsWith('__')) {
        final inner = matchText.substring(2, matchText.length - 2);
        spans.add(
          TextSpan(
            text: inner,
            style: baseStyle.copyWith(fontWeight: FontWeight.w700),
          ),
        );
      }

      // _italic_
      else if (matchText.startsWith('_') && matchText.endsWith('_')) {
        final inner = matchText.substring(1, matchText.length - 1);
        spans.add(
          TextSpan(
            text: inner,
            style: baseStyle.copyWith(fontStyle: FontStyle.italic),
          ),
        );
      }

      // Fallback
      else {
        spans.add(TextSpan(text: matchText, style: baseStyle));
      }

      currentIndex = match.end;
    }

    if (currentIndex < input.length) {
      spans.add(
        TextSpan(
          text: input.substring(currentIndex),
          style: baseStyle,
        ),
      );
    }

    return spans;
  }

  @override
  Widget build(BuildContext context) {
    final spans = _parseMarkdownToSpans(content, style, context);

    return SelectableText.rich(
      TextSpan(children: spans, style: style),
      toolbarOptions: const ToolbarOptions(copy: true, selectAll: true),
    );
  }
}
