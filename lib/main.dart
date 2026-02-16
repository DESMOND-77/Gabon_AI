import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:gabonai/core/theme/app_theme.dart';
import 'package:gabonai/core/routes/app_router.dart';
import 'package:gabonai/services/auth_service.dart';
import 'package:gabonai/services/listing_service.dart';
import 'package:gabonai/services/chat_service.dart';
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
  late final ChatService _chatService;

  @override
  void initState() {
    super.initState();
    _authService = AuthService();
    _listingService = ListingService();
    _chatService = ChatService(_listingService);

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
