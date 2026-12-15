import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../tokens.dart';

/// Placeholder layout shown in place of content that is still loading, so
/// the screen keeps its shape instead of jumping when the data arrives.
/// Build the layout from [SkeletonBox]es; the whole subtree pulses gently
/// (still when the platform asks for reduced motion). Read as "Loading" by
/// screen readers.
class SkeletonPulse extends StatefulWidget {
  const SkeletonPulse({super.key, required this.child});

  final Widget child;

  @override
  State<SkeletonPulse> createState() => _SkeletonPulseState();
}

class _SkeletonPulseState extends State<SkeletonPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    duration: const Duration(milliseconds: 1400),
    vsync: this,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller
        ..stop()
        ..value = 0;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading',
      container: true,
      child: ExcludeSemantics(
        child: FadeTransition(
          opacity: Tween<double>(begin: 1, end: 0.45).animate(
            CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

/// A block of a [SkeletonPulse] layout: a line of text, an avatar
/// ([circle]) or a card. [color] defaults to the palette's placeholder; on
/// dark surfaces pass a translucent white.
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({
    super.key,
    this.width,
    this.height = 12,
    this.radius = AppRadii.xs,
    this.circle = false,
    this.color,
  });

  /// `null` fills the available width.
  final double? width;
  final double height;
  final double radius;
  final bool circle;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: circle ? height : width,
      height: height,
      decoration: BoxDecoration(
        color: color ?? context.colors.placeholder,
        shape: circle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: circle ? null : BorderRadius.circular(radius),
      ),
    );
  }
}
