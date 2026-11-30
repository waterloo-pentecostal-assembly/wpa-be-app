import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/forum/thread_cubit.dart';
import '../../../domain/forum/entities.dart';
import '../../design_system/components.dart';
import '../../foundation/formatting/dates.dart';
import 'thread_form.dart';

enum ThreadAction { edit, freeze, hide, follow }

/// Thread "⋯" menu: edit, freeze, hide and follow, as permitted.
class ThreadMenu extends StatelessWidget {
  const ThreadMenu({super.key, required this.state});

  final ThreadState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ThreadCubit>();
    final following = state.isFollowing;
    final items = <(ThreadAction, IconData, String)>[
      if (cubit.canEditThread)
        (ThreadAction.edit, Icons.edit_outlined, 'EDIT THREAD'),
      if (state.canModerate) ...[
        (
          ThreadAction.freeze,
          Icons.ac_unit,
          state.isFrozen ? 'UNFREEZE THREAD' : 'FREEZE THREAD',
        ),
        (
          ThreadAction.hide,
          state.isHidden ? Icons.visibility : Icons.visibility_off,
          state.isHidden ? 'UNHIDE THREAD' : 'HIDE THREAD',
        ),
      ],
      if (following != null)
        (
          ThreadAction.follow,
          following ? Icons.notifications_off : Icons.notifications_active,
          following ? 'UNFOLLOW THREAD' : 'FOLLOW THREAD',
        ),
    ];
    if (items.isEmpty) return const SizedBox.shrink();
    return PopupMenuButton<ThreadAction>(
      tooltip: 'Thread options',
      icon: const Icon(Icons.more_horiz_rounded, size: 20),
      style: IconButton.styleFrom(
        fixedSize: const Size.square(AppSizes.headerButton),
        minimumSize: const Size.square(AppSizes.headerButton),
        padding: EdgeInsets.zero,
        backgroundColor: context.colors.surface,
        foregroundColor: context.colors.ink,
        side: BorderSide(color: context.colors.line),
        shape: const CircleBorder(),
      ),
      onSelected: (action) {
        switch (action) {
          case ThreadAction.edit:
            showThreadForm(
              context,
              initialTitle: state.title,
              saveLabel: 'SAVE',
              onSave: (title, _) => cubit.updateTitle(title),
            );
          case ThreadAction.freeze:
            cubit.setFrozen(!state.isFrozen);
          case ThreadAction.hide:
            cubit.setHidden(!state.isHidden);
          case ThreadAction.follow:
            cubit.setFollowing(!(following ?? false));
        }
      },
      itemBuilder: (_) => [
        for (final (action, icon, label) in items)
          PopupMenuItem(
            value: action,
            child: MenuRow(icon: icon, label: label),
          ),
      ],
    );
  }
}

/// Icon + label row inside popup menus.
class MenuRow extends StatelessWidget {
  const MenuRow({
    super.key,
    required this.icon,
    required this.label,
    this.color,
  });

  final IconData icon;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final color = this.color ?? context.colors.ink;
    return Row(
      children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: context.text.labelLarge?.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}

enum CommentAction { report, delete, edit }

/// A comment as a speech bubble (design "comment"), with like, reply and
/// show/hide replies below it.
class CommentTile extends StatelessWidget {
  const CommentTile({super.key, required this.comment});

