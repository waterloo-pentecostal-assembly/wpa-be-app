import 'package:material_ui/material_ui.dart';

import 'app_button.dart';

const _dialogInset = EdgeInsets.symmetric(horizontal: 24, vertical: 24);
const _dialogWidth = BoxConstraints(maxWidth: 440);

/// Information dialog with a single OK button.
Future<void> showMessageDialog(
  BuildContext context, {
  required String title,
  required String message,
  String okLabel = 'OK',
  VoidCallback? onOk,
}) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      insetPadding: _dialogInset,
      constraints: _dialogWidth,
      actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
      title: Text(title),
      content: Text(message),
      actions: [
        PillButton(
          label: okLabel,
          onPressed: () {
            Navigator.of(dialogContext, rootNavigator: true).pop();
            onOk?.call();
          },
        ),
      ],
    ),
  );
}

/// Confirmation dialog. Resolves to `true` when confirmed.
///
/// [destructive] paints the confirm button red (delete / remove / leave).
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String cancelLabel = 'No',
  String confirmLabel = 'Yes',
  bool destructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      insetPadding: _dialogInset,
      constraints: _dialogWidth,
      actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
      title: Text(title),
      content: Text(message),
      actions: [
        PillButton(
          label: cancelLabel,
          variant: PillButtonVariant.muted,
          onPressed: () =>
              Navigator.of(dialogContext, rootNavigator: true).pop(false),
        ),
        PillButton(
          label: confirmLabel,
          variant: destructive
              ? PillButtonVariant.destructive
              : PillButtonVariant.primary,
          onPressed: () =>
              Navigator.of(dialogContext, rootNavigator: true).pop(true),
        ),
      ],
    ),
  );
  return result ?? false;
}
