import 'package:flutter/material.dart';

import 'liquid_glass.dart';

/// Holds a screen's main button at the bottom, above the system inset, on
/// glass that the page scrolls under. The scaffold needs `extendBody`, and
/// the page has to end with a [BottomBarSpace].
class BottomActionBar extends StatelessWidget {
  const BottomActionBar({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => LiquidGlass(
    borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
    edgeToEdge: true,
    child: Material(
      type: MaterialType.transparency,
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
              child: child,
            ),
          ),
        ),
      ),
    ),
  );
}

/// Room at the end of a page for the bar that floats over it, so the last
/// line can scroll clear of the glass.
class BottomBarSpace extends StatelessWidget {
  const BottomBarSpace({super.key});

  @override
  Widget build(BuildContext context) =>
      SizedBox(height: MediaQuery.paddingOf(context).bottom);
}
