import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// [start], and [end] at the other end of the row. Before a word of one of them
/// is broken in two, as large letters would do it, [end] goes below.
class BesideOrBelow extends MultiChildRenderObjectWidget {
  BesideOrBelow({
    super.key,
    required Widget start,
    required Widget end,
    this.gap = 12,
    this.below = 4,
    this.shares = false,
    this.atEnd = false,
  }) : super(children: [start, end]);

  /// Between the two in one row.
  final double gap;

  /// Between the two, one under the other.
  final double below;

  /// Whether [end] may take more lines. A long one gets half of the row then,
  /// and what the first one leaves.
  final bool shares;

  /// Whether [end] stays at the end of the row when it is below.
  final bool atEnd;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderPair(
    gap: gap,
    below: below,
    shares: shares,
    atEnd: atEnd,
    direction: Directionality.of(context),
  );

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderPair)._set(
        gap: gap,
        below: below,
        shares: shares,
        atEnd: atEnd,
        direction: Directionality.of(context),
      );
}

class _Place extends ContainerBoxParentData<RenderBox> {}

class _RenderPair extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _Place>,
        RenderBoxContainerDefaultsMixin<RenderBox, _Place> {
  _RenderPair({
    required double gap,
    required double below,
    required bool shares,
    required bool atEnd,
    required TextDirection direction,
  }) : _look = (gap, below, shares, atEnd, direction);

  (double, double, bool, bool, TextDirection) _look;

  void _set({
    required double gap,
    required double below,
    required bool shares,
    required bool atEnd,
    required TextDirection direction,
  }) {
    final look = (gap, below, shares, atEnd, direction);
    if (look == _look) return;
    _look = look;
    markNeedsLayout();
  }

  RenderBox get _start => firstChild!;
  RenderBox get _end => lastChild!;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _Place) child.parentData = _Place();
  }

  /// How wide each may be in one row of [width], or null when there is no room
  /// for both.
  (double, double)? _share(double width) {
    final (gap, _, shares, _, _) = _look;
    final start = _most(_start);
    var end = _most(_end);
    if (start + gap + end <= width) return (width - gap - end, end);
    if (shares && end > width * .6) {
      end = math.max(width / 2, width - gap - start);
      if (end < _least(_end)) return null;
    }
    final rest = width - gap - end;
    if (rest < _least(_start)) return null;
    // Beside a date, each line of a title would have one or two words.
    return !shares && rest < width / 2 ? null : (rest, end);
  }

  Size _lay(BoxConstraints box, ChildLayouter layout, {bool move = false}) {
    final (gap, below, _, atEnd, direction) = _look;
    final width = box.hasBoundedWidth
        ? box.maxWidth
        : _most(_start) + gap + _most(_end);
    void put(RenderBox child, Size size, double y, {required bool first}) {
      if (!move) return;
      final left = first == (direction == TextDirection.ltr);
      (child.parentData! as _Place).offset = Offset(
        left ? 0 : width - size.width,
        y,
      );
    }

    final share = _share(width);
    final start = layout(_start, BoxConstraints(maxWidth: share?.$1 ?? width));
    final end = layout(_end, BoxConstraints(maxWidth: share?.$2 ?? width));
    if (share == null) {
      put(_start, start, 0, first: true);
      put(_end, end, start.height + below, first: !atEnd);
      return box.constrain(Size(width, start.height + below + end.height));
    }
    // In the middle of a row that is higher than both.
    final height = math.max(box.minHeight, math.max(start.height, end.height));
    put(_start, start, (height - start.height) / 2, first: true);
    put(_end, end, (height - end.height) / 2, first: false);
    return box.constrain(Size(width, height));
  }

  @override
  void performLayout() =>
      size = _lay(constraints, ChildLayoutHelper.layoutChild, move: true);

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _lay(constraints, ChildLayoutHelper.dryLayoutChild);

  @override
  double computeMinIntrinsicWidth(double height) =>
      math.max(_least(_start), _least(_end));

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _most(_start) + _look.$1 + _most(_end);

  @override
  double computeMinIntrinsicHeight(double width) =>
      getDryLayout(BoxConstraints(maxWidth: width)).height;

  @override
  double computeMaxIntrinsicHeight(double width) =>
      computeMinIntrinsicHeight(width);

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) =>
      defaultComputeDistanceToFirstActualBaseline(baseline);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);
}

/// The width of the longest word, and of everything in one line.
double _least(RenderBox child) => child.getMinIntrinsicWidth(double.infinity);
double _most(RenderBox child) => child.getMaxIntrinsicWidth(double.infinity);

/// [children] in columns of the same width. Before a word of one of them is
/// broken in two, they go below each other.
class EqualColumns extends MultiChildRenderObjectWidget {
  const EqualColumns({
    super.key,
    this.gap = 10,
    this.below,
    this.beside = true,
    required super.children,
  });

  /// Between two columns.
  final double gap;

  /// Between two of them below each other. As the [gap] if there is none.
  final double? below;

  /// Whether they may stand side by side at all.
  final bool beside;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderColumns((
    gap: gap,
    below: below ?? gap,
    beside: beside,
    direction: Directionality.of(context),
  ));

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderColumns).look = (
        gap: gap,
        below: below ?? gap,
        beside: beside,
        direction: Directionality.of(context),
      );
}

typedef _Look = ({
  double gap,
  double below,
  bool beside,
  TextDirection direction,
});

class _RenderColumns extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _Place>,
        RenderBoxContainerDefaultsMixin<RenderBox, _Place> {
  _RenderColumns(this._look);

  _Look _look;
  set look(_Look look) {
    if (look == _look) return;
    _look = look;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _Place) child.parentData = _Place();
  }

  double _column(double width) =>
      (width - _look.gap * (childCount - 1)) / childCount;

  Size _lay(BoxConstraints box, ChildLayouter layout, {bool move = false}) {
    final children = getChildrenAsList();
    final width = box.hasBoundedWidth
        ? box.maxWidth
        : computeMaxIntrinsicWidth(double.infinity);
    final column = _column(width);
    final beside =
        _look.beside && children.every((child) => _least(child) <= column);
    var x = 0.0, y = 0.0, high = 0.0;
    for (final child in children) {
      final size = layout(
        child,
        BoxConstraints.tightFor(width: beside ? column : width),
      );
      if (move) {
        (child.parentData! as _Place).offset = beside
            ? Offset(
                _look.direction == TextDirection.ltr ? x : width - x - column,
                0,
              )
            : Offset(0, y);
      }
      x += column + _look.gap;
      high = math.max(high, size.height);
      y += size.height + _look.below;
    }
    return box.constrain(Size(width, beside ? high : y - _look.below));
  }

  @override
  void performLayout() =>
      size = _lay(constraints, ChildLayoutHelper.layoutChild, move: true);

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _lay(constraints, ChildLayoutHelper.dryLayoutChild);

  @override
  double computeMinIntrinsicWidth(double height) =>
      getChildrenAsList().map(_least).fold(0, math.max);

  @override
  double computeMaxIntrinsicWidth(double height) =>
      getChildrenAsList().map(_most).fold<double>(0, math.max) * childCount +
      _look.gap * (childCount - 1);

  @override
  double computeMinIntrinsicHeight(double width) =>
      getDryLayout(BoxConstraints(maxWidth: width)).height;

  @override
  double computeMaxIntrinsicHeight(double width) =>
      computeMinIntrinsicHeight(width);

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) =>
      defaultComputeDistanceToFirstActualBaseline(baseline);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);
}
