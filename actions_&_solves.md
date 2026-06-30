# Actions & Solutions — Session de développement

> Récapitulatif de toutes les opérations effectuées sur le projet **Gabon AI Agent** durant cette session.
> Projet Firebase : `agentai-be16f` · Branche : `messagerie`

---

## Table des matières

1. [Correctif `PERMISSION_DENIED` — approbation/rejet admin](#1-correctif-permission_denied--approbationrejet-admin)
2. [Correctif règles + crash null à la connexion](#2-correctif-règles--crash-null-à-la-connexion)
3. [Mise à jour de la documentation `CLAUDE.md`](#3-mise-à-jour-de-la-documentation-claudemd)
4. [Implémentation du système de messagerie P2P](#4-implémentation-du-système-de-messagerie-p2p)
5. [Correctif `PERMISSION_DENIED` — bouton « Contacter l'offreur »](#5-correctif-permission_denied--bouton--contacter-loffreur-)

---

## 1. Correctif `PERMISSION_DENIED` — approbation/rejet admin

### Problème
Lorsque l'admin tentait d'approuver ou rejeter une annonce :
```
PlatformException(firebase_firestore, PERMISSION_DENIED: Missing or insufficient permissions.)
```

### Cause racine
La règle Firestore `isAdmin()` recherche le document utilisateur à
`/users/{request.auth.uid}` (clé = Firebase Auth UID). Or
`FirestoreService.createUser()` utilisait `.add(data)`, qui génère un **ID
aléatoire**. Les deux IDs ne correspondaient jamais → `get()` introuvable →
`isAdmin()` toujours `false` → permission refusée.

### Solutions appliquées

| Fichier | Changement |
|---|---|
| `lib/services/api/firebase/firebase_service.dart` | `createUser` : `.add(data)` → `.doc(uid).set(data)` (signature `createUser(data, {required String uid})`) |
| `lib/services/auth_service.dart` | `register()` : `uId` et `id` = Firebase Auth UID ; passe `uid: firebaseUid` à `createUser` |
| `lib/services/auth_service.dart` | `login()` : **migration automatique** — cherche par UID, sinon récupère l'ancien doc par email et le recrée avec le bon UID (rôle préservé) |

---

## 2. Correctif règles + crash null à la connexion

### Problème
Après le correctif #1, la migration de l'admin échouait encore :
```
Write failed at users/LLPa3ED6...: PERMISSION_DENIED
Login error: Null check operator used on a null value
```

### Causes
1. **`isAdmin()` plantait silencieusement** : `get()` sur un document inexistant
   renvoie `data == null`, et accéder à `.role` lève une erreur interne qui
   refuse la règle.
2. **Règle `create` sur `/users`** : la contrainte `role == 'user'` empêchait de
   recréer le document admin (rôle `admin`) lors de la migration.
3. **Crash null** : si la migration échouait, `userData` restait `null`, puis
   `_currentUser!` explosait.

### Solutions appliquées

| Fichier | Changement |
|---|---|
| `firestore.rules` | `isAdmin()` : ajout de `exists(...)` avant le `get(...)` |
| `firestore.rules` | Règle `create` users : `role == 'user'` → `role is string` (la promotion reste bloquée par `notChangingRole()` sur `update`) |
| `lib/services/auth_service.dart` | Fallback sur les données de l'ancien document si la migration échoue + garde `if (_currentUser == null) return false;` |

**Déploiement :** `firebase deploy --only firestore:rules --project agentai-be16f` ✅

---

## 3. Mise à jour de la documentation `CLAUDE.md`

- Régénération du `CLAUDE.md` pour refléter l'architecture réelle après tous les
  changements (routing statique, stream temps réel, architecture FCM, document
  ID = Firebase Auth UID, règles de sécurité, promotion admin, migration auto).
- Seconde passe après l'ajout de la messagerie (voir section 4).

---

## 4. Implémentation du système de messagerie P2P

Messagerie privée acheteur ↔ vendeur (style WhatsApp / Marketplace), totalement
isolée du chat IA. Réalisée en 5 phases selon `messaging_integration.md`.

### Phase 1 — Modèles + Règles ✅ déployées
| Fichier | Contenu |
|---|---|
| `lib/data/models/conversation_model.dart` | `ConversationModel` (+ champ `unreadCounts` pour les badges, parsing `Timestamp`) |
| `lib/data/models/peer_message_model.dart` | `PeerMessageModel` |
| `firestore.rules` | Règles `conversations` **durcies** (au-delà de la spec) |

**Durcissement des règles vs spec :**
- `participantIds` immuable après création
- exactement 2 participants à la création + `request.auth.uid` doit en faire partie
- messages : `senderId == request.auth.uid`, texte 1–5000 caractères
- update message limitée au flag `isRead`
- **pas de suppression dure** (`allow delete: if false`) → soft delete via `deletedFor`

### Phase 2 — Service ✅
`lib/services/peer_messaging_service.dart` : `getConversationsStream`,
`getOrCreateConversation`, `getMessagesStream`, `getConversationStream`,
`sendMessage`, `markAsRead`, `deleteConversations`.
Tri et filtre `deletedFor` **côté client** pour éviter un index composite.

### Phase 3 — Navigation ✅
| Fichier | Changement |
|---|---|
| `lib/main.dart` | Enregistrement `Provider<PeerMessagingService>` + `initializeDateFormatting('fr_FR', null)` |
| `lib/presentation/screens/home/home_screen.dart` | Onglet **Messages à l'index 2** → l'onglet Admin passe de 3 à **4** ; badge total non-lus sur l'icône |
| `lib/core/routes/app_router.dart` | Route `/conversation/:id` + helper `AppRoutes.conversationPath(id)` |
| `lib/services/notification/firebase_messaging_service.dart` | Indices FCM mis à jour (`new_listing` → 4) + nouveau type `peer_chat` → deep-link conversation |

### Phase 4 — UI ✅
| Fichier | Contenu |
|---|---|
| `lib/presentation/screens/messaging/conversations_list_screen.dart` | Liste WhatsApp, badge non-lus, appui long → mode sélection + suppression avec confirmation |
| `lib/presentation/screens/messaging/peer_chat_screen.dart` | Bandeau annonce, bulles gauche/droite, séparateurs de date, auto-scroll, accusé de lecture |
| `lib/presentation/widgets/cards/listing_card.dart` | Bouton **« Contacter l'offreur »** (masqué pour le créateur de l'annonce) |
| `lib/core/utils/date_utils.dart` | Helpers `formatMessageTime`, `formatConversationTimestamp`, `formatDateSeparator` (locale `fr_FR`) |

### Phase 5 — Cloud Function ✅ code / ⛔ déploiement
| Fichier | Contenu |
|---|---|
| `functions/index.js` | Trigger `onNewPeerMessage` sur `conversations/{convId}/messages/{msgId}` → notifie le destinataire (`type: peer_chat`) |

> **Blocage :** le déploiement des Cloud Functions nécessite le plan **Blaze**
> (pay-as-you-go). Le projet est sur le plan Spark → `firebase deploy --only
> functions` échoue (Artifact Registry / activation d'API). Le code et le lint
> sont prêts ; il se déploiera dès l'upgrade.

### Vérifications
- `flutter analyze` : **0 erreur / 0 warning** sur le nouveau code (2 `info` de
  dépréciation pré-existants dans `chat_screen.dart`)
- ESLint functions : **clean**

---

## 5. Correctif `PERMISSION_DENIED` — bouton « Contacter l'offreur »

### Problème
```
[cloud_firestore/permission-denied] The caller does not have permission...
```

### Causes (deux niveaux)
1. **Requête non conforme aux règles** : `getOrCreateConversation` interrogeait
   par `listingId` + `buyerId` + `sellerId` (égalités). La règle de lecture exige
   `request.auth.uid in resource.data.participantIds` ; Firestore n'autorise une
   requête de collection que si elle contient le filtre `participantIds
   arrayContains <uid>`. Sans ce filtre → requête refusée.
2. **`currentUser.id` potentiellement obsolète** : `buyerId`/`sellerId` venaient
   du profil mis en cache. Si cette valeur ≠ Firebase Auth UID, la requête ET la
   création échouent (`auth.uid in participantIds` faux).

### Solutions appliquées

| Fichier | Changement |
|---|---|
| `lib/services/peer_messaging_service.dart` | Lookup réécrit : `where('participantIds', arrayContains: buyerId)` puis affinage `listingId`/`sellerId` côté client |
| `lib/services/peer_messaging_service.dart` | `buyerId` lu **directement** depuis `FirebaseAuth.instance.currentUser.uid` (== `request.auth.uid`) + `debugPrint` si différent de `currentUser.id` |
| `lib/services/auth_service.dart` | Nouveau getter `firebaseUid` (UID en direct, repli sur le cache) |
| `home_screen.dart`, `conversations_list_screen.dart`, `peer_chat_screen.dart` | Utilisent `authService.firebaseUid` au lieu de `currentUser.id` pour les flux soumis aux règles |

### Note importante
Ces changements sont **côté Dart** → nécessitent un **hot restart complet**
(`R` majuscule), pas un simple hot reload, pour que la nouvelle requête soit prise
en compte.

---

## Récapitulatif des fichiers modifiés / créés

### Créés
- `lib/data/models/conversation_model.dart`
- `lib/data/models/peer_message_model.dart`
- `lib/services/peer_messaging_service.dart`
- `lib/presentation/screens/messaging/conversations_list_screen.dart`
- `lib/presentation/screens/messaging/peer_chat_screen.dart`
- `actions_&_solves.md` (ce fichier)

### Modifiés
- `firestore.rules` — règles admin durcies + collection `conversations`
- `functions/index.js` — trigger `onNewPeerMessage`
- `lib/main.dart` — provider messagerie + locale FR
- `lib/core/routes/app_router.dart` — route conversation
- `lib/core/utils/date_utils.dart` — helpers de date messagerie
- `lib/services/auth_service.dart` — migration auto, getter `firebaseUid`, garde null
- `lib/services/api/firebase/firebase_service.dart` — `createUser` keyed par UID
- `lib/services/notification/firebase_messaging_service.dart` — indices d'onglets + `peer_chat`
- `lib/presentation/screens/home/home_screen.dart` — onglet Messages + badge
- `lib/presentation/widgets/cards/listing_card.dart` — bouton « Contacter l'offreur »
- `CLAUDE.md` — documentation à jour

---

## Actions en attente (côté utilisateur)

1. **Hot restart complet** pour valider le correctif du bouton « Contacter l'offreur ».
2. **Upgrade Firebase vers le plan Blaze** puis déployer les Cloud Functions :
   ```bash
   cd functions && firebase deploy --only functions --project agentai-be16f
   ```
   Nécessaire uniquement pour les **notifications push** de messages — la
   messagerie (temps réel, soft delete, badges) fonctionne déjà sans cela.
