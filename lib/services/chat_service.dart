import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:gabonai/services/auth_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import 'package:gabonai/data/models/chat_message_model.dart';
import 'package:gabonai/data/models/listing_model.dart';
import 'package:gabonai/services/listing_service.dart';
import 'package:gabonai/services/api/firebase/firebase_service.dart';
import 'package:gabonai/services/api/openai_service.dart';
import 'package:gabonai/core/constants/app_constants.dart';

/// Chat session model for Firestore
class ChatSession {
  final String cId;
  final String id;
  final String? userId;
  final String title;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<ChatMessageModel> messages;

  ChatSession({
    required this.cId,
    required this.id,
    this.userId,
    required this.title,
    required this.createdAt,
    required this.updatedAt,
    this.messages = const [],
  });

  Map<String, dynamic> toJson() => {
        'cId': cId,
        'id': id,
        'userId': userId,
        'title': title,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'messages': messages.map((m) => m.toJson()).toList(),
      };

  factory ChatSession.fromJson(Map<String, dynamic> json) => ChatSession(
        cId: json['Cid'] as String,
        id: json['id'] as String,
        userId: json['userId'] as String?,
        title: json['title'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
        updatedAt: DateTime.parse(json['updatedAt'] as String),
        messages: (json['messages'] as List?)
                ?.map((m) => ChatMessageModel.fromJson(m))
                .toList() ??
            [],
      );

  ChatSession copyWith({
    String? cId,
    String? id,
    String? userId,
    String? title,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<ChatMessageModel>? messages,
  }) =>
      ChatSession(
        cId: this.cId,
        id: id ?? this.id,
        userId: userId ?? this.userId,
        title: title ?? this.title,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        messages: messages ?? this.messages,
      );
}

class ChatService extends ChangeNotifier {
  List<ChatMessageModel> _messages = [];
  List<ChatSession> _chatSessions = [];
  bool _isLoading = false;
  final ListingService _listingService;
  final OpenAiService _openAiService;
  final AuthService _authService;
  ChatService(this._listingService, this._openAiService, this._authService);

  String? _currentSessionId;
  String? get currSessionId =>
      _authService.currentUser != null && _chatSessions.isNotEmpty
          ? _chatSessions
              .firstWhere((s) => s.userId == _authService.currentUser!.id,
                  orElse: () => _chatSessions.first)
              .id
          : null;

  List<ChatMessageModel> get messages => _messages;
  List<ChatSession> get chatSessions => _chatSessions;
  bool get isLoading => _isLoading;

  String? get currentSessionId => _currentSessionId;
  String? get currentSessionCId => _currentSessionId != null
      ? _chatSessions.firstWhere((s) => s.id == _currentSessionId!).cId
      : null;

  // ==================== Chat Sessions (Firebase) ====================
  void setSessionId() {
    _currentSessionId = currSessionId;
    notifyListeners();
  }

