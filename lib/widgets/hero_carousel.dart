import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';
import 'app_art.dart';
import 'gradient_button.dart';
import 'glass_panel.dart';

class HeroSlide {
  const HeroSlide({
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    required this.onAction,
    required this.asset,
  });

  final String title;
  final String subtitle;
  final String actionLabel;
  final VoidCallback onAction;
  final String asset;
}

/// Swipeable banner with 3D art, used at the top of both home screens.
class HeroCarousel extends StatefulWidget {
  const HeroCarousel({super.key, required this.slides});

  final List<HeroSlide> slides;

  @override
  State<HeroCarousel> createState() => _HeroCarouselState();
}

class _HeroCarouselState extends State<HeroCarousel> {
  final _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    return Column(
      children: [
        SizedBox(
          height: 158 + (textScale - 1).clamp(0.0, 1.0) * 110,
          child: PageView(
            controller: _controller,
            clipBehavior: Clip.none,
            onPageChanged: (page) => setState(() => _page = page),
            children: [
              for (final slide in widget.slides)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: _HeroCard(slide),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        PageDots(count: widget.slides.length, index: _page),
      ],
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard(this.slide);

  final HeroSlide slide;

  @override
  Widget build(BuildContext context) => GlassPanel(
    borderRadius: BorderRadius.circular(AppRadii.hero),
    gradient: context.colors.heroGradient,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.hero),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          return Stack(
            children: [
              Positioned(
                right: -width * 0.12,
                bottom: -70,
                child: Container(
                  width: 260,
                  height: 260,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        context.colors.surface.withValues(
                          alpha: 0.85 - 0.6 * context.colors.darkness,
                        ),
                        AppColors.primary.withValues(alpha: 0.12),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 2,
                top: 8,
                bottom: 0,
                width: (width * 0.46).clamp(0, 250),
                child: ArtImage(slide.asset, alignment: Alignment.bottomRight),
              ),
              Positioned(
                left: 18,
                top: 10,
                bottom: 10,
                width: width * 0.52,
                // Shrinks the copy rather than overflowing on very small phones.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: SizedBox(
                    width: width * 0.52,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          slide.title,
                          style: context.text.headlineSmall?.copyWith(
                            fontSize: 19,
                          ),
                        ),
                        const SizedBox(height: 4),
                        ConstrainedBox(
                          constraints: BoxConstraints(maxWidth: width * 0.4),
                          child: Text(
                            slide.subtitle,
                            style: context.text.bodyMedium?.copyWith(
                              color: context.colors.navIdle,
                              fontSize: 12.5,
                              height: 1.3,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: GradientButton(
                            label: slide.actionLabel,
                            trailingIcon: Icons.arrow_forward_rounded,
                            onPressed: slide.onAction,
                            compact: true,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}

class PageDots extends StatelessWidget {
  const PageDots({super.key, required this.count, required this.index});

  final int count;
  final int index;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Page ${index + 1} of $count',
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: i == index ? 22 : 7,
            height: 7,
            decoration: BoxDecoration(
              gradient: i == index ? AppColors.buttonGradient : null,
              color: i == index ? null : context.colors.pageDot,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
      ],
    ),
  );
}
