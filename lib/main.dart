import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:gabonai/core/theme/app_theme.dart';
import 'package:gabonai/core/routes/app_router.dart';
import 'package:gabonai/services/auth_service.dart';
import 'package:gabonai/services/listing_service.dart';
import 'package:gabonai/services/chat_service.dart';
import 'package:gabonai/services/api/openai_service.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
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

  @override
  void initState() {
    super.initState();
    _authService = AuthService();
    _listingService = ListingService();
// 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
    // read key from dart-define (flutter run --dart-define=OPENAI_API_KEY=key)
    // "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";
    const openAiKey =
        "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";
    // const openAiKey = String.fromEnvironment('OPENAI_API_KEY', defaultValue: '');
    if (openAiKey.isEmpty) {
      // you might want to throw or log in production
      debugPrint(
          '⚠️ OpenAI API key not provided. AI responses will fallback to local rules.');
    }
    _openAiService = OpenAiService(apiKey: openAiKey);
    _chatService = ChatService(_listingService, _openAiService);

    _initializeApp();
  }

  Future<void> _initializeApp() async {
    await _authService.initialize();
    await _listingService.loadListings();
    await _chatService.loadMessages();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: _authService),
        ChangeNotifierProvider.value(value: _listingService),
        ChangeNotifierProvider.value(value: _chatService),
      ],
      child: Builder(
        builder: (context) {
          final authService = context.watch<AuthService>();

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
