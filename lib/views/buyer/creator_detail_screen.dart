import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/navigation/app_navigation.dart';
import '../../core/network/api_logger.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/creator_listing.dart';
import '../../models/service_offering.dart';
import '../../viewmodels/base_view_model.dart';
import '../../viewmodels/buyer_view_model.dart';
import '../../viewmodels/creator_details_view_model.dart';
import '../../widgets/app_art.dart';
import '../../widgets/app_background.dart';
import '../../widgets/bottom_action_bar.dart';
import '../../widgets/category_visuals.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/expandable_text.dart';
import '../../widgets/glossy_icon.dart';
import '../../widgets/gradient_button.dart';
import '../../widgets/motion.dart';
import '../../widgets/segmented_tabs.dart';
import '../../widgets/skeleton.dart';
import '../../widgets/social_icon.dart';
import '../../widgets/soft_card.dart';
import '../../widgets/status_widgets.dart';
import '../auth/sign_in_sheet.dart';
import 'creator_card.dart';
import 'creator_profile_tabs.dart';
import '../../widgets/adaptive_rows.dart';

/// Masked creator profile, from `/discovery/creators/{id}`. Pops with true
/// when the brand opens the cart.
class CreatorDetailScreen extends StatefulWidget {
  const CreatorDetailScreen({
    super.key,
    required this.creator,
    required this.viewModel,
  });

  /// The search result, shown while the full profile loads.
  final CreatorListing creator;
  final BuyerViewModel viewModel;

  @override
  State<CreatorDetailScreen> createState() => _CreatorDetailScreenState();
}

class _CreatorDetailScreenState extends State<CreatorDetailScreen> {
  late final _profile = CreatorDetailsViewModel(
    AppScope.of(context).buyer,
    widget.creator.id,
  )..load();

  /// The loaded profile once there is one, else the search result.
  CreatorListing get _creator =>
      _profile.detailsOrNull?.creator.withFallback(widget.creator) ?? widget.creator;

  @override
  void dispose() {
    _profile.dispose();
    super.dispose();
  }

  Future<void> _add(ServiceOffering service) async {
    final dependencies = AppScope.of(context);
    if (!dependencies.session.isSignedIn) {
      return showBuyerSignInSheet(
        context,
        title: 'Sign in to book',
        message:
            'Browsing is open to everyone. You need an account to add '
            'creators to your cart.',
      );
    }
    final error = await dependencies.cart.add(service.id);
    if (!mounted) return;
    context.showMessage(error ?? 'Added to your cart.');
  }

