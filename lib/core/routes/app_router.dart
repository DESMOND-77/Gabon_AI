import 'package:go_router/go_router.dart';
import 'package:gabonai/presentation/screens/auth/login_screen.dart';
import 'package:gabonai/presentation/screens/auth/register_screen.dart';
import 'package:gabonai/presentation/screens/home/home_screen.dart';
import 'package:gabonai/services/auth_service.dart';

class AppRouter {
  static GoRouter createRouter(AuthService authService) {
    return GoRouter(
      initialLocation: AppRoutes.login,
      redirect: (context, state) {
        final isLoggedIn = authService.isLoggedIn;
        final isGoingToAuth = state.matchedLocation == AppRoutes.login || 
                              state.matchedLocation == AppRoutes.register;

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
  static const String login = '/login';
  static const String register = '/register';
  static const String home = '/home';
}

