import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/bible_series/bible_series_detail_cubit.dart';
import '../../../application/common/load_status.dart';
import '../../../domain/bible_series/entities.dart';
import '../../design_system/components.dart';
import '../../foundation/formatting/dates.dart';
import '../../foundation/navigation/app_navigator.dart';
import 'series_day_widgets.dart';

/// Minimum hero height on phones (the content may make it taller).
const _heroMinHeight = 300.0;

/// Series detail: hero with "Discussion", a day picker and each day's
/// engagements. Expects a [BibleSeriesDetailCubit] above it.
///
/// Phone: one scroll of hero, day picker and the selected day's cards, which
/// ends at the last card. Back and "Discussion" stay pinned at the top (see
/// [_PinnedActions]); swiping sideways changes the day. Tablet: the hero
/// fills the left column; the picker and a two-column grid of engagements
/// sit on the right, and only the engagements scroll.
class BibleSeriesDetailPage extends StatelessWidget {
  const BibleSeriesDetailPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<BibleSeriesDetailCubit, BibleSeriesDetailState>(
      buildWhen: (a, b) => a.status != b.status,
      builder: (context, state) {
        if (state.status.isFailure) {
          return _Failure(message: 'Error: ${state.errorMessage}');
        }
        if (state.status.isLoading) return const _DetailPlaceholder();
        return DefaultTabController(
          length: state.series!.seriesContentSnippet.length,
          initialIndex: state.initialDayIndex,
          child: Scaffold(
            body: SafeArea(
              bottom: false,
              child: LayoutBuilder(
                builder: (context, constraints) =>
                    TwoColumn.isWide(constraints.maxWidth)
                        ? const _WideLayout()
                        : const _CompactLayout(),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Top padding above the hero on phones.
const _compactHeroTop = 12.0;

/// Inset of the back / "Discussion" row inside the hero.
const _heroActionsInset = 16.0;

class _CompactLayout extends StatefulWidget {
  const _CompactLayout();

  @override
  State<_CompactLayout> createState() => _CompactLayoutState();
}

class _CompactLayoutState extends State<_CompactLayout> {
  final _scroll = ScrollController();
  final _heroKey = GlobalKey();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Height of the laid-out hero, or `null` before the first layout.
  double? _heroHeight() {
    final box = _heroKey.currentContext?.findRenderObject();
    return box is RenderBox && box.hasSize ? box.size.height : null;
  }

  @override
  Widget build(BuildContext context) {
    final gutter = context.pageGutter;
    return Stack(
      children: [
        // A single scroll whose extent is its content: it stops once the
        // selected day's last card is on screen.
        CustomScrollView(
          controller: _scroll,
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(gutter, _compactHeroTop, gutter, 18),
              sliver: SliverToBoxAdapter(
                child: KeyedSubtree(
                  key: _heroKey,
                  child: const _Hero(showActions: false),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: _DayPicker(
                padding: EdgeInsets.symmetric(horizontal: gutter),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(gutter, 8, gutter, 40),
              sliver: const SliverToBoxAdapter(child: _SelectedDay()),
            ),
          ],
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: _PinnedActions(
            scroll: _scroll,
            heroHeight: _heroHeight,
            gutter: gutter,
          ),
        ),
      ],
    );
  }
}

/// Back and "Discussion", pinned over the phone layout's scroll.
///
/// While the hero is under them they sit where the hero puts them, on a
/// transparent bar. Once the hero has scrolled away the bar gets the paper
/// background and a hairline, the buttons switch to their light style and
/// move to the page gutter.
class _PinnedActions extends StatelessWidget {
  const _PinnedActions({
    required this.scroll,
    required this.heroHeight,
    required this.gutter,
  });

  final ScrollController scroll;
  final double? Function() heroHeight;
  final double gutter;

  /// Vertical padding of the bar once the hero is gone.
  static const _barPadding = 12.0;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: scroll,
      builder: (context, _) {
        final hero = heroHeight();
        final offset = scroll.hasClients ? scroll.offset : 0.0;
        const barHeight = _barPadding * 2 + AppSizes.headerButton;
        // Collapsed once the hero's bottom edge is above the bar.
        final collapsed =
            hero != null && _compactHeroTop + hero - offset <= barHeight;
        final inset = gutter + (collapsed ? 0 : _heroActionsInset);
        return Stack(
          children: [
            // While see-through, touches pass to the scroll (dragging from
            // the top of the hero scrolls); once solid, it covers the cards
            // scrolled beneath it.
            Positioned.fill(
              child: IgnorePointer(
                ignoring: !collapsed,
                child: AnimatedContainer(
                  duration: AppDurations.fast,
                  decoration: BoxDecoration(
                    color: collapsed
                        ? context.colors.paper
                        : context.colors.paper.withValues(alpha: 0),
                    border: Border(
                      bottom: BorderSide(
                        color: collapsed
                            ? context.colors.line
                            : context.colors.line.withValues(alpha: 0),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            AnimatedPadding(
              duration: AppDurations.fast,
              padding: EdgeInsets.fromLTRB(
                inset,
                collapsed ? _barPadding : _compactHeroTop + _heroActionsInset,
                inset,
                _barPadding,
              ),
              child: _HeroActions(onImage: !collapsed),
            ),
          ],
        );
      },
    );
  }
}

class _WideLayout extends StatelessWidget {
  const _WideLayout();

  @override
  Widget build(BuildContext context) {
    final gutter = context.pageGutter;
    return Padding(
      padding: EdgeInsets.fromLTRB(gutter, 20, 0, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Expanded(
            flex: 9,
            child: Padding(
              padding: EdgeInsets.only(bottom: 24),
              child: _Hero(fill: true),
            ),
          ),
          const SizedBox(width: AppSpacing.columnGap),
          Expanded(
            flex: 11,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _DayPicker(padding: EdgeInsets.only(right: gutter)),
                Expanded(
                  child: _DayContents(
                    padding: EdgeInsets.fromLTRB(0, 8, gutter, 40),
                    columns: 2,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Series artwork under a gradient: back button, "Discussion", dates, title
/// and subtitle. [fill] stretches it to the available height (tablet).
/// Without [showActions] the back / "Discussion" row is left out, for the
/// phone layout, which pins it above the scroll instead.
class _Hero extends StatelessWidget {
  const _Hero({this.fill = false, this.showActions = true});

  final bool fill;
  final bool showActions;

  @override
  Widget build(BuildContext context) {
    final series = context.select(
      (BibleSeriesDetailCubit c) => c.state.series!,
    );
    final copy = Padding(
      padding: const EdgeInsets.fromLTRB(22, 84, 22, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Eyebrow(
            DateFormats.dateRange(series.startDate, series.endDate),
            color: context.colors.onHeroSoft,
          ),
          const SizedBox(height: 6),
          Text(
            series.title,
            style: context.text.displayMedium?.copyWith(color: Colors.white),
          ),
          if (series.subTitle.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              series.subTitle,
              style: context.text.bodyMedium
                  ?.copyWith(color: Colors.white.withValues(alpha: 0.82)),
            ),
          ],
        ],
      ),
    );
    return _HeroFrame(
      imageUrl: series.imageUrl,
      fill: fill,
      topBar: showActions ? const _HeroActions(onImage: true) : null,
      child: copy,
    );
  }
}

/// Back button and "Discussion". [onImage] styles them for the hero artwork
/// (glass back button); otherwise for the paper background.
class _HeroActions extends StatelessWidget {
  const _HeroActions({required this.onImage});

  final bool onImage;

  @override
  Widget build(BuildContext context) {
    final seriesId = context.select(
      (BibleSeriesDetailCubit c) => c.state.series!.id,
    );
    return Row(
      children: [
        CircleIconButton(
          icon: Icons.arrow_back_rounded,
          tooltip: 'Back',
          variant: onImage
              ? CircleIconButtonVariant.glass
              : CircleIconButtonVariant.outlined,
          onPressed: () => Navigator.maybePop(context),
        ),
        const Spacer(),
        // The series id is the forum id.
        _DiscussionPill(
          outlined: !onImage,
          onTap: () => context.navigator.openForum(seriesId),
        ),
      ],
    );
  }
}

/// Rounded image card with the gradient; [child] sits at the bottom and
/// [topBar] (if any) over the top. Grows with [child] (at least
/// [_heroMinHeight]), or fills the height with [fill] (scrolling the copy if
/// it must).
class _HeroFrame extends StatelessWidget {
  const _HeroFrame({
    required this.imageUrl,
    required this.fill,
    this.topBar,
    this.child,
  });

  final String imageUrl;
  final bool fill;
  final Widget? topBar;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final body = child;
    Widget content;
    if (body == null) {
      content = SizedBox(height: fill ? null : _heroMinHeight);
    } else if (fill) {
      content = LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Align(alignment: Alignment.bottomLeft, child: body),
          ),
        ),
      );
    } else {
      content = ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: _heroMinHeight,
          minWidth: double.infinity,
        ),
        child: Align(alignment: Alignment.bottomLeft, child: body),
      );
    }
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.xxl),
        boxShadow: context.colors.shadowRaised,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadii.xxl),
        child: Stack(
          fit: fill ? StackFit.expand : StackFit.loose,
          children: [
            Positioned.fill(
              child: ColoredBox(
                color: context.colors.sageDark,
                child: imageUrl.isEmpty ? null : AppNetworkImage(url: imageUrl),
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      context.colors.sageDeep.withValues(alpha: 0.5),
                      context.colors.sageDeep.withValues(alpha: 0.1),
                      context.colors.sageDeep.withValues(alpha: 0.35),
                      context.colors.sageDeep.withValues(alpha: 0.92),
                    ],
                    stops: const [0, 0.28, 0.5, 1],
                  ),
                ),
              ),
            ),
            content,
            if (topBar case final bar?)
              Positioned(
                top: _heroActionsInset,
                left: _heroActionsInset,
                right: _heroActionsInset,
                child: bar,
              ),
          ],
        ),
      ),
    );
  }
}

class _DiscussionPill extends StatelessWidget {
  const _DiscussionPill({required this.onTap, this.outlined = false});

  final VoidCallback onTap;

  /// White with a hairline border, for the paper background.
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    // The filled pill is white over the hero image in both themes.
    final fg = outlined ? context.colors.ink : context.colors.sageDark;
    return Material(
      color: outlined
          ? context.colors.surface
          : Colors.white.withValues(alpha: 0.92),
      shape: StadiumBorder(
        side:
            outlined ? BorderSide(color: context.colors.line) : BorderSide.none,
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.chat_bubble_outline_rounded,
                size: 16,
                color: fg,
              ),
              const SizedBox(width: 6),
              Text(
                'Discussion',
                style: context.text.labelMedium?.copyWith(color: fg),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Horizontal strip of date cards (a [TabBar] without indicator).
class _DayPicker extends StatelessWidget {
  const _DayPicker({required this.padding});

  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<BibleSeriesDetailCubit>();
    final days = cubit.state.series!.seriesContentSnippet;
    final controller = DefaultTabController.of(context);
    final height =
        MediaQuery.textScalerOf(context).scale(AppSizes.dayTabHeight);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => TabBar(
        padding: padding,
        labelPadding: const EdgeInsets.fromLTRB(0, 8, 9, 12),
        isScrollable: true,
        tabAlignment: TabAlignment.start,
        indicator: const BoxDecoration(color: Colors.transparent),
        dividerColor: Colors.transparent,
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        tabs: [
          for (var i = 0; i < days.length; i++)
            SizedBox(
              height: height,
              width: AppSizes.dayTabWidth,
              child: DayTab(
                day: days[i],
                status: cubit.dayStatus(days[i]),
                isToday: cubit.isToday(days[i]),
                selected: controller.index == i,
              ),
            ),
        ],
      ),
    );
  }
}

/// Tablet: one scrolling page per day, swiped or picked in the day picker.
class _DayContents extends StatelessWidget {
  const _DayContents({required this.padding, required this.columns});

  final EdgeInsetsGeometry padding;
  final int columns;

  @override
  Widget build(BuildContext context) {
    final days = context.select(
      (BibleSeriesDetailCubit c) => c.state.series!.seriesContentSnippet.length,
    );
    return TabBarView(
      children: [
        for (var i = 0; i < days; i++)
          ListView(
            padding: padding,
            children: [_DayBody(index: i, columns: columns)],
          ),
      ],
    );
  }
}

/// Phone: the day selected in the day picker, part of the page's single
/// scroll. Swiping sideways moves to the next or previous day, as the
/// tablet's [TabBarView] does.
class _SelectedDay extends StatelessWidget {
  const _SelectedDay();

  /// Fling speed (logical px/s) that counts as a swipe.
  static const _swipeVelocity = 300.0;

  @override
  Widget build(BuildContext context) {
    final controller = DefaultTabController.of(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final index = controller.index;
        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onHorizontalDragEnd: (details) {
            final velocity = details.primaryVelocity ?? 0;
            if (velocity < -_swipeVelocity && index < controller.length - 1) {
              controller.animateTo(index + 1);
            } else if (velocity > _swipeVelocity && index > 0) {
              controller.animateTo(index - 1);
            }
          },
          child: _DayBody(index: index, columns: 1),
        );
      },
    );
  }
}

/// One day: intro, engagement cards and the completion note.
class _DayBody extends StatelessWidget {
  const _DayBody({required this.index, required this.columns});

  final int index;
  final int columns;

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<BibleSeriesDetailCubit>();
    final series = cubit.state.series!;
    final days = series.seriesContentSnippet;
    final day = days[index];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _DayIntro(
          number: index + 1,
          total: days.length,
          day: day,
          isToday: cubit.isToday(day),
        ),
        const SizedBox(height: AppSpacing.lg),
        AdaptiveWrapGrid(
          minItemWidth: 200,
          maxColumns: columns,
          children: [
            for (final content in day.availableContentTypes)
              ContentRow(seriesId: series.id, content: content),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        DayCompletionNote(dayNumber: index + 1, day: day),
      ],
    );
  }
}

class _DayIntro extends StatelessWidget {
  const _DayIntro({
    required this.number,
    required this.total,
    required this.day,
    required this.isToday,
  });

  final int number;
  final int total;
  final SeriesContentSnippet day;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final date = DateFormat('EEEE, d MMMM').format(day.date.toLocal());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Eyebrow('Day $number of $total${isToday ? ' · Today' : ''}'),
        const SizedBox(height: 4),
        Text(date, style: context.text.headlineMedium),
      ],
    );
  }
}