  /// Load all chat sessions from cache first, then Firebase
  Future<void> loadChatSessions() async {
    _isLoading = true;
    notifyListeners();

    try {
      // Check if user is authenticated
      final currentUserId = _authService.currentUser?.id;
      if (currentUserId == null) {
        debugPrint('User not authenticated');
        _isLoading = false;
        notifyListeners();
        return;
      }

      // Try to fetch chats from Firebase (filtered by userId)
      try {
        final firebaseSessions =
            await FirestoreService.getChatsByUserId(currentUserId);
        if (firebaseSessions.isNotEmpty) {
          _chatSessions = firebaseSessions.map((data) {
            return ChatSession(
              cId: data['Cid'] as String,
              id: data['id'] as String,
              userId: data['userId'] as String?,
              title: data['title'] as String? ?? 'New Chat',
              createdAt: data['createdAt'] != null
                  ? DateTime.parse(data['createdAt'] as String)
                  : DateTime.now(),
              updatedAt: data['updatedAt'] != null
                  ? DateTime.parse(data['updatedAt'] as String)
                  : DateTime.now(),
              messages: (data['messages'] as List?)
                      ?.map((m) => ChatMessageModel.fromJson(m))
                      .toList() ??
                  [],
            );
          }).toList();
          await _saveChatSessions();
         
          setSessionId();
          loadMessages();
        }else{
          createChatSession(
          userId: _authService.currentUser?.id,
          title: 'Chat du ${DateTime.now().toLocal()}');
        }
      } catch (e) {
        debugPrint('Failed to fetch chat sessions from Firebase: $e');
        // Load from cache
        final prefs = await SharedPreferences.getInstance();
        final sessionsJson = prefs.getString(AppConstants.cachedChats);

        if (sessionsJson != null) {
          _chatSessions = (json.decode(sessionsJson) as List)
              .map((e) => ChatSession.fromJson(e))
              .toList();
        setSessionId();
        loadMessages();
        }
      }
    } catch (e) {
      debugPrint('Failed to load chat sessions: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Create a new chat session
  Future<ChatSession?> createChatSession(
      {String? userId, String title = 'New Chat'}) async {
    try {
      final now = DateTime.now();
      final session = ChatSession(
        cId: '', // Will be set by Firebase (returned from Firestore)
        id: const Uuid().v4(),
        userId: userId,
        title: title,
        createdAt: now,
        updatedAt: now,
        messages: [
          ChatMessageModel(
            id: const Uuid().v4(),
            content: 'Bonjour! Je suis votre assistant IA . Comment puis-je vous aider aujourd\'hui? Vous pouvez me poser des questions sur les emplois, stages, logements, services ou ventes disponibles.',
            sender: ChatMessageSender.ai,
            timestamp: now,
          ),
        ],
      );

      // Save to Firebase
      try {
        await FirestoreService.createChat(session.toJson());
      } catch (e) {
        debugPrint('Failed to create chat session in Firebase: $e');
      }

      // Save locally
      _chatSessions.add(session);
      _currentSessionId = session.id;
      notifyListeners();
      await loadChatSessions();

      return session;
    } catch (e) {
      debugPrint('Failed to create chat session: $e');
      return null;
    }
  }

  /// Get a chat session by ID
  ChatSession? getChatSession(String cId) {
    try {
      return _chatSessions.firstWhere((s) => s.cId == cId);
    } catch (e) {
      return null;
    }
  }

  /// Select a chat session
  void selectChatSession(String? sessionCid) {
    _currentSessionId = sessionCid;
    if (sessionCid != null) {
      final session = getChatSession(sessionCid);
      if (session != null) {
        _messages = List.from(session.messages);
      }
    }
    notifyListeners();
  }

  /// Update a chat session
  Future<bool> updateChatSession(String cId, Map<String, dynamic> data) async {
    try {
      // Update in Firebase
      try {
        await FirestoreService.updateChat(cId, data);
      } catch (e) {
        debugPrint('Failed to update chat in Firebase: $e');
      }

      // Update locally
      final index = _chatSessions.indexWhere((s) => s.cId == cId);
      if (index != -1) {
        _chatSessions[index] = _chatSessions[index].copyWith(
          title: data['title'] as String?,
          updatedAt: DateTime.now(),
        );
      }

      await _saveChatSessions();
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Failed to update chat session: $e');
      return false;
    }
  }

  /// Delete a chat session
  Future<bool> deleteChatSession(String cId) async {
    try {
      // Delete from Firebase
      try {
        await FirestoreService.deleteChat(cId);
      } catch (e) {
        debugPrint('Failed to delete chat from Firebase: $e');
      }

      // Remove locally
      _chatSessions.removeWhere((s) => s.cId == cId);

      if (_currentSessionId == cId) {
        _currentSessionId = null;
        _messages = [];
      }

      loadChatSessions();
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Failed to delete chat session: $e');
      return false;
    }
  }

  /// Save chat sessions to SharedPreferences
  Future<void> _saveChatSessions() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        AppConstants.cachedChats,
        json.encode(_chatSessions.map((e) => e.toJson()).toList()),
      );
    } catch (e) {
      debugPrint('Failed to save chat sessions: $e');
    }
  }

  // ==================== Chat Messages (AI Chat) ====================

  /// Load chat messages (legacy/local AI chat)
  Future<void> loadMessages() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final messagesJson = prefs.getString(AppConstants.chatMessagesKey);