  @override
  Widget build(BuildContext context) {
    final cart = AppScope.of(context).cart;
    return ListenableBuilder(
      listenable: Listenable.merge([cart, widget.viewModel, _profile]),
      builder: (context, _) => Scaffold(
        extendBody: true,
        body: AppBackground(
          child: ResponsiveBody(
            child: RefreshIndicator(
              onRefresh: ApiLogger.screens.onRefresh(_profile.load),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 16),
                children: [
                  _Header(
                    creator: _creator,
                    isSaved: widget.viewModel.isSaved(_creator.id),
                    onToggleSaved: () => widget.viewModel.toggleSaved(_creator.id),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _Identity(_creator),
                        if (_creator.bio.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          ExpandableText(
                            _creator.bio,
                            style: context.text.bodyMedium.muted(context),
                          ),
                        ],
                        const SizedBox(height: 10),
                        _Categories(_creator),
                        const SizedBox(height: 12),
                        if (SocialStatsCard.showsFor(_creator.socials)) ...[
                          SocialStatsCard(_creator.socials),
                          const SizedBox(height: 12),
                        ],
                        SegmentedTabs<ProfileTab>(
                          values: ProfileTab.values,
                          selected: _profile.tab,
                          labelOf: (tab) => tab.label,
                          onSelected: _profile.showTab,
                        ),
                        const SizedBox(height: 12),
                        AnimatedSwitcher(
                          duration: AppMotion.reduced(context)
                              ? Duration.zero
                              : AppMotion.swap,
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: const Interval(0.5, 1),
                          layoutBuilder: (current, previous) => Stack(
                            alignment: Alignment.topCenter,
                            children: [...previous, ?current],
                          ),
                          child: KeyedSubtree(
                            key: ValueKey((_profile.status, _profile.tab)),
                            child: _tabContent(),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const BottomBarSpace(),
                ],
              ),
            ),
          ),
        ),
        bottomNavigationBar: BottomActionBar(
          child: cart.isEmpty
              ? _StartingPrice(_creator)
              : GradientButton(
                  label: 'View cart · ${money(cart.cart.totalPaise)}',
                  trailingIcon: Icons.shopping_cart_rounded,
                  onPressed: () => Navigator.pop(context, true),
                ),
        ),
      ),
    );
  }

  Widget _tabContent() => switch (_profile.status) {
    LoadStatus.loading => const Skeleton(child: BoneRowsCard()),
    LoadStatus.failed => LoadFailedView(
      message: _profile.error,
      onRetry: _profile.load,
    ),
    LoadStatus.ready => switch (_profile.tab) {
      ProfileTab.services => _services(),
      ProfileTab.portfolio => PortfolioGrid(_profile.details.portfolio),
      ProfileTab.reviews => ReviewList(_profile.details.reviews),
      ProfileTab.about => AboutCard(creator: _creator, details: _profile.details),
    },
  };

  Widget _services() {
    final cart = AppScope.of(context).cart;
    final services = _profile.details.services
        .where((s) => s.status == ServiceStatus.active)
        .toList();
    if (services.isEmpty) {
      return const EmptyNote(
        'This creator has no services open for booking right now.',
        icon: Icons.event_busy_rounded,
      );
    }
    return SoftCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Column(
        children: [
          for (final (i, service) in services.indexed) ...[
            if (i > 0) const Divider(),
            _ServiceRow(
              service: service,
              inCart: cart.contains(service.id),
              busy: cart.isBusy(service.id),
              onAdd: () => _add(service),
            ),
          ],
        ],
      ),
    );
  }
}

/// Cover with the avatar hanging over its lower edge.
class _Header extends StatelessWidget {
  const _Header({
    required this.creator,
    required this.isSaved,
    required this.onToggleSaved,
  });

  final CreatorListing creator;
  final bool isSaved;
  final VoidCallback onToggleSaved;

  static const _avatar = 92.0;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final cover = top + 94;
    final (icon, _) = nicheVisual(creator.niche);
    return SizedBox(
      height: cover + _avatar / 2,
      child: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: cover,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(AppRadii.hero),
              ),
              child: DecoratedBox(
                decoration: const BoxDecoration(gradient: AppColors.cover),
                child: Stack(
                  children: [
                    Positioned(
                      right: 24,
                      bottom: -22,
                      child: Transform.rotate(
                        angle: -0.25,
                        child: Icon(
                          icon,
                          size: 124,
                          color: Colors.white.withValues(alpha: 0.2),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: top + 4,
            left: 8,
            child: IconButton(
              tooltip: 'Back',
              style: IconButton.styleFrom(
                backgroundColor: context.colors.surface.withValues(alpha: 0.62),
                side: BorderSide(color: Colors.white.withValues(alpha: 0.45)),
              ),
              onPressed: () => Navigator.maybePop(context),
              icon: Icon(
                Icons.adaptive.arrow_back_rounded,
                size: 20,
                color: context.colors.ink,
              ),
            ),
          ),
          Positioned(
            top: top + 4,
            right: 8,
            child: SaveButton(isSaved: isSaved, onTap: onToggleSaved),
          ),
          Positioned(
            left: 16,
            bottom: 0,
            child: CreatorPortraitHero(
              creatorId: creator.id,
              avatar: creator.avatar,
              child: CharacterAvatar(creator.avatar, size: _avatar),
            ),
          ),
        ],
      ),
    );
  }
}

class _Identity extends StatelessWidget {
  const _Identity(this.creator);

