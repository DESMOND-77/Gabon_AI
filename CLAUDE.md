# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Commands

```bash
# Install dependencies
flutter pub get

# Run the app (development)
flutter run

# Run on a specific device
flutter run -d <device-id>

# Run with AI API key injection (preferred over hardcoding)
flutter run --dart-define=OPENAI_API_KEY=your_key_here

# Build APK
flutter build apk

# Build iOS
flutter build ios

# Run tests
flutter test

# Run a single test file
flutter test test/widget_test.dart

# Analyze code
flutter analyze

# Deploy Firestore rules
firebase deploy --only firestore:rules --project <project-id>

# Deploy Cloud Functions (must install deps first)
cd functions && npm install && firebase deploy --only functions

# Lint Cloud Functions
cd functions && npm run lint
```

## Architecture

This is a Flutter app (Gabon AI Agent) — a marketplace + AI chatbot for local opportunities in Gabon. Users browse/post listings (jobs, housing, services, etc.) and chat with an AI assistant that has context of those listings.

### State management & routing

- **Provider** for state management. Services wired in `main.dart`: `AuthService`, `ListingService`, `ChatService` (as `ChangeNotifierProvider`), and `PeerMessagingService` (as a plain `Provider` — it is stream-based and does not call `notifyListeners`).
- **GoRouter** for navigation. Routes are defined in `lib/core/routes/app_router.dart`. The router exposes a `static late GoRouter router` field (set by `createRouter()`) used by `FirebaseMessagingService` to navigate on notification tap. `HomeScreen` receives an `initialTab` int via GoRouter's `extra` parameter to open a specific tab. The `/conversation/:id` route deep-links into `PeerChatScreen` (used by both the conversations list and `peer_chat` push notifications) — build its path with `AppRoutes.conversationPath(id)`.
- **`HomeScreen` tab indices** (an `IndexedStack`; admin sees two extra tabs). The **Messages tab is index 2**:
  - Regular user: `0` Chat IA · `1` Annonces · `2` Messages · `3` Publier · `4` Profil
  - Admin: `0` Chat IA · `1` Annonces · `2` Messages · `3` Publier · `4` Admin · `5` Profil
  - The admin panel and conversations list have no standalone GoRoute — they live inside the `IndexedStack`. When changing tab order, update **both** `home_screen.dart` and the `extra:` indices in `FirebaseMessagingService._handleNotificationTap`.

### Service layer (`lib/services/`)

