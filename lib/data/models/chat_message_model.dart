class ChatMessageModel {
   final String cId;
  final String id;
  final String content;
  final ChatMessageSender sender;
  final DateTime timestamp;

  ChatMessageModel({
    required this.cId,
    required this.id,
    required this.content,
    required this.sender,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
    
    'id': id,
    'content': content,
    'sender': sender.name,
    'timestamp': timestamp.toIso8601String(),
  };

  factory ChatMessageModel.fromJson(Map<String, dynamic> json) => ChatMessageModel(
    cId: json['Cid'] as String,
    id: json['id'] as String,
    content: json['content'] as String,
    sender: ChatMessageSender.values.firstWhere(
      (e) => e.name == json['sender'],
      orElse: () => ChatMessageSender.user,
    ),
    timestamp: DateTime.parse(json['timestamp'] as String),
  );
}

enum ChatMessageSender {
  user,
  ai,
}

