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
  });

  final Widget start;
  final Widget end;
  final int startFlex;
  final int endFlex;
  final double gap;
  final double stackedGap;
  final double breakpoint;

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

/// Non-scrolling grid of cards with equal column widths. The column count
/// follows the available width ([minItemWidth]); each card keeps its own
/// height, so text can grow freely (no fixed aspect ratio).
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
        final rows = <Widget>[];
        for (var i = 0; i < children.length; i += columns) {
          if (i > 0) rows.add(SizedBox(height: runSpacing));
          // Top-aligned rather than IntrinsicHeight: cards may contain
          // LayoutBuilders, which can't report intrinsic sizes.
          rows.add(
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var c = 0; c < columns; c++) ...[
                  if (c > 0) SizedBox(width: spacing),
                  Expanded(
                    child: i + c < children.length
                        ? children[i + c]
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: rows,
        );
      },
    );
  }
}
