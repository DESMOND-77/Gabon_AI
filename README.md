<div align="center">

<img src="assets/icons/app_logo.png" alt="Agent IA Gabon Logo" width="140"/>

# 🇬🇦 Agent IA Gabon

### _Le chatbot intelligent qui centralise les opportunités locales au Gabon_

Marketplace modérée + assistant IA contextuel pour les emplois, le logement, les services et plus encore — avec messagerie privée acheteur ↔ vendeur et notifications temps réel.

<br/>

<!-- Tech badges -->
<img src="https://img.shields.io/badge/Flutter-3.6+-02569B?style=for-the-badge&logo=flutter&logoColor=white" alt="Flutter"/>
<img src="https://img.shields.io/badge/Dart-3.6+-0175C2?style=for-the-badge&logo=dart&logoColor=white" alt="Dart"/>
<img src="https://img.shields.io/badge/Firebase-FFCA28?style=for-the-badge&logo=firebase&logoColor=black" alt="Firebase"/>
<img src="https://img.shields.io/badge/Node.js-Cloud_Functions-339933?style=for-the-badge&logo=node.js&logoColor=white" alt="Node.js"/>
<img src="https://img.shields.io/badge/Material_Design_3-757575?style=for-the-badge&logo=materialdesign&logoColor=white" alt="Material Design 3"/>

<br/>

<!-- Repo badges -->
<img src="https://img.shields.io/github/stars/DESMOND-77/Gabon_AI?style=flat-square&color=yellow" alt="Stars"/>
<img src="https://img.shields.io/github/forks/DESMOND-77/Gabon_AI?style=flat-square&color=blue" alt="Forks"/>
<img src="https://img.shields.io/github/issues/DESMOND-77/Gabon_AI?style=flat-square&color=red" alt="Issues"/>
<img src="https://img.shields.io/github/issues-pr/DESMOND-77/Gabon_AI?style=flat-square&color=green" alt="Pull Requests"/>
<img src="https://img.shields.io/github/last-commit/DESMOND-77/Gabon_AI?style=flat-square" alt="Last commit"/>
<img src="https://img.shields.io/github/v/release/DESMOND-77/Gabon_AI?style=flat-square&color=orange" alt="Release"/>
<img src="https://img.shields.io/badge/license-MIT-lightgrey?style=flat-square" alt="License"/>
<img src="https://img.shields.io/badge/PRs-welcome-brightgreen?style=flat-square" alt="PRs Welcome"/>

</div>

---

## 📑 Table des matières

