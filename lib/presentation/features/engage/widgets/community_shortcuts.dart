import 'package:material_ui/material_ui.dart';

import '../../../design_system/components.dart';
import '../../../foundation/navigation/app_navigator.dart';
import '../../community_posts/new_post_form.dart';
import '../../community_posts/post_copy.dart';

/// Home card with VIEW ALL / VIEW MY / + shortcuts for a post kind.
class CommunityShortcuts extends StatelessWidget {
  const CommunityShortcuts.prayerRequests({super.key})
      : copy = PostCopy.prayerRequests;

  const CommunityShortcuts.testimonies({super.key})
      : copy = PostCopy.testimonies;

  final PostCopy copy;

  void _open(BuildContext context, PostsTab tab) => copy.isPrayerRequest
      ? context.navigator.openPrayerRequests(tab: tab)
      : context.navigator.openTestimonies(tab: tab);

  @override
  Widget build(BuildContext context) {
    final prayer = copy.isPrayerRequest;
    final icon = IconTile(
      icon:
          prayer ? Icons.favorite_border_rounded : Icons.auto_awesome_outlined,
      color: prayer ? AppColors.sage : AppColors.amberDeep,
      background: prayer ? AppColors.sagePale : AppColors.amberPale,
    );
    final titles = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(copy.title, style: context.text.titleLarge),
        const SizedBox(height: 2),
        Text(
          prayer
              ? 'Carry one another in prayer.'
              : 'Celebrate what God is doing.',
          style: context.text.bodySmall,
        ),
      ],
    );
    final add = AddCircleButton(
      tooltip: copy.newPostHint,
      onTap: () => showNewPostForm(context, copy),
    );
    final viewAll = _ShortcutTile(
      lead: 'VIEW ALL',
      noun: copy.shortcutNoun,
      onTap: () => _open(context, PostsTab.all),
    );
    final viewMine = _ShortcutTile(
      lead: 'VIEW MY',
      noun: copy.shortcutNoun,
      onTap: () => _open(context, PostsTab.mine),
    );
    return AppCard(
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Narrow for the current text size: title under the icon row and
          // the two shortcuts stacked, so nothing is cut off.
          final narrow = constraints.maxWidth <
              MediaQuery.textScalerOf(context).scale(300);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (narrow) ...[
                Row(children: [icon, const Spacer(), add]),
                const SizedBox(height: AppSpacing.md),
                titles,
              ] else
                Row(
                  children: [
                    icon,
                    const SizedBox(width: AppSpacing.md),
                    Expanded(child: titles),
                    const SizedBox(width: AppSpacing.sm),
                    add,
                  ],
                ),
              const SizedBox(height: AppSpacing.lg),
              if (narrow) ...[
                viewAll,
                const SizedBox(height: AppSpacing.sm),
                viewMine,
              ] else
                Row(
                  children: [
                    Expanded(child: viewAll),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(child: viewMine),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }
}

class _ShortcutTile extends StatelessWidget {
  const _ShortcutTile({
    required this.lead,
    required this.noun,
    required this.onTap,
  });

  final String lead;
  final String noun;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.sagePale,
      borderRadius: BorderRadius.circular(AppRadii.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadii.md),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      lead,
                      style: context.textStyles.eyebrow.copyWith(
                        fontSize: 10,
                        color: AppColors.inkSoft,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      noun,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.textStyles.buttonSmall
                          .copyWith(fontSize: 13, letterSpacing: 0.6),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_rounded,
                size: 16,
                color: AppColors.sage,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