  final Comment comment;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ThreadCubit>();
    final state = context.watch<ThreadCubit>().state;
    final permissions = cubit.permissionsFor(comment);
    final isReplyTarget = state.replyTo?.id == comment.id;
    final hasReplies = state.hasReplies(comment.id);
    final isCollapsed = state.collapsedIds.contains(comment.id);
    final isReply = comment.parentId != null;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppAvatar(
            imageUrl: comment.authorImageUrl,
            name: comment.authorName,
            size: isReply ? AppSizes.avatarSmall : 34,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AnimatedContainer(
                  duration: AppDurations.fast,
                  padding: const EdgeInsets.fromLTRB(14, 6, 2, 12),
                  decoration: BoxDecoration(
                    color: isReplyTarget
                        ? context.colors.sagePale
                        : context.colors.surface,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(4),
                      topRight: Radius.circular(AppRadii.lg),
                      bottomLeft: Radius.circular(AppRadii.lg),
                      bottomRight: Radius.circular(AppRadii.lg),
                    ),
                    border: Border.all(
                      color: isReplyTarget
                          ? context.colors.sageLine
                          : context.colors.line,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    comment.authorName,
                                    style: context.text.titleSmall,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    DateFormats.relative(comment.createdAt),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: context.text.labelSmall,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          _CommentMenu(
                            comment: comment,
                            permissions: permissions,
                          ),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: comment.isDeleted
                            ? Text(
                                '[deleted]',
                                style: context.text.bodyMedium?.copyWith(
                                  color: context.colors.inkFaint,
                                  fontStyle: FontStyle.italic,
                                ),
                              )
                            : Text(comment.body,
                                style: context.text.bodyMedium),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 2),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    IconButton(
                      tooltip: permissions.isLiked ? 'Unlike' : 'Like',
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        permissions.isLiked
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        size: 17,
                        color: permissions.isLiked
                            ? context.colors.sage
                            : context.colors.inkSoft,
                      ),
                      onPressed: () => cubit.toggleLike(comment),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Text(
                        '${comment.likedBy.length}',
                        style: context.text.labelMedium?.copyWith(
                          color: permissions.isLiked
                              ? context.colors.sage
                              : context.colors.inkSoft,
                        ),
                      ),
                    ),
                    if (permissions.canReply && state.canComment)
                      _ActionText(
                        label: 'Reply',
                        icon: Icons.reply_rounded,
                        color: context.colors.sage,
                        onPressed: () => cubit.startReply(comment),
                      ),
                    if (hasReplies)
                      _ActionText(
                        label: isCollapsed ? 'Show Replies' : 'Hide Replies',
                        icon: isCollapsed
                            ? Icons.expand_more_rounded
                            : Icons.expand_less_rounded,
                        color: context.colors.inkSoft,
                        onPressed: () => cubit.toggleReplies(comment.id),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionText extends StatelessWidget {
  const _ActionText({
    required this.label,
    required this.icon,
    required this.color,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: color,
        visualDensity: VisualDensity.compact,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        minimumSize: const Size(0, 36),
      ),
      icon: Icon(icon, size: 16),
      label:
          Text(label, style: context.text.labelMedium?.copyWith(color: color)),
    );
  }
}

class _CommentMenu extends StatelessWidget {
  const _CommentMenu({required this.comment, required this.permissions});

  final Comment comment;
  final CommentPermissions permissions;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ThreadCubit>();
    return PopupMenuButton<CommentAction>(
      tooltip: 'Comment options',
      icon: Icon(
        Icons.more_horiz_rounded,
        size: 18,
        color: context.colors.inkSoft,
      ),
      style: IconButton.styleFrom(
        minimumSize: const Size.square(32),
        padding: EdgeInsets.zero,
        visualDensity: VisualDensity.compact,
      ),
      onSelected: (action) => switch (action) {
        CommentAction.report => cubit.report(comment),
        CommentAction.delete => cubit.delete(comment),
        CommentAction.edit => Future.sync(
            () => cubit.startEdit(comment),
          ),
      },
      itemBuilder: (_) => [
        const PopupMenuItem(
          value: CommentAction.report,
          child: MenuRow(icon: Icons.flag_outlined, label: 'REPORT'),
        ),
        if (permissions.canDelete)
          PopupMenuItem(
            value: CommentAction.delete,
            child: MenuRow(
              icon: Icons.delete_outline_rounded,
              label: 'DELETE',
              color: context.colors.error,
            ),
          ),
        if (permissions.canEdit)
          const PopupMenuItem(
            value: CommentAction.edit,
            child: MenuRow(icon: Icons.edit_outlined, label: 'EDIT'),
          ),
      ],
    );
  }
}
