import 'package:material_ui/material_ui.dart';

/// Praying hands, drawn as an outline icon (Material Icons has none). Sized
/// and coloured like an [Icon]: [size] and [color], else the [IconTheme].
class PrayingHandsIcon extends StatelessWidget {
  const PrayingHandsIcon({
    super.key,
    this.size,
    this.color,
    this.semanticLabel,
  });

  final double? size;
  final Color? color;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => _PaintedIcon(
        size: size,
        color: color,
        semanticLabel: semanticLabel,
        painter: _PrayingHandsPainter.new,
      );
}

/// Raised (praise) hands, drawn as an outline icon (Material Icons has
/// none). Sized and coloured like an [Icon].
class PraiseHandsIcon extends StatelessWidget {
  const PraiseHandsIcon({
    super.key,
    this.size,
    this.color,
    this.semanticLabel,
  });

  final double? size;
  final Color? color;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => _PaintedIcon(
        size: size,
        color: color,
        semanticLabel: semanticLabel,
        painter: _PraiseHandsPainter.new,
      );
}

class _PaintedIcon extends StatelessWidget {
  const _PaintedIcon({
    required this.size,
    required this.color,
    required this.semanticLabel,
    required this.painter,
  });

  final double? size;
  final Color? color;
  final String? semanticLabel;
  final CustomPainter Function(Color color) painter;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final size = this.size ?? theme.size ?? 24;
    var color = this.color ?? theme.color ?? const Color(0xFF000000);
    final opacity = theme.opacity;
    if (this.color == null && opacity != null && opacity != 1) {
      color = color.withValues(alpha: color.a * opacity);
    }
    final icon = SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: painter(color)),
    );
    return Semantics(
      label: semanticLabel,
      excludeSemantics: semanticLabel == null,
      child: ExcludeSemantics(child: icon),
    );
  }
}

/// Strokes paths drawn on a 24 x 24 grid.
abstract class _GridIconPainter extends CustomPainter {
  _GridIconPainter(this.color);

  final Color color;

  double get strokeWidth;

  void draw(Canvas canvas, Paint stroke);

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / 24, size.height / 24);
    draw(
      canvas,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..isAntiAlias = true,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_GridIconPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Mirrors [path] (drawn on the right of the centre line) to the left.
Path _mirrored(Path path) => path
    .transform(Matrix4.diagonal3Values(-1, 1, 1).storage)
    .shift(const Offset(24, 0));

class _PrayingHandsPainter extends _GridIconPainter {
  _PrayingHandsPainter(super.color);

  @override
  double get strokeWidth => 1.6;

  @override
  void draw(Canvas canvas, Paint stroke) {
    // The right hand: from the fingertips, where the hands meet, down the
    // outer edge to the cuff, then back up to where the palms meet.
    final hand = Path()
      ..moveTo(12, 2.4)
      ..cubicTo(13.3, 2.4, 14.2, 3.3, 14.6, 4.6)
      ..lineTo(17.0, 13.0)
      ..cubicTo(17.2, 13.8, 17.6, 14.6, 18.0, 15.0)
      ..moveTo(15.0, 18.0)
      ..lineTo(12, 15.6);
    // The cuff of the sleeve, turned with the forearm.
    final cuff = Path()
      ..moveTo(18.2, 14.2)
      ..lineTo(21.4, 17.4)
      ..lineTo(18.2, 20.6)
      ..lineTo(15.0, 17.4)
      ..close();
    final right = Path()
      ..addPath(hand, Offset.zero)
      ..addPath(cuff, Offset.zero);
    canvas
      ..drawPath(right, stroke)
      ..drawPath(_mirrored(right), stroke)
      // Where the palms meet.
      ..drawLine(const Offset(12, 2.4), const Offset(12, 15.6), stroke);
  }
}

class _PraiseHandsPainter extends _GridIconPainter {
  _PraiseHandsPainter(super.color);

  @override
  double get strokeWidth => 1.5;

  static const _finger = Radius.circular(1.1);

  @override
  void draw(Canvas canvas, Paint stroke) {
    // A hand, palm out, drawn upright with the wrist at the origin: the
    // outer side, three fingertips, then the thumb out to the side and down
    // to the wrist.
    final hand = Path()
      ..moveTo(-2.8, 0)
      ..lineTo(-3.3, -7.6)
      ..lineTo(-3.3, -10.0)
      ..arcToPoint(const Offset(-1.1, -10.0), radius: _finger)
      ..lineTo(-1.1, -11.4)
      ..arcToPoint(const Offset(1.1, -11.4), radius: _finger)
      ..lineTo(1.1, -10.6)
      ..arcToPoint(const Offset(3.3, -10.6), radius: _finger)
      ..lineTo(3.3, -4.4)
      ..lineTo(4.6, -6.4)
      ..arcToPoint(const Offset(5.9, -5.5), radius: const Radius.circular(0.8))
      ..lineTo(4.0, -1.6)
      ..lineTo(2.8, 0)
      // Between the fingers.
      ..moveTo(-1.1, -10.0)
      ..lineTo(-1.1, -7.8)
      ..moveTo(1.1, -10.6)
      ..lineTo(1.1, -7.8);
    // The hand on the right, tilted out and flipped so its thumb points in,
    // toward the other hand (raised hands seen palm on).
    final placed = hand.transform(
      (Matrix4.identity()
            ..translateByDouble(17.0, 21.2, 0, 1)
            ..rotateZ(0.22)
            ..scaleByDouble(-0.9, 0.9, 1, 1))
          .storage,
    );
    canvas
      ..drawPath(placed, stroke)
      ..drawPath(_mirrored(placed), stroke)
      // Rays of praise above the hands.
      ..drawLine(const Offset(12, 3.4), const Offset(12, 6.8), stroke)
      ..drawLine(const Offset(8.4, 4.4), const Offset(9.4, 6.8), stroke)
      ..drawLine(const Offset(15.6, 4.4), const Offset(14.6, 6.8), stroke);
  }
}
