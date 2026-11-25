import 'dart:math' as math;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../application/bible/scripture_cubit.dart';
import '../../../../application/featured_content/featured_content_cubit.dart';
import '../../../../domain/featured_content/entities.dart';
import '../../../design_system/components.dart';
import '../../../foundation/feedback/toast.dart';
import 'featured_content_cards.dart';

/// "A moment to pause": what is featured now (from the [FeaturedContentCubit]
/// above), followed by [spacing]. One card, or a carousel of several. Nothing
/// at all while it loads, when nothing is featured or when it can't be
/// loaded.
class FeaturedContentSection extends StatelessWidget {
  const FeaturedContentSection({super.key, this.spacing = AppSpacing.xxl});

  /// Space below the section, only when it is shown.
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<FeaturedContentCubit, FeaturedContentState>(
      builder: (context, state) {
        final cubit = context.read<FeaturedContentCubit>();
        final items = [
          for (final item in state.items)
            if (cubit.scriptureFor(item) case final scripture?)
              (item: item, scripture: scripture),
        ];
        if (items.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: EdgeInsets.only(bottom: spacing),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionHeader(
                eyebrow: 'A moment to pause',
                title: switch (items) {
                  [(item: FeaturedVerse(), scripture: _)] => 'Featured verse',
                  [(item: PastorsEncouragement(), scripture: _)] =>
                    "Pastor's encouragement",
                  _ => 'Featured',
                },
                padding: const EdgeInsets.only(bottom: 12),
              ),
              if (items.length == 1)
                _LiveCard(items.single.item, items.single.scripture)
              else
                _Carousel(items),
            ],
          ),
        );
      },
    );
  }
}

typedef _Item = ({FeaturedContent item, ScriptureCubit scripture});

/// A card shown to the user: it also shows its reader's messages (saved,
/// removed, errors) as toasts.
class _LiveCard extends StatelessWidget {
  const _LiveCard(this.item, this.scripture);

  final FeaturedContent item;
  final ScriptureCubit scripture;

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: scripture,
      child: BlocListener<ScriptureCubit, ScriptureState>(
        listenWhen: (a, b) => a.messageId != b.messageId && b.message != null,
        listener: (context, state) => state.messageIsError
            ? AppToast.error(context, state.message!)
            : AppToast.info(context, state.message!),
        child: FeaturedContentCard(item: item),
      ),
    );
  }
}

/// Swipeable cards that snap into place, with a dot for each position. On
/// phones the next card peeks in; from [_twoUpWidth] two cards fit side by
/// side. Every card is as tall as the tallest.
class _Carousel extends StatefulWidget {
  const _Carousel(this.items);

  final List<_Item> items;

  @override
  State<_Carousel> createState() => _CarouselState();
}

class _CarouselState extends State<_Carousel> {
  static const _gap = AppSpacing.md;
  static const _twoUpWidth = 640.0;

  /// How much of the next card shows on phones.
  static const _peek = 28.0;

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
        final perView = width >= _twoUpWidth ? 2 : 1;
        final cardWidth =
            perView == 2 ? (width - _gap) / 2 : width - _gap - _peek;
        _extent = cardWidth + _gap;
        final positions = math.max(1, widget.items.length - perView + 1);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Stack(
              children: [
                // Invisible copies set the height: the tallest card's.
                for (final i in widget.items)
                  Visibility(
                    visible: false,
                    maintainSize: true,
                    maintainAnimation: true,
                    maintainState: true,
                    child: SizedBox(
                      width: cardWidth,
                      child: BlocProvider.value(
                        value: i.scripture,
                        child: FeaturedContentCard(item: i.item),
                      ),
                    ),
                  ),
                Positioned.fill(
                  child: ListView.separated(
                    controller: _controller,
                    scrollDirection: Axis.horizontal,
                    // Cards scroll out to the screen edge, past the gutter.
                    clipBehavior: Clip.none,
                    physics: _SnapPhysics(extent: _extent),
                    itemCount: widget.items.length,
                    separatorBuilder: (_, __) => const SizedBox(width: _gap),
                    itemBuilder: (context, index) {
                      final i = widget.items[index];
                      return SizedBox(
                        width: cardWidth,
                        child: _LiveCard(i.item, i.scripture),
                      );
                    },
                  ),
                ),
              ],
            ),
            if (positions > 1) ...[
              const SizedBox(height: AppSpacing.md),
              _Dots(
                count: positions,
                current: _position.clamp(0, positions - 1),
              ),
            ],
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
                color: i == current ? AppColors.sage : AppColors.sageLine,
                borderRadius: BorderRadius.circular(AppRadii.pill),
              ),
            ),
        ],
      ),
    );
  }
}
