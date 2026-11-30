import 'dart:math' as math;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../application/engage/engage_home_cubit.dart';
import '../../../../domain/bible_series/entities.dart';
import '../../../design_system/components.dart';
import '../../../foundation/navigation/app_navigator.dart';

/// Minimum height of the journey card (phone / tablet column); taller when
/// its layout gives it a greater min height.
const _minHeightCompact = 400.0;
const _minHeightWide = 520.0;

/// Current (active) series card, or a soft placeholder while loading.
class CurrentSeriesSection extends StatelessWidget {
  const CurrentSeriesSection({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<EngageHomeCubit, EngageHomeState>(
      builder: (context, state) {
        final series = state.currentSeries;
        return LayoutBuilder(
          builder: (context, constraints) {
            // In the tablet's left column the card is narrower but taller,
            // and stretches to the height of life together beside it.
            final wide = constraints.maxWidth < 600 &&
                MediaQuery.sizeOf(context).width >= 600;
            final minHeight = math.max(
              wide ? _minHeightWide : _minHeightCompact,
              constraints.minHeight,
            );
            if (series == null) {
              return PlaceholderBox(
                height: minHeight,
                width: double.infinity,
                radius: AppRadii.xxl,
              );
            }
            return CurrentSeriesCard(
              series: series,
              userProgress: state.seriesProgress.toDouble(),
              expectedProgress: state.expectedSeriesProgress,
              minHeight: minHeight,
            );
          },
        );
      },
    );
  }
}

/// The "journey" card: series artwork under a deep gradient, the series
/// title, progress against today's target and the call to continue.
class CurrentSeriesCard extends StatelessWidget {
  const CurrentSeriesCard({
    super.key,
    required this.series,
    required this.userProgress,
    required this.expectedProgress,
    this.minHeight = _minHeightCompact,
  });

  final BibleSeries series;
  final double userProgress;
  final double expectedProgress;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    final white80 = Colors.white.withValues(alpha: 0.8);
    final small = context.text.labelSmall;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.xxl),
        boxShadow: context.colors.shadowRaised,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadii.xxl),
        child: Stack(
          children: [
            Positioned.fill(
              child: ColoredBox(
                color: context.colors.sageDark,
                child: series.imageUrl.isEmpty
                    ? null
                    : AppNetworkImage(url: series.imageUrl),
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      context.colors.sageDeep.withValues(alpha: 0.2),
                      context.colors.sageDeep.withValues(alpha: 0.45),
                      context.colors.sageDeep.withValues(alpha: 0.94),
                    ],
                    stops: const [0, 0.38, 1],
                  ),
                ),
              ),
            ),
            const Positioned(
              top: 20,
              left: 22,
              child: StatusBadge(
                'Current series',
                color: Colors.white,
                background: Color(0x33ffffff),
                icon: Icons.local_fire_department_outlined,
              ),
            ),
            ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: minHeight,
                minWidth: double.infinity,
              ),
              child: Align(
                alignment: Alignment.bottomLeft,
                child: Padding(
                  // Top padding keeps the content clear of the badge.
                  padding: const EdgeInsets.fromLTRB(22, 64, 22, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Continue your journey with',
                        style: context.textStyles.eyebrow
                            .copyWith(color: context.colors.onHeroSoft),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        series.title,
                        style: context.text.displayLarge
                            ?.copyWith(color: Colors.white),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (series.subTitle.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(
                          series.subTitle,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style:
                              context.text.bodyMedium?.copyWith(color: white80),
                        ),
                      ],
                      const SizedBox(height: 20),
                      AppProgressBar(
                        value: userProgress / 100,
                        target: expectedProgress / 100,
                        color: context.colors.onHeroSoft,
                        trackColor: Colors.white.withValues(alpha: 0.22),
                        markerColor: context.colors.onHeroWarm,
                        semanticsLabel: 'Series progress',
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${userProgress.toInt()}% Complete',
                              style: small?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Text(
                            'Target: ${expectedProgress.toInt()}%',
                            style: small?.copyWith(color: white80),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      PrimaryButton(
                        label: 'Continue Reading',
                        tone: PrimaryButtonTone.light,
                        onPressed: () =>
                            context.navigator.openBibleSeries(series.id),
                      ),
                      const SizedBox(height: 6),
                      Center(
                        child: TextButton(
                          onPressed: context.navigator.openAllBibleSeries,
                          style: TextButton.styleFrom(
                            foregroundColor: white80,
                          ),
                          child: Text(
                            'View Past Bible Series',
                            style: context.text.labelMedium?.copyWith(
                              color: white80,
                              decoration: TextDecoration.underline,
                              decorationColor: white80,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
