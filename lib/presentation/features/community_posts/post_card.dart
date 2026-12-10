import 'package:material_ui/material_ui.dart';

import '../../../domain/common/community_post.dart';
import '../../design_system/components.dart';
import '../../foundation/formatting/counts.dart';
import '../../foundation/formatting/dates.dart';
import 'post_copy.dart';

enum PostMenuAction { delete, close, report }

/// Icon of a post kind: praying hands for prayer requests, raised (praise)
/// hands for testimonies. Sized and coloured by the [IconTheme] unless
/// [size] / [color] are given.
Widget postKindIcon(PostCopy copy, {double? size, Color? color}) =>
    copy.isPrayerRequest
        ? PrayingHandsIcon(size: size, color: color)
        : PraiseHandsIcon(size: size, color: color);

/// Card of a prayer request / testimony with a menu and a trailing
/// react button or indicator (design "community-post").
class PostCard extends StatelessWidget {
  const PostCard({
    super.key,
    required this.post,
    required this.copy,
    required this.trailing,
    required this.onMenuAction,
  });

  final CommunityPost post;
  final PostCopy copy;
  final Widget trailing;
  final ValueChanged<PostMenuAction> onMenuAction;

  @override
  Widget build(BuildContext context) {
    final kindColor =
        copy.isPrayerRequest ? context.colors.sage : context.colors.amber;
    return AppCard(
      accent: kindColor,
      padding: const EdgeInsets.fromLTRB(16, 14, 6, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: _AuthorAndDate(post: post)),
              const SizedBox(width: AppSpacing.sm),
              StatusBadge(
                copy.isPrayerRequest ? 'Prayer' : 'Testimony',
                // Hands need a little more room than the badge's 12.
                iconWidget: postKindIcon(copy, size: 14),
                color: copy.isPrayerRequest
                    ? context.colors.sage
                    : context.colors.amberDeep,
              ),
              _PostMenu(post: post, copy: copy, onSelected: onMenuAction),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(0, 12, 10, 14),
            child: Text(post.body, style: context.textStyles.quote),
          ),
          Padding(padding: const EdgeInsets.only(right: 10), child: trailing),
        ],
      ),
    );
  }
}

class _AuthorAndDate extends StatelessWidget {
  const _AuthorAndDate({required this.post});

  final CommunityPost post;

  @override
  Widget build(BuildContext context) {
    final name = post.isAnonymous ? 'Anonymous' : post.author.fullName;
    return Row(
      children: [
        AppAvatar(
          imageUrl: post.isAnonymous ? null : post.author.thumbnailUrl,
          name: name,
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.text.titleSmall,
              ),
              const SizedBox(height: 1),
              Text(
                DateFormats.readableDate(post.date),
                style: context.text.labelSmall,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PostMenu extends StatelessWidget {
  const _PostMenu({
    required this.post,
    required this.copy,
    required this.onSelected,
  });

  final CommunityPost post;
  final PostCopy copy;
  final ValueChanged<PostMenuAction> onSelected;

  PopupMenuItem<PostMenuAction> _item(
    BuildContext context,
    PostMenuAction value,
    IconData icon,
    String label, {
    Color? color,
  }) =>
      PopupMenuItem(
        value: value,
        child: Row(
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
        ),
      );

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<PostMenuAction>(
      onSelected: onSelected,
      icon: Icon(
        Icons.more_horiz_rounded,
        size: 22,
        color: context.colors.inkSoft,
      ),
      style: IconButton.styleFrom(
        minimumSize: const Size.square(36),
        padding: EdgeInsets.zero,
        visualDensity: VisualDensity.compact,
      ),
      itemBuilder: (context) => [
        if (post.isMine) ...[
          _item(
            context,
            PostMenuAction.delete,
            Icons.delete_outline_rounded,
            'DELETE',
            color: context.colors.error,
          ),
          if (!post.isClosed && !post.isRejected)
            _item(
              context,
              PostMenuAction.close,
              Icons.check_circle_outline_rounded,
              copy.closeLabel,
            ),
        ] else
          _item(
            context,
            PostMenuAction.report,
            Icons.flag_outlined,
            'REPORT AS INAPPROPRIATE',
          ),
      ],
    );
  }
}

/// PRAY / AMEN button, "..." while in flight, PRAYED! / PRAISED! after.
class ReactButton extends StatelessWidget {
  const ReactButton({
    super.key,
    required this.copy,
    required this.hasReacted,
    required this.isReacting,
    required this.onPressed,
  });

  final PostCopy copy;
  final bool hasReacted;
  final bool isReacting;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final Widget button;
    if (hasReacted) {
      // Not tappable once reacted.
      button = SoftButton(
        label: copy.reactedLabel,
        icon: Icons.check_rounded,
        selected: true,
        onPressed: null,
      );
    } else if (isReacting) {
      button = const SoftButton(label: '...', onPressed: null);
    } else {
      button = SoftButton(
        label: copy.reactLabel,
        iconWidget: postKindIcon(copy),
        onPressed: onPressed,
      );
    }
    return Align(alignment: Alignment.centerLeft, child: button);
  }
}

/// "Prayed by N others" for approved own posts, "Not approved" for posts an
/// admin rejected, "Pending" otherwise.
class ReactionIndicator extends StatelessWidget {
  const ReactionIndicator({super.key, required this.post, required this.copy});

  final CommunityPost post;
  final PostCopy copy;

  @override
  Widget build(BuildContext context) {
    if (post.isRejected && !post.isApproved) {
      return _ModerationPill(
        key: const ValueKey('post-rejected'),
        icon: Icons.info_outline_rounded,
        label: 'Not approved',
        foreground: context.colors.mistDeep,
        background: context.colors.mist,
      );
    }
    if (!post.isApproved) {
      return _ModerationPill(
        key: const ValueKey('post-pending'),
        icon: Icons.schedule_rounded,
        label: 'Pending',
        foreground: context.colors.amberDeep,
        background: context.colors.amberPale,
      );
    }
    return Row(
      children: [
        postKindIcon(copy, size: 16, color: context.colors.sage),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            countedPhrase(
                copy.reactionCountPrefix, post.reactionCount, 'other'),
            style:
                context.text.labelMedium?.copyWith(color: context.colors.sage),
          ),
        ),
      ],
    );
  }
}

/// Small pill showing a post's moderation state on the author's own card.
class _ModerationPill extends StatelessWidget {
  const _ModerationPill({
    super.key,
    required this.icon,
    required this.label,
    required this.foreground,
    required this.background,
  });

  final IconData icon;
  final String label;
  final Color foreground;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(AppRadii.pill),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: foreground),
            const SizedBox(width: 5),
            Text(
              label,
              style: context.text.labelMedium?.copyWith(color: foreground),
            ),
          ],
        ),
      ),
    );
  }
}
