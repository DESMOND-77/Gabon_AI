import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:gabonai/data/models/listing_model.dart';
import 'package:gabonai/core/routes/app_router.dart';
import 'package:gabonai/core/theme/app_spacing.dart';
import 'package:gabonai/core/theme/app_typography.dart';
import 'package:gabonai/core/utils/date_utils.dart' as utils;
import 'package:gabonai/presentation/widgets/auto_scrolling_text.dart';
import 'package:gabonai/services/auth_service.dart';
import 'package:gabonai/services/listing_service.dart';
import 'package:gabonai/services/peer_messaging_service.dart';

class ListingCard extends StatelessWidget {
  final ListingModel listing;

  const ListingCard({super.key, required this.listing});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      child: InkWell(
        onTap: () => _showListingDetails(context),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: AppSpacing.paddingMd,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(listing.category.emoji, style: const TextStyle(fontSize: 14)),
                        const SizedBox(width: 4),
                        Text(
                          listing.category.displayName,
                          style: context.textStyles.labelSmall?.copyWith(
                            color: colorScheme.onPrimaryContainer,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Icon(Icons.access_time, size: 14, color: colorScheme.onSurfaceVariant),
                  const SizedBox(width: 4),
                  Text(
                    utils.DateUtils.formatTimeAgo(listing.createdAt),
                    style: context.textStyles.labelSmall?.withColor(colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                listing.title,
                style: context.textStyles.titleLarge,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                listing.description,
                style: context.textStyles.bodyMedium?.withColor(colorScheme.onSurfaceVariant),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Icon(Icons.location_on_outlined, size: 16, color: colorScheme.primary),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      listing.location,
                      style: context.textStyles.bodySmall?.withColor(colorScheme.primary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (listing.price != null) ...[
                    const SizedBox(width: AppSpacing.md),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: colorScheme.secondaryContainer,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        utils.DateUtils.formatCurrency(listing.price),
                        style: context.textStyles.labelMedium?.copyWith(
                          color: colorScheme.onSecondaryContainer,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showListingDetails(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) => Container(
          padding: AppSpacing.paddingLg,
          child: ListView(
            controller: scrollController,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(listing.category.emoji, style: const TextStyle(fontSize: 18)),
                        const SizedBox(width: 6),
                        Text(
                          listing.category.displayName,
                          style: context.textStyles.labelLarge?.copyWith(
                            color: colorScheme.onPrimaryContainer,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(listing.title, style: context.textStyles.headlineMedium),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Icon(Icons.location_on, size: 20, color: colorScheme.primary),
                  const SizedBox(width: 6),
                  Expanded(
                    child: AutoScrollingText(text:listing.location,
                      style: context.textStyles.bodyLarge?.withColor(colorScheme.primary),
                    ),
                  ),
                ],
              ),
              if (listing.price != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Icon(Icons.payments, size: 20, color: colorScheme.secondary),
                    const SizedBox(width: 6),
                    Text(
                      utils.DateUtils.formatCurrency(listing.price),
                      style: context.textStyles.titleLarge?.copyWith(
                        color: colorScheme.secondary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              Text('Description', style: context.textStyles.titleMedium),
              const SizedBox(height: AppSpacing.sm),
              Text(listing.description, style: context.textStyles.bodyLarge),
              const SizedBox(height: AppSpacing.lg),
              Text('Contact', style: context.textStyles.titleMedium),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Icon(Icons.person_outline, size: 20, color: colorScheme.onSurfaceVariant),
                  const SizedBox(width: 6),
                  Text(listing.creatorName, style: context.textStyles.bodyMedium),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Icon(Icons.contact_page_outlined, size: 20, color: colorScheme.onSurfaceVariant),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(listing.contactInfo, style: context.textStyles.bodyMedium),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Icon(Icons.calendar_today_outlined, size: 18, color: colorScheme.onSurfaceVariant),
                  const SizedBox(width: 6),
                  Text(
                    'Publié ${utils.DateUtils.formatTimeAgo(listing.createdAt)}',
                    style: context.textStyles.bodySmall?.withColor(colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              _ContactSellerButton(listing: listing),
              _DeleteListingButton(listing: listing),
              const SizedBox(height: AppSpacing.md),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bouton "Contacter l'offreur" affiché dans la fiche d'une annonce.
/// Masqué si l'utilisateur courant est le créateur de l'annonce.
class _ContactSellerButton extends StatefulWidget {
  final ListingModel listing;
  const _ContactSellerButton({required this.listing});

  @override
  State<_ContactSellerButton> createState() => _ContactSellerButtonState();
}

class _ContactSellerButtonState extends State<_ContactSellerButton> {
  bool _loading = false;

  Future<void> _contact() async {
    final auth = context.read<AuthService>();
    final messaging = context.read<PeerMessagingService>();
    final currentUser = auth.currentUser;
    if (currentUser == null) return;

    setState(() => _loading = true);
    try {
      final conversationId = await messaging.getOrCreateConversation(
        listing: widget.listing,
        currentUser: currentUser,
      );
      if (!mounted) return;
      // Ferme la bottom sheet puis ouvre la conversation.
      Navigator.pop(context);
      context.push(AppRoutes.conversationPath(conversationId));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible d\'ouvrir la discussion')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = context.read<AuthService>().currentUser;
    // L'offreur ne se contacte pas lui-même.
    if (currentUser == null || currentUser.id == widget.listing.creatorId) {
      return const SizedBox.shrink();
    }

    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: _loading ? null : _contact,
        icon: _loading
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.chat_bubble_outline),
        label: Text(_loading ? 'Ouverture…' : 'Contacter l\'offreur'),
      ),
    );
  }
}

/// Bouton "Supprimer l'annonce" affiché dans la fiche d'une annonce.
/// Visible uniquement pour le créateur de l'annonce OU un administrateur.
class _DeleteListingButton extends StatefulWidget {
  final ListingModel listing;
  const _DeleteListingButton({required this.listing});

  @override
  State<_DeleteListingButton> createState() => _DeleteListingButtonState();
}

class _DeleteListingButtonState extends State<_DeleteListingButton> {
  bool _loading = false;

  Future<void> _confirmAndDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer l\'annonce'),
        content: const Text(
          'Voulez-vous vraiment supprimer cette annonce ? '
          'Cette action est irréversible.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _loading = true);
    final listingService = context.read<ListingService>();
    final success = await listingService.deleteListing(widget.listing.fId);
    if (!mounted) return;

    // Ferme la fiche puis informe l'utilisateur.
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success ? 'Annonce supprimée' : 'Échec de la suppression',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthService>();
    final currentUser = auth.currentUser;
    // Seuls le créateur de l'annonce ou un admin peuvent supprimer.
    final canDelete = currentUser != null &&
        (currentUser.id == widget.listing.creatorId || auth.isAdmin);
    if (!canDelete) return const SizedBox.shrink();

    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: _loading ? null : _confirmAndDelete,
          style: OutlinedButton.styleFrom(
            foregroundColor: colorScheme.error,
            side: BorderSide(color: colorScheme.error),
          ),
          icon: _loading
              ? SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: colorScheme.error,
                  ),
                )
              : const Icon(Icons.delete_outline),
          label: Text(_loading ? 'Suppression…' : 'Supprimer l\'annonce'),
        ),
      ),
    );
  }
}

