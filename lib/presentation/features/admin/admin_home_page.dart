import 'package:material_ui/material_ui.dart';

import '../../design_system/components.dart';
import '../../foundation/navigation/app_navigator.dart';

/// Admin tab: the review center with the three moderation queues.
///
/// Phone: one queue per row. Tablet: the queues in a grid.
class AdminHomePage extends StatelessWidget {
  const AdminHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final nav = context.navigator;
    return Scaffold(
      body: PageScrollView(
        children: [
          const PageHeading(
            'Admin Panel',
            eyebrow: 'Admin workspace',
            padding: EdgeInsets.only(top: 12, bottom: 20),
          ),
          const _Intro(),
          const SizedBox(height: AppSpacing.xl),
          const SectionHeader(
            eyebrow: 'Pending review',
            title: 'Moderation queues',
          ),
          AdaptiveWrapGrid(
            minItemWidth: 200,
            children: [
              AdminTile(
                icon: const Icon(Icons.person_add_alt_outlined),
                color: context.colors.mistDeep,
                background: context.colors.mist,
                label: 'User Verification',
                description: 'New accounts waiting for access',
                onTap: nav.openUserVerification,
              ),
              AdminTile(
                icon: const PrayingHandsIcon(),
                color: context.colors.sage,
                background: context.colors.sagePale,
                label: 'Prayer Request Approval',
                description: 'Requests to review before they are shared',
                onTap: nav.openPrayerRequestApproval,
              ),
              AdminTile(
                icon: const PraiseHandsIcon(),
                color: context.colors.amberDeep,
                background: context.colors.amberPale,
                label: 'Testimony Approval',
                description: 'Testimonies to review before they are shared',
                onTap: nav.openTestimonyApproval,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Intro extends StatelessWidget {
  const _Intro();

  @override
  Widget build(BuildContext context) {
    return HeroCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconTile(
            icon: Icons.shield_outlined,
            size: 54,
            color: context.colors.sageDark,
            background: context.colors.onHeroWarm,
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Eyebrow('Review center', color: context.colors.onHeroSoft),
                const SizedBox(height: 6),
                Text(
                  'Keep the community safe and welcoming.',
                  style:
                      context.text.headlineSmall?.copyWith(color: Colors.white),
                ),
                const SizedBox(height: 6),
                Text(
                  'Review new members and community submissions before they '
                  'become visible.',
                  style: context.text.bodyMedium?.copyWith(
                    color: Colors.white.withValues(alpha: 0.72),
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

/// A moderation queue entry on the admin home.
class AdminTile extends StatelessWidget {
  const AdminTile({
    super.key,
    required this.icon,
    required this.color,
    required this.label,
    required this.onTap,
    this.background,
    this.description,
  });

  /// Sized and coloured by the tile.
  final Widget icon;

  /// Icon and accent colour of the queue kind.
  final Color color;
  final String label;
  final VoidCallback onTap;

  /// Icon tile fill.
  final Color? background;
  final String? description;

  @override
  Widget build(BuildContext context) {
    final background = this.background ?? context.colors.sagePale;
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: context.text.titleMedium),
        if (description != null) ...[
          const SizedBox(height: 2),
          Text(description!, style: context.text.bodySmall),
        ],
      ],
    );
    final tile =
        IconTile(iconWidget: icon, color: color, background: background);
    final chevron =
        Icon(Icons.chevron_right_rounded, color: context.colors.inkFaint);
    return Semantics(
      button: true,
      child: AppCard(
        onTap: onTap,
        padding: const EdgeInsets.all(AppSpacing.lg),
        // Narrow grid cells (three across on tablets) stack the icon above.
        child: LayoutBuilder(
          builder: (context, constraints) => constraints.maxWidth < 260
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [tile, chevron],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    text,
                  ],
                )
              : Row(
                  children: [
                    tile,
                    const SizedBox(width: AppSpacing.md),
                    Expanded(child: text),
                    const SizedBox(width: AppSpacing.sm),
                    chevron,
                  ],
                ),
        ),
      ),
    );
  }
}
