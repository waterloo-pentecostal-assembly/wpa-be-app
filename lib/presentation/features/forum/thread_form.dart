import 'package:material_ui/material_ui.dart';

import '../../../domain/forum/policies.dart';
import '../../design_system/components.dart';
import '../../foundation/feedback/overlay_form.dart';
import 'comment_length.dart';

/// Called with the title and the first comment (`''` when left empty, and
/// always `''` when editing).
typedef ThreadFormSave = void Function(String title, String comment);

/// Shows the thread form: title plus an optional first comment for new
/// threads ("POST"), the title only for edits ("SAVE").
void showThreadForm(
  BuildContext context, {
  String? initialTitle,
  String saveLabel = 'POST',
  required ThreadFormSave onSave,
}) {
  showOverlayForm(
    context,
    (_, close) => ThreadForm(
      initialTitle: initialTitle,
      saveLabel: saveLabel,
      onCancel: close,
      onSave: (title, comment) {
        close();
        onSave(title, comment);
      },
    ),
  );
}

/// The design's thread composer ("Start a conversation").
class ThreadForm extends StatefulWidget {
  const ThreadForm({
    super.key,
    this.initialTitle,
    this.saveLabel = 'POST',
    required this.onCancel,
    required this.onSave,
  });

  final String? initialTitle;
  final String saveLabel;
  final VoidCallback onCancel;
  final ThreadFormSave onSave;

  @override
  State<ThreadForm> createState() => _ThreadFormState();
}

class _ThreadFormState extends State<ThreadForm> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initialTitle ?? '');
  final _comment = TextEditingController();

  /// Some text, within [kMaxThreadTitleLength] (an older, longer title being
  /// edited has to be shortened first).
  bool get _isValid {
    final title = _controller.text.trim();
    return title.isNotEmpty && title.characters.length <= kMaxThreadTitleLength;
  }

  bool get _isEdit => widget.initialTitle != null;

  @override
  void dispose() {
    _controller.dispose();
    _comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return OverlayFormCard(
      onDismiss: widget.onCancel,
      children: [
        Row(
          children: [
            const IconTile(icon: Icons.chat_bubble_outline_rounded),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Eyebrow(_isEdit ? 'Edit thread' : 'New thread'),
                  const SizedBox(height: 3),
                  Text(
                    _isEdit
                        ? 'Rename the conversation'
                        : 'Start a conversation',
                    style: context.text.titleLarge,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        TextField(
          key: const Key('thread-title'),
          controller: _controller,
          keyboardType: TextInputType.multiline,
          minLines: 2,
          maxLines: null,
          autofocus: true,
          // Shows a `n/120` counter and stops typing at the limit.
          maxLength: kMaxThreadTitleLength,
          onChanged: (_) => setState(() {}),
          style: context.textStyles.input,
          decoration: const InputDecoration(hintText: 'Thread Title'),
        ),
        if (!_isEdit) ...[
          const SizedBox(height: AppSpacing.sm),
          TextField(
            key: const Key('thread-first-comment'),
            controller: _comment,
            keyboardType: TextInputType.multiline,
            textCapitalization: TextCapitalization.sentences,
            minLines: 3,
            maxLines: 8,
            maxLength: kMaxCommentLength,
            buildCounter: commentLengthCounter,
            style: context.textStyles.input,
            decoration: const InputDecoration(
              hintText: 'First comment (optional)',
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            PillButton(
              label: 'CANCEL',
              variant: PillButtonVariant.secondary,
              onPressed: widget.onCancel,
            ),
            PillButton(
              label: widget.saveLabel,
              onPressed: _isValid
                  ? () => widget.onSave(
                        _controller.text,
                        _isEdit ? '' : _comment.text,
                      )
                  : null,
            ),
          ],
        ),
      ],
    );
  }
}
