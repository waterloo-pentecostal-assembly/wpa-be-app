import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/forum/thread_cubit.dart';
import '../../../domain/forum/policies.dart';
import '../../design_system/components.dart';
import 'comment_length.dart';

/// Comment composer pinned at the bottom of a thread (design
/// "reply-composer"), with reply/edit banners.
class CommentInputArea extends StatelessWidget {
  const CommentInputArea({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.onSend,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ThreadCubit>();
    final replyTo = context.select((ThreadCubit c) => c.state.replyTo);
    final editing = context.select((ThreadCubit c) => c.state.editing);
    final gutter = context.pageGutter;

    return Container(
      decoration: BoxDecoration(
        color: context.colors.surface,
        border: Border(top: BorderSide(color: context.colors.line)),
      ),
      padding: EdgeInsets.fromLTRB(gutter, 10, gutter, 10),
      child: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: kReadingMaxWidth),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (replyTo != null)
                  ComposerBanner(
                    color: context.colors.sagePale,
                    icon: Icons.reply_rounded,
                    label: Text(
                      'Replying to ${replyTo.authorName}',
                      style: context.text.labelMedium
                          ?.copyWith(color: context.colors.sage),
                    ),
                    closeColor: context.colors.sage,
                    onClose: cubit.cancelReply,
                  ),
                if (editing != null)
                  ComposerBanner(
                    color: context.colors.amberPale,
                    borderColor: context.colors.amber.withValues(alpha: 0.3),
                    icon: Icons.edit_outlined,
                    label: Text(
                      'Editing Comment',
                      style: context.text.labelMedium?.copyWith(
                        color: context.colors.amberDeep,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    closeColor: context.colors.amberDeep,
                    onClose: () {
                      cubit.cancelEdit();
                      controller.clear();
                      FocusScope.of(context).unfocus();
                    },
                  ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: TextField(
                        focusNode: focusNode,
                        controller: controller,
                        minLines: 1,
                        maxLines: 5,
                        maxLength: kMaxCommentLength,
                        // Counted under the row instead, so the send button
                        // stays level with the field.
                        buildCounter: _noCounter,
                        keyboardType: TextInputType.multiline,
                        style: context.text.bodyMedium,
                        decoration: InputDecoration(
                          hintText: editing != null
                              ? 'Edit your comment...'
                              : 'Write a comment...',
                          fillColor: context.colors.paper,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    IconButton(
                      tooltip: 'Send',
                      onPressed: onSend,
                      icon: const Icon(Icons.send_rounded, size: 18),
                      style: IconButton.styleFrom(
                        fixedSize: const Size.square(44),
                        backgroundColor: context.colors.sageFill,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadii.md),
                        ),
                      ),
                    ),
                  ],
                ),
                ValueListenableBuilder(
                  valueListenable: controller,
                  builder: (context, value, _) {
                    final counter = commentLengthCounter(
                      context,
                      currentLength: value.text.characters.length,
                      maxLength: kMaxCommentLength,
                      isFocused: focusNode.hasFocus,
                    );
                    if (counter == null) return const SizedBox.shrink();
                    return Padding(
                      // Under the field's end, clear of the send button.
                      padding: const EdgeInsetsDirectional.only(
                        top: 4,
                        end: 44 + AppSpacing.sm + 12,
                      ),
                      child: Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: counter,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static Widget? _noCounter(
    BuildContext context, {
    required int currentLength,
    required int? maxLength,
    required bool isFocused,
  }) =>
      null;
}

/// Tinted strip above the composer ("Replying to …", "Editing Comment").
class ComposerBanner extends StatelessWidget {
  const ComposerBanner({
    super.key,
    required this.color,
    required this.label,
    required this.onClose,
    this.borderColor,
    this.closeColor,
    this.icon,
  });

  final Color color;
  final Color? borderColor;
  final Widget label;
  final Color? closeColor;
  final IconData? icon;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(left: 12),
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppRadii.sm),
        border: borderColor == null ? null : Border.all(color: borderColor!),
      ),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 16, color: closeColor),
            const SizedBox(width: 8),
          ],
          Expanded(child: label),
          IconButton(
            tooltip: 'Cancel',
            visualDensity: VisualDensity.compact,
            icon: Icon(Icons.close_rounded, size: 16, color: closeColor),
            onPressed: onClose,
          ),
        ],
      ),
    );
  }
}
