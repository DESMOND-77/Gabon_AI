import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:gabonai/services/listing_service.dart';
import 'package:gabonai/data/models/listing_model.dart';
import 'package:gabonai/core/theme/app_spacing.dart';
import 'package:gabonai/core/theme/app_typography.dart';
import 'package:gabonai/core/utils/date_utils.dart' as utils;

class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final listingService = context.watch<ListingService>();
    final colorScheme = Theme.of(context).colorScheme;
    final pendingListings = listingService.pendingListings;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Modération'),
        backgroundColor: colorScheme.secondary,
        foregroundColor: colorScheme.onSecondary,
      ),
      body: Column(
        children: [
          Container(
            padding: AppSpacing.paddingMd,
            color: colorScheme.secondary.withValues(alpha: 0.1),
            child: Row(
              children: [
                Icon(Icons.pending_actions, color: colorScheme.secondary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${pendingListings.length} annonce${pendingListings.length > 1 ? 's' : ''} en attente',
                        style: context.textStyles.titleMedium,
                      ),
                      Text(
                        'Vérifiez et approuvez les nouvelles annonces',
                        style: context.textStyles.bodySmall?.withColor(colorScheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: pendingListings.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.check_circle_outline, size: 64, color: colorScheme.primary),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'Aucune annonce en attente',
                          style: context.textStyles.titleMedium?.withColor(colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: AppSpacing.paddingMd,
                    itemCount: pendingListings.length,
                    separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
                    itemBuilder: (context, index) {
                      final listing = pendingListings[index];
                      return _AdminListingCard(listing: listing);
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _AdminListingCard extends StatelessWidget {
  final ListingModel listing;

  const _AdminListingCard({required this.listing});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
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
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.hourglass_empty, size: 14, color: Colors.orange),
                      const SizedBox(width: 4),
                      Text(
                        'En attente',
                        style: context.textStyles.labelSmall?.copyWith(
                          color: Colors.orange,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(listing.title, style: context.textStyles.titleLarge),
            const SizedBox(height: AppSpacing.sm),
            Text(
              listing.description,
              style: context.textStyles.bodyMedium?.withColor(colorScheme.onSurfaceVariant),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: AppSpacing.md),
            Divider(color: colorScheme.outline.withValues(alpha: 0.2)),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Icon(Icons.person_outline, size: 16, color: colorScheme.onSurfaceVariant),
                const SizedBox(width: 6),
                Text(listing.creatorName, style: context.textStyles.bodySmall),
                const SizedBox(width: AppSpacing.md),
                Icon(Icons.location_on_outlined, size: 16, color: colorScheme.onSurfaceVariant),
                const SizedBox(width: 6),
                Text(listing.location, style: context.textStyles.bodySmall),
              ],
            ),
            if (listing.price != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Icon(Icons.payments_outlined, size: 16, color: colorScheme.secondary),
                  const SizedBox(width: 6),
                  Text(
                    utils.DateUtils.formatCurrency(listing.price),
                    style: context.textStyles.bodyMedium?.copyWith(
                      color: colorScheme.secondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Icon(Icons.contact_page_outlined, size: 16, color: colorScheme.onSurfaceVariant),
                const SizedBox(width: 6),
                Text(listing.contactInfo, style: context.textStyles.bodySmall),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _handleReject(context),
                    icon: const Icon(Icons.cancel_outlined, color: Colors.red),
                    label: Text('Rejeter', style: TextStyle(color: Colors.red.shade700)),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: Colors.red.shade700, width: 1.5),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _handleApprove(context),
                    icon: const Icon(Icons.check_circle_outline),
                    label: const Text('Approuver'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green.shade600,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleApprove(BuildContext context) async {
    final listingService = context.read<ListingService>();
    final success = await listingService.updateListingStatus(
      listing.fId,
      ListingStatus.approved,
    );

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(success ? 'Annonce approuvée!' : 'Erreur lors de l\'approbation'),
          backgroundColor: success ? Colors.green : Colors.red,
        ),
      );
    }
  }

  Future<void> _handleReject(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Rejeter l\'annonce'),
        content: const Text('Voulez-vous vraiment rejeter cette annonce?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Rejeter'),
          ),
        ],
      ),
    );

    if (confirm != true || !context.mounted) return;

    final listingService = context.read<ListingService>();
    final success = await listingService.updateListingStatus(
      listing.fId,
      ListingStatus.rejected,
    );

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(success ? 'Annonce rejetée' : 'Erreur lors du rejet'),
          backgroundColor: success ? Colors.orange : Colors.red,
        ),
      );
    }
  }
}

