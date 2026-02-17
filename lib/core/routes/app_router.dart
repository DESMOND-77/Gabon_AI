import 'package:go_router/go_router.dart';
import 'package:gabonai/presentation/screens/auth/login_screen.dart';
import 'package:gabonai/presentation/screens/auth/register_screen.dart';
import 'package:gabonai/presentation/screens/home/home_screen.dart';
import 'package:gabonai/presentation/screens/splash/splash_screen.dart';
import 'package:gabonai/services/auth_service.dart';

class AppRouter {
  static GoRouter createRouter(AuthService authService) {
    return GoRouter(
      initialLocation: AppRoutes.splash,
      redirect: (context, state) {
        final isLoggedIn = authService.isLoggedIn;
        final isOnSplash = state.matchedLocation == AppRoutes.splash;
        final isGoingToAuth = state.matchedLocation == AppRoutes.login || 
                              state.matchedLocation == AppRoutes.register;

        // If on splash screen, don't redirect - let splash handle navigation
        if (isOnSplash) {
          return null;
        }

        if (!isLoggedIn && !isGoingToAuth) {
          return AppRoutes.login;
        }

        if (isLoggedIn && isGoingToAuth) {
          return AppRoutes.home;
        }

        return null;
      },
      routes: [
        GoRoute(
          path: AppRoutes.splash,
          name: 'splash',
          pageBuilder: (context, state) => const NoTransitionPage(
            child: SplashScreen(),
          ),
        ),
        GoRoute(
          path: AppRoutes.login,
          name: 'login',
          pageBuilder: (context, state) => const NoTransitionPage(
            child: LoginScreen(),
          ),
        ),
        GoRoute(
          path: AppRoutes.register,
          name: 'register',
          pageBuilder: (context, state) => const NoTransitionPage(
            child: RegisterScreen(),
          ),
        ),
        GoRoute(
          path: AppRoutes.home,
          name: 'home',
          pageBuilder: (context, state) => const NoTransitionPage(
            child: HomeScreen(),
          ),
        ),
      ],
    );
  }
}

class AppRoutes {
  static const String splash = '/splash';
  static const String login = '/login';
  static const String register = '/register';
  static const String home = '/home';
}

