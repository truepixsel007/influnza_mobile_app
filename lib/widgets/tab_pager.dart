import 'package:flutter/material.dart';

/// The pages behind a bottom bar, side by side: swipe left or right to move
/// between tabs, or set [index] (from a tap on the bar) to slide there.
///
/// Every page keeps its state and scroll position once it has been opened.
/// Pass the same [controller] to the bar so its highlight follows the finger.
class TabPager extends StatefulWidget {
  const TabPager({
    super.key,
    required this.controller,
    required this.index,
    required this.onSwiped,
    required this.children,
  });

  final PageController controller;

  /// The page to show. Changing it slides to that page.
  final int index;

  /// Called when the user swipes to another page, but not when [index]
  /// changes.
  final ValueChanged<int> onSwiped;
  final List<Widget> children;

  @override
  State<TabPager> createState() => _TabPagerState();
}

class _TabPagerState extends State<TabPager> {
  PageController get _controller => widget.controller;

  /// The page the user is on, or is being taken to.
  late int _page = widget.index;

  /// Counts slides started from [TabPager.index]. Pages passed on the way
  /// are not swipes, so they are not reported.
  int _slide = 0;
  bool _sliding = false;

  @override
  void initState() {
    super.initState();
    // The tab may have changed before the pages were first built.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _controller.hasClients) _controller.jumpToPage(_page);
    });
  }

  @override
  void didUpdateWidget(TabPager oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.index != _page) _slideTo(widget.index);
  }

  Future<void> _slideTo(int page) async {
    _page = page;
    if (!_controller.hasClients) return;
    final run = ++_slide;
    _sliding = true;
    // A farther tab takes a little longer, so every page stays readable.
    final distance = (_controller.page ?? page.toDouble()) - page;
    final ms = (300 + 60 * distance.abs()).clamp(300, 460).round();
    await _controller.animateToPage(
      page,
      duration: Duration(milliseconds: ms),
      curve: Curves.easeOutCubic,
    );
    if (run == _slide) _sliding = false;
  }

  void _report(int page) {
    if (page == _page) return;
    _page = page;
    widget.onSwiped(page);
  }

  @override
  Widget build(BuildContext context) =>
      NotificationListener<ScrollEndNotification>(
        // A swipe can stop on any page, even one that interrupted a slide.
        onNotification: (notification) {
          if (notification.depth == 0 && _controller.hasClients) {
            _sliding = false;
            _report(_controller.page!.round());
          }
          return false;
        },
        child: PageView(
          controller: _controller,
          onPageChanged: (page) {
            if (!_sliding) _report(page);
          },
          children: [
            for (var i = 0; i < widget.children.length; i++)
              _KeepAlivePage(
                child: ListenableBuilder(
                  listenable: _controller,
                  // Pages out of sight stop their animations.
                  builder: (context, child) =>
                      TickerMode(enabled: _isInView(i), child: child!),
                  child: widget.children[i],
                ),
              ),
          ],
        ),
      );

  bool _isInView(int page) {
    if (!_controller.hasClients || !_controller.position.hasContentDimensions) {
      return page == _page;
    }
    return (_controller.page! - page).abs() < 1;
  }
}

/// Keeps a page alive when it is swiped out of view.
class _KeepAlivePage extends StatefulWidget {
  const _KeepAlivePage({required this.child});

  final Widget child;

  @override
  State<_KeepAlivePage> createState() => _KeepAlivePageState();
}

class _KeepAlivePageState extends State<_KeepAlivePage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}
