
# 📄 Spécifications Techniques : Système de Messagerie P2P "Gabon AI Agent"

## 1. Vision & Objectifs

L'objectif est d'intégrer une messagerie privée et instantanée permettant à un acheteur potentiel de discuter avec le vendeur d'une publication spécifique. L'expérience utilisateur doit être calquée sur **WhatsApp** (simplicité, réactivité, design des bulles) et **Facebook Marketplace** (contexte lié à l'annonce).

## 2. Contraintes Architecturales Strictes (Non-Négociables)

* **Isolation Totale :** Le système doit être totalement séparé du `ChatService` et de la collection `chats` existants (dédiés à l'IA).
  * Nouveau service : `PeerMessagingService`.
  * Nouvelle collection racine : `conversations`.
* **Source de Vérité :** Firestore est la source unique de vérité (utilisation systématique de `Streams`). `SharedPreferences` sert uniquement de cache local pour l'expérience offline.
* **Gestion de la Navigation :**
  * Insertion d'un onglet "Messages" à l'index 2 du `HomeScreen` (`IndexedStack`).
  * **Impact :** L'onglet Admin passe de l'index 3 à l'index 4. Mise à jour obligatoire de `AppRouter` et de la logique de redirection des notifications FCM (`initialTab`).
* **Pattern de Données :** Respect du pattern `Provider` pour la gestion d'état et `GoRouter` pour la navigation.

---

## 3. Modèle de Données Firestore

### A. Collection racine : `conversations/{conversationId}`

Une conversation est unique pour le triplet : **[Vendeur + Acheteur + Publication]**.

| Champ | Type | Description |
| :--- | :--- | :--- |
| `listingId` | String | ID de l'annonce associée. |
| `listingTitle` | String | Snapshot du titre (pour affichage rapide). |
| `listingImageUrl` | String? | Snapshot de l'image de l'annonce. |
| `participantIds` | List\<String\> | `[buyerId, sellerId]` (pour requêtes `array-contains`). |
| `buyerId` | String | UID de l'acheteur. |
| `sellerId` | String | UID du vendeur. |
| `buyerName` | String | Nom de l'acheteur. |
| `sellerName` | String | Nom du vendeur. |
| `lastMessage` | String | Aperçu du dernier texte envoyé. |
| `lastMessageUpdatedAt` | Timestamp | Date du dernier message (tri chronologique). |
| `lastSenderId` | String | UID de celui qui a envoyé le dernier message. |
| `deletedFor` | List\<String\> | Liste des `userId` ayant supprimé la discussion (Soft Delete). |
| `createdAt` | Timestamp | Date de création de la conversation. |

### B. Sous-collection : `conversations/{id}/messages/{messageId}`

| Champ | Type | Description |
| :--- | :--- | :--- |
| `senderId` | String | UID de l'expéditeur. |
| `text` | String | Contenu du message. |
| `createdAt` | Timestamp | Date et heure d'envoi. |
| `isRead` | Boolean | Statut de lecture. |

---

## 4. Couche Service : `PeerMessagingService`

Le service doit être enregistré via `MultiProvider` dans `main.dart`.

### Méthodes Clés

* **`getConversationsStream(String currentUserId)`** : Retourne un flux des conversations où `participantIds` contient l'utilisateur ET `deletedFor` ne contient pas l'utilisateur. Trié par `lastMessageUpdatedAt` descendant.
* **`getOrCreateConversation({ListingModel listing, UserModel currentUser})`** :
    1. Vérifie si une conversation existe déjà pour ce triplet (Vendeur/Acheteur/Listing).
    2. Si oui $\rightarrow$ la réactive (retire l'utilisateur de `deletedFor` si présent) et retourne l'ID.
    3. Si non $\rightarrow$ crée le document et retourne le nouvel ID.
* **`getMessagesStream(String conversationId)`** : Flux des messages triés par `createdAt` ascendant.
* **`sendMessage(String conversationId, String text, String senderId, List<String> participants)`** :
  * Ajoute le message dans la sous-collection.
  * Met à jour le document parent (`lastMessage`, `lastMessageUpdatedAt`, `lastSenderId`).
  * Nettoie le tableau `deletedFor` pour les deux participants.
* **`deleteConversations(List<String> ids, String userId)`** : Ajoute `userId` dans le tableau `deletedFor` via un `WriteBatch` (le message reste visible pour l'autre participant).

---

## 5. Interface Utilisateur (UI/UX)

### A. Point d'entrée : `ListingDetailScreen`

* **Bouton "Contacter l'offreur"** : Visible uniquement si `currentUser.id != listing.creatorId`.
* **Action** : Appelle `getOrCreateConversation()` $\rightarrow$ Navigation vers `PeerChatScreen`.

### B. Liste des Discussions : `ConversationsListScreen`

* **Affichage WhatsApp** : Tuile avec photo de l'annonce/interlocuteur, nom, titre de l'annonce, aperçu du message et heure relative.
* **Gestion des messages non lus** : Badge numérique sur chaque tuile.
* **Mode Sélection** :
  * Appui long $\rightarrow$ Active les checkboxes.
  * AppBar contextuelle $\rightarrow$ Icône Poubelle avec confirmation modale avant appel à `deleteConversations()`.

### C. Écran de Chat : `PeerChatScreen`

* **Header Contextuel** : Un bandeau compact en haut rappelant l'annonce (Titre, Prix, Miniature) avec un bouton "Voir la publication".
* **Bubbles de Messages** :
  * **Droite (Couleur Primaire)** : Mes messages.
  * **Gauche (Gris Doux)** : Messages de l'interlocuteur.
  * **Horodatage intelligent** : Utilisation du package `intl` (ex: "Aujourd'hui 14:22", "Hier", "Lundi", "12 juin 2025").
  * **Regroupement** : Séparateurs de date (ex: "Aujourd'hui") centrés dans le flux.
* **Comportement** : Auto-scroll vers le bas à l'ouverture et à chaque nouveau message.

---

## 6. Backend & Sécurité

### A. Règles Firestore (`firestore.rules`)

```javascript
match /conversations/{convId} {
  allow read, write: if request.auth != null && request.auth.uid in resource.data.participantIds;
  allow create: if request.auth != null; 
  
  match /messages/{msgId} {
    allow read, write: if request.auth != null && 
      get(/databases/$(database)/documents/conversations/$(convId)).data.participantIds.hasAny([request.auth.uid]);
  }
}
```

### B. Cloud Function (`functions/index.js`)

**Trigger : `onNewPeerMessage`**

1. Déclenché à la création d'un document dans `conversations/{id}/messages/{msgId}`.
2. Identifie le destinataire (`participantIds` moins le `senderId`).
3. Récupère le `fcmToken` du destinataire.
4. Envoie une notification Push :
    * **Titre** : Nom de l'expéditeur.
    * **Corps** : Extrait du texte du message.
    * **Payload** : `{ "type": "peer_chat", "conversationId": "..." }`.

---

## 7. Plan de Travail Suggéré

1. **Phase 1** : Définition des Modèles (`ConversationModel`, `MessageModel`) et déploiement des Règles Firestore.
2. **Phase 2** : Implémentation du `PeerMessagingService` (Logique CRUD et Streams).
3. **Phase 3** : Mise à jour de la navigation (`HomeScreen` index et `AppRouter`).
4. **Phase 4** : Développement de l'UI (Liste des conversations $\rightarrow$ Écran de chat $\rightarrow$ Bouton de contact).
5. **Phase 5** : Déploiement de la Cloud Function pour les notifications FCM.
6. **Phase 6** : Tests de bout en bout (UX, Temps réel, Notifications).
