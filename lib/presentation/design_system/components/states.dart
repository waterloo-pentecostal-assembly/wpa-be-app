import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../tokens.dart';
import 'app_card.dart';

/// Three gently bouncing sage dots.
class LoadingState extends StatefulWidget {
  const LoadingState({super.key});

  @override
  State<LoadingState> createState() => _LoadingStateState();
}

class _LoadingStateState extends State<LoadingState>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    duration: const Duration(milliseconds: 1100),
    vsync: this,
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _dot(double begin, double end, double alpha) {
    final animation = CurvedAnimation(
      parent: _controller,
      curve: Interval(begin, end, curve: Curves.easeInOut),
    );
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final v = animation.value;
        return Transform.translate(
          offset: Offset(0, -14 * (v <= 0.5 ? v : 1 - v)),
          child: child,
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            color: context.colors.sage.withValues(alpha: alpha),
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading',
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _dot(0, 0.8, 1),
              _dot(0.1, 0.9, 0.7),
              _dot(0.2, 1, 0.45),
            ],
          ),
        ),
      ),
    );
  }
}

/// Friendly empty state: icon tile, optional title, message and action.
class EmptyState extends StatelessWidget {
  const EmptyState(
    this.message, {
    super.key,
    this.icon = Icons.auto_awesome_outlined,
    this.iconWidget,
    this.title,
    this.action,
  });

  final String message;
  final IconData? icon;

  /// Drawn instead of [icon] (e.g. a [PrayingHandsIcon]).
  final Widget? iconWidget;
  final String? title;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: AppSpacing.xxl,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (iconWidget != null || icon != null) ...[
                  iconWidget != null
                      ? IconTile(iconWidget: iconWidget, size: 52)
                      : IconTile(icon: icon, size: 52),
                  const SizedBox(height: AppSpacing.md),
                ],
                if (title != null) ...[
                  Text(
                    title!,
                    textAlign: TextAlign.center,
                    style: context.text.titleLarge,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                ],
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: context.textStyles.muted,
                ),
                if (action != null) ...[
                  const SizedBox(height: AppSpacing.lg),
                  action!,
                ],
              ],
            ),
          ),
        ),
      );
}

/// Error message shown in place of content, with an optional Retry.
class ErrorState extends StatelessWidget {
  const ErrorState(
    this.message, {
    super.key,
    this.centered = true,
    this.onRetry,
    this.retryLabel = 'Retry',
  });

  final String message;
  final bool centered;
  final VoidCallback? onRetry;
  final String retryLabel;

  @override
  Widget build(BuildContext context) {
    final content = Row(
      mainAxisSize: centered ? MainAxisSize.min : MainAxisSize.max,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(
            Icons.error_outline_rounded,
            size: 18,
            color: context.colors.error,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Flexible(
          child: Text(
            message,
            style: context.text.bodyMedium
                ?.copyWith(color: context.colors.inkSoft),
          ),
        ),
      ],
    );
    final body = Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment:
            centered ? CrossAxisAlignment.center : CrossAxisAlignment.start,
        children: [
          content,
          if (onRetry != null) ...[
            const SizedBox(height: AppSpacing.sm),
            TextButton(onPressed: onRetry, child: Text(retryLabel)),
          ],
        ],
      ),
    );
    return centered ? Center(child: body) : body;
  }
}
