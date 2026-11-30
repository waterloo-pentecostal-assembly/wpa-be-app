import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../application/common/load_status.dart';
import '../../../../application/devotionals/devotionals_cubit.dart';
import '../../../design_system/components.dart';
import '../../../foundation/navigation/app_navigator.dart';
import '../../devotionals/devotional_card.dart';
import 'life_together_section.dart';

/// Home "From your church family · Community devotionals": the newest
/// devotionals ([kHomePreviewCount]) as a carousel of cards, with "View all"
/// opening the Community tab's devotionals. Left out (with its [padding])
/// when there are none or they can't load: there is nothing to do here yet
/// without them.
///
/// Expects a [DevotionalsCubit] above it, loading [kHomePreviewCount].
class CommunityDevotionalsSection extends StatelessWidget {
  const CommunityDevotionalsSection({
    super.key,
    this.padding = EdgeInsets.zero,
  });

  /// Around the section when it's shown.
  final EdgeInsetsGeometry padding;

  /// Narrowest card before the carousel shows fewer side by side.
  static const _minCardWidth = 280.0;

  @override
  Widget build(BuildContext context) {
    final navigator = context.navigator;
    return BlocBuilder<DevotionalsCubit, DevotionalsState>(
      builder: (context, state) {
        final loading = state.status.isLoading;
        final items = state.status.isSuccess
            ? state.items.take(kHomePreviewCount).toList()
            : const [];
        if (!loading && items.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionHeader(
                eyebrow: 'From your church family',
                title: 'Community devotionals',
                padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                trailing: HomeViewAllLink(
                  semanticLabel: 'View all devotionals',
                  onTap: navigator.openDevotionals,
                ),
              ),
              CardCarousel(
                itemCount: loading ? kHomePreviewCount : items.length,
                itemBuilder: (context, i) => loading
                    ? const PlaceholderBox(height: 230, radius: AppRadii.xl)
                    : DevotionalPreviewCard(
                        devotional: items[i],
                        onTap: () => navigator.openDevotional(items[i].id),
                      ),
                minCardWidth: _minCardWidth,
                maxPerView: kHomePreviewCount,
              ),
            ],
          ),
        );
      },
    );
  }
}
