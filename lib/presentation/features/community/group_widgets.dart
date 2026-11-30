import 'package:material_ui/material_ui.dart';

import '../../design_system/components.dart';

/// Horizontal progress bar with an optional target marker.
class GroupProgressBar extends StatelessWidget {
  const GroupProgressBar({
    super.key,
    required this.progress,
    this.target,
    this.color,
  });

  /// 0-100, or `null` when unknown (empty bar).
  final int? progress;

  /// Expected progress (0-100) by today.
  final double? target;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final color = this.color ?? context.colors.sage;
    final target = this.target;
    return AppProgressBar(
      value: (progress ?? 0) / 100,
      target: target == null ? null : target / 100,
      color: color,
      markerColor: context.colors.sageInk,
      height: 6,
    );
  }
}

/// Small spinner used in place of buttons while an action runs.
class SmallSpinner extends StatelessWidget {
  const SmallSpinner({super.key, this.color, this.box = 40});

  final Color? color;

  /// Size of the square the spinner is centred in.
  final double box;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: box,
      child: Center(
        child: SizedBox.square(
          dimension: 18,
          child: CircularProgressIndicator(strokeWidth: 2, color: color),
        ),
      ),
    );
  }
}

/// The amber "trophy" badge of challenge groups. Light in both themes, as it
/// sits on hero cards as well as on sheets.
class GroupBadge extends StatelessWidget {
  const GroupBadge({
    super.key,
    this.icon = Icons.emoji_events_outlined,
    this.size = 54,
  });

  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) => IconTile(
        icon: icon,
        size: size,
        color: context.colors.sageDark,
        background: context.colors.onHeroWarm,
      );
}

/// Sheet title block: optional badge, serif title and a muted intro.
class SheetTitle extends StatelessWidget {
  const SheetTitle({
    super.key,
    required this.title,
    this.intro,
    this.icon,
    this.eyebrow,
  });

  final String title;
  final String? intro;
  final IconData? icon;
  final String? eyebrow;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (icon != null) ...[
          GroupBadge(icon: icon!, size: 46),
          const SizedBox(height: AppSpacing.md),
        ],
        if (eyebrow != null) ...[
          Eyebrow(eyebrow!),
          const SizedBox(height: AppSpacing.xs),
        ],
        Text(title, style: context.text.headlineSmall),
        if (intro != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(intro!, style: context.textStyles.muted),
        ],
      ],
    );
  }
}
