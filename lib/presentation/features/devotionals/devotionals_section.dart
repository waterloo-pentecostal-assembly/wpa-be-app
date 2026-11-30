import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/common/load_status.dart';
import '../../../application/devotionals/devotionals_cubit.dart';
import '../../design_system/components.dart';
import '../../foundation/navigation/app_navigator.dart';
import 'devotional_card.dart';

/// Devotionals in the Community tab: [header] (the page heading and section
/// switcher), the "Devotionals for the journey" hero, then the latest
/// devotionals, newest first, loading more near the end of the page.
/// Expects a [DevotionalsCubit] above it.
class DevotionalsSection extends StatefulWidget {
  const DevotionalsSection({super.key, required this.header});

  final List<Widget> header;

  @override
  State<DevotionalsSection> createState() => _DevotionalsSectionState();
}

class _DevotionalsSectionState extends State<DevotionalsSection> {
  static const _scrollThreshold = 200.0;

  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(() {
      final position = _scrollController.position;
      if (position.maxScrollExtent - position.pixels <= _scrollThreshold) {
        context.read<DevotionalsCubit>().loadMore();
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  List<Widget> _list(DevotionalsState state) {
    final cubit = context.read<DevotionalsCubit>();
    if (state.status.isLoading) {
      return const [
        Padding(
          padding: EdgeInsets.all(AppSpacing.xxl),
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }
    if (state.status.isFailure) {
      return [
        SizedBox(
          width: double.infinity,
          child: ErrorState(
            state.errorMessage ?? 'Unable to load devotionals',
            centered: false,
            onRetry: cubit.load,
          ),
        ),
      ];
    }
    final items = state.items;
    if (items.isEmpty) {
      return const [
        SizedBox(
          width: double.infinity,
          child: AppCard(
            shadow: false,
            child: EmptyState(
              'No devotionals yet. Reflections from your church family will '
              'appear here once they are published.',
              icon: kDevotionalIcon,
            ),
          ),
        ),
      ];
    }
    final navigator = context.navigator;
    return [
      // Two columns from about 620 wide, each card under the shorter one.
      AdaptiveWrapGrid(
        maxColumns: 2,
        children: [
          for (final d in items)
            DevotionalCard(
              key: ValueKey(d.id),
              devotional: d,
              onTap: () => navigator.openDevotional(d.id),
            ),
        ],
      ),
      const SizedBox(height: AppSpacing.md),
      if (state.isLoadingMore)
        const Padding(
          padding: EdgeInsets.all(AppSpacing.lg),
          child: Center(child: CircularProgressIndicator()),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DevotionalsCubit, DevotionalsState>(
      builder: (context, state) {
        return PageScrollView(
          controller: _scrollController,
          onRefresh: context.read<DevotionalsCubit>().load,
          children: [
            ...widget.header,
            const _DevotionalsHero(),
            const SizedBox(height: AppSpacing.xxl),
            const SectionHeader(
              eyebrow: 'Latest devotionals',
              title: 'Pause, read, reflect',
            ),
            ..._list(state),
          ],
        );
      },
    );
  }
}

/// Dark hero introducing devotionals.
class _DevotionalsHero extends StatelessWidget {
  const _DevotionalsHero();

  @override
  Widget build(BuildContext context) {
    final badge = IconTile(
      icon: kDevotionalIcon,
      size: 60,
      color: context.colors.amber,
      background: Colors.white.withValues(alpha: 0.08),
    );
    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Eyebrow('Written by your community', color: context.colors.onHeroSoft),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Devotionals for the journey',
          style: context.text.headlineMedium?.copyWith(color: Colors.white),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Reflections from your church family to read, pray through and '
          'carry with you.',
          style: context.text.bodyMedium?.copyWith(
            color: Colors.white.withValues(alpha: 0.72),
          ),
        ),
      ],
    );
    return HeroCard(
      child: LayoutBuilder(
        builder: (context, constraints) => constraints.maxWidth < 480
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [badge, const SizedBox(height: AppSpacing.lg), copy],
              )
            : Row(
                children: [
                  badge,
                  const SizedBox(width: AppSpacing.lg),
                  Expanded(child: copy),
                ],
              ),
      ),
    );
  }
}
