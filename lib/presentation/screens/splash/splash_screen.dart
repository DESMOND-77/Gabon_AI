import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
// import 'package:gabonai/core/theme/app_theme.dart';
import 'package:gabonai/core/theme/app_spacing.dart';
import 'package:gabonai/core/theme/app_colors.dart';
import 'package:gabonai/core/routes/app_router.dart';
import 'package:gabonai/services/auth_service.dart';

import 'package:gabonai/core/theme/app_typography.dart';

/// Splash screen that handles initial authentication check
/// and redirects to the appropriate screen based on auth state
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _hasNavigated = false;
  late AuthService _authService;

  @override
  void initState() {
    super.initState();
    // Get auth service reference early
    _authService = context.read<AuthService>();
    // Listen to auth service changes to navigate when ready
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _listenToAuthAndNavigate();
    });
  }

  void _listenToAuthAndNavigate() {
    // Listen for changes in auth service
    _authService.addListener(_onAuthChanged);

    // Also check immediately in case auth is already initialized
    _onAuthChanged();
  }

  void _onAuthChanged() {
    if (_hasNavigated) return;

    // Only navigate when auth service is done loading
    if (!_authService.isLoading && mounted) {
      _hasNavigated = true;
      _authService.removeListener(_onAuthChanged);

      // Small delay for smooth transition
      Future.delayed(const Duration(milliseconds: 300), () {
        if (mounted) {
          if (_authService.isLoggedIn) {
            context.go(AppRoutes.home);
          } else {
            context.go(AppRoutes.login);
          }
        }
      });
    }
  }

  @override
  void dispose() {
    // Remove listener to prevent memory leaks
    _authService.removeListener(_onAuthChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDarkMode
                ? [
                    DarkModeColors.darkSurface,
                    DarkModeColors.darkPrimary.withValues(alpha: 0.3),
                  ]
                : [
                    LightModeColors.lightBackground,
                    LightModeColors.lightPrimary.withValues(alpha: 0.3),
                  ],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // App Logo
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  color: isDarkMode
                      ? DarkModeColors.darkPrimary
                      : LightModeColors.lightPrimary,
                  borderRadius: BorderRadius.circular(AppRadius.xxl),
                  boxShadow: [
                    BoxShadow(
                      color: (isDarkMode
                              ? DarkModeColors.darkPrimary
                              : LightModeColors.lightPrimary)
                          .withValues(alpha: 0.4),
                      blurRadius: 30,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: Hero(
                  tag: 'appLogo',
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: Container(
                      height: 288,
                      width: 288,
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerHighest,
                        border: Border.all(
                            color: colorScheme.outline.withValues(alpha: 0.2)),
                      ),
                      child: Image.asset(AppAssets.appLogo, fit: BoxFit.cover),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: AppSpacing.xl),

              // App Name
              Text(
                'AI Agent Gabon',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: isDarkMode
                          ? DarkModeColors.darkOnSurface
                          : LightModeColors.lightOnSurface,
                    ),
              ),

              const SizedBox(height: AppSpacing.sm),

              // Tagline
              Text(
                'Votre assistant intelligent',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: isDarkMode
                          ? DarkModeColors.darkOnSurfaceVariant
                          : LightModeColors.lightOnSurfaceVariant,
                    ),
              ),

              const SizedBox(height: AppSpacing.xxl),

              // Loading Indicator
              SizedBox(
                width: 40,
                height: 40,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    isDarkMode
                        ? DarkModeColors.darkPrimary
                        : LightModeColors.lightPrimary,
                  ),
                ),
              ),

              const SizedBox(height: AppSpacing.md),

              // Loading Text
              Text(
                'Chargement...',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: isDarkMode
                          ? DarkModeColors.darkOnSurfaceVariant
                          : LightModeColors.lightOnSurfaceVariant,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
