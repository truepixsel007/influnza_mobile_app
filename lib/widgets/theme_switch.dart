import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_scope.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';
import 'glossy_icon.dart';
import 'soft_card.dart';

/// For the icon buttons in the home header, which sit close together.
final headerIconStyle = IconButton.styleFrom(
  minimumSize: const Size(40, 44),
  padding: EdgeInsets.zero,
  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
);

/// Switches the whole app between light and dark mode. Shows the mode that
/// is on: a sun for light, a moon for dark, turning from one to the other.
class ThemeSwitch extends StatelessWidget {
  const ThemeSwitch({super.key});

  static const _sun = Color(0xFFF59E0B);

  @override
  Widget build(BuildContext context) {
    final theme = AppScope.of(context).theme;
    return ListenableBuilder(
      listenable: theme,
      builder: (context, _) {
        final dark = theme.isDark;
        return IconButton(
          tooltip: dark ? 'Switch to light mode' : 'Switch to dark mode',
          style: headerIconStyle,
          onPressed: () {
            HapticFeedback.selectionClick();
            theme.toggle();
          },
          icon: AnimatedSwitcher(
            duration: AppTheme.switchDuration,
            transitionBuilder: (child, animation) => RotationTransition(
              turns: animation.drive(
                Tween(
                  begin: 0.6,
                  end: 1.0,
                ).chain(CurveTween(curve: Curves.easeOutCubic)),
              ),
              child: ScaleTransition(
                scale: animation.drive(CurveTween(curve: Curves.easeOutBack)),
                child: FadeTransition(
                  opacity: animation.drive(
                    CurveTween(curve: const Interval(0, 0.6)),
                  ),
                  child: child,
                ),
              ),
            ),
            child: Icon(
              dark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
              key: ValueKey(dark),
              size: 25,
              color: dark ? context.colors.accent : _sun,
            ),
          ),
        );
      },
    );
  }
}

/// The same switch as a labelled row, for the top of a `MenuCard`.
class DarkModeRow extends StatelessWidget {
  const DarkModeRow({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = AppScope.of(context).theme;
    return ListenableBuilder(
      listenable: theme,
      builder: (context, _) {
        void toggle() {
          HapticFeedback.selectionClick();
          theme.toggle();
        }

        return MergeSemantics(
          child: InkWell(
            onTap: toggle,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
              child: Row(
                children: [
                  GlossyIcon(
                    theme.isDark
                        ? Icons.dark_mode_rounded
                        : Icons.light_mode_rounded,
                    tone: theme.isDark ? IconTone.purple : IconTone.orange,
                    size: 32,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text('Dark mode', style: context.text.titleMedium),
                  ),
                  Switch(
                    value: theme.isDark,
                    activeTrackColor: AppColors.primary,
                    activeThumbColor: Colors.white,
                    inactiveTrackColor: context.colors.lavender,
                    inactiveThumbColor: context.colors.accent,
                    trackOutlineColor: WidgetStatePropertyAll(
                      context.colors.outline,
                    ),
                    onChanged: (_) => toggle(),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// [DarkModeRow] in a card of its own.
class DarkModeCard extends StatelessWidget {
  const DarkModeCard({super.key});

  @override
  Widget build(BuildContext context) =>
      const SoftCard(padding: EdgeInsets.zero, child: DarkModeRow());
}
