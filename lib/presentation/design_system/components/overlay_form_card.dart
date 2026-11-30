import 'package:material_ui/material_ui.dart';

import '../../foundation/layout/window_size.dart';
import '../theme.dart';
import '../tokens.dart';

/// Floating form card over a soft scrim; tapping outside calls [onDismiss].
/// Frame of the overlay forms (new prayer request / testimony, thread).
///
/// Top-aligned on phones (room for the keyboard), centred dialog-width
/// (max 560) on tablets.
class OverlayFormCard extends StatefulWidget {
  const OverlayFormCard({
    super.key,
    required this.onDismiss,
    required this.children,
  });

  final VoidCallback onDismiss;
  final List<Widget> children;

  @override
  State<OverlayFormCard> createState() => _OverlayFormCardState();
}

class _OverlayFormCardState extends State<OverlayFormCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    duration: AppDurations.fade,
    vsync: this,
  )..forward();

  late final Animation<double> _opacity =
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);

  late final Animation<Offset> _slide = Tween(
    begin: const Offset(0, 0.04),
    end: Offset.zero,
  ).animate(_opacity);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final compact = context.windowSize.isCompact;
    return FadeTransition(
      opacity: _opacity,
      child: Material(
        type: MaterialType.transparency,
        child: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                onTap: widget.onDismiss,
                child: ColoredBox(
                  color: context.colors.ink.withValues(alpha: 0.28),
                ),
              ),
            ),
            SafeArea(
              child: Align(
                alignment: compact ? Alignment.topCenter : Alignment.center,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: compact ? 720 : 560),
                  child: SlideTransition(
                    position: _slide,
                    child: Container(
                      margin: const EdgeInsets.all(AppSpacing.lg),
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(AppRadii.xxl),
                        color: context.colors.paper,
                        boxShadow: context.colors.shadowRaised,
                      ),
                      child: ListView(
                        shrinkWrap: true,
                        padding: EdgeInsets.zero,
                        children: widget.children,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
