import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../application/common/load_status.dart';
import '../../../../application/engage/engage_home_cubit.dart';
import '../../../../domain/bible_series/entities.dart';
import '../../../design_system/components.dart';
import '../../../foundation/formatting/dates.dart';
import '../../../foundation/navigation/app_navigator.dart';

/// "Past Bible Series" (no active series): a horizontal carousel on phones,
/// a grid when there is room for two or more tiles side by side.
class PastSeriesSection extends StatelessWidget {
  const PastSeriesSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          eyebrow: 'Keep growing',
          title: 'Past Bible Series',
          padding: const EdgeInsets.only(bottom: 12),
          trailing: LinkButton(
            label: 'Show all',
            onPressed: context.navigator.openAllBibleSeries,
          ),
        ),
        BlocBuilder<EngageHomeCubit, EngageHomeState>(
          builder: (context, state) {
            final loaded = state.seriesStatus == LoadStatus.success;
            final count = loaded ? state.series.length : 3;
            Widget item(int i) => loaded
                ? PastSeriesTile(series: state.series[i])
                : const PlaceholderBox(
                    height: AppSizes.pastSeriesTileHeight + 70,
                    radius: AppRadii.xl,
                  );
            return LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth >= 2 * AppSizes.pastSeriesTileWidth) {
                  return AdaptiveWrapGrid(
                    minItemWidth: 230,
                    maxColumns: 3,
                    children: [for (var i = 0; i < count; i++) item(i)],
                  );
                }
                final height = AppSizes.pastSeriesTileHeight +
                    MediaQuery.textScalerOf(context).scale(84);
                return SizedBox(
                  height: height,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    clipBehavior: Clip.none,
                    itemCount: count,
                    separatorBuilder: (_, __) =>
                        const SizedBox(width: AppSpacing.md),
                    itemBuilder: (context, i) => SizedBox(
                      width: AppSizes.pastSeriesTileWidth,
                      child: item(i),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }
}

/// A past series: artwork, title and date range.
class PastSeriesTile extends StatelessWidget {
  const PastSeriesTile({super.key, required this.series});

  final BibleSeries series;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      onTap: () => context.navigator.openBibleSeries(series.id),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppNetworkImage(
            url: series.imageUrl,
            height: AppSizes.pastSeriesTileHeight,
            width: double.infinity,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  series.title,
                  style: context.text.titleLarge,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  DateFormats.dateRange(series.startDate, series.endDate),
                  style: context.text.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
