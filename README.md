# gabonai

Gabon AI Agent is a secure and intelligent chatbot designed to centralize
local opportunities in Gabon, offering personalized interactions and a
moderated platform for jobs, housing, services, and more while ensuring data
sovereignty.

## Features

- Firebase authentication and Firestore for user, chat and category data.
- Local caching of chat sessions and listings.
- AI-powered assistant with OpenAI integration and rule-based fallback.
- Theming, routing, and provider-based state management.

## OpenAI integration

The chat assistant can leverage OpenAI's API to provide smarter,
context-aware responses. The code includes a lightweight `OpenAiService`
that makes HTTP calls to the completion endpoint. Responses fall back to the
built-in rule-based logic if no API key is provided or if the request fails.

### Setup

1. Add your OpenAI API key when launching the app:
   ```sh
   flutter run --dart-define=OPENAI_API_KEY=your_key_here
   ```
   For release builds, use the same `--dart-define` flag or store the key in
   secure storage and pass it to `OpenAiService` in `main.dart`.

2. Install dependencies:
   ```sh
   flutter pub get
   ```
   This project uses the `http` package for network requests.

3. Customize prompt generation in `ChatService` if you want the assistant to
   consider additional memory (listings, user profile, etc.).

## Development

- Run on emulator or device: `flutter run`
- Build APK: `flutter build apk`

## Notes

- The assistant keeps working with simple rules when offline or when the
  OpenAI key is missing.
- Firestore security rules are defined in `firestore.rules` and deployed via
  `firebase deploy --only firestore:rules --project <id>`.

Enjoy building your GabonAI experience!
