import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/common/load_status.dart';
import '../../../application/community_posts/post_list_cubit.dart';
import '../../../application/devotionals/devotionals_cubit.dart';
import '../../../application/engage/engage_home_cubit.dart';
import '../../../application/featured_content/featured_content_cubit.dart';
import '../../../domain/prayer_requests/entities.dart';
import '../../../domain/testimonies/entities.dart';
import '../../design_system/components.dart';
import '../../foundation/feature_flags/feature_gate.dart';
import 'widgets/community_devotionals_section.dart';
import 'widgets/current_series_card.dart';
import 'widgets/featured_content_section.dart';
import 'widgets/give_card.dart';
import 'widgets/life_together_section.dart';
import 'widgets/past_series_carousel.dart';

/// Engage tab root ("Today"). Expects an [EngageHomeCubit], a
/// [FeaturedContentCubit] (what is featured now) and the cubits of
/// [LifeTogetherSection] and [CommunityDevotionalsSection] above it.
///
/// Phone: one column, the current series, life together (prayer requests
/// and testimonies), community devotionals (when there are some and the
/// user gets [Feature.devotionals]), featured
/// content, then the give card.
/// Tablet: the current series card on the left and life together on the
/// right, the card stretched to the same height; then the rest across the
/// full width, up to three cards to a row.
/// Without an active series: life together across the full width, and past
/// series after the featured content.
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
              context.read<AllPostsCubit<PrayerRequest>>().refresh(),
              context.read<AllPostsCubit<Testimony>>().refresh(),
              if (context.isFeatureEnabledNow(Feature.devotionals))
                context.read<DevotionalsCubit>().load(),
            ]),
            children: [
              PageHeading(
                _greeting(state),
                padding: const EdgeInsets.only(top: 16, bottom: 20),
              ),
              if (state.hasActiveSeries)
                const TwoColumn(
                  startFlex: 23,
                  endFlex: 17,
                  equalHeights: true,
                  stackedGap: AppSpacing.xxl,
                  start: CurrentSeriesSection(),
                  end: LifeTogetherSection(),
                )
              else
                const LifeTogetherSection(),
              const FeatureGate(
                feature: Feature.devotionals,
                child: CommunityDevotionalsSection(
                  padding: EdgeInsets.only(top: AppSpacing.xxl),
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
              const FeaturedContentSection(),
              if (!state.hasActiveSeries) ...[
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
