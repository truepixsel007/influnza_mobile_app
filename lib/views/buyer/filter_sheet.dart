import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/catalog.dart';
import '../../models/creator_listing.dart';
import '../../viewmodels/buyer_view_model.dart';
import '../../widgets/gradient_button.dart';
import '../../widgets/glass_sheet.dart';

/// Returns the chosen filter, or null when the sheet is dismissed.
Future<CreatorFilter?> showFilterSheet(
  BuildContext context,
  BuyerViewModel viewModel,
) => showGlassSheet<CreatorFilter>(
  context,
  builder: (_) => _FilterSheet(viewModel),
);

class _FilterSheet extends StatefulWidget {
  const _FilterSheet(this.viewModel);

  final BuyerViewModel viewModel;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  /// In paise, platform fee included.
  static const _priceLimits = [100000, 250000, 500000, 1000000];

  late final _initial = widget.viewModel.filter;
  late String? _city = _initial.city;
  late String? _language = _initial.language;
  late FollowerBand? _band = _initial.followerBand;
  late ServiceCategory? _category = _initial.category;
  late int? _maxPrice = _initial.maxPricePaise;
  late CreatorSort _sort = _initial.sort;

  void _reset() => setState(() {
    _city = null;
    _language = null;
    _band = null;
    _category = null;
    _maxPrice = null;
    _sort = CreatorSort.followers;
  });

  void _apply() => Navigator.pop(
    context,
    CreatorFilter(
      query: _initial.query,
      niche: _initial.niche,
      category: _category,
      city: _city,
      language: _language,
      followerBand: _band,
      maxPricePaise: _maxPrice,
      sort: _sort,
    ),
  );

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 12, 0),
        child: Row(
          children: [
            Expanded(child: Text('Filters', style: context.text.headlineSmall)),
            TextButton(onPressed: _reset, child: const Text('Reset')),
          ],
        ),
      ),
      Flexible(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _group(
                'Sort by',
                CreatorSort.values,
                _sort,
                (sort) => sort.label,
                (sort) => _sort = sort ?? CreatorSort.followers,
              ),
              _group(
                'Service',
                widget.viewModel.categories,
                _category,
                (category) => category.name,
                (category) => _category = category,
              ),
              _group(
                'Followers',
                FollowerBand.values,
                _band,
                (band) => band.label,
                (band) => _band = band,
              ),
              _group(
                'City',
                widget.viewModel.cities,
                _city,
                (city) => city,
                (city) => _city = city,
              ),
              _group(
                'Language',
                widget.viewModel.languages,
                _language,
                (language) => language,
                (language) => _language = language,
              ),
              _group(
                'Starting price',
                _priceLimits,
                _maxPrice,
                (limit) => 'Up to ${money(limit)}',
                (limit) => _maxPrice = limit,
              ),
            ],
          ),
        ),
      ),
      SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
          child: GradientButton(label: 'Show creators', onPressed: _apply),
        ),
      ),
    ],
  );

  /// Single-choice chips. Tapping the selected chip clears it.
  Widget _group<T>(
    String title,
    List<T> options,
    T? selected,
    String Function(T) labelOf,
    ValueChanged<T?> onChanged,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SizedBox(height: 14),
      Text(title, style: context.text.titleMedium),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          for (final option in options)
            ChoiceChip(
              label: Text(labelOf(option)),
              selected: option == selected,
              onSelected: (on) => setState(() => onChanged(on ? option : null)),
            ),
        ],
      ),
    ],
  );
}
