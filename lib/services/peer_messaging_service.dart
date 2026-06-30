import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:gabonai/data/models/conversation_model.dart';
import 'package:gabonai/data/models/listing_model.dart';
import 'package:gabonai/data/models/peer_message_model.dart';
import 'package:gabonai/data/models/user_model.dart';

/// Service de messagerie privée acheteur <-> vendeur.
///
/// Totalement isolé du [ChatService] (chat IA) et de la collection `chats`.
/// Source de vérité : Firestore (collection racine `conversations` + sous-
/// collection `messages`). La persistance offline est assurée par le cache
/// natif de cloud_firestore (activé par défaut sur mobile).
class PeerMessagingService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _conversations =>
      _firestore.collection('conversations');

  /// Flux des conversations de l'utilisateur, triées du plus récent au plus
  /// ancien et excluant celles qu'il a supprimées (soft delete).
  ///
  /// Le tri et le filtre `deletedFor` sont faits côté client pour éviter
  /// d'imposer un index composite (array-contains + orderBy).
  Stream<List<ConversationModel>> getConversationsStream(String currentUserId) {
    return _conversations
        .where('participantIds', arrayContains: currentUserId)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((d) => ConversationModel.fromDoc(d.id, d.data()))
          .where((c) => !c.deletedFor.contains(currentUserId))
          .toList();
      list.sort(
          (a, b) => b.lastMessageUpdatedAt.compareTo(a.lastMessageUpdatedAt));
      
      return list;
    });
  }

  /// Récupère ou crée la conversation pour le triplet
  /// [annonce + acheteur (currentUser) + vendeur (créateur de l'annonce)].
  ///
  /// - Si elle existe : la réactive (retire l'utilisateur de `deletedFor`)
  ///   et retourne son id.
  /// - Sinon : crée le document et retourne le nouvel id.
  Future<String> getOrCreateConversation({
    required ListingModel listing,
    required UserModel currentUser,
  }) async {
    // IMPORTANT : buyerId DOIT être le Firebase Auth UID (== request.auth.uid),
    // sinon les règles Firestore refusent la requête (arrayContains) ET la
    // création (auth.uid in participantIds). On le lit directement depuis
    // FirebaseAuth pour ne pas dépendre d'un éventuel currentUser.id obsolète.
    final authUid = FirebaseAuth.instance.currentUser?.uid;
    if (authUid == null) {
      throw StateError('Utilisateur non authentifié');
    }
    if (authUid != currentUser.id) {
      debugPrint(
          'PeerMessaging: currentUser.id (${currentUser.id}) != authUid '
          '($authUid) — utilisation de authUid pour respecter les règles.');
    }
    final buyerId = authUid;
    final sellerId = listing.creatorId;

    // Recherche du triplet [annonce + acheteur + vendeur].
    //
    // La requête DOIT filtrer sur `participantIds arrayContains buyerId` :
    // c'est la seule forme que les règles Firestore acceptent (la règle de
    // lecture exige `request.auth.uid in resource.data.participantIds`). On
    // affine ensuite sur listingId + sellerId côté client, ce qui évite aussi
    // un index composite.
    final existing = await _conversations
        .where('participantIds', arrayContains: buyerId)
        .get();

    QueryDocumentSnapshot<Map<String, dynamic>>? match;
    for (final doc in existing.docs) {
      final data = doc.data();
      if (data['listingId'] == listing.id && data['sellerId'] == sellerId) {
        match = doc;
        break;
      }
    }

    if (match != null) {
      // Réactivation : si l'acheteur avait supprimé la discussion, on l'enlève
      // de deletedFor pour la faire réapparaître de son côté.
      final deletedFor =
          (match.data()['deletedFor'] as List?)?.cast<String>() ?? const [];
      if (deletedFor.contains(buyerId)) {
        await match.reference.update({
          'deletedFor': FieldValue.arrayRemove([buyerId]),
        });
      }
      return match.id;
    }

    final conversation = ConversationModel(
      id: '',
      listingId: listing.id,
      listingTitle: listing.title,
      listingImageUrl: null,
      listingPrice: listing.price,
      participantIds: [buyerId, sellerId],
      buyerId: buyerId,
      sellerId: sellerId,
      buyerName: currentUser.fullName,
      sellerName: listing.creatorName,
      lastMessage: '',
      lastMessageUpdatedAt: DateTime.now(),
      lastSenderId: '',
      unreadCounts: {buyerId: 0, sellerId: 0},
      deletedFor: const [],
      createdAt: DateTime.now(),
    );

    final ref = await _conversations.add(conversation.toCreateJson());
    return ref.id;
  }

  /// Flux des messages d'une conversation, du plus ancien au plus récent.
  Stream<List<PeerMessageModel>> getMessagesStream(String conversationId) {
    return _conversations
        .doc(conversationId)
        .collection('messages')
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => PeerMessageModel.fromDoc(d.id, d.data()))
            .toList());
  }

  /// Stream pratique pour récupérer en continu une conversation unique
  /// (en-tête contextuel, badge non lus, etc.).
  Stream<ConversationModel?> getConversationStream(String conversationId) {
    return _conversations.doc(conversationId).snapshots().map(
          (doc) => doc.exists
              ? ConversationModel.fromDoc(doc.id, doc.data()!)
              : null,
        );
  }

  /// Envoie un message :
  ///  1. Ajoute le document dans la sous-collection.
  ///  2. Met à jour le parent (lastMessage, date, expéditeur).
  ///  3. Incrémente le compteur de non-lus du destinataire.
  ///  4. Nettoie `deletedFor` pour faire réapparaître la discussion des 2 côtés.
  Future<void> sendMessage({
    required String conversationId,
    required String text,
    required String senderId,
    required List<String> participants,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final convRef = _conversations.doc(conversationId);
    final recipientId =
        participants.firstWhere((p) => p != senderId, orElse: () => senderId);

    final message = PeerMessageModel(
      id: '',
      senderId: senderId,
      text: trimmed,
      createdAt: DateTime.now(),
      isRead: false,
    );

    try {
      await convRef.collection('messages').add(message.toCreateJson());

      await convRef.update({
        'lastMessage': trimmed,
        'lastMessageUpdatedAt': FieldValue.serverTimestamp(),
        'lastSenderId': senderId,
        'unreadCounts.$recipientId': FieldValue.increment(1),
        'deletedFor': <String>[],
      });
    } catch (e) {
      debugPrint('PeerMessagingService.sendMessage: $e');
      rethrow;
    }
  }

  /// Remet à zéro le compteur de non-lus de l'utilisateur sur une conversation.
  /// Appelé à l'ouverture de l'écran de chat.
  Future<void> markAsRead(String conversationId, String userId) async {
    try {
      await _conversations.doc(conversationId).update({
        'unreadCounts.$userId': 0,
      });
    } catch (e) {
      debugPrint('PeerMessagingService.markAsRead: $e');
    }
  }

  /// Soft delete : ajoute [userId] dans `deletedFor` des conversations ciblées
  /// via un WriteBatch. La discussion reste visible pour l'autre participant.
  Future<void> deleteConversations(List<String> ids, String userId) async {
    if (ids.isEmpty) return;
    final batch = _firestore.batch();
    for (final id in ids) {
      batch.update(_conversations.doc(id), {
        'deletedFor': FieldValue.arrayUnion([userId]),
        'unreadCounts.$userId': 0,
      });
    }
    try {
      await batch.commit();
    } catch (e) {
      debugPrint('PeerMessagingService.deleteConversations: $e');
      rethrow;
    }
  }
}
