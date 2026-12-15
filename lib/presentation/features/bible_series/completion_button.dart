import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/completions/content_detail_cubit.dart';
import '../../design_system/components.dart';
import '../../foundation/feedback/toast.dart';

/// The "when you're ready" section at the end of a content: a sage button to
/// complete, or a completed card that undoes it. Nothing until the
/// completion is known. Contents with questions also get "Save and finish
/// later" while incomplete.
class CompletionButton extends StatelessWidget {
  const CompletionButton({super.key});

  @override
  Widget build(BuildContext context) {
    final isComplete =
        context.select((ContentDetailCubit c) => c.state.isComplete);
    if (isComplete == null) return const SizedBox.shrink();
    final cubit = context.read<ContentDetailCubit>();
    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.sm),
      padding: const EdgeInsets.only(top: AppSpacing.xl),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: context.colors.line)),
      ),
      child: Column(
        children: [
          const Eyebrow("When you're ready"),
          const SizedBox(height: AppSpacing.md),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: isComplete
                  ? _Completed(onTap: cubit.undoComplete)
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Semantics(
                          button: true,
                          label: 'Mark as complete',
                          excludeSemantics: true,
                          child: PrimaryButton(
                            label: 'Mark as complete',
                            icon: Icons.check_circle,
                            onPressed: cubit.complete,
                          ),
                        ),
                        const _SaveForLater(),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// "Save and finish later" on contents with questions: saves a draft and
/// closes the screen. Disabled until something is entered.
class _SaveForLater extends StatelessWidget {
  const _SaveForLater();

  @override
  Widget build(BuildContext context) {
    final hasQuestions = context.select(
        (ContentDetailCubit c) => c.state.content?.isResponsePossible == true);
    if (!hasQuestions) return const SizedBox.shrink();
    final canSave =
        context.select((ContentDetailCubit c) => c.state.canSaveForLater);
    final saving =
        context.select((ContentDetailCubit c) => c.state.isSavingDraft);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: PrimaryButton(
        key: const Key('save-for-later'),
        label: 'Save and finish later',
        icon: Icons.bookmark_border_rounded,
        tone: PrimaryButtonTone.light,
        busy: saving,
        onPressed: canSave ? () => _save(context) : null,
      ),
    );
  }

  Future<void> _save(BuildContext context) async {
    final navigator = Navigator.of(context);
    if (!await context.read<ContentDetailCubit>().saveForLater()) return;
    if (!context.mounted) return;
    AppToast.info(context, 'Saved. You can finish it later.');
    // The draft is saved already; skip the exit save.
    navigator.pop();
  }
}

/// Completed state: a pale sage card; tapping it marks the content
/// incomplete again.
class _Completed extends StatelessWidget {
  const _Completed({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Mark as incomplete',
      excludeSemantics: true,
      child: AppCard(
        color: context.colors.sagePale,
        borderColor: context.colors.sageLine,
        radius: AppRadii.lg,
        shadow: false,
        padding: const EdgeInsets.fromLTRB(14, 12, 16, 12),
        onTap: onTap,
        child: Row(
          children: [
            Icon(Icons.check_circle, color: context.colors.sage, size: 34),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Completed', style: context.text.titleMedium),
                  const SizedBox(height: 2),
                  Text(
                    'Tap to mark as incomplete',
                    style: context.text.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
