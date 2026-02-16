import 'package:flutter/material.dart';
import 'package:gabonai/core/theme/app_spacing.dart';
import 'package:gabonai/core/theme/app_typography.dart';

enum DatePostedFilter {
  any,
  last24h,
  last7d,
  last30d,
}

extension DatePostedFilterX on DatePostedFilter {
  String get label {
    switch (this) {
      case DatePostedFilter.any:
        return 'Toutes';
      case DatePostedFilter.last24h:
        return '24h';
      case DatePostedFilter.last7d:
        return '7 jours';
      case DatePostedFilter.last30d:
        return '30 jours';
    }
  }
}

class FeedFilterResult {
  final double? minPrice;
  final double? maxPrice;
  final DatePostedFilter datePosted;

  const FeedFilterResult({required this.minPrice, required this.maxPrice, required this.datePosted});
}

/// Bottom sheet used by the Feed to filter listings by price and date.
class FeedFilterSheet extends StatefulWidget {
  final double? initialMinPrice;
  final double? initialMaxPrice;
  final DatePostedFilter initialDatePosted;
  final double priceFloor;
  final double priceCeil;

  const FeedFilterSheet({
    super.key,
    required this.initialMinPrice,
    required this.initialMaxPrice,
    required this.initialDatePosted,
    required this.priceFloor,
    required this.priceCeil,
  });

  @override
  State<FeedFilterSheet> createState() => _FeedFilterSheetState();
}

class _FeedFilterSheetState extends State<FeedFilterSheet> {
  late DatePostedFilter _datePosted;
  RangeValues? _range;

  @override
  void initState() {
    super.initState();
    _datePosted = widget.initialDatePosted;

    final floor = widget.priceFloor;
    final ceil = widget.priceCeil;
    final min = widget.initialMinPrice ?? floor;
    final max = widget.initialMaxPrice ?? ceil;
    if (ceil > floor) {
      _range = RangeValues(min.clamp(floor, ceil), max.clamp(floor, ceil));
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final canShowPrice = widget.priceCeil > widget.priceFloor;

    return SafeArea(
      child: Padding(
        padding: AppSpacing.paddingLg,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('Filtres', style: context.textStyles.titleLarge?.semiBold),
                const Spacer(),
                IconButton(
                  tooltip: 'Fermer',
                  icon: Icon(Icons.close, color: colorScheme.onSurface),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text('Prix (FCFA)', style: context.textStyles.titleMedium?.semiBold),
            const SizedBox(height: AppSpacing.xs),
            if (!canShowPrice)
              Text(
                'Aucun prix disponible pour filtrer.',
                style: context.textStyles.bodyMedium?.withColor(colorScheme.onSurfaceVariant),
              )
            else ...[
              Row(
                children: [
                  Expanded(
                    child: _Pill(
                      icon: Icons.arrow_downward,
                      label: _formatMoney(_range!.start),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: _Pill(
                      icon: Icons.arrow_upward,
                      label: _formatMoney(_range!.end),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              RangeSlider(
                values: _range!,
                min: widget.priceFloor,
                max: widget.priceCeil,
                divisions: 40,
                labels: RangeLabels(_formatMoney(_range!.start), _formatMoney(_range!.end)),
                onChanged: (v) => setState(() => _range = v),
              ),
              const SizedBox(height: AppSpacing.sm),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => setState(() => _range = RangeValues(widget.priceFloor, widget.priceCeil)),
                  icon: Icon(Icons.restart_alt, color: colorScheme.primary),
                  label: Text('Réinitialiser le prix', style: TextStyle(color: colorScheme.primary)),
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            Text('Date de publication', style: context.textStyles.titleMedium?.semiBold),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: DatePostedFilter.values.map((f) {
                final selected = _datePosted == f;
                return ChoiceChip(
                  label: Text(f.label),
                  selected: selected,
                  showCheckmark: false,
                  selectedColor: colorScheme.primaryContainer,
                  labelStyle: context.textStyles.labelLarge?.copyWith(
                    color: selected ? colorScheme.onPrimaryContainer : colorScheme.onSurface,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                  onSelected: (_) => setState(() => _datePosted = f),
                );
              }).toList(),
            ),
            const SizedBox(height: AppSpacing.xl),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      setState(() {
                        _datePosted = DatePostedFilter.any;
                        if (canShowPrice) _range = RangeValues(widget.priceFloor, widget.priceCeil);
                      });
                    },
                    icon: Icon(Icons.clear_all, color: colorScheme.primary),
                    label: Text('Tout effacer', style: TextStyle(color: colorScheme.primary)),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      final floor = widget.priceFloor;
                      final ceil = widget.priceCeil;
                      final min = canShowPrice ? _range!.start : null;
                      final max = canShowPrice ? _range!.end : null;

                      final normalizedMin = (min != null && (min - floor).abs() < 0.0001) ? null : min;
                      final normalizedMax = (max != null && (ceil - max).abs() < 0.0001) ? null : max;

                      Navigator.pop(
                        context,
                        FeedFilterResult(
                          minPrice: normalizedMin,
                          maxPrice: normalizedMax,
                          datePosted: _datePosted,
                        ),
                      );
                    },
                    icon: Icon(Icons.tune, color: colorScheme.onPrimary),
                    label: Text('Appliquer', style: TextStyle(color: colorScheme.onPrimary)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatMoney(double value) {
    final rounded = value.round();
    final s = rounded.toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      final idxFromEnd = s.length - i;
      buf.write(s[i]);
      if (idxFromEnd > 1 && idxFromEnd % 3 == 1) buf.write(' ');
    }
    return '$buf FCFA';
  }
}

class _Pill extends StatelessWidget {
  final IconData icon;
  final String label;

  const _Pill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colorScheme.outline.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: colorScheme.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: context.textStyles.labelLarge?.semiBold,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

