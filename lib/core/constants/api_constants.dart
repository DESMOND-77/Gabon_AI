// API Constants
// Configuration for backend services (Firebase/AppWrite)

class ApiConstants {
  // Firebase Configuration (replace with your own)
  static const String firebaseApiKey = 'YOUR_FIREBASE_API_KEY';
  static const String firebaseProjectId = 'YOUR_FIREBASE_PROJECT_ID';
  static const String firebaseAuthDomain = 'YOUR_FIREBASE_AUTH_DOMAIN';
  static const String firebaseDatabaseUrl = 'YOUR_FIREBASE_DATABASE_URL';
  static const String firebaseStorageBucket = 'YOUR_FIREBASE_STORAGE_BUCKET';
  static const String firebaseMessagingSenderId = 'YOUR_FIREBASE_SENDER_ID';
  static const String firebaseAppId = 'YOUR_FIREBASE_APP_ID';

  // AppWrite Configuration (replace with your own)
  static const String appwriteEndpoint = 'https://cloud.appwrite.io/v1';
  static const String appwriteProjectId = 'YOUR_APPWRITE_PROJECT_ID';
  static const String appwriteDatabaseId = 'YOUR_APPWRITE_DATABASE_ID';

  // API Endpoints
  static const String usersEndpoint = '/users';
  static const String listingsEndpoint = '/listings';
  static const String messagesEndpoint = '/messages';
  static const String authEndpoint = '/auth';

  // Storage buckets
  static const String imagesBucket = 'images';
  static const String documentsBucket = 'documents';

  // Timeouts
  static const Duration connectionTimeout = Duration(seconds: 30);
  static const Duration receiveTimeout = Duration(seconds: 30);
}

// Backend Type Selection
enum BackendType {
  firebase,
  appwrite,
  local, // For development/testing
}

// Configure which backend to use
BackendType currentBackend = BackendType.local;

