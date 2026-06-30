import 'package:cloud_firestore/cloud_firestore.dart';

/// Une conversation P2P unique pour le triplet [Vendeur + Acheteur + Annonce].
///
/// Totalement séparée du système de chat IA (collection `chats`). Vit dans la
/// collection racine `conversations`. Firestore est la source de vérité.
class ConversationModel {
  /// ID du document Firestore.
  final String id;

  // Snapshot de l'annonce associée (affichage rapide sans relecture).
  final String listingId;
  final String listingTitle;
  final String? listingImageUrl;
  final double? listingPrice;

  // Participants : toujours [buyerId, sellerId] pour les requêtes array-contains.
  final List<String> participantIds;
  final String buyerId;
  final String sellerId;
  final String buyerName;
  final String sellerName;

  // Aperçu du dernier message (tri + affichage liste).
  final String lastMessage;
  final DateTime lastMessageUpdatedAt;
  final String lastSenderId;

  /// Compteur de messages non lus par utilisateur : {userId: count}.
  final Map<String, int> unreadCounts;

  /// Soft delete : userId ayant supprimé la discussion de SON côté.
  final List<String> deletedFor;

  final DateTime createdAt;

  ConversationModel({
    required this.id,
    required this.listingId,
    required this.listingTitle,
    this.listingImageUrl,
    this.listingPrice,
    required this.participantIds,
    required this.buyerId,
    required this.sellerId,
    required this.buyerName,
    required this.sellerName,
    required this.lastMessage,
    required this.lastMessageUpdatedAt,
    required this.lastSenderId,
    this.unreadCounts = const {},
    this.deletedFor = const [],
    required this.createdAt,
  });

  /// Données pour la création du document (sans l'id, géré par Firestore).
  /// Utilise des serverTimestamp pour les dates afin d'éviter les décalages
  /// d'horloge entre appareils.
  Map<String, dynamic> toCreateJson() => {
        'listingId': listingId,
        'listingTitle': listingTitle,
        'listingImageUrl': listingImageUrl,
        'listingPrice': listingPrice,
        'participantIds': participantIds,
        'buyerId': buyerId,
        'sellerId': sellerId,
        'buyerName': buyerName,
        'sellerName': sellerName,
        'lastMessage': lastMessage,
        'lastMessageUpdatedAt': FieldValue.serverTimestamp(),
        'lastSenderId': lastSenderId,
        'unreadCounts': unreadCounts,
        'deletedFor': deletedFor,
        'createdAt': FieldValue.serverTimestamp(),
      };

  factory ConversationModel.fromDoc(
    String id,
    Map<String, dynamic> data,
  ) {
    return ConversationModel(
      id: id,
      listingId: data['listingId'] as String? ?? '',
      listingTitle: data['listingTitle'] as String? ?? '',
      listingImageUrl: data['listingImageUrl'] as String?,
      listingPrice: data['listingPrice'] != null
          ? (data['listingPrice'] as num).toDouble()
          : null,
      participantIds:
          (data['participantIds'] as List?)?.map((e) => e as String).toList() ??
              const [],
      buyerId: data['buyerId'] as String? ?? '',
      sellerId: data['sellerId'] as String? ?? '',
      buyerName: data['buyerName'] as String? ?? '',
      sellerName: data['sellerName'] as String? ?? '',
      lastMessage: data['lastMessage'] as String? ?? '',
      lastMessageUpdatedAt: _toDate(data['lastMessageUpdatedAt']),
      lastSenderId: data['lastSenderId'] as String? ?? '',
      unreadCounts: (data['unreadCounts'] as Map?)?.map(
            (k, v) => MapEntry(k as String, (v as num).toInt()),
          ) ??
          const {},
      deletedFor:
          (data['deletedFor'] as List?)?.map((e) => e as String).toList() ??
              const [],
      createdAt: _toDate(data['createdAt']),
    );
  }

  /// L'identité de l'interlocuteur (l'autre participant) pour [currentUserId].
  String otherUserId(String currentUserId) =>
      currentUserId == buyerId ? sellerId : buyerId;

  String otherUserName(String currentUserId) =>
      currentUserId == buyerId ? sellerName : buyerName;

  /// Nombre de messages non lus pour [currentUserId].
  int unreadFor(String currentUserId) => unreadCounts[currentUserId] ?? 0;

  /// Convertit un Timestamp Firestore, une String ISO ou null en DateTime.
  static DateTime _toDate(dynamic value) {
    if (value == null) return DateTime.now();
    if (value is Timestamp) return value.toDate();
    if (value is String) {
      return DateTime.tryParse(value) ?? DateTime.now();
    }
    return DateTime.now();
  }
}