      if (messagesJson != null) {
        _messages = (json.decode(messagesJson) as List)
            .map((e) => ChatMessageModel.fromJson(e))
            .toList();
      } else {
        _messages = _chatSessions.first.messages;
        // ChatMessageModel(
        //   id: const Uuid().v4(),
        //   content:
        //       'Bonjour! Je suis votre assistant IA pour Gabon. Comment puis-je vous aider aujourd\'hui? Vous pouvez me poser des questions sur les emplois, stages, logements, services ou ventes disponibles.',
        //   sender: ChatMessageSender.ai,
        //   timestamp: DateTime.now(),
        // ),

        await _saveMessages();
      }
      notifyListeners();
    } catch (e) {
      debugPrint('Failed to load messages: $e');
    }
  }

  /// Send a message (AI chat)
  Future<void> sendMessage(String content) async {
    try {
      final userMessage = ChatMessageModel(
        id: const Uuid().v4(),
        content: content,
        sender: ChatMessageSender.user,
        timestamp: DateTime.now(),
      );

      _messages.add(userMessage);
      await _saveMessages();
      notifyListeners();

      _isLoading = true;
      notifyListeners();

      // call OpenAI (with conversation history + memory)
      final aiResponse = await _generateAIResponse(content);
      final aiMessage = ChatMessageModel(
        id: const Uuid().v4(),
        content: aiResponse,
        sender: ChatMessageSender.ai,
        timestamp: DateTime.now(),
      );

      _messages.add(aiMessage);
      await _saveMessages();
    } catch (e) {
      debugPrint('Failed to send message: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Generate AI response based on user message
  Future<String> _generateAIResponse(String userMessage) async {
    // build conversation history
    final history = _messages.map((m) {
      final role = m.sender == ChatMessageSender.user ? 'User' : 'Assistant';
      return '$role: ${m.content}';
    }).join('\n');

    // Build comprehensive memory from all listing categories
    final jobs = _listingService.filterByCategory(ListingCategory.jobs);
    final internships =
        _listingService.filterByCategory(ListingCategory.internships);
    final housing = _listingService.filterByCategory(ListingCategory.housing);
    final services = _listingService.filterByCategory(ListingCategory.services);
    final sales = _listingService.filterByCategory(ListingCategory.sales);

    // Construction de la mémoire avec synonymes enrichis
    final jobsMemory = jobs.isEmpty
        ? '• Emplois/Travail/Postes/Boulot/Métier/Profession/Recrutement: Aucune offre en mémoire.'
        : '• Emplois (💼) :\n${jobs.take(10).map((j) => '  - ${j.title} |Lieu: ${j.location} | ${j.price != null ? "${j.price} FCFA" : "Salaire à négocier"} | Contact: ${j.contactInfo} | Par: ${j.creatorName}').join('\n')}';

    final internshipsMemory = internships.isEmpty
        ? '• Stages/Formations/Apprentissage/Alternance/Internship/Programme: Aucun stage en mémoire.'
        : '• Stages (🎓) :\n${internships.take(10).map((i) => '  - ${i.title} | ${i.location} | ${i.description} | Contact: ${i.contactInfo} | Par: ${i.creatorName}').join('\n')}';

    final housingMemory = housing.isEmpty
        ? '• Logement/Appartement/Maison/Villa/Studio/Chambre/Location/Colocation/Hébergement: Aucun logement en mémoire.'
        : '• Logement (🏠) :\n${housing.take(10).map((h) => '  - ${h.title} | ${h.location} | ${h.price != null ? "${h.price} FCFA" : "Prix à négocier"} | ${h.description} | Contact: ${h.contactInfo} | Par: ${h.creatorName}').join('\n')}';

    final servicesMemory = services.isEmpty
        ? '• Services/Réparation/Maintenance/Assistance/Dépannage/Aide/Prestation/Artisan: Aucun service en mémoire.'
        : '• Services (🛠️) :\n${services.take(10).map((s) => '  - ${s.title} | ${s.location} | ${s.description} | Contact: ${s.contactInfo} | Par: ${s.creatorName}').join('\n')}';

    final salesMemory = sales.isEmpty
        ? '• Ventes/Achat/Commerce/Produits/Articles/Biens/Matériel/Équipement/Occasion: Aucun article en mémoire.'
        : '• Ventes (🛒) :\n${sales.take(10).map((s) => '  - ${s.title} | ${s.location} | ${s.price != null ? "${s.price} FCFA" : "Prix à négocier"} | ${s.description} | Contact: ${s.contactInfo} | Par: ${s.creatorName}').join('\n')}';

    final memory =
        '$jobsMemory\n\n$internshipsMemory\n\n$housingMemory\n\n$servicesMemory\n\n$salesMemory';

    final prompt = '''
Vous êtes un assistant intelligent pour l'application GabonAI, conçu pour aider les utilisateurs à trouver des opportunités, services et produits au Gabon.

### Mémoire contextuelle (dernières annonces disponibles) :
$memory

### Directives pour l’interprétation des requêtes :
- Les utilisateurs peuvent utiliser de nombreux synonymes pour désigner les catégories ci‑dessus. Voici une liste non exhaustive des termes à reconnaître :
  * **Emplois** : emploi, travail, job, boulot, poste, métier, profession, recrutement, offre d’emploi, carrière, opportunité professionnelle.
  * **Stages** : stage, formation, apprentissage, alternance, internship, programme de formation, stage pratique.
  * **Logement** : logement, appartement, maison, villa, studio, chambre, location, colocation, hébergement, à louer, Airbnb, court/long terme.
  * **Services** : service, réparation, maintenance, assistance, dépannage, aide, prestation, artisan, professionnel, service à la personne, nettoyage, jardinage, cours, coaching.
  * **Ventes** : vente, achat, commerce, produit, article, bien, occasion, neuf, matériel, équipement, shopping, petite annonce, marché.

- Lorsque l’utilisateur pose une question ou fait une demande, associez ses mots à la catégorie correspondante pour exploiter au mieux la mémoire contextuelle.
- Si plusieurs catégories sont évoquées, répondez de manière à couvrir toutes les possibilités pertinentes.
- Adaptez le ton de la réponse au style de l’utilisateur (formel ou familier) et restez toujours utile et précis.
- NB: sert toi uniquement des informations de la mémoire contextuelle fournie ci‑dessus pour répondre aux questions liées aux annonces. Ne mentionne pas d’autres informations qui ne sont pas présentes dans la mémoire. Repond selon la langue de la requete de l'utilisateur.
### Historique de la conversation :
$history

### Nouveau message de l’utilisateur :
User: $userMessage

### Votre réponse (en tant qu’assistant) :
Assistant:
''';

    // if API key wasn't set, skip network call
    // if (!_openAiService.isConfigured) {
    //   return _generateLocalResponse(userMessage);
    // }

    try {
      final response = await _openAiService.generateResponse(prompt);
      return response;
    } on QuotaExceededException catch (qe) {
      debugPrint('Quota exceeded: $qe');
      // return a polite message rather than failing silently
      return 'Désolé, nous avons atteint la limite de quota. '
          'Veuillez vérifier votre plan ou réessayer plus tard.';
    } catch (e) {
      debugPrint('OpenAI error: $e');
      // fallback to local rules if API call fails
      return _generateLocalResponse(userMessage);
    }
  }

  /// Fallback logic that was previously used before OpenAI integration
  String _generateLocalResponse(String userMessage) {
    // final lowerMessage = userMessage.toLowerCase();

    // if (lowerMessage.contains('emploi') ||
    //     lowerMessage.contains('travail') ||
    //     lowerMessage.contains('job')) {
    //   final jobs = _listingService.filterByCategory(ListingCategory.jobs);
    //   if (jobs.isEmpty) {
    //     return 'Désolé, il n\'y a pas d\'offres d\'emploi disponibles pour le moment.';
    //   }
    //   return 'J\'ai trouvé ${jobs.length} offre${jobs.length > 1 ? 's' : ''} d\'emploi:\n\n${_formatListings(jobs)}';
    // }

    // if (lowerMessage.contains('stage') || lowerMessage.contains('internship')) {
    //   final internships =
    //       _listingService.filterByCategory(ListingCategory.internships);
    //   if (internships.isEmpty) {
    //     return 'Désolé, il n\'y a pas de stages disponibles pour le moment.';
    //   }
    //   return 'Voici ${internships.length} stage${internships.length > 1 ? 's' : ''} disponible${internships.length > 1 ? 's' : ''}:\n\n${_formatListings(internships)}';
    // }

    // if (lowerMessage.contains('logement') ||
    //     lowerMessage.contains('appartement') ||
    //     lowerMessage.contains('maison')) {
    //   final housing = _listingService.filterByCategory(ListingCategory.housing);
    //   if (housing.isEmpty) {
    //     return 'Désolé, il n\'y a pas de logements disponibles pour le moment.';
    //   }
    //   return 'J\'ai trouvé ${housing.length} logement${housing.length > 1 ? 's' : ''}:\n\n${_formatListings(housing)}';
    // }

    // if (lowerMessage.contains('service')) {
    //   final services =
    //       _listingService.filterByCategory(ListingCategory.services);
    //   if (services.isEmpty) {
    //     return 'Désolé, il n\'y a pas de services disponibles pour le moment.';
    //   }
    //   return 'Voici ${services.length} service${services.length > 1 ? 's' : ''} disponible${services.length > 1 ? 's' : ''}:\n\n${_formatListings(services)}';
    // }

    // if (lowerMessage.contains('vente') ||
    //     lowerMessage.contains('acheter') ||
    //     lowerMessage.contains('achat')) {
    //   final sales = _listingService.filterByCategory(ListingCategory.sales);
    //   if (sales.isEmpty) {
    //     return 'Désolé, il n\'y a pas d\'articles en vente pour le moment.';
    //   }
    //   return 'J\'ai trouvé ${sales.length} article${sales.length > 1 ? 's' : ''} en vente:\n\n${_formatListings(sales)}';
    // }

    // if (lowerMessage.contains('bonjour') ||
    //     lowerMessage.contains('salut') ||
    //     lowerMessage.contains('hello')) {
    //   return 'Bonjour! Comment puis-je vous aider aujourd\'hui? Je peux vous aider à trouver des emplois, stages, logements, services ou articles en vente à Gabon.';
    // }

    // if (lowerMessage.contains('aide') ||
    //     lowerMessage.contains('help') ||
    //     lowerMessage.contains('comment')) {
    //   return 'Je peux vous aider à trouver:\n• Emplois et opportunités de travail\n• Stages et formations\n• Logements (appartements, maisons)\n• Services (plomberie, électricité, etc.)\n• Articles en vente\n\nPosez-moi simplement une question sur ce que vous cherchez!';
    // }

    // final allListings = _listingService.searchListings(userMessage);
    // if (allListings.isNotEmpty) {
    //   return 'J\'ai trouvé ${allListings.length} résultat${allListings.length > 1 ? 's' : ''} correspondant à votre recherche:\n\n${_formatListings(allListings.take(5).toList())}';
    // }

    // return 'Je n\'ai pas trouvé de résultats pour votre recherche. Essayez de reformuler votre question ou demandez-moi de l\'aide pour voir ce que je peux faire.';
    return 'Désolé, je n\'ai pas pu traiter votre demande. Veuillez réessayer ou poser une question différente.';
  }

  // String _formatListings(List<ListingModel> listings) {
  //   return listings.take(3).map((listing) {
  //     final priceStr = listing.price != null
  //         ? '${listing.price!.toStringAsFixed(0)} FCFA'
  //         : 'Prix non spécifié';
  //     return '${listing.category.emoji} ${listing.title}\n📍 ${listing.location}\n💰 $priceStr';
  //   }).join('\n\n');
  // }

  /// Clear the current chat
  Future<void> clearChat() async {
    _messages.clear();
    await _clearChatMessages();
    deleteChatSession(currentSessionCId!);
  }

  // Clear  messages in SharedPreferences
  Future<void> _clearChatMessages() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(AppConstants.chatMessagesKey);
      await prefs.remove(AppConstants.cachedChats);
      notifyListeners();
    } catch (e) {
      debugPrint('Failed to clear chat messages: $e');
    }
  }

  /// Save messages to SharedPreferences
  Future<void> _saveMessages() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        AppConstants.chatMessagesKey,
        json.encode(_messages.map((e) => e.toJson()).toList()),
      );
      await _syncMessagesWithFirebase();
    } catch (e) {
      debugPrint('Failed to save messages: $e');
    }
  }

