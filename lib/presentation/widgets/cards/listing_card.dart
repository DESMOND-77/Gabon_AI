import 'package:flutter/material.dart';
import 'package:gabonai/data/models/listing_model.dart';
import 'package:gabonai/core/theme/app_spacing.dart';
import 'package:gabonai/core/theme/app_typography.dart';
import 'package:gabonai/core/utils/date_utils.dart' as utils;
import 'package:gabonai/presentation/widgets/auto_scrolling_text.dart';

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
            ],
          ),
        ),
      ),
    );
  }
}

