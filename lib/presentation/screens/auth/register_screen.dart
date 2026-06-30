import 'package:flutter/material.dart';
import 'package:gabonai/presentation/screens/auth/logo.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:gabonai/services/auth_service.dart';
import 'package:gabonai/core/theme/app_spacing.dart';
import 'package:gabonai/core/theme/app_typography.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _fullNameController = TextEditingController();
  final _phoneController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void initState() {
    super.initState();
    _passwordController.addListener(_onPasswordChanged);
  }

  void _onPasswordChanged() {
    setState(() {}); // Rebuild the widget to update the progress bar
  }

  // Calculate password strength (0.0 to 1.0)
  double _calculatePasswordStrength(String password) {
    if (password.isEmpty) return 0.0;

    double strength = 0.0;
    
    // Length bonus
    if (password.length >= 8) strength += 0.2;
    if (password.length >= 12) strength += 0.2;
    
    // Uppercase letter bonus
    if (password.contains(RegExp(r'[A-Z]'))) strength += 0.2;
    
    // Lowercase letter bonus
    if (password.contains(RegExp(r'[a-z]'))) strength += 0.1;
    
    // Digit bonus
    if (password.contains(RegExp(r'[0-9]'))) strength += 0.1;
    
    // Special character bonus
    if (password.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'))) strength += 0.2;
    
    return strength.clamp(0.0, 1.0);
  }

  // Get color based on password strength
  Color _getPasswordStrengthColor(double strength, ColorScheme colorScheme) {
    if (strength < 0.4) {
      return Colors.red;
    } else if (strength < 0.7) {
      return Colors.orange;
    } else {
      return Colors.green;
    }
  }

  @override
  void dispose() {
    _passwordController.removeListener(_onPasswordChanged);
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _fullNameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  // Future<void> _handleRegister() async {
  //   if (!_formKey.currentState!.validate()) return;

  //   final authService = context.read<AuthService>();
  //   final success = await authService.register(
  //     email: _emailController.text.trim(),
  //     password: _passwordController.text,
  //     fullName: _fullNameController.text.trim(),
  //     phoneNumber: _phoneController.text.trim().isEmpty
  //         ? null
  //         : _phoneController.text.trim(),
  //   );

  //   if (mounted) {
  //     if (success) {
  //       context.go('/home');
  //     } else {
  //       // Use the error message from authService
  //       final errorMsg = authService.msg ?? 'Cet email est déjà utilisé';
  //       ScaffoldMessenger.of(context).showSnackBar(
  //         SnackBar(content: Text(errorMsg)),
  //       );
  //     }
  //   }
  // }

  @override
  Widget build(BuildContext context) {
    final authService = context.watch<AuthService>();
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/login'),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppSpacing.paddingLg,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              buildLogo(context),
              const SizedBox(height: AppSpacing.md),
              Text('Créer un compte',
                  style: context.textStyles.headlineLarge,
                  textAlign: TextAlign.center),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Rejoignez la communauté Gabon AI',
                style: context.textStyles.bodyMedium
                    ?.withColor(colorScheme.onSurfaceVariant),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xl),
              Form(
                key: _formKey,
                child: Column(
                  children: [
                    TextFormField(
                      controller: _fullNameController,
                      decoration: const InputDecoration(
                        labelText: 'Nom complet',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Veuillez entrer votre nom';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      controller: _emailController,
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                      keyboardType: TextInputType.emailAddress,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Veuillez entrer votre email';
                        }
                        if (!value.contains('@')) {
                          return 'Email invalide';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      controller: _phoneController,
                      decoration: const InputDecoration(
                        labelText: 'Téléphone (optionnel)',
                        prefixIcon: Icon(Icons.phone_outlined),
                      ),
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      controller: _passwordController,
                      decoration: InputDecoration(
                        labelText: 'Mot de passe',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          icon: Icon(_obscurePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined),
                          onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword),
                        ),
                      ),
                      obscureText: _obscurePassword,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Veuillez entrer un mot de passe';
                        }
                        // si le mot de passe ne contient pas de lettre majuscule
                        if (!value.contains(RegExp(r'[A-Z]'))) {
                          return 'Le mot de passe doit contenir au moins une lettre majuscule';
                        }
                        // si le mot de passe ne contient pas de lettre minuscule
                        if (!value.contains(RegExp(r'[a-z]'))) {
                          return 'Le mot de passe doit contenir au moins une lettre minuscule';
                        }
                        // si le mot de passe ne contient pas de chiffre
                        if (!value.contains(RegExp(r'[0-9]'))) {
                          return 'Le mot de passe doit contenir au moins un chiffre';
                        }
                        // si le mot de passe ne contient pas de caractère spécial
                        if (!value.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'))) {
                          return 'Le mot de passe doit contenir au moins un caractère spécial';
                        }
                        // si le mot de passe est moins de 8 caractères
                        if (value.length < 8) {
                          return 'Le mot de passe doit contenir au moins 8 caractères';
                        }

                        return null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    // bar de progression de la force du mot de passe
                    LinearProgressIndicator(
                      value: _passwordController.text.isEmpty
                          ? 0
                          : _calculatePasswordStrength(_passwordController.text),
                      backgroundColor: colorScheme.surfaceContainerHighest,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        _getPasswordStrengthColor(
                            _calculatePasswordStrength(_passwordController.text),
                            colorScheme),
                      ),
                    ),

                    const SizedBox(height: AppSpacing.md),

                    TextFormField(
                      controller: _confirmPasswordController,
                      decoration: InputDecoration(
                        labelText: 'Confirmer le mot de passe',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          icon: Icon(_obscureConfirmPassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined),
                          onPressed: () => setState(() =>
                              _obscureConfirmPassword =
                                  !_obscureConfirmPassword),
                        ),
                      ),
                      obscureText: _obscureConfirmPassword,
                      validator: (value) {
                        if (value != _passwordController.text) {
                          return 'Les mots de passe ne correspondent pas';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: authService.isLoading
                            ? null
                            : () async {
                                if (!_formKey.currentState!.validate()) return;

                                final authService = context.read<AuthService>();
                                final success = await authService.register(
                                  email: _emailController.text.trim(),
                                  password: _passwordController.text,
                                  fullName: _fullNameController.text.trim(),
                                  phoneNumber:
                                      _phoneController.text.trim().isEmpty
                                          ? null
                                          : _phoneController.text.trim(),
                                );

                                if (mounted) {
                                  if (success) {
                                    context.go('/home');
                                  } else {
                                    // Use the error message from authService
                                    final errorMsg = authService.msg ??
                                        'Cet email est déjà utilisé';
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text(errorMsg)),
                                    );
                                  }
                                }
                              },
                        child: authService.isLoading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Text('S\'inscrire'),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('Déjà un compte? ',
                            style: context.textStyles.bodySmall),
                        TextButton(
                          onPressed: () => context.go('/login'),
                          child: const Text('Se connecter'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
