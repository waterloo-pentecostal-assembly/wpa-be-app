import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../../foundation/layout/window_size.dart';
import '../tokens.dart';

/// Page gutters and widths for the design's three layouts:
/// phone (compact), tablet (medium) and wide tablet / desktop (expanded+).
extension PageLayoutContext on BuildContext {
  /// Horizontal page padding for the current window size.
  double get pageGutter => switch (windowSize) {
        WindowSize.compact => AppSpacing.gutterCompact,
        WindowSize.medium => AppSpacing.gutterMedium,
        _ => AppSpacing.gutterExpanded,
      };
}

/// Max width of full pages (two-column layouts, grids).
const kPageMaxWidth = 1080.0;

/// Max width of single reading columns (forms, threads, scripture).
const kReadingMaxWidth = 720.0;

/// A scrollable page: page gutters, centred content capped at [maxWidth],
/// optional pull-to-refresh, and room at the bottom.
///
/// Children are laid out top to bottom; give them their own spacing (or use
/// [spacing]).
class PageScrollView extends StatelessWidget {
  const PageScrollView({
    super.key,
    required this.children,
    this.maxWidth = kPageMaxWidth,
    this.onRefresh,
    this.controller,
    this.spacing = 0,
    this.padding,
    this.safeTop = true,
  });

  final List<Widget> children;
  final double maxWidth;
  final Future<void> Function()? onRefresh;
  final ScrollController? controller;

  /// Gap inserted between children.
  final double spacing;

  /// Defaults to the page gutter horizontally, 8 top and 40 bottom.
  final EdgeInsetsGeometry? padding;

  /// Wrap in a top [SafeArea] (off when a header above already handles it).
  final bool safeTop;

  @override
  Widget build(BuildContext context) {
    final gutter = context.pageGutter;
    final items = <Widget>[
      for (var i = 0; i < children.length; i++) ...[
        if (i > 0 && spacing > 0) SizedBox(height: spacing),
        Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: children[i],
          ),
        ),
      ],
    ];
    Widget list = ListView(
      controller: controller,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: padding ?? EdgeInsets.fromLTRB(gutter, 8, gutter, 40),
      children: items,
    );
    final refresh = onRefresh;
    if (refresh != null) {
      list = RefreshIndicator(onRefresh: refresh, child: list);
    }
    return SafeArea(top: safeTop, bottom: false, child: list);
  }
}

/// Two columns side by side when there is room ([breakpoint] of *available*
/// width), otherwise [start] stacked above [end].
///
/// With [equalHeights], side by side columns are laid out at least as tall
/// as the taller one: a column that can grow (one reading its min height
/// constraint, or a [Column] with spaced children) fills the height instead
/// of leaving a gap under it.
class TwoColumn extends StatelessWidget {
  const TwoColumn({
    super.key,
    required this.start,
    required this.end,
    this.startFlex = 1,
    this.endFlex = 1,
    this.gap = AppSpacing.columnGap,
    this.stackedGap = AppSpacing.xl,
    this.breakpoint = AppSizes.twoColumnBreakpoint,
    this.equalHeights = false,
  });

  final Widget start;
  final Widget end;
  final int startFlex;
  final int endFlex;
  final double gap;
  final double stackedGap;
  final double breakpoint;
  final bool equalHeights;

  /// Whether a box of [width] shows two columns.
  static bool isWide(double width,
          {double breakpoint = AppSizes.twoColumnBreakpoint}) =>
      width >= breakpoint;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (!isWide(constraints.maxWidth, breakpoint: breakpoint)) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [start, SizedBox(height: stackedGap), end],
          );
        }
        if (equalHeights) {
          return _EqualHeightRow(
            startFlex: startFlex,
            endFlex: endFlex,
            gap: gap,
            children: [start, end],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: startFlex, child: start),
            SizedBox(width: gap),
            Expanded(flex: endFlex, child: end),
          ],
        );
      },
    );
  }
}

/// Two children side by side in [startFlex] : [endFlex] of the width, each
/// laid out with a min height of the taller one's height. (Unlike
/// [IntrinsicHeight], it works with children that can't report intrinsic
/// sizes, such as [LayoutBuilder]s.)
class _EqualHeightRow extends MultiChildRenderObjectWidget {
  const _EqualHeightRow({
    required this.startFlex,
    required this.endFlex,
    required this.gap,
    required super.children,
  }) : assert(children.length == 2);

  final int startFlex;
  final int endFlex;
  final double gap;

