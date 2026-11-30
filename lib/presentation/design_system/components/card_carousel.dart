import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../foundation/layout/window_size.dart';
import '../theme.dart';
import '../tokens.dart';

/// Swipeable cards that snap into place, with a dot for each position
/// (the home screen's featured content, prayer requests, testimonies and
/// devotionals).
///
/// As many cards as fit [minCardWidth] sit side by side (at most
/// [maxPerView]); when there are more, the next card peeks in by [peek].
///
/// On phones the cards scroll out to the screen edge, past the page gutter.
/// On wider windows (where a carousel may sit beside other content) they
/// stay inside the carousel, cut off at its edges.
///
/// Height: with a bounded height (e.g. in an `Expanded`) the cards fill it,
/// above the dots; otherwise every card is as tall as the tallest, measured
/// with invisible copies built by [sizerBuilder] (default [itemBuilder]).
/// Cards should lay out their content to fill a bounded height.
class CardCarousel extends StatefulWidget {
  const CardCarousel({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.sizerBuilder,
    this.minCardWidth = 314,
    this.maxPerView = 2,
    this.peek = 28,
    this.gap = AppSpacing.md,
  });

  final int itemCount;

  /// The card shown at [index].
  final IndexedWidgetBuilder itemBuilder;

  /// An invisible copy of the card at index, measured for the height; give
  /// one when cards shown to the user do more than draw (e.g. show toasts).
  final IndexedWidgetBuilder? sizerBuilder;

  final double minCardWidth;
  final int maxPerView;
  final double peek;
  final double gap;

  /// Cards side by side in [width].
  static int perViewFor(
    double width, {
    double minCardWidth = 314,
    int maxPerView = 2,
    double gap = AppSpacing.md,
  }) =>
      ((width + gap) / (minCardWidth + gap)).floor().clamp(1, maxPerView);

  @override
  State<CardCarousel> createState() => _CardCarouselState();
}

class _CardCarouselState extends State<CardCarousel> {
  /// Room above and below the cards for their shadows, when they are
  /// clipped to the carousel.
  static const _shadowRoom = 24.0;

  final _controller = ScrollController();

  /// A card and the gap after it (set on layout).
  double _extent = 1;

  /// The dot shown as current.
  int _position = 0;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onScroll);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onScroll() {
    final position = (_controller.offset / _extent).round();
    if (position != _position) setState(() => _position = position);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final gap = widget.gap;
        final count = widget.itemCount;
        final perView = math.min(
          CardCarousel.perViewFor(
            width,
            minCardWidth: widget.minCardWidth,
            maxPerView: widget.maxPerView,
            gap: gap,
          ),
          math.max(1, count),
        );
        // With more cards than fit, the next one peeks in.
        final cardWidth = count > perView
            ? (width - gap * perView - widget.peek) / perView
            : (width - gap * (perView - 1)) / perView;
        _extent = cardWidth + gap;
        final positions = math.max(1, count - perView + 1);
        final bleed = context.windowSize.isCompact;
        final list = ListView.separated(
          controller: _controller,
          scrollDirection: Axis.horizontal,
          clipBehavior: bleed ? Clip.none : Clip.hardEdge,
          padding:
              bleed ? null : const EdgeInsets.symmetric(vertical: _shadowRoom),
          physics: _SnapPhysics(extent: _extent),
          itemCount: count,
          separatorBuilder: (_, __) => SizedBox(width: gap),
          itemBuilder: (context, index) => SizedBox(
            width: cardWidth,
            child: widget.itemBuilder(context, index),
          ),
        );
        // The cards' area; the list reaches past it above and below when
        // clipped, so shadows show.
        Widget area({List<Widget> sizers = const []}) => Stack(
              clipBehavior: Clip.none,
              children: [
                ...sizers,
                if (bleed)
                  Positioned.fill(child: list)
                else
                  Positioned(
                    left: 0,
                    right: 0,
                    top: -_shadowRoom,
                    bottom: -_shadowRoom,
                    child: list,
                  ),
              ],
            );
        final dots = [
          if (positions > 1) ...[
            const SizedBox(height: AppSpacing.md),
            _Dots(count: positions, current: _position.clamp(0, positions - 1)),
          ],
        ];
        if (constraints.hasBoundedHeight) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [Expanded(child: area()), ...dots],
          );
        }
        final sizer = widget.sizerBuilder ?? widget.itemBuilder;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            area(
              sizers: [
                // Invisible copies set the height: the tallest card's.
                for (var i = 0; i < count; i++)
                  Visibility(
                    visible: false,
                    maintainSize: true,
                    maintainAnimation: true,
                    maintainState: true,
                    child: SizedBox(
                      width: cardWidth,
                      child: Builder(builder: (context) => sizer(context, i)),
                    ),
                  ),
              ],
            ),
            ...dots,
          ],
        );
      },
    );
  }
}

/// Settles on the nearest card (or the next / previous one after a fling),
/// like [PageScrollPhysics] with pages of [extent].
class _SnapPhysics extends ScrollPhysics {
  const _SnapPhysics({required this.extent, super.parent});

  final double extent;

  @override
  _SnapPhysics applyTo(ScrollPhysics? ancestor) =>
      _SnapPhysics(extent: extent, parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    if ((velocity <= 0 && position.pixels <= position.minScrollExtent) ||
        (velocity >= 0 && position.pixels >= position.maxScrollExtent)) {
      return super.createBallisticSimulation(position, velocity);
    }
    final tolerance = toleranceFor(position);
    var page = position.pixels / extent;
    if (velocity < -tolerance.velocity) {
      page -= 0.5;
    } else if (velocity > tolerance.velocity) {
      page += 0.5;
    }
    final target = (page.roundToDouble() * extent)
        .clamp(position.minScrollExtent, position.maxScrollExtent);
    if ((target - position.pixels).abs() < tolerance.distance) return null;
    return ScrollSpringSimulation(
      spring,
      position.pixels,
      target,
      velocity,
      tolerance: tolerance,
    );
  }

  @override
  bool get allowImplicitScrolling => false;
}

/// Where the carousel is: the current dot is a longer sage pill.
class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.current});

  final int count;
  final int current;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < count; i++)
            AnimatedContainer(
              duration: AppDurations.fast,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: i == current ? 18 : 6,
              height: 6,
              decoration: BoxDecoration(
                color: i == current
                    ? context.colors.sage
                    : context.colors.sageLine,
                borderRadius: BorderRadius.circular(AppRadii.pill),
              ),
            ),
        ],
      ),
    );
  }
}