- **`AuthService`** — wraps Firebase Auth + Firestore user sync. Caches the current user in `SharedPreferences`. On login, runs an **automatic migration**: if the user's Firestore document was created with an auto-generated ID (legacy), it is re-created using the Firebase Auth UID as the document ID. This is required for Firestore security rules to work (see below).
- **`ListingService`** — subscribes to a **real-time Firestore stream** (`getCategoryStream()`) so the UI updates automatically when listings are approved/rejected. Falls back to `SharedPreferences` cache on startup before the stream emits. Manages the `StreamSubscription` lifecycle via `dispose()`.
- **`ChatService`** — manages AI chat sessions. Each session is persisted in Firestore (`chats` collection) and locally. On every message, builds a full prompt with all listing data injected as context, then calls `OpenAiService`.
- **`OpenAiService`** — thin HTTP client targeting the **OpenRouter** API (`https://openrouter.ai/api/v1/chat/completions`). The model list is in `openai_service.dart`; the last entry in `openR0uterModels` is the active model. Throws `QuotaExceededException` on 429 responses; `ChatService` catches this and surfaces a user-friendly message.
- **`NotificationService`** — singleton facade over `LocalNotificationService` (flutter_local_notifications) and `FirebaseMessagingService` (FCM). Topic subscriptions: **admins subscribe to `admin` only**; **regular users subscribe to `all_users` only**. Admins must not be in `all_users` or they receive notifications for their own approval actions.
- **`PeerMessagingService`** — private buyer↔seller messaging, **fully isolated** from the AI `ChatService`/`chats` collection. Pure stream-based Firestore access (no manual `SharedPreferences` cache — relies on cloud_firestore's built-in offline persistence). Key methods: `getConversationsStream`, `getOrCreateConversation`, `getMessagesStream`, `sendMessage`, `markAsRead`, `deleteConversations`. The conversations stream filters `deletedFor` and sorts **client-side** to avoid needing a composite index (array-contains + orderBy).

### Peer-to-peer messaging (`conversations` collection)

A WhatsApp/Marketplace-style private chat between a listing's creator (seller) and an interested user (buyer), scoped to a listing. Entry point: the **"Contacter l'offreur"** button inside the listing detail bottom sheet (`listing_card.dart`), hidden when the viewer is the listing creator. UI lives in `lib/presentation/screens/messaging/` (`ConversationsListScreen`, `PeerChatScreen`).

- A conversation is unique per **[listingId + buyerId + sellerId]** triplet; `getOrCreateConversation` reuses an existing one and "reactivates" it (removes the user from `deletedFor`).
- **Soft delete only**: deleting a conversation adds the user's UID to `deletedFor` (it stays visible for the other participant); there is no hard delete (rules forbid it).
- **Unread counts** are tracked in an `unreadCounts` map field `{userId: count}` on the conversation doc — incremented for the recipient on send, reset to 0 via `markAsRead` when the recipient opens the chat. This drives the per-tile badge and the Messages tab badge.
- Chat date formatting helpers (`formatMessageTime`, `formatConversationTimestamp`, `formatDateSeparator`) live in `lib/core/utils/date_utils.dart` and use the `fr_FR` locale — `main.dart` calls `initializeDateFormatting('fr_FR', null)` at startup so these don't throw.

### FCM notification architecture

Push notifications are handled **exclusively by Cloud Functions** — the Flutter client never sends notifications to other devices.

| Event | Who notifies | Recipients |
|---|---|---|
| New listing created | `onNewListing` Cloud Function | Admin FCM tokens directly |
| Listing approved | `onListingStatusUpdate` Cloud Function | Creator token + `all_users` topic |
| Listing rejected | `onListingStatusUpdate` Cloud Function | Creator token only |
| New peer message | `onNewPeerMessage` Cloud Function | Recipient token (other participant), `type: peer_chat` |

The Flutter client handles **incoming** FCM messages:
- **Foreground**: `FirebaseMessaging.onMessage` → shows a local notification via `flutter_local_notifications`.
- **Background tap**: `FirebaseMessaging.onMessageOpenedApp` → navigates to the right tab via `AppRouter.router`.
- **Cold start tap**: `FirebaseMessaging.getInitialMessage()` → same navigation with a 500ms delay for router init.
- **Background processing**: top-level `_firebaseMessagingBackgroundHandler` registered in `main.dart` before `runApp`.

### Firebase Cloud Functions (`functions/index.js`)

Node.js v1 functions (ESLint configured for ES2020):
- `onNewListing` — Firestore trigger on `category/{listingId}` create → notifies all admin FCM tokens.
- `onListingStatusUpdate` — Firestore trigger on `category/{listingId}` update → notifies listing creator on approve/reject; sends to `all_users` topic on approve.
- `onNewPeerMessage` — Firestore trigger on `conversations/{convId}/messages/{msgId}` create → notifies the other participant. Sender name is read from the conversation snapshot (`buyerName`/`sellerName`); recipient token from `users/{uid}`.
- `sendNotification`, `subscribeToTopic`, `unsubscribeFromTopic` — callable HTTPS functions.
- `cleanupOldNotifications` — scheduled daily to purge notifications older than 30 days.

> **Deploying functions requires the Blaze (pay-as-you-go) plan.** The project is currently on Spark, so `firebase deploy --only functions` fails with an Artifact Registry / API-enablement error until upgraded. Firestore rules deploy fine on Spark.

### Firestore data model

| Collection | Purpose |
|---|---|
| `users` | User profiles; document ID = **Firebase Auth UID** (critical); `role` field is `"user"` or `"admin"`; `fcmToken` for push |
| `category` | All listings regardless of category; `status` is `"pending"`, `"approved"`, or `"rejected"` |
| `chats` | AI chat sessions with embedded `messages` array; scoped to `userId` |
| `notifications` | Per-user notification history |
| `conversations` | P2P buyer↔seller chats (one per listing+buyer+seller triplet); messages in a `messages` subcollection. **Separate from `chats`.** |

### Firestore security rules

`firestore.rules` is fully locked down:
- `isAdmin()` uses `get(/users/$(request.auth.uid))` — works only because document ID = Firebase Auth UID.
- `category`: clients can create with `status='pending'` only; creators can edit content but not `status`; only admins can change `status`.
- `notifications`: client creation restricted to admins; Cloud Functions (Admin SDK) bypass rules.
- `users`: `role` field is immutable from the client; only Firebase Admin SDK / Firestore console can promote a user to admin.
- `conversations`: read/update only by a participant; `participantIds` is immutable after creation; **no hard delete** (`allow delete: if false` — deletion is the soft-delete `deletedFor` pattern). Messages require `senderId == request.auth.uid` and a 1–5000 char `text`; message updates are limited to the `isRead` flag.

### Persistence pattern

**Firestore is the source of truth; SharedPreferences is the offline cache.** `ListingService` uses a live stream. `AuthService` and `ChatService` use one-shot reads with cache fallback.

### AI prompt construction

`ChatService._generateAIResponse()` builds the full prompt each turn: injects up to 10 listings per category as "contextual memory" so the LLM answers questions about available opportunities without hallucinating.

## Important notes

- **API keys are currently hardcoded** in `lib/main.dart` (OpenAI key) and `lib/services/api/openai_service.dart` (OpenRouter key). Use `--dart-define=OPENAI_API_KEY=...` at run time and read via `String.fromEnvironment(...)`.
- The `functions/agentai-be16f-firebase-adminsdk-fbsvc-59d4ad657c.json` service account file is checked into the repo. Never copy or commit this file to other locations.
- **Promoting a user to admin** requires manually setting `role: "admin"` in their Firestore document via the Firebase console (or Admin SDK). The client cannot change the `role` field.
- **Existing users created before the Firebase Auth UID migration** are migrated automatically on their next login — no manual intervention needed for regular users. Admins must log out and back in once to get their document re-keyed.
- All user-facing strings (error messages, AI prompts) are in French.
