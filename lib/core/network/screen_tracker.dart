import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Names a page's route after its widget, for the debug log. Release builds
/// leave the route unnamed.
RouteSettings? screenSettings(Widget page) =>
    kDebugMode ? RouteSettings(name: '${page.runtimeType}') : null;

/// Knows which screen is open, and counts the API calls made on it.
///
/// Used only by the debug log. In release builds every method does nothing.
class ScreenTracker {
  ScreenTracker({required this.onEvent});

  /// Told each time a screen opens, comes back, or is refreshed.
  final void Function(String screen, String event) onEvent;

  final _open = <_Screen>[];
  final _totals = <String, int>{};
  final _recent = <String, _Recent>{};

  String? _event;
  final _sinceEvent = Stopwatch();

  /// Calls this soon after an event are put down to it.
  static const _eventReach = Duration(seconds: 1);

  /// The same call again within this time is a duplicate.
  static const _duplicateReach = Duration(seconds: 5);

  /// The open screen, such as `BuyerHomeScreen › cart`.
  String get current => _open.isEmpty ? 'App start' : _open.last.label;

  // --------------------------------------------------------------- events

  void _happened(String event) {
    _event = event;
    _sinceEvent
      ..reset()
      ..start();
    // Loading again is expected now, so it is not a duplicate.
    _recent.clear();
    onEvent(current, event);
  }

  /// Runs [change], and tells of the screen it brought up, if any.
  void _changing(String event, VoidCallback change) {
    final before = _open.lastOrNull;
    change();
    final now = _open.lastOrNull;
    if (now != null && now != before) _happened(event);
  }

  /// Another tab of the open screen was picked. Null for its first tab.
  void tab(String? name) {
    if (!kDebugMode || _open.isEmpty || _open.last.tab == name) return;
    _open.last.tab = name;
    _happened('tab opened');
  }

  /// [load], noted as a pull to refresh when it runs.
  Future<void> Function() onRefresh(Future<void> Function() load) {
    if (!kDebugMode) return load;
    return () {
      _happened('pulled to refresh');
      return load();
    };
  }

  /// [retry], noted as a tap on "Try again" when it runs.
  VoidCallback onRetry(VoidCallback retry) {
    if (!kDebugMode) return retry;
    return () {
      _happened('tapped Try again');
      retry();
    };
  }

  // ---------------------------------------------------------------- calls

  /// Counts a call to [api], such as `GET /orders/:id`. [fingerprint] tells
  /// apart calls to the same API that ask for different things.
  ScreenCall record(int number, String api, String fingerprint) {
    int count(Map<String, int> counts, String key) =>
        counts.update(key, (n) => n + 1, ifAbsent: () => 1);
    final total = count(_totals, api);
    // Tabs of one screen count apart.
    final here = _open.isEmpty
        ? total
        : count(_open.last.counts, '$current $api');

    final earlier = _recent[fingerprint];
    final repeats =
        earlier != null &&
        (earlier.inFlight || earlier.age.elapsed < _duplicateReach);
    // Saving something is a good reason to load again.
    if (!api.startsWith('GET ')) {
      _recent.removeWhere((key, _) => key.startsWith('GET '));
    }
    _recent[fingerprint] = _Recent(number);

    final event = _event;
    return ScreenCall(
      screen: current,
      trigger: event != null && _sinceEvent.elapsed < _eventReach
          ? event
          : null,
      here: here,
      total: total,
      duplicateOf: repeats ? earlier.number : null,
      duplicateAfter: repeats ? earlier.age.elapsed : null,
      // Calls belong in initState or a callback. One made while widgets are
      // being built is repeated by every rebuild.
      whileBuilding:
          SchedulerBinding.instance.schedulerPhase ==
          SchedulerPhase.persistentCallbacks,
    );
  }

  /// Call [number] ended. One that [failed] may be tried again freely.
  void ended(int number, String fingerprint, {required bool failed}) {
    final recent = _recent[fingerprint];
    if (recent == null || recent.number != number) return;
    if (failed) {
      _recent.remove(fingerprint);
    } else {
      recent.inFlight = false;
    }
  }

  @visibleForTesting
  void reset() {
    _open.clear();
    _totals.clear();
    _recent.clear();
    _event = null;
  }
}

/// Where and why one API call was made, and how often before.
class ScreenCall {
  const ScreenCall({
    required this.screen,
    required this.trigger,
    required this.here,
    required this.total,
    required this.duplicateOf,
    required this.duplicateAfter,
    required this.whileBuilding,
  });

  final String screen;

  /// What had just happened on the screen, or null when nothing had: then a
  /// tap or an earlier call's answer led to this one.
  final String? trigger;

  /// Calls to this API on this screen since it opened, this one included.
  final int here;

  /// Calls to this API since the app started, this one included.
  final int total;

  /// The number of the call this one needlessly repeats.
  final int? duplicateOf;
  final Duration? duplicateAfter;
  final bool whileBuilding;
}

class _Screen {
  _Screen(this.route, this.name);

  final Route<dynamic> route;
  final String name;
  final counts = <String, int>{};
  String? tab;

  String get label => tab == null ? name : '$name › $tab';
}

class _Recent {
  _Recent(this.number);

  final int number;
  final age = Stopwatch()..start();
  bool inFlight = true;
}

/// Tells [tracker] which page is on top. Sheets and dialogs have no name and
/// count as part of the page under them.
class ScreenObserver extends NavigatorObserver {
  ScreenObserver(this.tracker, {required this.home});

  final ScreenTracker tracker;

  /// The name of the app's first screen, whose route is always `/`.
  final String home;

  _Screen? _screen(Route<dynamic> route) => switch (route.settings.name) {
    null => null,
    '/' => _Screen(route, home),
    final name => _Screen(route, name),
  };

  void _remove(Route<dynamic> route) =>
      tracker._open.removeWhere((screen) => screen.route == route);

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    final screen = _screen(route);
    if (screen == null) return;
    tracker._changing('opened', () => tracker._open.add(screen));
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    final screen = newRoute == null ? null : _screen(newRoute);
    tracker._changing('opened', () {
      if (oldRoute != null) _remove(oldRoute);
      if (screen != null) tracker._open.add(screen);
    });
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      tracker._changing('came back', () => _remove(route));

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      tracker._changing('came back', () => _remove(route));
}
