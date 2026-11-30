import 'package:material_ui/material_ui.dart';

/// Short, non-blocking messages. Presentation-agnostic API; the visual is a
/// rounded pill at the bottom of the screen (as before the refactor).
abstract final class AppToast {
  static const _duration = Duration(seconds: 3);

  /// Colours come from the theme, so toasts follow light / dark mode: the
  /// error colours of the [ColorScheme], and the [SnackBarThemeData] for
  /// info.
  static void error(BuildContext context, String message) {
    final scheme = Theme.of(context).colorScheme;
    _show(context, message, scheme.error, scheme.onError);
  }

  static void info(BuildContext context, String message) {
    final theme = Theme.of(context);
    _show(
      context,
      message,
      theme.snackBarTheme.backgroundColor ?? theme.colorScheme.inverseSurface,
      theme.snackBarTheme.contentTextStyle?.color ??
          theme.colorScheme.onInverseSurface,
    );
  }

  static void _show(
    BuildContext context,
    String message,
    Color color,
    Color textColor,
  ) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (context) => Positioned(
        left: 24,
        right: 24,
        bottom: 96 + MediaQuery.paddingOf(context).bottom,
        child: IgnorePointer(
          child: Center(
            child: Material(
              color: Colors.transparent,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                constraints: const BoxConstraints(maxWidth: 480),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  color: color,
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x261b3b33),
                      blurRadius: 24,
                      offset: Offset(0, 8),
                    ),
                  ],
                ),
                child: Text(
                  message,
                  textAlign: TextAlign.center,
                  style: Theme.of(context)
                      .textTheme
                      .labelLarge
                      ?.copyWith(color: textColor),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    overlay.insert(entry);
    Future<void>.delayed(_duration, () {
      if (entry.mounted) entry.remove();
    });
  }
}

/// Snackbar-style transient message (used by the forum screens).
void showSnack(
  BuildContext context,
  String message, {
  Duration duration = const Duration(seconds: 4),
}) {
  ScaffoldMessenger.maybeOf(context)?.showSnackBar(
    SnackBar(content: Text(message), duration: duration),
  );
}
