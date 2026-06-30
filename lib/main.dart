import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:gabonai/core/theme/app_theme.dart';
import 'package:gabonai/core/routes/app_router.dart';
import 'package:gabonai/services/auth_service.dart';
import 'package:gabonai/services/listing_service.dart';
import 'package:gabonai/services/chat_service.dart';
import 'package:gabonai/services/peer_messaging_service.dart';
import 'package:gabonai/services/api/openai_service.dart';
import 'package:gabonai/services/notification/notification_service.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'firebase_options.dart';

// Doit être une fonction top-level (pas dans une classe) et annotée pour
// que le compilateur Dart ne l'optimise pas hors de l'isolat de fond.
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Firebase est déjà initialisé par le plugin sur Android.
  // On se contente de logger ; l'OS affiche lui-même la notification système.
  debugPrint(
    'FCM [background] — titre: ${message.notification?.title} '
    '| type: ${message.data["type"]}',
  );
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Doit être enregistré avant runApp, après Firebase.initializeApp.
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  // Données de locale FR pour le formatage des dates de la messagerie.
  await initializeDateFormatting('fr_FR', null);

  final notificationService = NotificationService();
  await notificationService.initialize();

  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final AuthService _authService;
  late final ListingService _listingService;
  late final OpenAiService _openAiService;
  late final ChatService _chatService;
  late final PeerMessagingService _peerMessagingService;

  @override
  void initState() {
    super.initState();
    _authService = AuthService();
    _listingService = ListingService();
    _peerMessagingService = PeerMessagingService();
    // read key from dart-define (flutter run --dart-define=OPENAI_API_KEY=key)
    // const openAiKey = String.fromEnvironment('OPENAI_API_KEY', defaultValue: '');
    const openAiKey =
        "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";
    if (openAiKey.isEmpty) {
      debugPrint(
          'OpenAI API key not provided. AI responses will fallback to local rules.');
    }
    _openAiService = OpenAiService();
    _chatService = ChatService(_listingService, _openAiService, _authService);

    _initializeApp();
  }

  Future<void> _initializeApp() async {
    await _authService.initialize();
    if (_authService.currentUser != null) {
      await _listingService.loadListings();
      await _chatService.loadChatSessions();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: _authService),
        ChangeNotifierProvider.value(value: _listingService),
        ChangeNotifierProvider.value(value: _chatService),
        Provider<PeerMessagingService>.value(value: _peerMessagingService),
      ],
      child: Builder(
        builder: (context) {
          final authService = context.read<AuthService>();

          return MaterialApp.router(
            title: 'AI Agent Gabon',
            debugShowCheckedModeBanner: false,
            theme: lightTheme,
            darkTheme: darkTheme,
            themeMode: ThemeMode.system,
            routerConfig: AppRouter.createRouter(authService),
          );
        },
      ),
    );
  }
}
