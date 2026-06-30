# Agent IA Gabon

<p align="center">
  <img src="assets/icons/app_logo.png" alt="Agent IA Gabon Logo" width="150"/>
</p>

Agent IA Gabon (Gabon AI Agent) est un chatbot intelligent et sécurisé conçu pour centraliser
les opportunités locales au Gabon, offrant des interactions personnalisées et une plateforme
modérée pour les emplois, le logement, les services, et plus encore tout en garantissant la
souveraineté des données.

## Fonctionnalités

- 🔐 **Authentification Firebase** - Connexion sécurisée avec email/mot de passe et Google Sign-In
- 📊 **Base de données Firestore** - Stockage cloud pour utilisateurs, chats et catégories
- 🤖 **Assistant IA intelligent** - Intégration OpenAI avec fallback vers un système de règles local
- 📋 **Gestion des annonces** - Création, modification et modération d'annonces
- 💬 **Chat en temps réel** - Discussions avec l'assistant IA et sauvegarde des sessions
- 🎨 **Thèmes clair/sombre** - Support complet des deux modes
- ♿ **Mise en cache locale** - Fonctionnement hors ligne avec SharedPreferences
- 🏠 **Catégories d'annonces**:
  - 💼 Emplois (Jobs)
  - 🎓 Stages (Internships)
  - 🏠 Logement (Housing)
  - 🛠️ Services
  - 🛒 Ventes (Sales)

## Structure du projet

```
lib/
├── core/                    # Configuration centrale
│   ├── constants/           # Constantes de l'application
│   ├── routes/             # Configuration des routes (GoRouter)
│   ├── theme/              # Thèmes et styles
│   └── utils/              # Utilitaires
├── data/                    # Modèles de données
│   └── models/             # Modèles (User, Listing, ChatMessage)
├── presentation/           # Interface utilisateur
│   ├── screens/            # Écrans (Auth, Home, Admin, Splash)
│   └── widgets/            # Composants réutilisables (Cards, Sheets)
└── services/               # Services métier
    ├── api/                # API externes (OpenAI, Firebase)
    ├── auth_service.dart   # Service d'authentification
    ├── chat_service.dart   # Service de chat IA
    └── listing_service.dart # Service de gestion des annonces
```

## Stack technique

- **Framework**: Flutter 3.6+
- **State Management**: Provider
- **Routing**: GoRouter
- **Backend**: Firebase (Auth, Firestore)
- **AI**: OpenAI API (dart_openai)
- **Storage**: SharedPreferences (cache local)
- **UI**: Google Fonts, Material Design

## Configuration

### Prérequis

- Flutter SDK 3.6+
- Compte Firebase
- Clé API OpenAI (optionnelle)

### 1. Configuration Firebase

1. Créez un projet sur [Firebase Console](https://console.firebase.google.com/)
2. Activez **Authentication** (Email/Password + Google)
3. Activez **Firestore Database**
4. Téléchargez `google-services.json` et placez-le dans `android/app/`
5. Configurez les règles Firestore (voir `firestore.rules`)

### 2. Installation des dépendances

```bash
flutter pub get
```

### 3. Configuration OpenAI (Optionnel)

L'assistant IA fonctionne avec un système de règles intégré si aucune clé API n'est fournie.

Pour activer OpenAI, définissez la clé lors du lancement:

```bash
# Development
flutter run --dart-define=OPENAI_API_KEY=your_key_here

# Release
flutter build apk --dart-define=OPENAI_API_KEY=your_key_here
```

**Note**: La clé peut aussi être définie directement dans `main.dart` pour le développement.

### 4. Lancer l'application

```bash
# Mode développement
flutter run

# Build APK
flutter build apk

# Build iOS
flutter build ios
```

## Intégration OpenAI

Le chat assistant utilise l'API OpenAI pour fournir des réponses plus intelligentes et contextuelles. 
Le code inclut un `OpenAiService` qui fait des appels HTTP vers l'endpoint de completion.

### Fonctionnement

1. Si une clé API OpenAI est fournie → Utilisation de l'API OpenAI
2. Si aucune clé ou erreur → Fallback vers le système de règles local

### Personnalisation

Vous pouvez personnaliser le comportement de l'assistant dans `ChatService` en modifiant:
- Le prompt système
- La mémoire (listings, profil utilisateur, etc.)
- Les paramètres de température et de tokens

## Règles de sécurité Firestore

Les règles de sécurité sont définies dans `firestore.rules`. Pour les déployer:

```bash
firebase deploy --only firestore:rules --project <project-id>
```

## Modération

L'application inclut un panneau d'administration pour:
- Approuver/Rejeter les annonces en attente
- Gérer les utilisateurs
- Surveiller le contenu

Accès: Route `/admin` (réservé aux administrateurs)

## Entwicklung (English)

- Run on emulator/device: `flutter run`
- Build APK: `flutter build apk`

## Notes

- L'assistant continue de fonctionner avec des règles simples hors ligne ou quand la clé OpenAI est manquante
- Les données sont mises en cache localement pour une meilleure expérience utilisateur
- Le projet respecte les principes de souveraineté des données

---

Développé avec ❤️ pour le Gabon

Profitez de la construction de votre expérience Agent IA Gabon!
