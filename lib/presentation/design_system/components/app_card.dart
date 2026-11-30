import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../tokens.dart';

/// White card with a hairline border and a soft shadow (posts, comments,
/// threads, queues, list rows).
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.margin = EdgeInsets.zero,
    this.color,
    this.borderColor,
    this.radius = AppRadii.xl,
    this.onTap,
    this.shadow = true,
    this.accent,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final Color? color;
  final Color? borderColor;
  final double radius;
  final VoidCallback? onTap;
  final bool shadow;

  /// Optional coloured stripe on the leading edge (post kind, queue kind).
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: BorderSide(color: borderColor ?? context.colors.line),
    );
    Widget content = Padding(padding: padding, child: child);
    final stripe = accent;
    if (stripe != null) {
      // A 4 px band clipped by the rounded shape (like a CSS border-left);
      // the card's 1 px outline paints over its outer edge.
      content = Stack(
        children: [
          Padding(padding: const EdgeInsets.only(left: 2), child: content),
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: 4,
            child: ColoredBox(color: stripe),
          ),
        ],
      );
    }
    return Padding(
      padding: margin,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          boxShadow: shadow ? context.colors.shadowSoft : null,
        ),
        child: Material(
          color: color ?? context.colors.surface,
          shape: shape,
          clipBehavior: Clip.antiAlias,
          child:
              onTap == null ? content : InkWell(onTap: onTap, child: content),
        ),
      ),
    );
  }
}

/// Dark sage gradient card (group hero, challenge hero, profile card).
class HeroCard extends StatelessWidget {
  const HeroCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.xl),
    this.radius = AppRadii.xxl,
    this.flat = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  /// Solid sage instead of the gradient (profile card).
  final bool flat;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        color: flat ? context.colors.sageFill : null,
        gradient: flat
            ? null
            : LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  context.colors.sageGlow,
                  context.colors.sageDark,
                  context.colors.sageDeep
                ],
                stops: [0, 0.38, 1],
              ),
        boxShadow: context.colors.shadowRaised,
      ),
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: Colors.white),
        child: IconTheme.merge(
          data: const IconThemeData(color: Colors.white),
          child: child,
        ),
      ),
    );
  }
}

/// Rounded square icon tile ("menu-icon", "engagement-card-icon").
class IconTile extends StatelessWidget {
  const IconTile({
    super.key,
    this.icon,
    this.iconWidget,
    this.size = AppSizes.iconTile,
    this.color,
    this.background,
    this.iconSize,
  }) : assert(
          (icon == null) != (iconWidget == null),
          'Give an icon or an iconWidget',
        );

  final IconData? icon;

  /// Drawn instead of [icon] (e.g. a [PrayingHandsIcon]), sized and coloured
  /// like it.
  final Widget? iconWidget;
  final double size;
  final Color? color;
  final Color? background;
  final double? iconSize;

  @override
  Widget build(BuildContext context) {
    final background = this.background ?? context.colors.sagePale;
    final color = this.color ?? context.colors.sage;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      alignment: Alignment.center,
      child: IconTheme.merge(
        data: IconThemeData(size: iconSize ?? size * 0.5, color: color),
        child: iconWidget ?? Icon(icon),
      ),
    );
  }
}

/// Tiny upper-case status label ("PENDING", "TESTIMONY", "YOU").
class StatusBadge extends StatelessWidget {
  const StatusBadge(
    this.label, {
    super.key,
    this.color,
    this.background,
    this.icon,
    this.iconWidget,
  });

  final String label;
  final Color? color;

  /// Optional pill background.
  final Color? background;
  final IconData? icon;

  /// Drawn instead of [icon] (e.g. a [PrayingHandsIcon]), coloured like it.
  final Widget? iconWidget;

  @override
  Widget build(BuildContext context) {
    final color = this.color ?? context.colors.sage;
    final text = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (iconWidget != null || icon != null) ...[
          IconTheme.merge(
            data: IconThemeData(size: 12, color: color),
            child: iconWidget ?? Icon(icon),
          ),
          const SizedBox(width: 4),
        ],
        Flexible(
          child: Text(
            label.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.textStyles.eyebrow.copyWith(
              color: color,
              fontSize: 10,
              letterSpacing: 1.0,
            ),
          ),
        ),
      ],
    );
    final bg = background;
    if (bg == null) return text;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: text,
    );
  }
}

/// Thin rounded progress bar, with an optional target marker.
class AppProgressBar extends StatelessWidget {
  const AppProgressBar({
    super.key,
    required this.value,
    this.target,
    this.color,
    this.trackColor,
    this.markerColor,
    this.height = 6,
    this.semanticsLabel,
  });

  /// 0..1.
  final double value;

  /// 0..1; drawn as a short vertical marker.
  final double? target;
  final Color? color;
  final Color? trackColor;
  final Color? markerColor;
  final double height;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final markerColor = this.markerColor ?? context.colors.amber;
    final trackColor = this.trackColor ?? context.colors.sageSoft;
    final color = this.color ?? context.colors.sage;
    final v = value.clamp(0.0, 1.0);
    final t = target?.clamp(0.0, 1.0);
    return Semantics(
      label: semanticsLabel,
      value: '${(v * 100).round()}%',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          return SizedBox(
            height: height + 6,
            child: Stack(
              alignment: Alignment.centerLeft,
              children: [
                Container(
                  height: height,
                  decoration: BoxDecoration(
                    color: trackColor,
                    borderRadius: BorderRadius.circular(height),
                  ),
                ),
                AnimatedContainer(
                  duration: AppDurations.fade,
                  curve: Curves.easeOutCubic,
                  height: height,
                  width: w * v,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(height),
                  ),
                ),
                if (t != null)
                  Positioned(
                    left: (w * t - 1.5).clamp(0.0, w - 3),
                    top: 0,
                    bottom: 0,
                    child: Container(
                      width: 3,
                      decoration: BoxDecoration(
                        color: markerColor,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Soft rounded placeholder box shown while images/content load.
class PlaceholderBox extends StatelessWidget {
  const PlaceholderBox({
    super.key,
    this.width,
    this.height,
    this.radius = AppRadii.lg,
  });

  final double? width;
  final double? height;
  final double radius;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Container(
          width: width,
          height: height,
          color: context.colors.placeholder,
        ),
      );
}
