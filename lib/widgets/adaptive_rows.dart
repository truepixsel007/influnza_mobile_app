import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Text on the left and a price, pill or button on the right. When the
/// [trailing] part would squeeze the text, as on a narrow phone or with large
/// text, it moves to its own line below.
class TrailingRow extends MultiChildRenderObjectWidget {
  TrailingRow({
    super.key,
    required Widget child,
    required Widget trailing,
    this.gap = 8,
    this.minTextWidth = 112,
    this.spreadBelow = false,
    this.alignTop = false,
  }) : super(children: [child, trailing]);

  final double gap;

  /// Least room the text keeps beside [trailing], at the normal text size.
  final double minTextWidth;

  /// Gives [trailing] the full width once it is on its own line.
  final bool spreadBelow;

  /// Lines both up at the top instead of the middle.
  final bool alignTop;

  double _minText(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(minTextWidth);

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderTrailingRow(
    gap,
    _minText(context),
    spreadBelow,
    alignTop,
    Directionality.of(context),
  );

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderTrailingRow).update(
        gap,
        _minText(context),
        spreadBelow,
        alignTop,
        Directionality.of(context),
      );
}

/// Equal columns side by side, such as a pair of buttons. When one of them
/// needs more room than its share, the first takes a line of its own. With
/// [buttons], the last does instead, as it is the main one, and buttons of
/// different heights are centred on each other.
class EqualRow extends MultiChildRenderObjectWidget {
  const EqualRow({
    super.key,
    required super.children,
    this.gap = 12,
    this.runGap = 10,
    this.buttons = false,
  });

  final double gap;
  final double runGap;
  final bool buttons;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderEqualRow(gap, runGap, buttons, Directionality.of(context));

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderEqualRow).update(
        gap,
        runGap,
        buttons,
        Directionality.of(context),
      );
}

class _Slot extends ContainerBoxParentData<RenderBox> {}

typedef _Measure = Size Function(RenderBox child, BoxConstraints constraints);

/// Where each child goes, and the size of them all.
typedef _Placed = ({Size size, List<Offset> offsets});

abstract class _RenderAdaptive extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _Slot>,
        RenderBoxContainerDefaultsMixin<RenderBox, _Slot> {
  _RenderAdaptive(this.direction);

  TextDirection direction;

  _Placed place(double width, _Measure measure);

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _Slot) child.parentData = _Slot();
  }

  static Size _dry(RenderBox child, BoxConstraints c) => child.getDryLayout(c);

  static Size _byIntrinsics(RenderBox child, BoxConstraints c) {
    final width = c.hasTightWidth
        ? c.maxWidth
        : math.min(c.maxWidth, child.getMaxIntrinsicWidth(double.infinity));
    return Size(width, child.getMaxIntrinsicHeight(width));
  }

  double _widthOf(BoxConstraints constraints) => constraints.hasBoundedWidth
      ? constraints.maxWidth
      : constraints.constrainWidth(getMaxIntrinsicWidth(double.infinity));

  @override
  double computeMinIntrinsicHeight(double width) =>
      computeMaxIntrinsicHeight(width);

  @override
  double computeMaxIntrinsicHeight(double width) => place(
    width.isFinite ? width : getMaxIntrinsicWidth(double.infinity),
    _byIntrinsics,
  ).size.height;

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      constraints.constrain(place(_widthOf(constraints), _dry).size);

  @override
  void performLayout() {
    final placed = place(_widthOf(constraints), (child, c) {
      child.layout(c, parentUsesSize: true);
      return child.size;
    });
    size = constraints.constrain(placed.size);
    for (final (i, child) in getChildrenAsList().indexed) {
      final offset = placed.offsets[i];
      (child.parentData! as _Slot).offset = direction == TextDirection.ltr
          ? offset
          : Offset(size.width - offset.dx - child.size.width, offset.dy);
    }
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) =>
      defaultComputeDistanceToFirstActualBaseline(baseline);

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}

class _RenderTrailingRow extends _RenderAdaptive {
  _RenderTrailingRow(
    this._gap,
    this._minText,
    this._spreadBelow,
    this._alignTop,
    super.direction,
  );

  double _gap;
  double _minText;
  bool _spreadBelow;
  bool _alignTop;

