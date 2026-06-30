import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:gabonai/services/auth_service.dart';
import 'package:gabonai/services/listing_service.dart';
import 'package:gabonai/data/models/listing_model.dart';
import 'package:gabonai/data/models/user_model.dart';
import 'package:gabonai/core/theme/app_spacing.dart';
import 'package:gabonai/core/theme/app_typography.dart';
import 'package:gabonai/presentation/widgets/cards/listing_card.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _showChangePasswordDialog(BuildContext context) async {
    final formKey = GlobalKey<FormState>();
    final newPasswordController = TextEditingController();
    final confirmPasswordController = TextEditingController();
    bool obscureNewPassword = true;
    bool obscureConfirmPassword = true;
    bool isLoading = false;

    await showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Changer le mot de passe'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Entrez votre nouveau mot de passe.',
                  style: TextStyle(fontSize: 14),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: newPasswordController,
                  obscureText: obscureNewPassword,
                  decoration: InputDecoration(
                    labelText: 'Nouveau mot de passe',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(obscureNewPassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined),
                      onPressed: () => setState(
                          () => obscureNewPassword = !obscureNewPassword),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Veuillez entrer un mot de passe';
                    }
                    if (value.length < 6) {
                      return 'Le mot de passe doit contenir au moins 6 caractères';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: confirmPasswordController,
                  obscureText: obscureConfirmPassword,
                  decoration: InputDecoration(
                    labelText: 'Confirmer le mot de passe',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(obscureConfirmPassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined),
                      onPressed: () => setState(() =>
                          obscureConfirmPassword = !obscureConfirmPassword),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Veuillez confirmer votre mot de passe';
                    }
                    if (value != newPasswordController.text) {
                      return 'Les mots de passe ne correspondent pas';
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: isLoading ? null : () => Navigator.pop(dialogContext),
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: isLoading
                  ? null
                  : () async {
                      if (formKey.currentState!.validate()) {
                        setState(() => isLoading = true);
                        final authService = context.read<AuthService>();
                        final success = await authService.changePassword(
                          newPasswordController.text,
                        );
                        if (dialogContext.mounted) {
                          setState(() => isLoading = false);
                          Navigator.pop(dialogContext);
                          if (success) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Mot de passe changé avec succès!',
                                ),
                              ),
                            );
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  authService.msg ??
                                      'Erreur lors du changement de mot de passe',
                                ),
                              ),
                            );
                          }
                        }
                      }
                    },
              child: isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authService = context.watch<AuthService>();
    final listingService = context.watch<ListingService>();
    final colorScheme = Theme.of(context).colorScheme;
    final user = authService.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('Erreur: utilisateur non connecté')),
      );
    }

    final userListings = listingService.getUserListings(user.id);
    final pendingCount =
        userListings.where((l) => l.status == ListingStatus.pending).length;
    final approvedCount =
        userListings.where((l) => l.status == ListingStatus.approved).length;
    final rejectedCount =
        userListings.where((l) => l.status == ListingStatus.rejected).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil'),
        actions: [
          IconButton(
            icon: const Icon(Icons.lock_outline),
            tooltip: 'Changer le mot de passe',
            onPressed: () => _showChangePasswordDialog(context),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Déconnexion'),
                  content: const Text('Voulez-vous vraiment vous déconnecter?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Annuler'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Déconnexion'),
                    ),
                  ],
                ),
              );
              if (confirm == true && context.mounted) {
                await authService.logout();
                if (context.mounted) {
                  context.go('/login');
                }
              }
            },
          ),
        ],
      ),
      body: ListView(
        padding: AppSpacing.paddingLg,
        children: [
          Container(
            padding: AppSpacing.paddingLg,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  colorScheme.primary,
                  colorScheme.primary.withValues(alpha: 0.7)
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.person,
                      size: 48, color: colorScheme.onPrimary),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  user.fullName,
                  style: context.textStyles.headlineMedium
                      ?.copyWith(color: colorScheme.onPrimary),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  user.email,
                  style: context.textStyles.bodyMedium?.copyWith(
                      color: colorScheme.onPrimary.withValues(alpha: 0.9)),
                ),
                if (user.phoneNumber != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    user.phoneNumber!,
                    style: context.textStyles.bodyMedium?.copyWith(
                        color: colorScheme.onPrimary.withValues(alpha: 0.9)),
                  ),
                ],
                if (user.role == UserRole.admin) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: colorScheme.secondary,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.admin_panel_settings,
                            size: 16, color: colorScheme.onSecondary),
                        const SizedBox(width: 4),
                        Text(
                          'Administrateur',
                          style: context.textStyles.labelSmall?.copyWith(
                            color: colorScheme.onSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Text('Mes annonces', style: context.textStyles.headlineSmall),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  icon: Icons.hourglass_empty,
                  label: 'En attente',
                  count: pendingCount,
                  color: Colors.orange,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: _StatCard(
                  icon: Icons.check_circle,
                  label: 'Approuvées',
                  count: approvedCount,
                  color: Colors.green,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: _StatCard(
                  icon: Icons.cancel,
                  label: 'Rejetées',
                  count: rejectedCount,
                  color: Colors.red,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          if (userListings.isEmpty)
            Center(
              child: Column(
                children: [
                  Icon(Icons.inbox_outlined,
                      size: 64,
                      color:
                          colorScheme.onSurfaceVariant.withValues(alpha: 0.5)),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Vous n\'avez pas encore publié d\'annonce',
                    style: context.textStyles.bodyMedium
                        ?.withColor(colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            )
          else
            ...userListings.map((listing) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: Stack(
                    children: [
                      ListingCard(listing: listing),
                      Positioned(
                        top: 20,
                        left: 150,
                        child: Icon(
                          _getStatusIcon(listing.status),
                          size: 36,
                          color: _getStatusColor(listing.status),
                        ),
                      ),
                    ],
                  ),
                )),
        ],
      ),
    );
  }

  Color _getStatusColor(ListingStatus status) {
    switch (status) {
      case ListingStatus.pending:
        return Colors.orange;
      case ListingStatus.approved:
        return Colors.green;
      case ListingStatus.rejected:
        return Colors.red;
    }
  }

  IconData _getStatusIcon(ListingStatus status) {
    switch (status) {
      case ListingStatus.pending:
        return Icons.hourglass_empty;
      case ListingStatus.approved:
        return Icons.check_circle;
      case ListingStatus.rejected:
        return Icons.cancel;
    }
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final int count;
  final Color color;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: AppSpacing.paddingMd,
        child: Column(
          children: [
            Icon(icon, size: 28, color: color),
            const SizedBox(height: AppSpacing.sm),
            Text(
              count.toString(),
              style: context.textStyles.headlineMedium
                  ?.copyWith(color: color, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              label,
              style: context.textStyles.labelSmall,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
