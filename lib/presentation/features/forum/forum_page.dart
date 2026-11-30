import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/common/load_status.dart';
import '../../../application/forum/forum_cubit.dart';
import '../../../domain/forum/entities.dart';
import '../../design_system/components.dart';
import '../../foundation/feedback/toast.dart';
import '../../foundation/formatting/dates.dart';
import '../../foundation/navigation/app_navigator.dart';
import 'thread_form.dart';

/// Threads of a series forum (design "Discussion"). Expects a [ForumCubit]
/// above it. One column of thread cards on phones, two on tablets.
class ForumPage extends StatelessWidget {
  const ForumPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ForumCubit>();
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: BlocListener<ForumCubit, ForumState>(
          listenWhen: (a, b) => a.messageId != b.messageId,
          listener: (context, state) => showSnack(context, state.message ?? ''),
          child: Column(
            children: [
              AppHeader(
                title: 'Forum',
                eyebrow: 'Discussion',
                trailing: AddCircleButton(
                  tooltip: 'New thread',
                  onTap: () => showThreadForm(
                    context,
                    onSave: (title, comment) =>
                        cubit.createThread(title, comment: comment),
                  ),
                ),
              ),
              Expanded(
                child: BlocBuilder<ForumCubit, ForumState>(
                  builder: (context, state) {
                    if (state.status.isFailure) {
                      return ErrorState('Error: ${state.errorMessage}');
                    }
                    if (!state.status.isSuccess) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (state.threads.isEmpty) {
                      return const EmptyState(
                        'No discussions yet. Start one!',
                        icon: Icons.chat_bubble_outline_rounded,
                      );
                    }
                    final count = state.threads.length;
                    return PageScrollView(
                      safeTop: false,
                      padding: EdgeInsets.fromLTRB(
                        context.pageGutter,
                        20,
                        context.pageGutter,
                        40,
                      ),
                      children: [
                        SectionHeader(
                          eyebrow: 'Latest threads',
                          title: count == 1
                              ? '1 conversation'
                              : '$count conversations',
                        ),
                        AdaptiveWrapGrid(
                          minItemWidth: 320,
                          maxColumns: 2,
                          children: [
                            for (final thread in state.threads)
                              ThreadCard(
                                thread: thread,
                                isFollowing:
                                    state.followedThreadIds.contains(thread.id),
                              ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ThreadCard extends StatelessWidget {
  const ThreadCard({
    super.key,
    required this.thread,
    required this.isFollowing,
  });

  final ForumThread thread;
  final bool isFollowing;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(18),
      onTap: () => context.navigator.openThread(
        forumId: thread.forumId,
        threadId: thread.id,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppAvatar(
                imageUrl: thread.authorImageUrl,
                name: thread.authorName,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      thread.authorName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.titleSmall,
                    ),
                    const SizedBox(height: 1),
                    Text(
                      DateFormats.isoDate(thread.createdAt),
                      style: context.text.labelSmall,
                    ),
                  ],
                ),
              ),
              if (thread.isHidden)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Icon(
                    Icons.visibility_off,
                    size: 20,
                    color: context.colors.inkSoft,
                    semanticLabel: 'Hidden',
                  ),
                ),
              if (isFollowing)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Icon(
                    Icons.notifications_active,
                    size: 20,
                    color: context.colors.sage,
                    semanticLabel: 'Following',
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text(thread.title, style: context.text.titleLarge),
          const SizedBox(height: 14),
          Row(
            children: [
              Icon(
                Icons.chat_bubble_outline_rounded,
                size: 16,
                color: context.colors.sage,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${thread.commentCount} Comments',
                  style: context.text.labelMedium
                      ?.copyWith(color: context.colors.sage),
                ),
              ),
              Icon(
                Icons.arrow_forward_rounded,
                size: 18,
                color: context.colors.inkFaint,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