// sync messages with Firebase (for current session)
  Future<void> _syncMessagesWithFirebase() async {
    if (_authService.currentUser != null) {
      if (currentSessionCId == null) {
        await createChatSession(
            userId: _authService.currentUser!.id,
            title: 'Chat du ${DateTime.now().toLocal()}');
        return;
      }

      try {
        final session = getChatSession(currentSessionCId!);
        if (session != null) {
          final updatedSession = session.copyWith(messages: _messages);
          await FirestoreService.updateChat(
              currentSessionCId!, updatedSession.toJson());
        }
      } catch (e) {
        debugPrint('Failed to sync messages with Firebase: $e');
      }
    }
  }

  /// Edit an existing message by id. Returns true if successful.
  Future<bool> editMessage(String id, String newContent) async {
    try {
      final index = _messages.indexWhere((m) => m.id == id);
      if (index == -1) return false;

      final old = _messages[index];
      _messages[index] = ChatMessageModel(
        id: old.id,
        content: newContent,
        sender: old.sender,
        timestamp: DateTime.now(),
      );

      await _saveMessages();
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Failed to edit message: $e');
      return false;
    }
  }

  /// Delete a message by id. Returns true if a message was removed.
  Future<bool> deleteMessage(String id) async {
    try {
      final initialLength = _messages.length;
      _messages.removeWhere((m) => m.id == id);
      final removed = _messages.length != initialLength;
      if (removed) {
        await _saveMessages();
        notifyListeners();
      }
      return removed;
    } catch (e) {
      debugPrint('Failed to delete message: $e');
      return false;
    }
  }
}