  @override
  _RenderEqualHeightRow createRenderObject(BuildContext context) =>
      _RenderEqualHeightRow(
        startFlex: startFlex,
        endFlex: endFlex,
        gap: gap,
        textDirection: Directionality.of(context),
      );

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderEqualHeightRow renderObject,
  ) {
    renderObject
      ..startFlex = startFlex
      ..endFlex = endFlex
      ..gap = gap
      ..textDirection = Directionality.of(context);
  }
}

class _EqualHeightRowParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderEqualHeightRow extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _EqualHeightRowParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _EqualHeightRowParentData> {
  _RenderEqualHeightRow({
    required int startFlex,
    required int endFlex,
    required double gap,
    required TextDirection textDirection,
  })  : _startFlex = startFlex,
        _endFlex = endFlex,
        _gap = gap,
        _textDirection = textDirection;

  int _startFlex;
  set startFlex(int value) {
    if (value == _startFlex) return;
    _startFlex = value;
    markNeedsLayout();
  }

  int _endFlex;
  set endFlex(int value) {
    if (value == _endFlex) return;
    _endFlex = value;
    markNeedsLayout();
  }

  double _gap;
  set gap(double value) {
    if (value == _gap) return;
    _gap = value;
    markNeedsLayout();
  }

  TextDirection _textDirection;
  set textDirection(TextDirection value) {
    if (value == _textDirection) return;
    _textDirection = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _EqualHeightRowParentData) {
      child.parentData = _EqualHeightRowParentData();
    }
  }

  /// The start and end columns' widths in a row [width] wide.
  (double, double) _widths(double width) {
    final room = math.max(0.0, width - _gap);
    final start = room * _startFlex / (_startFlex + _endFlex);
    return (start, room - start);
  }

  static BoxConstraints _column(double width, [double minHeight = 0]) =>
      BoxConstraints(minWidth: width, maxWidth: width, minHeight: minHeight);

  @override
  void performLayout() {
    final width = constraints.maxWidth;
    final (startWidth, endWidth) = _widths(width);
    final start = firstChild!;
    final end = lastChild!;
    end.layout(_column(endWidth), parentUsesSize: true);
    start.layout(_column(startWidth, end.size.height), parentUsesSize: true);
    if (start.size.height > end.size.height) {
      end.layout(_column(endWidth, start.size.height), parentUsesSize: true);
    }
    final ltr = _textDirection == TextDirection.ltr;
    (start.parentData! as _EqualHeightRowParentData).offset =
        Offset(ltr ? 0 : width - startWidth, 0);
    (end.parentData! as _EqualHeightRowParentData).offset =
        Offset(ltr ? width - endWidth : 0, 0);
    size = constraints.constrain(
      Size(width, math.max(start.size.height, end.size.height)),
    );
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final width = constraints.maxWidth;
    final (startWidth, endWidth) = _widths(width);
    final height = math.max(
      firstChild!.getDryLayout(_column(startWidth)).height,
      lastChild!.getDryLayout(_column(endWidth)).height,
    );
    return constraints.constrain(Size(width, height));
  }

  @override
  double computeMinIntrinsicHeight(double width) {
    final (startWidth, endWidth) = _widths(width);
    return math.max(
      firstChild!.getMinIntrinsicHeight(startWidth),
      lastChild!.getMinIntrinsicHeight(endWidth),
    );
  }

  @override
  double computeMaxIntrinsicHeight(double width) {
    final (startWidth, endWidth) = _widths(width);
    return math.max(
      firstChild!.getMaxIntrinsicHeight(startWidth),
      lastChild!.getMaxIntrinsicHeight(endWidth),
    );
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}

/// Non-scrolling grid of cards with equal column widths. The column count
/// follows the available width ([minItemWidth]); each card keeps its own
/// height, so text can grow freely (no fixed aspect ratio).
///
/// Masonry style: each card goes in the column that is shortest so far, so a
/// short card beside a long one leaves no gap under it. Cards of one height
/// sit in plain rows; otherwise the order still reads roughly row by row.
class AdaptiveWrapGrid extends StatelessWidget {
  const AdaptiveWrapGrid({
    super.key,
    required this.children,
    this.minItemWidth = 300,
    this.maxColumns = 3,
    this.spacing = AppSpacing.md,
    this.runSpacing = AppSpacing.md,
  });

  final List<Widget> children;
  final double minItemWidth;
  final int maxColumns;
  final double spacing;
  final double runSpacing;

