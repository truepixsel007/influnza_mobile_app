import 'package:flutter/material.dart';

import '../../core/navigation/app_navigation.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../models/user_role.dart';
import '../../viewmodels/onboarding_view_model.dart';
import '../../widgets/app_art.dart';
import '../../widgets/app_background.dart';
import '../../widgets/brand.dart';
import '../../widgets/glossy_icon.dart';
import '../../widgets/gradient_button.dart';
import '../../widgets/hero_carousel.dart';
import '../../widgets/status_widgets.dart';
import '../auth/phone_login_screen.dart';
import '../../widgets/glass_panel.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _viewModel = OnboardingViewModel();
  final _controller = PageController();

  @override
  void dispose() {
    _controller.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  void _next() => _controller.nextPage(
    duration: const Duration(milliseconds: 420),
    curve: Curves.easeOutCubic,
  );

  void _previous() => _controller.previousPage(
    duration: const Duration(milliseconds: 420),
    curve: Curves.easeOutCubic,
  );

  /// Opens over this screen, so back returns here.
  void _openLogin(UserRole role) =>
      context.push<void>(PhoneLoginScreen(initialRole: role));

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _viewModel,
    // Back steps through the pages, and leaves only from the first.
    builder: (context, child) => PopScope(
      canPop: _viewModel.index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _previous();
      },
      child: child!,
    ),
    child: Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: ResponsiveBody(
            maxWidth: 520,
            child: ListenableBuilder(
              listenable: _viewModel,
              builder: (context, _) => Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(22, 8, 10, 0),
                    child: Row(
                      children: [
                        const Expanded(
                          child: BrandLockup(
                            tagline: 'Connect. Collaborate. Influence.',
                            markSize: 40,
                          ),
                        ),
                        TextButton(
                          onPressed: () => _openLogin(UserRole.creator),
                          child: const Text('Skip'),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: PageView.builder(
                      controller: _controller,
                      itemCount: OnboardingViewModel.pages.length,
                      onPageChanged: _viewModel.showPage,
                      itemBuilder: (context, index) =>
                          _OnboardingPageView(index: index),
                    ),
                  ),
                  const SizedBox(height: 14),
                  PageDots(
                    count: OnboardingViewModel.pages.length,
                    index: _viewModel.index,
                  ),
                  const SizedBox(height: 18),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                    child: AnimatedSize(
                      duration: const Duration(milliseconds: 280),
                      curve: Curves.easeOutCubic,
                      alignment: Alignment.bottomCenter,
                      child: _viewModel.isLast
                          ? _buildRoleButtons()
                          : GradientButton(
                              label: 'Next',
                              trailingIcon: Icons.arrow_forward_rounded,
                              onPressed: _next,
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _buildRoleButtons() => Column(
    children: [
      GradientButton(
        label: 'I’m a creator',
        trailingIcon: Icons.arrow_forward_rounded,
        onPressed: () => _openLogin(UserRole.creator),
      ),
      const SizedBox(height: 12),
      SizedBox(
        width: double.infinity,
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(56),
            foregroundColor: context.colors.accent,
            textStyle: AppTypography.style(size: 16.5, weight: FontWeight.w700),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
          ),
          onPressed: () => _openLogin(UserRole.buyer),
          child: const Text('I want to book creators'),
        ),
      ),
    ],
  );
}

const _features = [
  [
    (Icons.sell_rounded, IconTone.pink, 'Set your\nprice'),
    (Icons.verified_rounded, IconTone.purple, 'Verified\nprofile'),
    (Icons.campaign_rounded, IconTone.green, 'Brand\ncampaigns'),
  ],
  [
    (Icons.post_add_rounded, IconTone.blue, 'Post your\nneeds'),
    (Icons.insights_rounded, IconTone.purple, 'Real\nengagement'),
    (Icons.local_offer_rounded, IconTone.orange, 'Multi-creator\nsavings'),
  ],
  [
    (Icons.lock_rounded, IconTone.green, 'Payment\nheld safely'),
    (Icons.fact_check_rounded, IconTone.blue, 'Approve\nthe draft'),
    (Icons.star_rounded, IconTone.orange, 'Rate and\nreview'),
  ],
];

class _OnboardingPageView extends StatelessWidget {
  const _OnboardingPageView({required this.index});

  final int index;

  @override
  Widget build(BuildContext context) {
    final page = OnboardingViewModel.pages[index];
    // The art takes the space the copy leaves; on short screens or with large
    // text it stops shrinking and the page scrolls instead.
    return LayoutBuilder(
      builder: (context, constraints) {
        // In landscape the art goes beside the copy, which would otherwise
        // start below the screen.
        final wide =
            constraints.maxHeight < 330 &&
            constraints.maxWidth > constraints.maxHeight * 1.2;
        final art = Stack(
          alignment: Alignment.bottomCenter,
          children: [
            FractionallySizedBox(
              alignment: Alignment.bottomCenter,
              widthFactor: 1,
              heightFactor: 0.86,
              child: GlassPanel(
                borderRadius: BorderRadius.circular(48),
                gradient: context.colors.heroGradient,
                child: const SizedBox.expand(),
              ),
            ),
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(46),
              ),
              child: SizedBox.expand(
                child: ArtImage(page.asset, alignment: Alignment.bottomCenter),
              ),
            ),
          ],
        );
        final copy = Column(
          children: [
            StatusPill(page.audience),
            const SizedBox(height: 12),
            Text(
              page.title,
              textAlign: TextAlign.center,
              style: context.text.headlineMedium,
            ),
            const SizedBox(height: 10),
            Text(
              page.body,
              textAlign: TextAlign.center,
              style: context.text.bodyLarge.muted(context),
            ),
            const SizedBox(height: 18),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (icon, tone, label) in _features[index])
                  Expanded(
                    child: Column(
                      children: [
                        GlossyIcon(icon, tone: tone, size: 44),
                        const SizedBox(height: 8),
                        Text(
                          label,
                          textAlign: TextAlign.center,
                          style: context.text.labelMedium,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        );
        if (wide) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              children: [
                Expanded(flex: 2, child: art),
                const SizedBox(width: 20),
                Expanded(
                  flex: 3,
                  child: Center(child: SingleChildScrollView(child: copy)),
                ),
              ],
            ),
          );
        }
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              SizedBox(
                height:
                    (constraints.maxHeight -
                            300 * MediaQuery.textScalerOf(context).scale(1))
                        .clamp(150.0, 460.0),
                child: art,
              ),
              const SizedBox(height: 8),
              copy,
            ],
          ),
        );
      },
    );
  }
}
