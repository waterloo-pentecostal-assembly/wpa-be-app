import 'package:material_ui/material_ui.dart';

import '../../design_system/components.dart';

/// Banner shown at the top for foreground push notifications.
class InAppNotificationBanner extends StatelessWidget {
  const InAppNotificationBanner({
    super.key,
    required this.title,
    required this.body,
    required this.onView,
    required this.onDismiss,
  });

  final String title;
  final String body;
  final VoidCallback onView;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: GestureDetector(
        onVerticalDragEnd: (details) {
          if ((details.primaryVelocity ?? 0) < -100) onDismiss();
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            padding: const EdgeInsets.fromLTRB(16, 16, 12, 14),
            decoration: BoxDecoration(
              color: context.colors.surface,
              borderRadius: BorderRadius.circular(AppRadii.xl),
              border: Border.all(color: context.colors.line),
              boxShadow: context.colors.shadowRaised,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const IconTile(
                    icon: Icons.notifications_none_rounded, size: 40),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(
                                title,
                                style: context.text.titleMedium,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Dismiss',
                            visualDensity: VisualDensity.compact,
                            onPressed: onDismiss,
                            icon: Icon(
                              Icons.close_rounded,
                              size: 20,
                              color: context.colors.inkFaint,
                            ),
                          ),
                        ],
                      ),
                      Text(body, style: context.textStyles.muted),
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerRight,
                        child: PillButton(label: 'VIEW', onPressed: onView),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Slides the banner in from the top.
Future<void> showNotificationBanner(
  BuildContext context, {
  required String title,
  required String body,
  required VoidCallback onView,
}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Dismiss',
    barrierColor: Colors.transparent,
    transitionDuration: AppDurations.banner,
    pageBuilder: (dialogContext, _, __) => SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: InAppNotificationBanner(
          title: title,
          body: body,
          onDismiss: () =>
              Navigator.of(dialogContext, rootNavigator: true).pop(),
          onView: () {
            Navigator.of(dialogContext, rootNavigator: true).pop();
            onView();
          },
        ),
      ),
    ),
    transitionBuilder: (_, animation, __, child) => SlideTransition(
      position: Tween(begin: const Offset(0, -1), end: Offset.zero).animate(
        CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
      ),
      child: child,
    ),
  );
}
