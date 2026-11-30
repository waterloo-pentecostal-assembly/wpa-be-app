import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../tokens.dart';

enum PillButtonVariant {
  /// Sage, white label (POST, OK, Yes).
  primary,

  /// Pale sage, sage label (CANCEL).
  secondary,

  /// Quiet text-only button (dialog "No").
  muted,

  /// Red, white label (destructive confirmations).
  destructive,
}

/// Compact rounded button used in forms and dialogs.
class PillButton extends StatelessWidget {
  const PillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = PillButtonVariant.primary,
  });

  final String label;

  /// `null` disables the button.
  final VoidCallback? onPressed;
  final PillButtonVariant variant;

  @override
  Widget build(BuildContext context) {
    final (background, disabled, foreground) = switch (variant) {
      PillButtonVariant.primary => (
          context.colors.sageFill,
          context.colors.sageFill.withValues(alpha: 0.25),
          Colors.white,
        ),
      PillButtonVariant.secondary => (
          context.colors.sagePale,
          context.colors.sagePale,
          context.colors.sage,
        ),
      PillButtonVariant.muted => (
          Colors.transparent,
          Colors.transparent,
          context.colors.inkSoft,
        ),
      PillButtonVariant.destructive => (
          context.colors.errorFill,
          context.colors.errorFill.withValues(alpha: 0.3),
          Colors.white,
        ),
    };
    return TextButton(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(84, 40)),
        shape: const WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(AppRadii.md)),
          ),
        ),
        backgroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.disabled) ? disabled : background,
        ),
        foregroundColor: WidgetStatePropertyAll(foreground),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        ),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      onPressed: onPressed,
      child: Text(
        label,
        style: context.text.labelLarge?.copyWith(color: foreground),
      ),
    );
  }
}

/// Round sage "+" button used in page headers.
class AddCircleButton extends StatelessWidget {
  const AddCircleButton({super.key, required this.onTap, this.tooltip});

  final VoidCallback onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    return CircleIconButton(
      icon: Icons.add_rounded,
      tooltip: tooltip ?? 'Add',
      onPressed: onTap,
      variant: CircleIconButtonVariant.filled,
    );
  }
}

enum CircleIconButtonVariant {
  /// White with a hairline border (back, menu).
  outlined,

  /// Sage with a white icon (add).
  filled,

  /// Translucent dark over imagery (hero back button).
  glass,

  /// Pale sage tile.
  soft,
}

/// 42 px round icon button from the design's headers.
class CircleIconButton extends StatelessWidget {
  const CircleIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.variant = CircleIconButtonVariant.outlined,
    this.size = AppSizes.headerButton,
    this.iconSize = 20,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final CircleIconButtonVariant variant;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, border) = switch (variant) {
      CircleIconButtonVariant.outlined => (
          context.colors.surface,
          context.colors.ink,
          context.colors.line,
        ),
      CircleIconButtonVariant.filled => (
          context.colors.sageFill,
          Colors.white,
          context.colors.sageFill,
        ),
      CircleIconButtonVariant.glass => (
          const Color(0x7312221e),
          Colors.white,
          Colors.white.withValues(alpha: 0.25),
        ),
      CircleIconButtonVariant.soft => (
          context.colors.sagePale,
          context.colors.sage,
          context.colors.sagePale,
        ),
    };
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon, size: iconSize),
      style: IconButton.styleFrom(
        fixedSize: Size.square(size),
        minimumSize: Size.square(size),
        padding: EdgeInsets.zero,
        backgroundColor: bg,
        foregroundColor: fg,
        disabledBackgroundColor: bg.withValues(alpha: 0.5),
        side: BorderSide(color: border),
        shape: const CircleBorder(),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );
  }
}

enum PrimaryButtonTone {
  /// Sage button, darker icon tile.
  sage,

  /// White button with ink label (on dark imagery / hero cards).
  light,
}

/// The design's main call to action: a 52 px rounded button with the label
/// on the left and an icon tile on the right ("Continue today's reading →").
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon = Icons.arrow_forward_rounded,
    this.tone = PrimaryButtonTone.sage,
    this.busy = false,
    this.expand = true,
  });

  final String label;

  /// `null` disables the button.
  final VoidCallback? onPressed;
  final IconData? icon;
  final PrimaryButtonTone tone;

  /// Shows a spinner in the icon tile and ignores taps.
  final bool busy;

  /// Fill the available width.
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final light = tone == PrimaryButtonTone.light;
    final enabled = onPressed != null && !busy;
    final bg = light ? context.colors.surface : context.colors.sageFill;
    final fg = light ? context.colors.ink : Colors.white;
    final tile = light ? context.colors.sageFill : context.colors.sageDark;
    final minHeight =
        MediaQuery.textScalerOf(context).scale(AppSizes.primaryButtonHeight);
    final content = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      children: [
        Flexible(
          fit: expand ? FlexFit.tight : FlexFit.loose,
          child: Text(
            label,
            style: context.text.labelLarge?.copyWith(color: fg),
          ),
        ),
        if (icon != null || busy) ...[
          const SizedBox(width: AppSpacing.md),
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: tile,
              borderRadius: BorderRadius.circular(AppRadii.md),
            ),
            alignment: Alignment.center,
            child: busy
                ? const SizedBox.square(
                    dimension: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Icon(icon, size: 18, color: Colors.white),
          ),
        ],
      ],
    );
    return Opacity(
      opacity: enabled || busy ? 1 : 0.45,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadii.lg),
          onTap: enabled ? onPressed : null,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: minHeight),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                18,
                7,
                icon != null || busy ? 7 : 18,
                7,
              ),
              child: Center(widthFactor: expand ? null : 1, child: content),
            ),
          ),
        ),
      ),
    );
  }
}

/// Small pale-sage action ("I'll pray", "Save", "Nudge"). [selected] fills it
/// with sage.
class SoftButton extends StatelessWidget {
  const SoftButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.iconWidget,
    this.selected = false,
    this.tooltip,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  /// Drawn instead of [icon] (e.g. a [PrayingHandsIcon]), sized and coloured
  /// like it.
  final Widget? iconWidget;
  final bool selected;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? Colors.white : context.colors.sage;
    final bg = selected ? context.colors.sageFill : context.colors.sagePale;
    final button = Material(
      color: bg,
      borderRadius: BorderRadius.circular(AppRadii.sm),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadii.sm),
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (iconWidget != null || icon != null) ...[
                IconTheme.merge(
                  data: IconThemeData(size: 16, color: fg),
                  child: iconWidget ?? Icon(icon),
                ),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  label,
                  style: context.textStyles.buttonSmall.copyWith(color: fg),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (tooltip == null) return button;
    return Tooltip(message: tooltip, child: button);
  }
}

/// Text-only sage link button with an optional trailing arrow ("See all →").
class LinkButton extends StatelessWidget {
  const LinkButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon = Icons.arrow_forward_rounded,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        minimumSize: const Size(0, 32),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: context.textStyles.link),
          if (icon != null) ...[
            const SizedBox(width: 4),
            Icon(icon, size: 16, color: context.colors.sage),
          ],
        ],
      ),
    );
  }
}
