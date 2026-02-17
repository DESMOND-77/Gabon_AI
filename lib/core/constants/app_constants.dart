// App Constants
// General application-wide constants

class AppConstants {
  // App Info
  // static const String appVersion = '1.0.0';
  static const String appName = 'AGENT IA GABON';
  static const String appDescription =
      'Votre assistant intelligent pour les opportunités au Gabon';

  // Route Names
  static const String loginRoute = '/login';
  static const String registerRoute = '/register';
  static const String homeRoute = '/home';
  static const String feedRoute = '/feed';
  static const String chatRoute = '/chat';
  static const String createListingRoute = '/create-listing';
  static const String profileRoute = '/profile';
  static const String adminRoute = '/admin';

  // Storage Keys
  static const String currentUserKey = 'current_user';
  static const String usersKey = 'users';
  static const String listingsKey = 'listings';
  static const String chatMessagesKey = 'chat_messages';
  static const String themeKey = 'theme_mode';

  // Cache Keys for Firebase integration
  static const String cachedCategories = 'cached_categories';
  static const String cachedChats = 'cached_chats';
  static const String cachedUser = 'cached_user';

  // Pagination
  static const int defaultPageSize = 20;
  static const int maxPageSize = 100;

  // Validation
  static const int minPasswordLength = 6;
  static const int maxTitleLength = 100;
  static const int maxDescriptionLength = 2000;
  static const int maxLocationLength = 100;

  // Cache Duration
  static const Duration cacheDuration = Duration(hours: 1);

  // Animation Durations
  static const Duration shortAnimation = Duration(milliseconds: 200);
  static const Duration mediumAnimation = Duration(milliseconds: 350);
  static const Duration longAnimation = Duration(milliseconds: 500);
}
