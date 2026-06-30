import 'package:cloud_firestore/cloud_firestore.dart';

/// Un message dans une conversation P2P.
/// Vit dans la sous-collection `conversations/{id}/messages`.
class PeerMessageModel {
  final String id;
  final String senderId;
  final String text;
  final DateTime createdAt;
  final bool isRead;

  PeerMessageModel({
    required this.id,
    required this.senderId,
    required this.text,
    required this.createdAt,
    this.isRead = false,
  });

  /// Données pour la création du document. createdAt en serverTimestamp.
  Map<String, dynamic> toCreateJson() => {
        'senderId': senderId,
        'text': text,
        'createdAt': FieldValue.serverTimestamp(),
        'isRead': isRead,
      };

  factory PeerMessageModel.fromDoc(String id, Map<String, dynamic> data) {
    return PeerMessageModel(
      id: id,
      senderId: data['senderId'] as String? ?? '',
      text: data['text'] as String? ?? '',
      createdAt: _toDate(data['createdAt']),
      isRead: data['isRead'] as bool? ?? false,
    );
  }

  static DateTime _toDate(dynamic value) {
    if (value == null) return DateTime.now();
    if (value is Timestamp) return value.toDate();
    if (value is String) {
      return DateTime.tryParse(value) ?? DateTime.now();
    }
    return DateTime.now();
  }
}