  void update(
    double gap,
    double minText,
    bool spreadBelow,
    bool alignTop,
    TextDirection direction,
  ) {
    if (_gap == gap &&
        _minText == minText &&
        _spreadBelow == spreadBelow &&
        _alignTop == alignTop &&
        this.direction == direction) {
      return;
    }
    _gap = gap;
    _minText = minText;
    _spreadBelow = spreadBelow;
    _alignTop = alignTop;
    this.direction = direction;
    markNeedsLayout();
  }

  @override
  _Placed place(double width, _Measure measure) {
    final text = firstChild!;
    final trailing = lastChild!;
    final trailingWidth = trailing.getMaxIntrinsicWidth(double.infinity);
    final room = width - trailingWidth - _gap;
    // Short text needs no more than its own width.
    final needed = math.min(
      _minText,
      text.getMaxIntrinsicWidth(double.infinity),
    );
    if (room >= needed) {
      final end = measure(trailing, BoxConstraints(maxWidth: width - _gap));
      final start = measure(
        text,
        BoxConstraints.tightFor(width: math.max(0, width - end.width - _gap)),
      );
      final height = math.max(start.height, end.height);
      double top(double own) => _alignTop ? 0 : (height - own) / 2;
      return (
        size: Size(width, height),
        offsets: [
          Offset(0, top(start.height)),
          Offset(width - end.width, top(end.height)),
        ],
      );
    }
    final start = measure(text, BoxConstraints.tightFor(width: width));
    final below = measure(
      trailing,
      _spreadBelow
          ? BoxConstraints.tightFor(width: width)
          : BoxConstraints(maxWidth: width),
    );
    return (
      size: Size(width, start.height + 8 + below.height),
      offsets: [Offset.zero, Offset(0, start.height + 8)],
    );
  }

  @override
  double computeMinIntrinsicWidth(double height) => math.max(
    firstChild!.getMinIntrinsicWidth(double.infinity),
    lastChild!.getMinIntrinsicWidth(double.infinity),
  );

  @override
  double computeMaxIntrinsicWidth(double height) =>
      firstChild!.getMaxIntrinsicWidth(double.infinity) +
      _gap +
      lastChild!.getMaxIntrinsicWidth(double.infinity);
}

class _RenderEqualRow extends _RenderAdaptive {
  _RenderEqualRow(this._gap, this._runGap, this._buttons, super.direction);

  double _gap;
  double _runGap;
  bool _buttons;

  /// Labels may shrink or wrap this much before a line is broken.
  static const _tolerance = 0.85;

  void update(
    double gap,
    double runGap,
    bool buttons,
    TextDirection direction,
  ) {
    if (_gap == gap &&
        _runGap == runGap &&
        _buttons == buttons &&
        this.direction == direction) {
      return;
    }
    _gap = gap;
    _runGap = runGap;
    _buttons = buttons;
    this.direction = direction;
    markNeedsLayout();
  }

  List<List<RenderBox>> _lines(List<RenderBox> children, double width) {
    if (children.length < 2) return [children];
    final share = (width - _gap * (children.length - 1)) / children.length;
    if (children.every(
      (c) => c.getMaxIntrinsicWidth(double.infinity) * _tolerance <= share,
    )) {
      return [children];
    }
    return _buttons
        ? [
            ..._lines(children.sublist(0, children.length - 1), width),
            [children.last],
          ]
        : [
            [children.first],
            ..._lines(children.sublist(1), width),
          ];
  }

  @override
  _Placed place(double width, _Measure measure) {
    final offsets = <Offset>[];
    var y = 0.0;
    for (final (i, line) in _lines(getChildrenAsList(), width).indexed) {
      if (i > 0) y += _runGap;
      final share = (width - _gap * (line.length - 1)) / line.length;
      final column = BoxConstraints.tightFor(width: math.max(0, share));
      final heights = [for (final child in line) measure(child, column).height];
      final height = heights.fold(0.0, math.max);
      for (final (j, own) in heights.indexed) {
        final top = _buttons ? (height - own) / 2 : 0.0;
        offsets.add(Offset(j * (share + _gap), y + top));
      }
      y += height;
    }
    return (size: Size(width, y), offsets: offsets);
  }

  @override
  double computeMinIntrinsicWidth(double height) => getChildrenAsList().fold(
    0,
    (widest, c) => math.max(widest, c.getMinIntrinsicWidth(double.infinity)),
  );

  @override
  double computeMaxIntrinsicWidth(double height) {
    final children = getChildrenAsList();
    final widest = children.fold<double>(
      0,
      (w, c) => math.max(w, c.getMaxIntrinsicWidth(double.infinity)),
    );
    return widest * children.length + _gap * (children.length - 1);
  }
}
