import 'package:flutter/material.dart';

import '../../core/constants/app_assets.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../models/creator_listing.dart';
import '../../viewmodels/base_view_model.dart';
import '../../viewmodels/buyer_view_model.dart';
import '../../widgets/home_widgets.dart';
import '../../widgets/status_widgets.dart';
import 'creator_card.dart';
import 'filter_sheet.dart';

class BuyerSearchView extends StatefulWidget {
  const BuyerSearchView({
    super.key,
    required this.viewModel,
    required this.onOpenCreator,
  });

  final BuyerViewModel viewModel;
  final ValueChanged<CreatorListing> onOpenCreator;

  @override
  State<BuyerSearchView> createState() => _BuyerSearchViewState();
}

class _BuyerSearchViewState extends State<BuyerSearchView> {
  late final _queryController = TextEditingController(
    text: widget.viewModel.filter.query,
  );

  BuyerViewModel get _viewModel => widget.viewModel;

  @override
  void didUpdateWidget(BuyerSearchView oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The filter can be reset from the home tab.
    final query = _viewModel.filter.query;
    if (_queryController.text != query) _queryController.text = query;
  }

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  Future<void> _openFilters() async {
    FocusScope.of(context).unfocus();
    final filter = await showFilterSheet(context, _viewModel);
    if (filter != null) _viewModel.updateFilter(filter);
  }

  @override
  Widget build(BuildContext context) {
    final filter = _viewModel.filter;
    final results = _viewModel.results;
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    return TabPage(
      title: 'Find creators',
      onRefresh: _viewModel.search,
      onNearEnd: _viewModel.hasMore ? _viewModel.loadMore : null,
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _queryController,
                textInputAction: TextInputAction.search,
                onChanged: (query) =>
                    _viewModel.updateFilter(filter.withQuery(query)),
                decoration: const InputDecoration(
                  hintText: 'Search creators',
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    color: AppColors.primaryDeep,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Badge.count(
              count: filter.activeCount,
              isLabelVisible: filter.activeCount > 0,
              backgroundColor: AppColors.pinkDeep,
              child: IconButton(
                tooltip: 'Filters',
                onPressed: _openFilters,
                style: IconButton.styleFrom(
                  fixedSize: const Size.square(56),
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: AppColors.outline),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadii.field),
                  ),
                ),
                icon: const Icon(
                  Icons.tune_rounded,
                  color: AppColors.primaryDeep,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: Row(
            children: [
              for (final niche in [null, ..._viewModel.niches])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(niche?.label ?? 'All'),
                    selected: filter.niche?.slug == niche?.slug,
                    onSelected: (_) =>
                        _viewModel.updateFilter(filter.withNiche(niche)),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        if (_viewModel.searchStatus == LoadStatus.loading && results.isEmpty)
          const Padding(padding: EdgeInsets.all(48), child: LoadingView())
        else if (_viewModel.searchStatus == LoadStatus.failed && results.isEmpty)
          LoadFailedView(message: _viewModel.searchError, onRetry: _viewModel.search)
        else if (results.isEmpty)
          EmptyState(
            title: 'No creators match',
            message: 'Try fewer filters or a different search.',
            asset: AppAssets.creatorCamera,
            actionLabel: 'Clear filters',
            onAction: _viewModel.clearFilters,
          )
        else ...[
          Text(
            '${_viewModel.total} ${_viewModel.total == 1 ? 'creator' : 'creators'}',
            style: context.text.bodyMedium.muted,
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 220,
              mainAxisExtent: 204 + (textScale - 1).clamp(0.0, 1.0) * 70,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
            ),
            itemCount: results.length,
            itemBuilder: (context, index) {
              final creator = results[index];
              return CreatorCard(
                creator: creator,
                isSaved: _viewModel.isSaved(creator.id),
                onTap: () => widget.onOpenCreator(creator),
                onToggleSaved: () => _viewModel.toggleSaved(creator.id),
              );
            },
          ),
          if (_viewModel.isLoadingMore)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_viewModel.hasMore)
            Center(
              child: TextButton(
                onPressed: _viewModel.loadMore,
                child: const Text('Show more'),
              ),
            )
          else if (_viewModel.searchError case final error?)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: NoticeBanner(error, icon: Icons.cloud_off_rounded, tone: PillTone.amber),
            ),
        ],
      ],
    );
  }
}
