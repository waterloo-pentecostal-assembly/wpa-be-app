import 'package:material_ui/material_ui.dart';

import '../../foundation/layout/window_size.dart';
import '../theme.dart';
import '../tokens.dart';
import 'app_button.dart';
import 'layout.dart';

/// Upper-case, tracked sage label shown above titles ("A MOMENT TO PAUSE").
class Eyebrow extends StatelessWidget {
  const Eyebrow(this.text, {super.key, this.color, this.maxLines = 1});

  final String text;
  final Color? color;
  final int maxLines;

  @override
  Widget build(BuildContext context) => Text(
        text.toUpperCase(),
        maxLines: maxLines,
        overflow: TextOverflow.ellipsis,
        style: color == null
            ? context.textStyles.eyebrow
            : context.textStyles.eyebrow.copyWith(color: color),
      );
}

/// Sub-page header: a round back button, a centred (eyebrow +) serif title,
/// and an optional trailing action, above a hairline.
class AppHeader extends StatelessWidget {
  const AppHeader({
    super.key,
    required this.title,
    this.onBack,
    this.trailing,
    this.small = false,
    this.padding,
    this.eyebrow,
    this.showBack = true,
    this.divider = true,
  });

  final String title;

  /// Defaults to popping the current route.
  final VoidCallback? onBack;
  final Widget? trailing;

  /// Smaller title (content detail, thread detail).
  final bool small;

  /// Defaults to the page gutter horizontally.
  final EdgeInsetsGeometry? padding;

  /// Optional label above the title ("YOUR LIBRARY").
  final String? eyebrow;
  final bool showBack;
  final bool divider;

  @override
  Widget build(BuildContext context) {
    final gutter = context.pageGutter;
    final style = small ? context.text.titleLarge : context.text.headlineSmall;
    final label = eyebrow;
    final middle = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null) ...[
          Eyebrow(label),
          const SizedBox(height: 3),
        ],
        Text(
          title,
          style: style,
          maxLines: 2,
          textAlign: TextAlign.center,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
    return Container(
      padding: padding ?? EdgeInsets.fromLTRB(gutter, 12, gutter, 14),
      decoration: divider
          ? const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.line)),
            )
          : null,
      child: Row(
        children: [
          if (showBack)
            CircleIconButton(
              icon: Icons.arrow_back_rounded,
              tooltip: 'Back',
              onPressed: onBack ?? () => Navigator.maybePop(context),
            )
          else
            const SizedBox(width: AppSizes.headerButton),
          const SizedBox(width: AppSpacing.md),
          Expanded(child: middle),
          const SizedBox(width: AppSpacing.md),
          trailing ?? const SizedBox(width: AppSizes.headerButton),
        ],
      ),
    );
  }
}

/// Tab-root page title: the WPA eyebrow above a large serif title
/// ("Profile", "Admin Panel", "Good morning, Ada!").
class PageHeading extends StatelessWidget {
  const PageHeading(
    this.text, {
    super.key,
    this.padding,
    this.eyebrow = 'WPA Bible Engagement',
    this.trailing,
  });

  final String text;

  /// Defaults to the page gutter.
  final EdgeInsetsGeometry? padding;

  /// `null` hides the label.
  final String? eyebrow;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final gutter = context.pageGutter;
    final base = context.text.headlineLarge;
    final style =
        context.windowSize.isCompact ? base : base?.copyWith(fontSize: 36);
    final label = eyebrow;
    return Padding(
      padding: padding ?? EdgeInsets.fromLTRB(gutter, 20, gutter, 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (label != null) ...[
                  Eyebrow(label),
                  const SizedBox(height: 6),
                ],
                Text(text, style: style),
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Section title (eyebrow + serif title) with an optional trailing action
/// (e.g. "See all →").
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.trailing,
    this.eyebrow,
    this.padding = const EdgeInsets.only(top: AppSpacing.sm, bottom: 12),
    this.small = false,
  });

  final String title;
  final Widget? trailing;
  final String? eyebrow;
  final EdgeInsetsGeometry padding;

  /// Sans title (sub-sections inside cards).
  final bool small;

  @override
  Widget build(BuildContext context) {
    final label = eyebrow;
    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (label != null) ...[
                  Eyebrow(label),
                  const SizedBox(height: 4),
                ],
                Text(
                  title,
                  style: small
                      ? context.text.titleMedium
                      : context.text.headlineSmall,
                ),
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: AppSpacing.md),
            trailing!,
          ],
        ],
      ),
    );
  }
}
