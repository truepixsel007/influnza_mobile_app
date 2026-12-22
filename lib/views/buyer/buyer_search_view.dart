import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderAbstractViewport;

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../models/catalog.dart';
import '../../models/creator_listing.dart';
import '../../viewmodels/base_view_model.dart';
import '../../viewmodels/buyer_view_model.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/home_widgets.dart';
import '../../widgets/motion.dart';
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

  final _chipKeys = <String?, GlobalKey>{};
  late String? _shownNiche = _viewModel.filter.niche?.slug;

  BuyerViewModel get _viewModel => widget.viewModel;

  GlobalKey _chipKey(Niche? niche) =>
      _chipKeys.putIfAbsent(niche?.slug, GlobalKey.new);

  void _selectNiche(Niche? niche) {
    final filter = _viewModel.filter;
    if (filter.niche?.slug == niche?.slug) return;
    _viewModel.updateFilter(filter.withNiche(niche));
  }

  /// Scrolls the row of categories to the selected one, which may be out of
  /// view when it was picked on Home.
  void _showSelectedChip() {
    final slug = _viewModel.filter.niche?.slug;
    if (slug == _shownNiche) return;
    _shownNiche = slug;
    afterThisFrame(this, () {
      final chip = _chipKeys[slug]?.currentContext;
      if (chip == null) return;
      final row = Scrollable.of(chip).position;
      final box = chip.findRenderObject()!;
      final viewport = RenderAbstractViewport.of(box);
      // A tab in full view stays put, so that a tap does not move the row
      // away from under the finger.
      if (row.pixels >= viewport.getOffsetToReveal(box, 1).offset &&
          row.pixels <= viewport.getOffsetToReveal(box, 0).offset) {
        return;
      }
      // Only the row itself: the page keeps its place.
      row.ensureVisible(
        box,
        alignment: 0.5,
        duration: AppMotion.reduced(context) ? Duration.zero : AppMotion.swap,
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  void didUpdateWidget(BuyerSearchView oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The filter can be reset from the home tab.
    final query = _viewModel.filter.query;
    if (_queryController.text != query) _queryController.text = query;
    _showSelectedChip();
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
                onChanged: (query) => _viewModel.updateFilter(
                  _viewModel.filter.withQuery(query),
                ),
                decoration: InputDecoration(
                  hintText: 'Search creators',
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    color: context.colors.accent,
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
                  backgroundColor: context.colors.field,
                  side: BorderSide(color: context.colors.outline),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadii.field),
                  ),
                ),
                icon: Icon(
                  Icons.tune_rounded,
                  color: context.colors.accent,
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
                    key: _chipKey(niche),
                    label: Text(niche?.label ?? 'All'),
                    selected: filter.niche?.slug == niche?.slug,
                    onSelected: (_) => _selectNiche(niche),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        if (_viewModel.searchStatus == LoadStatus.loading && results.isEmpty)
          CreatorGrid.loading
        else if (_viewModel.searchStatus == LoadStatus.failed && results.isEmpty)
          LoadFailedView(message: _viewModel.searchError, onRetry: _viewModel.search)
        else if (results.isEmpty)
          EmptyState(
            title: 'No creators match',
            message: 'Try fewer filters or a different search.',
            scene: EmptyScene.search,
            actionLabel: 'Clear filters',
            onAction: _viewModel.clearFilters,
          )
        else ...[
          Text(
            '${_viewModel.total} ${_viewModel.total == 1 ? 'creator' : 'creators'}',
            style: context.text.bodyMedium.muted(context),
          ),
          const SizedBox(height: 8),
          CreatorGrid(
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