  final CreatorListing creator;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Flexible(
            child: Semantics(
              header: true,
              child: Text(
                creator.displayName,
                style: context.text.headlineSmall,
              ),
            ),
          ),
          const SizedBox(width: 6),
          const Icon(
            Icons.verified_rounded,
            size: 20,
            color: AppColors.primary,
            semanticLabel: 'Verified',
          ),
          if (creator.rating case final rating?) ...[
            const SizedBox(width: 8),
            RatingLabel(rating),
          ],
        ],
      ),
      const SizedBox(height: 4),
      Wrap(
        spacing: 12,
        runSpacing: 4,
        children: [
          if (creator.location.isNotEmpty)
            _fact(context, Icons.location_on_rounded, creator.location),
          if (creator.dealsCompleted case final completed?)
            _fact(
              context,
              Icons.campaign_rounded,
              '$completed completed',
            ),
          _fact(
            context,
            Icons.lock_rounded,
            'Instagram handle unlocks after payment',
          ),
        ],
      ),
    ],
  );

  Widget _fact(BuildContext context, IconData icon, String label) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 15, color: context.colors.accent),
      const SizedBox(width: 4),
      Flexible(child: Text(label, style: context.text.labelMedium)),
    ],
  );
}

class _Categories extends StatelessWidget {
  const _Categories(this.creator);

  final CreatorListing creator;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    clipBehavior: Clip.none,
    child: Row(
      children: [
        for (final (i, niche) in creator.niches.indexed) ...[
          if (i > 0) const SizedBox(width: 6),
          StatusPill(niche.label, icon: nicheVisual(niche).$1),
        ],
        for (final language in creator.languages) ...[
          const SizedBox(width: 6),
          StatusPill(language, tone: PillTone.pink),
        ],
      ],
    ),
  );
}

class _StartingPrice extends StatelessWidget {
  const _StartingPrice(this.creator);

  final CreatorListing creator;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Fills the bar, so the price lines up with the page above it.
        const SizedBox(width: double.infinity),
        Text('Starts at', style: context.text.bodySmall.muted(context)),
        Text(
          creator.startingPricePaise == null
              ? 'See services'
              : money(creator.startingPricePaise!),
          style: context.text.titleLarge,
        ),
      ],
    ),
  );
}

class _ServiceRow extends StatelessWidget {
  const _ServiceRow({
    required this.service,
    required this.inCart,
    required this.busy,
    required this.onAdd,
  });

  final ServiceOffering service;
  final bool inCart;
  final bool busy;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final (icon, tone) = serviceVisual(service.type);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          GlossyIcon(icon, tone: tone, size: 34),
          const SizedBox(width: 12),
          Expanded(
            child: TrailingRow(
              spreadBelow: true,
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        money(service.pricePaise),
                        style: context.text.titleMedium?.copyWith(
                          color: context.colors.accent,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  if (inCart)
                    const StatusPill(
                      'In cart',
                      tone: PillTone.green,
                      icon: Icons.check_rounded,
                    )
                  else
                    GradientButton(
                      label: 'Add',
                      compact: true,
                      isLoading: busy,
                      onPressed: onAdd,
                    ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    service.title.isNotEmpty
                        ? service.title
                        : service.category.name,
                    style: context.text.titleMedium,
                  ),
                  Text(
                    [
                      if (service.deliveryDays != null)
                        dayCount(service.deliveryDays!),
                      if (service.revisionsIncluded != null)
                        '${service.revisionsIncluded} '
                            '${service.revisionsIncluded == 1 ? 'revision' : 'revisions'}',
                    ].join(' · '),
                    style: context.text.bodySmall.muted(context),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
