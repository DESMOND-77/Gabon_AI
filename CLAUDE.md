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

# Deploy Cloud Functions
cd functions && npm install && firebase deploy --only functions
```

## Architecture

This is a Flutter app (Gabon AI Agent) — a marketplace + AI chatbot for local opportunities in Gabon. The app lets users browse/post listings (jobs, housing, services, etc.) and chat with an AI assistant that has context of those listings.

### State management & routing

- **Provider** for state management. Three top-level `ChangeNotifier` services are wired in `main.dart`: `AuthService`, `ListingService`, `ChatService`.
- **GoRouter** for navigation. Routes are defined in `lib/core/routes/app_router.dart`. The router redirects unauthenticated users to `/login` and authenticated users away from auth screens. The admin screen (`lib/presentation/screens/admin/admin_screen.dart`) is not yet registered in the router.

### Service layer (`lib/services/`)

- **`AuthService`** — wraps Firebase Auth + Firestore user sync. Caches the current user in `SharedPreferences`. Manages FCM token registration on login.
- **`ListingService`** — fetches listings from Firestore (`category` collection), caches to `SharedPreferences`. Exposes filtered views: `approvedListings`, `pendingListings`, `getUserListings(id)`.
- **`ChatService`** — manages AI chat sessions. Each session is persisted in Firestore (`chats` collection) and locally. On every message, builds a full prompt with all listing data injected as context, then calls `OpenAiService`.
- **`OpenAiService`** — thin HTTP client targeting the **OpenRouter** API (`https://openrouter.ai/api/v1/chat/completions`). The model list is in `openAiService.dart`; the last entry in `openR0uterModels` is the active model. Throws `QuotaExceededException` on 429 responses; `ChatService` catches this and surfaces a user-friendly message.
- **`NotificationService`** — singleton facade over `LocalNotificationService` (flutter_local_notifications) and `FirebaseMessagingService` (FCM). Handles topic subscriptions: all users subscribe to `all_users`; admins also subscribe to `admin`.

### Firebase Cloud Functions (`functions/index.js`)

Node.js v1 functions:
- `onNewListing` — Firestore trigger on `category/{listingId}` create → notifies all admin FCM tokens.
- `onListingStatusUpdate` — Firestore trigger on `category/{listingId}` update → notifies listing creator on approve/reject; sends to `all_users` topic on approve.
- `sendNotification`, `subscribeToTopic`, `unsubscribeFromTopic` — callable HTTPS functions for the app.
- `cleanupOldNotifications` — scheduled daily to purge notifications older than 30 days.

### Firestore data model

| Collection | Purpose |
|---|---|
| `users` | User profiles; `role` field is `"user"` or `"admin"`; `fcmToken` for push |
| `category` | All listings regardless of category; `status` is `"pending"`, `"approved"`, or `"rejected"` |
| `chats` | Chat sessions with embedded `messages` array; scoped to `userId` |
| `notifications` | Per-user notification history |

### Dual persistence pattern

Every service follows the same pattern: **Firestore is the source of truth; SharedPreferences is the offline cache**. On load, the service tries Firestore first and falls back to the cache on error. On write, it persists locally and syncs to Firestore.

### AI prompt construction

`ChatService._generateAIResponse()` builds the full prompt each time: it injects up to 10 listings per category as "contextual memory" so the LLM can answer questions about available opportunities without hallucinating.

## Important notes

- **API keys are currently hardcoded** in `lib/main.dart` (OpenAI key) and `lib/services/api/openai_service.dart` (OpenRouter key). Use `--dart-define=OPENAI_API_KEY=...` at run time and read it via `String.fromEnvironment(...)` to avoid committing keys.
- The `functions/agentai-be16f-firebase-adminsdk-fbsvc-59d4ad657c.json` service account file is checked into the repo. Never copy or commit this file to other locations.
- The admin screen exists at `lib/presentation/screens/admin/admin_screen.dart` but has no route in GoRouter yet.
- All user-facing strings (error messages, AI prompts) are in French.
