import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/bible_series/all_bible_series_cubit.dart';
import '../../../application/common/load_status.dart';
import '../../../domain/bible_series/entities.dart';
import '../../design_system/components.dart';
import '../../foundation/formatting/dates.dart';
import '../../foundation/navigation/app_navigator.dart';

/// All Bible series: one column on phones, two on tablets. Expects an
/// [AllBibleSeriesCubit] above it.
class AllBibleSeriesPage extends StatelessWidget {
  const AllBibleSeriesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const AppHeader(title: 'Bible Series', eyebrow: 'Library'),
            Expanded(
              child: BlocBuilder<AllBibleSeriesCubit, AllBibleSeriesState>(
                builder: (context, state) {
                  if (state.status.isFailure) {
                    return ErrorState(state.errorMessage ?? '');
                  }
                  if (state.status.isLoading) return const LoadingState();
                  return _SeriesList(series: state.series);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A list of rows of cards, not a fixed-extent grid: cards grow with their
/// text (subtitle lines, text scale).
class _SeriesList extends StatelessWidget {
  const _SeriesList({required this.series});

  final List<BibleSeries> series;

  @override
  Widget build(BuildContext context) {
    final gutter = context.pageGutter;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - 2 * gutter).clamp(0.0, 960.0);
        final columns = AdaptiveWrapGrid.columnsFor(
          width,
          minItemWidth: 320,
          maxColumns: 2,
        );
        final rows = (series.length / columns).ceil();
        return ListView.builder(
          padding: EdgeInsets.fromLTRB(gutter, 20, gutter, 40),
          itemCount: rows,
          itemBuilder: (context, r) => Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var c = 0; c < columns; c++) ...[
                      if (c > 0) const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: r * columns + c < series.length
                            ? BibleSeriesListCard(
                                series: series[r * columns + c],
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// A series in the list: artwork filling the left third at the card's
/// height, title, subtitle and dates.
class BibleSeriesListCard extends StatelessWidget {
  const BibleSeriesListCard({super.key, required this.series});

  final BibleSeries series;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      onTap: () => context.navigator.openBibleSeries(series.id),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: MediaQuery.textScalerOf(context)
              .scale(AppSizes.seriesListCardHeight),
        ),
        // The text decides the card height (at least the minimum above);
        // the image fills the left third at whatever height that is.
        child: LayoutBuilder(
          builder: (context, constraints) {
            final imageWidth = constraints.maxWidth / 3;
            return Stack(
              // Card width and minimum height reach the text column.
              fit: StackFit.passthrough,
              children: [
                PositionedDirectional(
                  start: 0,
                  top: 0,
                  bottom: 0,
                  width: imageWidth,
                  child: AppNetworkImage(url: series.imageUrl),
                ),
                Padding(
                  padding: EdgeInsetsDirectional.only(start: imageWidth),
                  child: _SeriesText(series: series),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SeriesText extends StatelessWidget {
  const _SeriesText({required this.series});

  final BibleSeries series;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (series.isActive) ...[
                  const StatusBadge(
                    'Current',
                    background: AppColors.sagePale,
                  ),
                  const SizedBox(height: 6),
                ],
                Text(series.title, style: context.text.titleLarge),
                if (series.subTitle.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    series.subTitle,
                    style: context.textStyles.muted,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: 6),
                Text(
                  DateFormats.dateRange(series.startDate, series.endDate),
                  style: context.text.labelSmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          const Icon(
            Icons.chevron_right_rounded,
            color: AppColors.inkFaint,
            size: 20,
          ),
        ],
      ),
    );
  }
}
