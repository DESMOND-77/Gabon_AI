import 'package:flutter/material.dart';
import 'package:gabonai/core/constants/app_constants.dart';
import 'package:provider/provider.dart';
import 'package:gabonai/services/listing_service.dart';
import 'package:gabonai/data/models/listing_model.dart';
import 'package:gabonai/core/theme/app_spacing.dart';
import 'package:gabonai/core/theme/app_typography.dart';
import 'package:gabonai/presentation/widgets/cards/listing_card.dart';
import 'package:gabonai/presentation/widgets/sheets/feed_filter_sheet.dart';

class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key});

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  ListingCategory? _selectedCategory;
  final _searchController = TextEditingController();
  String _searchQuery = '';

  double? _minPrice;
  double? _maxPrice;
  DatePostedFilter _datePostedFilter = DatePostedFilter.any;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => Provider.of<ListingService>(context, listen: false).loadListings(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final listingService = context.watch<ListingService>();
    final colorScheme = Theme.of(context).colorScheme;

    final priceBounds = _computePriceBounds(listingService.approvedListings);
    final postedAfter = _datePostedCutoff(_datePostedFilter);

    final listings = listingService.queryListings(
      query: _searchQuery,
      category: _selectedCategory,
      minPrice: _minPrice,
      maxPrice: _maxPrice,
      postedAfter: postedAfter,
    );

    final activeFilterCount = (_minPrice != null || _maxPrice != null ? 1 : 0) +
        (_datePostedFilter != DatePostedFilter.any ? 1 : 0);

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConstants.appName),
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Filtres',
            onPressed: () async {
              final result = await showModalBottomSheet<FeedFilterResult>(
                context: context,
                isScrollControlled: true,
                showDragHandle: true,
                backgroundColor: colorScheme.surface,
                builder: (_) => FeedFilterSheet(
                  initialMinPrice: _minPrice,
                  initialMaxPrice: _maxPrice,
                  initialDatePosted: _datePostedFilter,
                  priceFloor: priceBounds.floor,
                  priceCeil: priceBounds.ceil,
                ),
              );

              if (!mounted || result == null) return;
              setState(() {
                _minPrice = result.minPrice;
                _maxPrice = result.maxPrice;
                _datePostedFilter = result.datePosted;
              });
            },
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(Icons.tune, color: colorScheme.onSurface),
                if (activeFilterCount > 0)
                  Positioned(
                    right: -2,
                    top: -2,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: colorScheme.secondary,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '$activeFilterCount',
                        style: context.textStyles.labelSmall?.copyWith(
                          color: colorScheme.onSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: Column(
        children: [
          Container(
            color: colorScheme.surface,
            padding: AppSpacing.paddingMd,
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Rechercher une annonce...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                  ),
                  onChanged: (value) => setState(() => _searchQuery = value),
                ),
                const SizedBox(height: AppSpacing.md),
                SizedBox(
                  height: 44,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      _CategoryChip(
                        label: 'Tout',
                        emoji: '🌟',
                        isSelected: _selectedCategory == null,
                        onTap: () => setState(() => _selectedCategory = null),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      ...ListingCategory.values.map((category) => Padding(
                            padding:
                                const EdgeInsets.only(right: AppSpacing.sm),
                            child: _CategoryChip(
                              label: category.displayName,
                              emoji: category.emoji,
                              isSelected: _selectedCategory == category,
                              onTap: () =>
                                  setState(() => _selectedCategory = category),
                            ),
                          )),
                    ],
                  ),
                ),
                if (activeFilterCount > 0) ...[
                  const SizedBox(height: AppSpacing.md),
                  _ActiveFiltersBar(
                    minPrice: _minPrice,
                    maxPrice: _maxPrice,
                    datePostedFilter: _datePostedFilter,
                    onClearPrice: () => setState(() {
                      _minPrice = null;
                      _maxPrice = null;
                    }),
                    onClearDate: () => setState(
                        () => _datePostedFilter = DatePostedFilter.any),
                    onClearAll: () => setState(() {
                      _minPrice = null;
                      _maxPrice = null;
                      _datePostedFilter = DatePostedFilter.any;
                    }),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: listingService.isLoading
                ? const Center(child: CircularProgressIndicator())
                : listings.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.inbox_outlined,
                                size: 64,
                                color: colorScheme.onSurfaceVariant
                                    .withValues(alpha: 0.5)),
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              'Aucune annonce disponible',
                              style: context.textStyles.titleMedium
                                  ?.withColor(colorScheme.onSurfaceVariant),
                            ),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: () async =>
                            await listingService.loadListings(),
                        child: ListView.separated(
                          padding: AppSpacing.paddingMd,
                          itemCount: listings.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: AppSpacing.md),
                          itemBuilder: (context, index) =>
                              ListingCard(listing: listings[index]),
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  DateTime? _datePostedCutoff(DatePostedFilter filter) {
    final now = DateTime.now();
    switch (filter) {
      case DatePostedFilter.any:
        return null;
      case DatePostedFilter.last24h:
        return now.subtract(const Duration(hours: 24));
      case DatePostedFilter.last7d:
        return now.subtract(const Duration(days: 7));
      case DatePostedFilter.last30d:
        return now.subtract(const Duration(days: 30));
    }
  }

  _PriceBounds _computePriceBounds(List<ListingModel> listings) {
    final prices = listings.map((e) => e.price).whereType<double>().toList();
    if (prices.isEmpty) return const _PriceBounds(floor: 0, ceil: 0);
    prices.sort();
    final min = prices.first;
    final max = prices.last;
    if (min == max) return _PriceBounds(floor: 0, ceil: max);
    return _PriceBounds(floor: 0, ceil: max);
  }
}

class _PriceBounds {
  final double floor;
  final double ceil;

  const _PriceBounds({required this.floor, required this.ceil});
}

class _ActiveFiltersBar extends StatelessWidget {
  final double? minPrice;
  final double? maxPrice;
  final DatePostedFilter datePostedFilter;
  final VoidCallback onClearPrice;
  final VoidCallback onClearDate;
  final VoidCallback onClearAll;

  const _ActiveFiltersBar({
    required this.minPrice,
    required this.maxPrice,
    required this.datePostedFilter,
    required this.onClearPrice,
    required this.onClearDate,
    required this.onClearAll,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Row(
      children: [
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                if (minPrice != null || maxPrice != null) ...[
                  _FilterChip(
                    label: _priceLabel(minPrice, maxPrice),
                    icon: Icons.payments_outlined,
                    onClear: onClearPrice,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                ],
                if (datePostedFilter != DatePostedFilter.any) ...[
                  _FilterChip(
                    label: 'Date: ${datePostedFilter.label}',
                    icon: Icons.calendar_today_outlined,
                    onClear: onClearDate,
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        TextButton(
          onPressed: onClearAll,
          child: Text(
            'Effacer',
            style: context.textStyles.labelLarge?.copyWith(
                color: colorScheme.primary, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }

  String _priceLabel(double? min, double? max) {
    String fmt(double v) => '${v.round()}';
    if (min != null && max != null) return 'Prix: ${fmt(min)} - ${fmt(max)}';
    if (min != null) return 'Prix ≥ ${fmt(min)}';
    if (max != null) return 'Prix ≤ ${fmt(max)}';
    return 'Prix';
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onClear;

  const _FilterChip(
      {required this.label, required this.icon, required this.onClear});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: colorScheme.outline.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: colorScheme.primary),
          const SizedBox(width: 6),
          Text(
            label,
            style: context.textStyles.labelLarge
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(width: 6),
          InkWell(
            onTap: onClear,
            borderRadius: BorderRadius.circular(999),
            child: Padding(
              padding: const EdgeInsets.all(2),
              child: Icon(Icons.close,
                  size: 16, color: colorScheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  final String label;
  final String emoji;
  final bool isSelected;
  final VoidCallback onTap;

  const _CategoryChip({
    required this.label,
    required this.emoji,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? colorScheme.primaryContainer
              : colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? colorScheme.primary
                : colorScheme.outline.withValues(alpha: 0.3),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 16)),
            const SizedBox(width: 6),
            Text(
              label,
              style: context.textStyles.labelLarge?.copyWith(
                color: isSelected
                    ? colorScheme.onPrimaryContainer
                    : colorScheme.onSurface,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