class _Failure extends StatelessWidget {
  const _Failure({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final gutter = context.pageGutter;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(gutter, 12, gutter, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleIconButton(
                icon: Icons.arrow_back_rounded,
                tooltip: 'Back',
                onPressed: () => Navigator.maybePop(context),
              ),
              Expanded(child: ErrorState(message)),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailPlaceholder extends StatelessWidget {
  const _DetailPlaceholder();

  @override
  Widget build(BuildContext context) {
    final gutter = context.pageGutter;
    final height =
        MediaQuery.textScalerOf(context).scale(AppSizes.dayTabHeight);
    final back = CircleIconButton(
      icon: Icons.arrow_back_rounded,
      tooltip: 'Back',
      variant: CircleIconButtonVariant.glass,
      onPressed: () => Navigator.maybePop(context),
    );
    final days = SizedBox(
      height: height + 20,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(vertical: 10),
        itemCount: 6,
        separatorBuilder: (_, __) => const SizedBox(width: 9),
        itemBuilder: (_, __) => PlaceholderBox(
          width: AppSizes.dayTabWidth,
          height: height,
          radius: 17,
        ),
      ),
    );
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final hero = _HeroFrame(
              imageUrl: '',
              fill: TwoColumn.isWide(constraints.maxWidth),
              topBar: Row(children: [back]),
            );
            if (TwoColumn.isWide(constraints.maxWidth)) {
              return Padding(
                padding: EdgeInsets.fromLTRB(gutter, 20, gutter, 24),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(flex: 9, child: hero),
                    const SizedBox(width: AppSpacing.columnGap),
                    Expanded(
                      flex: 11,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [days],
                      ),
                    ),
                  ],
                ),
              );
            }
            return ListView(
              padding: EdgeInsets.fromLTRB(gutter, 12, gutter, 24),
              children: [hero, const SizedBox(height: 8), days],
            );
          },
        ),
      ),
    );
  }
}