- [🇬🇦 Agent IA Gabon](#-agent-ia-gabon)
    - [_Le chatbot intelligent qui centralise les opportunités locales au Gabon_](#le-chatbot-intelligent-qui-centralise-les-opportunités-locales-au-gabon)
  - [📑 Table des matières](#-table-des-matières)
  - [🎯 À propos](#-à-propos)
  - [✨ Fonctionnalités](#-fonctionnalités)
    - [🗂️ Catégories d'annonces](#️-catégories-dannonces)
  - [📸 Captures d'écran](#-captures-décran)
  - [🛠️ Stack technique](#️-stack-technique)
  - [🏛️ Architecture](#️-architecture)
  - [🚀 Démarrage rapide](#-démarrage-rapide)
    - [Prérequis](#prérequis)
    - [1️⃣ Cloner le dépôt](#1️⃣-cloner-le-dépôt)
    - [2️⃣ Configurer Firebase](#2️⃣-configurer-firebase)
    - [3️⃣ Installer les dépendances](#3️⃣-installer-les-dépendances)
    - [4️⃣ Lancer l'application](#4️⃣-lancer-lapplication)
    - [🧪 Tests \& qualité](#-tests--qualité)
  - [📁 Structure du projet](#-structure-du-projet)
  - [🔒 Sécurité Firestore](#-sécurité-firestore)
  - [☁️ Cloud Functions](#️-cloud-functions)
  - [🗺️ Feuille de route](#️-feuille-de-route)
  - [🤝 Contribuer](#-contribuer)
    - [Conventions](#conventions)
  - [📄 Licence](#-licence)
  - [👤 Auteur \& Remerciements](#-auteur--remerciements)

---

## 🎯 À propos

**Agent IA Gabon** (Gabon AI Agent) est une application Flutter qui combine une **marketplace locale modérée** et un **assistant conversationnel IA**. Les utilisateurs publient et consultent des annonces (emplois, logement, services…), discutent avec un assistant qui connaît le contexte des annonces disponibles, et échangent en privé avec les offreurs — le tout dans le respect de la **souveraineté des données**.

> 💡 L'assistant IA reste fonctionnel **hors ligne / sans clé API** grâce à un système de règles local de repli.

---

## ✨ Fonctionnalités

|     | Fonctionnalité                | Description                                                                               |
| --- | ----------------------------- | ----------------------------------------------------------------------------------------- |
| 🔐  | **Authentification Firebase** | Email/mot de passe + Google Sign-In, avec migration automatique vers le Firebase Auth UID |
| 🤖  | **Assistant IA contextuel**   | Réponses enrichies des annonces réelles (via OpenAI), avec repli local                |
| 📋  | **Marketplace modérée**       | Création, édition et modération d'annonces (panneau admin)                                |
| 💬  | **Messagerie privée P2P**     | Chat acheteur ↔ vendeur style WhatsApp, scoppé à une annonce                              |
| 🔔  | **Notifications push**        | FCM gérées exclusivement par Cloud Functions (nouvelles annonces, statut, messages)       |
| 🔄  | **Temps réel**                | Streams Firestore — l'UI se met à jour automatiquement                                    |
| 🎨  | **Thèmes clair / sombre**     | Support complet Material Design 3                                                         |
| 📴  | **Mode hors ligne**           | Cache local (SharedPreferences) + persistance native Firestore                            |

### 🗂️ Catégories d'annonces

`💼 Emplois` · `🎓 Stages` · `🏠 Logement` · `🛠️ Services` · `🛒 Ventes`

---

## 📸 Captures d'écran

<div align="center">
<table>
  <tr>
    <td align="center"><b>Chat IA</b></td>
    <td align="center"><b>Annonces</b></td>
    <td align="center"><b>Messagerie</b></td>
      <td align="center">
<b>Profile</b></td>
    </tr>
  <tr>
    <td><img src="assets/screenshots/chat.png" width="200" alt="Chat IA"/></td>
    <td><img src="assets/screenshots/feed.png" width="200" alt="Annonces"/></td>
    <td><img src="assets/screenshots/messaging.png" width="200" alt="Messagerie"/></td>
<td><img src="assets/screenshots/profile.png" width="200" alt="profile"/></td>
  </tr>
</table>
</div>

---

## 🛠️ Stack technique

<div align="center">

| Couche              | Technologies                                                                                                                                                       |
| ------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| **Framework**       | ![Flutter](https://img.shields.io/badge/-Flutter-02569B?logo=flutter&logoColor=white) ![Dart](https://img.shields.io/badge/-Dart-0175C2?logo=dart&logoColor=white) |
| **State / Routing** | `provider` · `go_router`                                                                                                                                           |
| **Backend**         | ![Firebase](https://img.shields.io/badge/-Firebase-FFCA28?logo=firebase&logoColor=black) Auth · Firestore · Cloud Messaging                                        |
| **Serverless**      | ![Node.js](https://img.shields.io/badge/-Node.js-339933?logo=node.js&logoColor=white) Cloud Functions                                                              |
| **IA**              | OpenAI API via Cloud Functions (`http`) + repli local                                                                                                                              |
| **Notifications**   | `firebase_messaging` · `flutter_local_notifications`                                                                                                               |
| **UI**              | Material Design 3 · `google_fonts`                                                                                                                                 |
| **Stockage local**  | `shared_preferences`                                                                                                                                               |

</div>

---

## 🏛️ Architecture

```diagram
┌─────────────────────────────────────────────────────────────┐
│                      Flutter (Provider)                       │
│                                                               │
│  AuthService   ListingService   ChatService   PeerMessaging   │
│      │              │                │               │        │
└──────┼──────────────┼────────────────┼───────────────┼────────┘
       │              │                │               │
       ▼              ▼                ▼               ▼
┌─────────────────────────────────────────────────────────────┐
│                      Firebase / Cloud                         │
│   Auth   │   Firestore (streams)   │   Cloud Messaging        │
│          │                         │         ▲                │
│          └────────► Cloud Functions ────────►┘ (push only)    │
└─────────────────────────────────────────────────────────────┘
```

- **Source de vérité : Firestore.** `SharedPreferences` = cache hors ligne.
- **Notifications push : 100 % Cloud Functions** — le client n'envoie jamais de notification à un autre appareil.
- **Document `users` keyé par le Firebase Auth UID** — indispensable au fonctionnement des règles de sécurité.

> 📖 Architecture détaillée dans [`CLAUDE.md`](CLAUDE.md).

---

## 🚀 Démarrage rapide

### Prérequis

- [Flutter SDK](https://docs.flutter.dev/get-started/install) **3.6+** (Dart 3.6+)
- Un compte [Firebase](https://console.firebase.google.com/)
- Une clé API OpenAI à configurer côté serveur Firebase (jamais dans Flutter)

### 1️⃣ Cloner le dépôt

```bash
git clone https://github.com/DESMOND-77/Gabon_AI.git
cd Gabon_AI
```

### 2️⃣ Configurer Firebase

1. Créez un projet sur la [Firebase Console](https://console.firebase.google.com/).
2. Activez **Authentication** (Email/Password + Google).
3. Activez **Firestore Database**.
4. Placez `google-services.json` dans `android/app/` (et `GoogleService-Info.plist` dans `ios/Runner/` pour iOS).
5. Déployez les règles : `firebase deploy --only firestore:rules --project <project-id>`.

### Configurer la clé OpenAI côté serveur

La clé ne doit jamais être ajoutée au code Flutter ni au dépôt Git. Configurez-la dans les secrets Firebase :

```bash
firebase functions:secrets:set OPENAI_API_KEY
```

Saisissez la clé lorsque Firebase le demande, puis déployez les fonctions après vérification :

```bash
firebase deploy --only functions --project <project-id>
```

La fonction `generateAiResponse` vérifie le jeton Firebase Auth avant d'appeler OpenAI. Le modèle configuré par défaut est `gpt-4o-mini`.

### 3️⃣ Installer les dépendances

```bash
flutter pub get
```

### 4️⃣ Lancer l'application

```bash
# Développement
flutter run

# Avec injection de la clé IA (recommandé plutôt que le hardcoding)
flutter run --dart-define=OPENAI_API_KEY=your_key_here

# Builds
flutter build apk      # Android
flutter build ios      # iOS
```

### 🧪 Tests & qualité

```bash
flutter test                 # Tous les tests
flutter test test/widget_test.dart   # Un seul fichier
flutter analyze              # Analyse statique
```

---

## 📁 Structure du projet

```tree
lib/
├── core/                       # Configuration centrale
│   ├── constants/              # Constantes de l'application
│   ├── routes/                 # GoRouter (app_router.dart)
│   ├── theme/                  # Thèmes & styles
│   └── utils/                  # Utilitaires (dates, etc.)
├── data/
│   └── models/                 # User, Listing, Conversation, PeerMessage…
├── presentation/
│   ├── screens/                # Auth, Home, Admin, Messaging, Splash
│   └── widgets/                # Composants réutilisables (Cards, Sheets)
└── services/                   # Logique métier
    ├── api/                    # OpenRouter, Firebase
    ├── notification/           # FCM + notifications locales
    ├── auth_service.dart
    ├── chat_service.dart
    ├── listing_service.dart
    └── peer_messaging_service.dart
functions/                      # Cloud Functions (Node.js)
firestore.rules                 # Règles de sécurité Firestore
```

---

## 🔒 Sécurité Firestore

Les règles (`firestore.rules`) sont entièrement verrouillées :

- `isAdmin()` lit le rôle via `get(/users/$(request.auth.uid))` — fonctionne car **l'ID du document = Firebase Auth UID**.
- **Annonces** : création en `status='pending'` uniquement ; seul un admin peut changer le `status`.
- **Utilisateurs** : le champ `role` est immuable côté client (promotion admin via console/Admin SDK uniquement).
- **Conversations** : lecture/écriture réservées aux participants ; `participantIds` immuable ; **pas de suppression dure** (soft delete via `deletedFor`) ; messages limités à 1–5000 caractères avec `senderId == auth.uid`.

```bash
firebase deploy --only firestore:rules --project <project-id>
```

---

## ☁️ Cloud Functions

| Fonction                  | Déclencheur                                 | Rôle                                             |
| ------------------------- | ------------------------------------------- | ------------------------------------------------ |
| `onNewListing`            | création `category/{id}`                    | Notifie les admins                               |
| `onListingStatusUpdate`   | update `category/{id}`                      | Notifie le créateur (+ `all_users` si approuvée) |
| `onNewPeerMessage`        | création `conversations/{id}/messages/{id}` | Notifie le destinataire (`type: peer_chat`)      |
| `cleanupOldNotifications` | planifiée (quotidienne)                     | Purge les notifications > 30 jours               |

```bash
cd functions && npm install
firebase deploy --only functions --project <project-id>
```

> ⚠️ Le déploiement des Cloud Functions nécessite le plan **Blaze** (pay-as-you-go). Les règles Firestore se déploient sur le plan Spark gratuit.

---

## 🗺️ Feuille de route

- [x] Authentification & migration Firebase Auth UID
- [x] Marketplace + modération admin
- [x] Assistant IA contextuel
- [x] Messagerie privée P2P (temps réel, soft delete, badges non-lus)
- [x] Notifications push via Cloud Functions
- [ ] Images dans les annonces (Firebase Storage)
- [ ] Recherche & filtres avancés
- [ ] Internationalisation (FR / EN)
- [ ] Tests d'intégration end-to-end

---

## 🤝 Contribuer

Les contributions sont **les bienvenues** ! 🎉

1. **Forkez** le projet
2. Créez votre branche : `git checkout -b feature/ma-fonctionnalite`
3. **Committez** : `git commit -m "feat: ajoute ma fonctionnalité"`
4. **Poussez** : `git push origin feature/ma-fonctionnalite`
5. Ouvrez une **Pull Request**

### Conventions

- Messages de commit au format [Conventional Commits](https://www.conventionalcommits.org/) (`feat:`, `fix:`, `refactor:`…).
- Lancez `flutter analyze` avant de soumettre (0 erreur / 0 warning).
- Les chaînes destinées à l'utilisateur sont en **français**.

---

## 📄 Licence

Ce projet est distribué sous licence **MIT**. Voir le fichier [`LICENSE`](LICENSE) pour plus de détails.

---

## 👤 Auteur & Remerciements
<!--
#- **Auteur principak** — [@DESMOND-77](https://github.com/DESMOND-77)-->
- Construit avec [Flutter](https://flutter.dev/) & [Firebase](https://firebase.google.com/)
- Modèles IA via [OpenAI](https://platform.openai.com/)

<div align="center">

---

Développé avec ❤️ pour le **Gabon** 🇬🇦

⭐ _Si ce projet vous est utile, pensez à lui laisser une étoile !_

</div>