  /// Column count for [width].
  static int columnsFor(
    double width, {
    double minItemWidth = 300,
    int maxColumns = 3,
    double spacing = AppSpacing.md,
  }) {
    final n = ((width + spacing) / (minItemWidth + spacing)).floor();
    return n.clamp(1, maxColumns);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = columnsFor(
          constraints.maxWidth,
          minItemWidth: minItemWidth,
          maxColumns: maxColumns,
          spacing: spacing,
        );
        if (columns == 1) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) SizedBox(height: runSpacing),
                children[i],
              ],
            ],
          );
        }
        return _Masonry(
          columns: columns,
          spacing: spacing,
          runSpacing: runSpacing,
          children: children,
        );
      },
    );
  }
}

/// Lays [children] out in [columns] equal columns, each in the shortest
/// column so far (the leftmost of equals).
class _Masonry extends MultiChildRenderObjectWidget {
  const _Masonry({
    required this.columns,
    required this.spacing,
    required this.runSpacing,
    required super.children,
  });

  final int columns;
  final double spacing;
  final double runSpacing;

  @override
  _RenderMasonry createRenderObject(BuildContext context) => _RenderMasonry(
        columns: columns,
        spacing: spacing,
        runSpacing: runSpacing,
        textDirection: Directionality.of(context),
      );

  @override
  void updateRenderObject(BuildContext context, _RenderMasonry renderObject) {
    renderObject
      ..columns = columns
      ..spacing = spacing
      ..runSpacing = runSpacing
      ..textDirection = Directionality.of(context);
  }
}

class _MasonryParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderMasonry extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _MasonryParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _MasonryParentData> {
  _RenderMasonry({
    required int columns,
    required double spacing,
    required double runSpacing,
    required TextDirection textDirection,
  })  : _columns = columns,
        _spacing = spacing,
        _runSpacing = runSpacing,
        _textDirection = textDirection;

  /// Heights closer than this count as equal (so equal cards fill rows left
  /// to right despite rounding).
  static const _tolerance = 0.5;

  int _columns;
  set columns(int value) {
    if (value == _columns) return;
    _columns = value;
    markNeedsLayout();
  }

  double _spacing;
  set spacing(double value) {
    if (value == _spacing) return;
    _spacing = value;
    markNeedsLayout();
  }

  double _runSpacing;
  set runSpacing(double value) {
    if (value == _runSpacing) return;
    _runSpacing = value;
    markNeedsLayout();
  }

  TextDirection _textDirection;
  set textDirection(TextDirection value) {
    if (value == _textDirection) return;
    _textDirection = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _MasonryParentData) {
      child.parentData = _MasonryParentData();
    }
  }

  double _columnWidth(double width) =>
      math.max(0, (width - _spacing * (_columns - 1)) / _columns);

  /// Places the children with [heightOf] (a child's height in a column) and
  /// returns the total height; [place] gets each child's column and top.
  double _arrange(
    double Function(RenderBox child) heightOf, [
    void Function(RenderBox child, int column, double top)? place,
  ]) {
    // Each column's bottom, less the gap before the next card.
    final bottoms = List.filled(_columns, -_runSpacing);
    var child = firstChild;
    while (child != null) {
      var column = 0;
      for (var c = 1; c < _columns; c++) {
        if (bottoms[c] < bottoms[column] - _tolerance) column = c;
      }
      final top = bottoms[column] + _runSpacing;
      place?.call(child, column, top);
      bottoms[column] = top + heightOf(child);
      child = childAfter(child);
    }
    return math.max(0, bottoms.reduce(math.max));
  }

  @override
  void performLayout() {
    final width = constraints.maxWidth;
    final columnWidth = _columnWidth(width);
    final childConstraints = BoxConstraints.tightFor(width: columnWidth);
    final height = _arrange(
      (child) => child.size.height,
      (child, column, top) {
        child.layout(childConstraints, parentUsesSize: true);
        final start = column * (columnWidth + _spacing);
        (child.parentData! as _MasonryParentData).offset = Offset(
          _textDirection == TextDirection.ltr
              ? start
              : width - start - columnWidth,
          top,
        );
      },
    );
    size = constraints.constrain(Size(width, height));
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final width = constraints.maxWidth;
    final childConstraints =
        BoxConstraints.tightFor(width: _columnWidth(width));
    final height =
        _arrange((child) => child.getDryLayout(childConstraints).height);
    return constraints.constrain(Size(width, height));
  }

  @override
  double computeMinIntrinsicHeight(double width) =>
      _arrange((child) => child.getMinIntrinsicHeight(_columnWidth(width)));

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _arrange((child) => child.getMaxIntrinsicHeight(_columnWidth(width)));

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
