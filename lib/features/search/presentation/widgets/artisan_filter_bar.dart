import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/widgets/text/text_widgets.dart';
import '../../domain/models/artisan_filters.dart';

/// Opens the filter and sort sheet and shows what is currently applied.
class ArtisanFilterBar extends StatelessWidget {
  final ArtisanFilters filters;
  final ValueChanged<ArtisanFilters> onChanged;

  const ArtisanFilterBar({
    super.key,
    required this.filters,
    required this.onChanged,
  });

  Future<void> _openSheet(BuildContext context) async {
    final result = await showModalBottomSheet<ArtisanFilters>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (_) => _ArtisanFilterSheet(initial: filters),
    );
    if (result != null) onChanged(result);
  }

  @override
  Widget build(BuildContext context) {
    final count = filters.activeCount;
    return Row(
      children: [
        OutlinedButton.icon(
          onPressed: () => _openSheet(context),
          icon: Icon(Icons.tune, size: 18.r),
          label: Text(count == 0 ? 'Filter & sort' : 'Filter & sort ($count)'),
        ),
        SizedBox(width: AppSizes.spacingSmall),
        Expanded(
          child: BodyText(
            filters.sort.label,
            size: BodySize.small,
            color: AppColors.textSecondary,
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }
}

class _ArtisanFilterSheet extends StatefulWidget {
  final ArtisanFilters initial;

  const _ArtisanFilterSheet({required this.initial});

  @override
  State<_ArtisanFilterSheet> createState() => _ArtisanFilterSheetState();
}

class _ArtisanFilterSheetState extends State<_ArtisanFilterSheet> {
  static const List<double?> _ratings = [null, 3, 4, 4.5];

  late ArtisanSort _sort = widget.initial.sort;
  late bool _verifiedOnly = widget.initial.verifiedOnly;
  late double? _minRating = widget.initial.minRating;
  late final TextEditingController _minPrice = TextEditingController(
    text: _priceText(widget.initial.minPrice),
  );
  late final TextEditingController _maxPrice = TextEditingController(
    text: _priceText(widget.initial.maxPrice),
  );
  String? _priceError;

  static String _priceText(double? value) => value?.toStringAsFixed(0) ?? '';

  static double? _parsePrice(TextEditingController controller) =>
      double.tryParse(controller.text.replaceAll(',', '').trim());

  @override
  void dispose() {
    _minPrice.dispose();
    _maxPrice.dispose();
    super.dispose();
  }

  void _apply() {
    final min = _parsePrice(_minPrice);
    final max = _parsePrice(_maxPrice);
    if (min != null && max != null && max < min) {
      setState(() => _priceError = 'Maximum must not be below minimum');
      return;
    }
    Navigator.of(context).pop(
      ArtisanFilters(
        sort: _sort,
        verifiedOnly: _verifiedOnly,
        minRating: _minRating,
        minPrice: min,
        maxPrice: max,
      ),
    );
  }

  Widget _title(String text) => Padding(
    padding: EdgeInsets.only(top: AppSizes.spacing, bottom: 8.h),
    child: BodyText(text, size: BodySize.medium, fontWeight: FontWeight.w600),
  );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.all(AppSizes.spacing),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const HeaderText('Filter and sort', size: HeaderSize.h4),
            _title('Sort by'),
            Wrap(
              spacing: 8.w,
              children: [
                for (final sort in ArtisanSort.values)
                  ChoiceChip(
                    label: Text(sort.label),
                    selected: _sort == sort,
                    onSelected: (_) => setState(() => _sort = sort),
                  ),
              ],
            ),
            SizedBox(height: 8.h),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const BodyText(
                'Verified artisans only',
                size: BodySize.medium,
              ),
              value: _verifiedOnly,
              onChanged: (value) => setState(() => _verifiedOnly = value),
            ),
            _title('Minimum rating'),
            Wrap(
              spacing: 8.w,
              children: [
                for (final rating in _ratings)
                  ChoiceChip(
                    label: Text(
                      rating == null
                          ? 'Any'
                          : '${rating.toString().replaceAll('.0', '')}+',
                    ),
                    selected: _minRating == rating,
                    onSelected: (_) => setState(() => _minRating = rating),
                  ),
              ],
            ),
            _title('Hourly rate (₦)'),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('filter_min_price'),
                    controller: _minPrice,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'From'),
                  ),
                ),
                SizedBox(width: AppSizes.spacing),
                Expanded(
                  child: TextField(
                    key: const Key('filter_max_price'),
                    controller: _maxPrice,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'To'),
                  ),
                ),
              ],
            ),
            SizedBox(height: 6.h),
            BodyText(
              _priceError ??
                  'Setting a price hides artisans who have not listed a rate.',
              size: BodySize.small,
              color: _priceError == null
                  ? AppColors.textSecondary
                  : AppColors.error,
            ),
            SizedBox(height: AppSizes.spacingLarge),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () =>
                        Navigator.of(context).pop(const ArtisanFilters()),
                    child: const Text('Clear all'),
                  ),
                ),
                SizedBox(width: AppSizes.spacing),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _apply,
                    child: const Text('Show results'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
