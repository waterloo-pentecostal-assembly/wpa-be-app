import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

import '../../../application/common/load_status.dart';
import '../../../application/forum/thread_cubit.dart';
import '../../../domain/forum/entities.dart';
import '../../design_system/components.dart';
import '../../foundation/feedback/toast.dart';
import 'comment_input_area.dart';
import 'comment_length.dart';
import 'thread_widgets.dart';

/// Comments of a forum thread. Expects a [ThreadCubit] above it.
/// [focusCommentId] (from a notification) is scrolled to once loaded.
class ThreadDetailPage extends StatefulWidget {
  const ThreadDetailPage({super.key, this.focusCommentId});

  final String? focusCommentId;

  @override
  State<ThreadDetailPage> createState() => _ThreadDetailPageState();
}

class _ThreadDetailPageState extends State<ThreadDetailPage> {
  final _input = TextEditingController();
  final _focus = FocusNode();
  final _scroll = ItemScrollController();
  bool _didFocusComment = false;

  @override
  void dispose() {
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _maybeFocusComment(List<Comment> visible) {
    final id = widget.focusCommentId;
    if (_didFocusComment || id == null) return;
    final index = visible.indexWhere((c) => c.id == id);
    if (index < 0) return;
    _didFocusComment = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.isAttached) _scroll.jumpTo(index: index);
    });
  }

  Future<void> _send(ThreadCubit cubit) async {
    final text = _input.text;
    // Over the limit only when editing an older comment; its counter shows it.
    if (text.isEmpty || !fitsInComment(text)) return;
    _input.clear();
    FocusScope.of(context).unfocus();
    await cubit.submit(text);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ThreadCubit>();
    return MultiBlocListener(
      listeners: [
        BlocListener<ThreadCubit, ThreadState>(
          listenWhen: (a, b) => a.messageId != b.messageId && b.message != null,
          listener: (context, s) => showSnack(context, s.message!),
        ),
        BlocListener<ThreadCubit, ThreadState>(
          listenWhen: (a, b) => b.closeRequested && !a.closeRequested,
          listener: (context, _) => Navigator.of(context).maybePop(),
        ),
        BlocListener<ThreadCubit, ThreadState>(
          listenWhen: (a, b) => a.editing != b.editing && b.editing != null,
          listener: (_, s) {
            _input.text = s.editing!.body;
            _focus.requestFocus();
          },
        ),
        BlocListener<ThreadCubit, ThreadState>(
          listenWhen: (a, b) => a.replyTo != b.replyTo && b.replyTo != null,
          listener: (_, __) => _focus.requestFocus(),
        ),
      ],
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: BlocBuilder<ThreadCubit, ThreadState>(
            builder: (context, state) {
              return Column(
                children: [
                  AppHeader(
                    title: state.title,
                    small: true,
                    eyebrow: 'Discussion',
                    trailing: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: AppSizes.headerButton,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (state.isHidden)
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: Icon(
                                Icons.visibility_off,
                                color: context.colors.inkSoft,
                                semanticLabel: 'Hidden',
                              ),
                            ),
                          if (state.status.isSuccess && state.user != null)
                            ThreadMenu(state: state),
                        ],
                      ),
                    ),
                  ),
                  Expanded(child: _comments(context, state)),
                  if (state.status.isSuccess)
                    state.canComment
                        ? CommentInputArea(
                            controller: _input,
                            focusNode: _focus,
                            onSend: () => _send(cubit),
                          )
                        : const _ReadOnlyNotice(),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _comments(BuildContext context, ThreadState state) {
    if (state.status.isFailure) {
      return ErrorState('Error: ${state.errorMessage}');
    }
    if (!state.status.isSuccess) {
      return const Center(child: CircularProgressIndicator());
    }
    final visible = state.visibleComments;
    if (visible.isEmpty) {
      return const EmptyState(
        'No comments yet. Be the first!',
        icon: Icons.chat_bubble_outline_rounded,
      );
    }
    _maybeFocusComment(visible);
    final gutter = context.pageGutter;
    return ScrollablePositionedList.builder(
      itemScrollController: _scroll,
      itemCount: visible.length,
      padding: EdgeInsets.fromLTRB(gutter, 16, gutter, 16),
      itemBuilder: (context, i) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: kReadingMaxWidth),
          child: Padding(
            padding:
                EdgeInsets.only(left: visible[i].parentId == null ? 0 : 44),
            child: CommentTile(comment: visible[i]),
          ),
        ),
      ),
    );
  }
}

/// Shown instead of the composer on frozen threads.
class _ReadOnlyNotice extends StatelessWidget {
  const _ReadOnlyNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: context.colors.surface,
        border: Border(top: BorderSide(color: context.colors.line)),
      ),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: SafeArea(
        top: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.lock_outline, size: 16, color: context.colors.inkSoft),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                'This thread is read-only.',
                style: context.textStyles.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
