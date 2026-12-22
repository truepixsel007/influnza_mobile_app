import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/constants/app_assets.dart';
import 'confirm_dialog.dart';

/// The tabs the user came through, so back can retrace them. Each tab is
/// kept once, and reaching [home] starts over: there, back leaves the app.
class TabHistory<T> {
  TabHistory(this.home);

  final T home;
  final _past = <T>[];

  /// Notes a move from the tab [from] to the tab [to].
  void moved({required T from, required T to}) {
    if (from == to) return;
    if (to == home) return _past.clear();
    _past
      ..remove(from)
      ..remove(to)
      ..add(from);
  }

  /// The tab to go back to from [current], or null on [home].
  T? before(T current) => current == home ? null : _past.lastOrNull ?? home;

  /// Takes [before]'s tab off the history once the user has gone back to it.
  void wentBack() {
    if (_past.isNotEmpty) _past.removeLast();
  }
}

/// Handles the system back button on a main screen, which has no page under
/// it. Back goes to the previous tab; on the first tab it asks before
/// closing the app. iOS has no back button there, so nothing changes on it.
class MainScreenBack extends StatefulWidget {
  const MainScreenBack({super.key, required this.onBack, required this.child});

  /// Goes to the previous tab. False when there is none.
  final bool Function() onBack;
  final Widget child;

  @override
  State<MainScreenBack> createState() => _MainScreenBackState();
}

class _MainScreenBackState extends State<MainScreenBack> {
  Future<void> _back() async {
    if (widget.onBack()) return;
    final leave = await showConfirmDialog(
      context,
      icon: Icons.exit_to_app_rounded,
      title: 'Exit ${AppStrings.brand}?',
      message: 'Do you want to close the app?',
      confirmLabel: 'Exit',
    );
    if (leave) await SystemNavigator.pop();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _back();
    },
    child: widget.child,
  );
}
