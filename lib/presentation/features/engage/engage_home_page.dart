import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/common/load_status.dart';
import '../../../application/engage/engage_home_cubit.dart';
import '../../../application/featured_content/featured_content_cubit.dart';
import '../../design_system/components.dart';
import 'widgets/community_shortcuts.dart';
import 'widgets/current_series_card.dart';
import 'widgets/featured_content_section.dart';
import 'widgets/give_card.dart';
import 'widgets/past_series_carousel.dart';

/// Engage tab root ("Today"). Expects an [EngageHomeCubit] and a
/// [FeaturedContentCubit] (what is featured now) above it.
///
/// Phone: one column (series, pray & celebrate, featured, give).
/// Tablet: the current series card on the left, the community shortcuts on
/// the right, then the featured content and the give card across the full
/// width. Without an active series: pray & celebrate, featured, past series,
/// give.
class EngageHomePage extends StatelessWidget {
  const EngageHomePage({super.key, required this.fallbackGiveUrl});

  /// Opened by the give card when the links doc has no usable `give_link`.
  final String fallbackGiveUrl;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocBuilder<EngageHomeCubit, EngageHomeState>(
        buildWhen: (a, b) =>
            a.status != b.status ||
            a.hasActiveSeries != b.hasActiveSeries ||
            a.firstName != b.firstName ||
            a.dayPart != b.dayPart,
        builder: (context, state) {
          if (state.status.isLoading) return const LoadingState();
          return PageScrollView(
            onRefresh: () => Future.wait([
              context.read<EngageHomeCubit>().refresh(),
              context.read<FeaturedContentCubit>().load(),
            ]),
            children: [
              PageHeading(
                _greeting(state),
                padding: const EdgeInsets.only(top: 16, bottom: 20),
              ),
              if (state.hasActiveSeries) ...[
                const TwoColumn(
                  startFlex: 23,
                  endFlex: 17,
                  start: CurrentSeriesSection(),
                  end: _PrayAndCelebrate(),
                ),
                const SizedBox(height: AppSpacing.xxl),
                const FeaturedContentSection(),
              ] else ...[
                const _PrayAndCelebrate(),
                const SizedBox(height: AppSpacing.xxl),
                const FeaturedContentSection(),
                const PastSeriesSection(),
                const SizedBox(height: AppSpacing.xxl),
              ],
              GiveCard(fallbackUrl: fallbackGiveUrl),
            ],
          );
        },
      ),
    );
  }
}

/// "Good morning, Ada!" / "Good evening, Ada!" (no name when it's empty).
String _greeting(EngageHomeState state) {
  final hello = switch (state.dayPart) {
    DayPart.morning => 'Good morning',
    DayPart.evening => 'Good evening',
  };
  final name = state.firstName.trim();
  return name.isEmpty ? '$hello!' : '$hello, $name!';
}

/// "Pray & celebrate": the prayer request and testimony shortcut cards,
/// side by side when there is room.
class _PrayAndCelebrate extends StatelessWidget {
  const _PrayAndCelebrate();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          eyebrow: 'Life together',
          title: 'Pray & celebrate',
          padding: EdgeInsets.only(bottom: 12),
        ),
        AdaptiveWrapGrid(
          minItemWidth: 300,
          maxColumns: 2,
          children: [
            CommunityShortcuts.prayerRequests(),
            CommunityShortcuts.testimonies(),
          ],
        ),
      ],
    );
  }
}
