import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/community_posts/new_post_cubit.dart';
import '../../design_system/components.dart';
import '../../foundation/feedback/overlay_form.dart';
import '../../foundation/feedback/toast.dart';
import 'post_card.dart';
import 'post_copy.dart';

/// Shows the new prayer request / testimony form over the current screen.
void showNewPostForm(BuildContext context, PostCopy copy) {
  final factory = context.read<NewPostCubitFactory>();
  showOverlayForm(
    context,
    (_, close) => BlocProvider<NewPostCubit>(
      create: (_) => factory.create(prayerRequest: copy.isPrayerRequest),
      child: NewPostForm(copy: copy, onClose: close, toastContext: context),
    ),
  );
}

/// How close to the limit the counter of the new post field appears.
const _counterWithin = 100;

/// The design's community composer: a heading, the text field (up to
/// [PostCopy.maxBodyLength] characters, with a counter near it), the
/// anonymous option and CANCEL / POST.
class NewPostForm extends StatelessWidget {
  const NewPostForm({
    super.key,
    required this.copy,
    required this.onClose,
    required this.toastContext,
  });

  final PostCopy copy;
  final VoidCallback onClose;

  /// Context used to show the result toast after the form closed.
  final BuildContext toastContext;

  Future<void> _post(BuildContext context) async {
    final cubit = context.read<NewPostCubit>();
    onClose();
    final error = await cubit.submit();
    if (!toastContext.mounted) return;
    error == null
        ? AppToast.info(toastContext, copy.submittedMessage)
        : AppToast.error(toastContext, error);
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<NewPostCubit, NewPostState>(
      builder: (context, state) {
        final cubit = context.read<NewPostCubit>();
        return OverlayFormCard(
          onDismiss: onClose,
          children: [
            Row(
              children: [
                IconTile(iconWidget: postKindIcon(copy)),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Eyebrow('Share with your church family'),
                      const SizedBox(height: 3),
                      Text(
                        copy.isPrayerRequest
                            ? 'How can we pray with you?'
                            : 'Where have you seen God at work?',
                        style: context.text.titleLarge,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            TextField(
              keyboardType: TextInputType.multiline,
              minLines: 4,
              maxLines: null,
              autofocus: true,
              maxLength: copy.maxBodyLength,
              buildCounter: nearLimitCounter(within: _counterWithin),
              onChanged: cubit.bodyChanged,
              style: context.textStyles.input,
              decoration: InputDecoration(hintText: copy.newPostHint),
            ),
            if (state.bodyError.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                state.bodyError,
                style: context.text.bodySmall?.copyWith(
                  color: context.colors.error,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            _AnonymousOption(
              value: state.isAnonymous,
              onChanged: cubit.anonymousChanged,
            ),
            const SizedBox(height: AppSpacing.lg),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                PillButton(
                  label: 'CANCEL',
                  variant: PillButtonVariant.secondary,
                  onPressed: onClose,
                ),
                PillButton(
                  label: 'POST',
                  onPressed: state.isValid ? () => _post(context) : null,
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

/// "Anonymous" checkbox row with a short explanation.
class _AnonymousOption extends StatelessWidget {
  const _AnonymousOption({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
        side: BorderSide(color: context.colors.line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadii.md),
        onTap: () => onChanged(!value),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 6, 14, 6),
          child: Row(
            children: [
              Checkbox(value: value, onChanged: (v) => onChanged(v ?? false)),
              const SizedBox(width: 2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Anonymous', style: context.text.titleSmall),
                    Text(
                      'Your name and photo won’t appear with this post.',
                      style: context.text.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
