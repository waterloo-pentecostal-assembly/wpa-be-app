import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/challenge_groups/challenge_group_cubit.dart';
import '../../../application/common/load_status.dart';
import '../../../domain/challenge_groups/entities.dart';
import '../../../domain/challenge_groups/policies.dart';
import '../../../domain/challenge_groups/rules.dart';
import '../../design_system/components.dart';
import '../../foundation/feedback/toast.dart';
import '../../foundation/navigation/app_navigator.dart';
import 'group_forms.dart';
import 'group_widgets.dart';

enum _GroupAction { edit, invite, copyCode, leave, delete }

/// One challenge group: its code, members' series progress (with nudges)
/// and pending invites. Expects a [ChallengeGroupCubit] above it.
///
/// Phones stack everything; wider screens put the group (hero, code) on the
/// left and the members on the right.
class ChallengeGroupPage extends StatelessWidget {
  const ChallengeGroupPage({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<ChallengeGroupCubit, ChallengeGroupState>(
          listenWhen: (a, b) => a.messageId != b.messageId && b.message != null,
          listener: (context, state) =>
              state.messageKind == ChallengeGroupMessageKind.error
                  ? AppToast.error(context, state.message!)
                  : AppToast.info(context, state.message!),
        ),
        BlocListener<ChallengeGroupCubit, ChallengeGroupState>(
          listenWhen: (a, b) => a.leftEffectId != b.leftEffectId,
          listener: (context, _) => Navigator.maybePop(context),
        ),
      ],
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: BlocBuilder<ChallengeGroupCubit, ChallengeGroupState>(
            builder: (context, state) {
              final group = state.group;
              return Column(
                children: [
                  AppHeader(
                    eyebrow: 'Challenge group',
                    title: group?.name ?? 'Challenge Group',
                    trailing: group == null || !state.status.isSuccess
                        ? null
                        : _GroupMenu(state: state),
                  ),
                  Expanded(child: _body(context, state)),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context, ChallengeGroupState state) {
    if (state.status.isFailure) {
      return ErrorState(state.errorMessage ?? 'Unable to load group');
    }
    final group = state.group;
    if (state.status.isLoading || group == null) {
      return const _GroupSkeleton();
    }
    final hero = _GroupHero(state: state, group: group);
    final code = _CodeCard(code: group.code);
    final members = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          eyebrow: 'Group progress',
          title: 'Members (${group.members.length}/'
              '$kMaxChallengeGroupMembers)',
          padding: const EdgeInsets.only(bottom: 12),
          trailing: state.canInvite
              ? TextButton.icon(
                  onPressed: () =>
                      context.navigator.openInviteMembers(group.id),
                  icon: const Icon(Icons.person_add_alt_rounded, size: 18),
                  label: const Text('Invite'),
                )
              : null,
        ),
        _Leaderboard(state: state),
        if (state.showsProgress &&
            !state.isProgressLoading &&
            state.rows.any((r) => r.canNudge)) ...[
          const SizedBox(height: AppSpacing.md),
          const _NudgeNote(),
        ],
        if (group.invites.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xl),
          const SectionHeader(
            eyebrow: 'Pending',
            title: 'Invited',
            padding: EdgeInsets.only(bottom: 12),
          ),
          RowGroup(
            children: [
              for (final invite in group.invites) _InviteeTile(invite: invite),
            ],
          ),
        ],
      ],
    );
    return PageScrollView(
      safeTop: false,
      padding: EdgeInsets.fromLTRB(
        context.pageGutter,
        AppSpacing.xl,
        context.pageGutter,
        AppSpacing.xxxl,
      ),
      children: [
        if (state.isModerating) ...[
          const _ModeratorNote(),
          const SizedBox(height: AppSpacing.lg),
        ],
        LayoutBuilder(
          builder: (context, constraints) {
            if (TwoColumn.isWide(constraints.maxWidth)) {
              return TwoColumn(
                startFlex: 3,
                endFlex: 5,
                start: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [hero, const SizedBox(height: AppSpacing.lg), code],
                ),
                end: members,
              );
            }
            // Phones: members right after the hero, the code last.
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                hero,
                const SizedBox(height: AppSpacing.xl),
                members,
                const SizedBox(height: AppSpacing.xl),
                code,
              ],
            );
          },
        ),
      ],
    );
  }
}

Future<void> _copyCode(BuildContext context, String code) async {
  await Clipboard.setData(ClipboardData(text: code));
  if (context.mounted) AppToast.info(context, 'Group code copied');
}

class _GroupMenu extends StatelessWidget {
  const _GroupMenu({required this.state});

  final ChallengeGroupState state;

  Future<void> _leave(BuildContext context) async {
    final cubit = context.read<ChallengeGroupCubit>();
    final group = state.group!;
    if (state.needsSuccessor) {
      // The last owner hands the group over first.
      final newOwnerId = await showChooseNextOwnerSheet(
        context,
        groupName: group.name,
        candidates: state.successorCandidates,
      );
      if (newOwnerId != null) await cubit.leave(newOwnerId: newOwnerId);
      return;
    }
    final isLast = group.members.length == 1;
    final confirmed = await showConfirmDialog(
      context,
      title: 'Leave group',
      message: isLast
          ? "You're the last member. Leaving deletes ${group.name}."
          : 'Leave ${group.name}? You can rejoin with the group code.',
      destructive: true,
    );
    if (confirmed) await cubit.leave();
  }

  Future<void> _delete(BuildContext context) async {
    final cubit = context.read<ChallengeGroupCubit>();
    final group = state.group!;
    final others = group.members.length - (state.isMember ? 1 : 0);
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete group',
      message: state.isModerating
          ? 'Delete ${group.name} for all of its members? '
              '${others == 1 ? '1 member' : '$others members'} will lose '
              'access, and pending invites are cancelled. This cannot be '
              'undone.'
          : others == 0
              ? 'Delete ${group.name}? This cannot be undone.'
              : 'Delete ${group.name} for everyone? $others other '
                  '${others == 1 ? 'member' : 'members'} will lose access, and '
                  'pending invites are cancelled. This cannot be undone.',
      cancelLabel: 'Cancel',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (confirmed) await cubit.delete();
  }

  Future<void> _edit(BuildContext context) {
    final cubit = context.read<ChallengeGroupCubit>();
    final group = state.group!;
    return showEditGroupSheet(
      context,
      initial: (
        name: group.name,
        description: group.description,
        isPublic: group.isPublic,
      ),
      onSubmit: (d) => cubit.updateGroup(
        name: d.name,
        description: d.description,
        isPublic: d.isPublic,
      ),
    );
  }

  PopupMenuItem<_GroupAction> _item(
    _GroupAction value,
    IconData icon,
    String label, {
    Color? color,
  }) =>
      PopupMenuItem(
        value: value,
        child: Row(
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: AppSpacing.md),
            Text(label, style: TextStyle(color: color)),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final group = state.group!;
    return PopupMenuButton<_GroupAction>(
      tooltip: 'Group options',
      icon: const Icon(Icons.more_horiz_rounded, size: 20),
      style: IconButton.styleFrom(
        fixedSize: const Size.square(AppSizes.headerButton),
        backgroundColor: context.colors.surface,
        side: BorderSide(color: context.colors.line),
        shape: const CircleBorder(),
      ),
      enabled: !state.isBusy,
      onSelected: (action) => switch (action) {
        _GroupAction.edit => _edit(context),
        _GroupAction.invite => context.navigator.openInviteMembers(group.id),
        _GroupAction.copyCode => _copyCode(context, group.code),
        _GroupAction.leave => _leave(context),
        _GroupAction.delete => _delete(context),
      },
      itemBuilder: (_) => [
        if (state.canEdit)
          _item(_GroupAction.edit, Icons.edit_outlined, 'Edit group'),
        if (state.canInvite)
          _item(
            _GroupAction.invite,
            Icons.person_add_alt_rounded,
            'Invite people',
          ),
        _item(_GroupAction.copyCode, Icons.copy_rounded, 'Copy group code'),
        if (state.canLeave)
          _item(_GroupAction.leave, Icons.logout_rounded, 'Leave group'),
        if (state.canDelete)
          _item(
            _GroupAction.delete,
            Icons.delete_outline_rounded,
            'Delete group',
            color: context.colors.error,
          ),
      ],
    );
  }
}

/// Shown to an admin viewing a public group they aren't in.
class _ModeratorNote extends StatelessWidget {
  const _ModeratorNote();

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('moderator-note'),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: context.colors.amberPale,
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      child: Row(
        children: [
          Icon(
            Icons.admin_panel_settings_outlined,
            size: 20,
            color: context.colors.amberDeep,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              "You're viewing this public group as an admin. You can delete "
              'it from the ⋯ menu.',
              style: context.text.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}

/// Dark hero: the running series and today's target, the group's
/// description and whether it is public, and a few counts.
class _GroupHero extends StatelessWidget {
  const _GroupHero({required this.state, required this.group});

  final ChallengeGroupState state;
  final ChallengeGroup group;

  @override
  Widget build(BuildContext context) {
    final target = state.target;
    final soft = Colors.white.withValues(alpha: 0.72);
    final none = state.activeSeries == ActiveSeries.none;
    return HeroCard(
      padding: const EdgeInsets.fromLTRB(22, 26, 22, 20),
      child: Column(
        children: [
          const GroupBadge(),
          const SizedBox(height: AppSpacing.md),
          if (state.activeSeries == ActiveSeries.loading)
            const _HeroSeriesSkeleton()
          else if (target != null) ...[
            Eyebrow('This series', color: context.colors.onHeroSoft),
            const SizedBox(height: AppSpacing.xs),
            Text(
              target.seriesTitle,
              textAlign: TextAlign.center,
              style: context.text.headlineMedium?.copyWith(color: Colors.white),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              "Today's target: ${target.expectedProgress.toInt()}% "
              '(day ${target.startedDays} of ${target.totalDays})',
              textAlign: TextAlign.center,
              style: context.text.bodyMedium?.copyWith(color: soft),
            ),
          ] else ...[
            Text(
              'Better together.',
              textAlign: TextAlign.center,
              style: context.text.headlineMedium?.copyWith(color: Colors.white),
            ),
            if (none) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                'No Bible series is running right now. Progress shows here '
                'once the next series starts.',
                textAlign: TextAlign.center,
                style: context.text.bodyMedium?.copyWith(color: soft),
              ),
            ],
          ],
          if (group.description.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              group.description,
              textAlign: TextAlign.center,
              style: context.textStyles.quote.copyWith(
                color: Colors.white,
                fontSize: 17,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                group.isPublic ? Icons.public : Icons.lock_outline,
                size: 16,
                color: soft,
              ),
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: Text(
                  group.isPublic
                      ? 'Public: anyone can find and join this group'
                      : 'Private: join by invite or group code',
                  style: context.text.bodySmall?.copyWith(color: soft),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Container(
            padding: const EdgeInsets.only(top: AppSpacing.lg),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: Colors.white.withValues(alpha: 0.16)),
              ),
            ),
            child: Row(
              children: [
                _Stat(value: '${group.members.length}', label: 'Members'),
                _Stat(
                  value: '${group.invites.length}',
                  label: 'Invited',
                  divider: true,
                ),
                _Stat(
                  value: target == null
                      ? '—'
                      : '${target.expectedProgress.toInt()}%',
                  label: 'Target',
                  divider: true,
                  loading: state.activeSeries == ActiveSeries.loading,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Placeholder for the series title and today's target in the hero.
class _HeroSeriesSkeleton extends StatelessWidget {
  const _HeroSeriesSkeleton();

  @override
  Widget build(BuildContext context) {
    final color = Colors.white.withValues(alpha: 0.16);
    return SkeletonPulse(
      child: Column(
        children: [
          SkeletonBox(width: 90, height: 10, color: color),
          const SizedBox(height: AppSpacing.sm),
          SkeletonBox(
              width: 210, height: 28, radius: AppRadii.sm, color: color),
          const SizedBox(height: AppSpacing.sm),
          SkeletonBox(width: 230, height: 14, color: color),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.value,
    required this.label,
    this.divider = false,
    this.loading = false,
  });

  final String value;
  final String label;
  final bool divider;

  /// Shows a placeholder instead of [value].
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        decoration: divider
            ? BoxDecoration(
                border: Border(
                  left: BorderSide(color: Colors.white.withValues(alpha: 0.15)),
                ),
              )
            : null,
        child: Column(
          children: [
            if (loading)
              SkeletonPulse(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: SkeletonBox(
                    width: 40,
                    height: 20,
                    color: Colors.white.withValues(alpha: 0.16),
                  ),
                ),
              )
            else
              Text(
                value,
                style: context.textStyles.stat.copyWith(
                  color: Colors.white,
                  fontSize: 22,
                ),
              ),
            const SizedBox(height: 2),
            Eyebrow(
              label,
              color: Colors.white.withValues(alpha: 0.55),
            ),
          ],
        ),
      ),
    );
  }
}

class _CodeCard extends StatelessWidget {
  const _CodeCard({required this.code});

  final String code;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        children: [
          const IconTile(icon: Icons.vpn_key_outlined),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Eyebrow('Group code'),
                const SizedBox(height: AppSpacing.xxs),
                SelectableText(
                  code,
                  style: context.text.headlineSmall?.copyWith(letterSpacing: 4),
                ),
                Text(
                  'Share it so others can join.',
                  style: context.text.bodySmall,
                ),
              ],
            ),
          ),
          CircleIconButton(
            icon: Icons.copy_rounded,
            tooltip: 'Copy group code',
            variant: CircleIconButtonVariant.soft,
            onPressed: () => _copyCode(context, code),
          ),
        ],
      ),
    );
  }
}

/// Members ranked by progress, in one card.
class _Leaderboard extends StatelessWidget {
  const _Leaderboard({required this.state});

  final ChallengeGroupState state;

  @override
  Widget build(BuildContext context) {
    // Placeholders until everyone's progress is in, so the ranking appears
    // once instead of reshuffling as each member's arrives.
    if (state.isProgressLoading) {
      return _LeaderboardSkeleton(count: state.group?.members.length ?? 3);
    }
    final rows = state.rows;
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, row) in rows.indexed) ...[
            if (i > 0) const Divider(height: 1),
            MemberProgressTile(
              row: row,
              target: state.target,
              showProgress: state.showsProgress,
              rank: state.showsProgress ? i + 1 : null,
            ),
          ],
        ],
      ),
    );
  }
}

/// [count] placeholder member rows, shaped like [MemberProgressTile].
class _LeaderboardSkeleton extends StatelessWidget {
  const _LeaderboardSkeleton({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      key: const Key('leaderboard-skeleton'),
      padding: EdgeInsets.zero,
      child: SkeletonPulse(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < count; i++) ...[
              if (i > 0) const Divider(height: 1),
              const Padding(
                padding: EdgeInsets.fromLTRB(12, 14, 12, 14),
                child: Row(
                  children: [
                    SizedBox(width: 22 + AppSpacing.xs),
                    SkeletonBox(height: 38, circle: true),
                    SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SkeletonBox(width: 140, height: 14),
                          SizedBox(height: AppSpacing.sm),
                          SkeletonBox(width: 220, height: 6),
                          SizedBox(height: AppSpacing.xs),
                          SkeletonBox(width: 110, height: 10),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The whole screen while the group loads: the hero and a few member rows.
class _GroupSkeleton extends StatelessWidget {
  const _GroupSkeleton();

  @override
  Widget build(BuildContext context) {
    final color = Colors.white.withValues(alpha: 0.16);
    return PageScrollView(
      key: const Key('group-skeleton'),
      safeTop: false,
      padding: EdgeInsets.fromLTRB(
        context.pageGutter,
        AppSpacing.xl,
        context.pageGutter,
        AppSpacing.xxxl,
      ),
      children: [
        HeroCard(
          padding: const EdgeInsets.fromLTRB(22, 26, 22, 20),
          child: Column(
            children: [
              const GroupBadge(),
              const SizedBox(height: AppSpacing.md),
              const _HeroSeriesSkeleton(),
              const SizedBox(height: AppSpacing.xl),
              SkeletonPulse(
                child: SkeletonBox(width: 180, height: 12, color: color),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        const _LeaderboardSkeleton(count: 3),
      ],
    );
  }
}

/// A member with their progress, pace and the nudge action. Without
/// [showProgress] (no active series) only the member is shown.
class MemberProgressTile extends StatelessWidget {
  const MemberProgressTile({
    super.key,
    required this.row,
    this.target,
    this.showProgress = true,
    this.rank,
  });

  final GroupMemberRow row;
  final SeriesTarget? target;
  final bool showProgress;

  /// Position in the progress ranking, when shown.
  final int? rank;

  String get _status {
    final progress = row.progress;
    if (progress == null) return 'Progress unavailable';
    final pace = switch (row.pace) {
      MemberPace.onTrack => ' · On track',
      MemberPace.behind =>
        ' · ${row.daysBehind} ${row.daysBehind == 1 ? 'day' : 'days'} behind',
      null => '',
    };
    return '$progress% complete$pace';
  }

  @override
  Widget build(BuildContext context) {
    final behind = row.pace == MemberPace.behind;
    final rank = this.rank;
    return LayoutBuilder(
      builder: (context, constraints) =>
          _build(context, behind, rank, compact: constraints.maxWidth < 420),
    );
  }

  Widget _build(
    BuildContext context,
    bool behind,
    int? rank, {
    required bool compact,
  }) {
    final member = row.member;
    return Container(
      color: row.isMe ? context.colors.sagePale : null,
      padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
      child: Row(
        children: [
          if (rank != null)
            SizedBox(
              width: 22,
              child: Text(
                '$rank',
                textAlign: TextAlign.center,
                style: context.text.labelMedium?.copyWith(
                  color: context.colors.inkFaint,
                ),
              ),
            ),
          const SizedBox(width: AppSpacing.xs),
          AppAvatar(
            imageUrl: member.thumbnailUrl,
            name: member.fullName,
            size: 38,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        row.isMe ? '${member.fullName} (You)' : member.fullName,
                        style: context.text.titleSmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (row.isOwner) const _OwnerBadge(),
                  ],
                ),
                if (showProgress) ...[
                  const SizedBox(height: AppSpacing.xs),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 260),
                    child: GroupProgressBar(
                      progress: row.progress,
                      target: target?.expectedProgress,
                      color:
                          behind ? context.colors.amber : context.colors.sage,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    _status,
                    style: context.text.bodySmall?.copyWith(
                      color: behind ? context.colors.amberDeep : null,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          if (!row.isMe) _NudgeButton(row: row, compact: compact),
          if (row.isUpdating)
            const SmallSpinner()
          else if (row.canRemove || row.canMakeOwner)
            _MemberMenu(row: row),
        ],
      ),
    );
  }
}

class _NudgeButton extends StatelessWidget {
  const _NudgeButton({required this.row, this.compact = false});

  final GroupMemberRow row;

  /// Icon only (narrow tiles).
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (row.isNudging) return const SmallSpinner(box: 44);
    if (row.wasNudged) {
      return Semantics(
        label: 'Nudged ${row.member.firstName}',
        child: SizedBox.square(
          dimension: 44,
          child: Icon(Icons.check_circle, color: context.colors.sage),
        ),
      );
    }
    final enabled = row.canNudge;
    void nudge() =>
        context.read<ChallengeGroupCubit>().nudge(row.member.userId);
    if (compact) {
      return CircleIconButton(
        icon: Icons.waving_hand_outlined,
        tooltip: 'Nudge ${row.member.firstName}',
        variant: CircleIconButtonVariant.soft,
        size: 38,
        iconSize: 18,
        onPressed: enabled ? nudge : null,
      );
    }
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: SoftButton(
        label: 'Nudge',
        icon: Icons.waving_hand_outlined,
        tooltip: 'Nudge ${row.member.firstName}',
        onPressed: enabled ? nudge : null,
      ),
    );
  }
}

/// Decorative reminder of what a nudge is.
class _NudgeNote extends StatelessWidget {
  const _NudgeNote();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: context.colors.inputLine),
      ),
      child: Row(
        children: [
          Icon(
            Icons.favorite_border_rounded,
            size: 18,
            color: context.colors.sage,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              'Nudges are gentle reminders, not call-outs.',
              style: context.text.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}

class _InviteeTile extends StatelessWidget {
  const _InviteeTile({required this.invite});

  final GroupInvite invite;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          AppAvatar(
            imageUrl: invite.thumbnailUrl,
            name: invite.fullName,
            size: 34,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(invite.fullName, style: context.text.titleSmall),
                if (invite.invitedByName.isNotEmpty)
                  Text(
                    'Invited by ${invite.invitedByName}',
                    style: context.text.bodySmall,
                  ),
              ],
            ),
          ),
          Icon(
            Icons.schedule_rounded,
            size: 18,
            color: context.colors.inkFaint,
          ),
        ],
      ),
    );
  }
}

class _OwnerBadge extends StatelessWidget {
  const _OwnerBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(left: AppSpacing.sm),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: context.colors.amberPale,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Text(
        'Owner',
        style: context.text.labelSmall?.copyWith(
          color: context.colors.amberDeep,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

enum _MemberAction { makeOwner, remove }

/// Owners' actions on another member: make owner, remove.
class _MemberMenu extends StatelessWidget {
  const _MemberMenu({required this.row});

  final GroupMemberRow row;

  Future<void> _remove(BuildContext context) async {
    final cubit = context.read<ChallengeGroupCubit>();
    final groupName = cubit.state.group?.name ?? 'the group';
    final confirmed = await showConfirmDialog(
      context,
      title: 'Remove member',
      message: 'Remove ${row.member.fullName} from $groupName?',
      destructive: true,
    );
    if (confirmed) await cubit.removeMember(row.member.userId);
  }

  Future<void> _makeOwner(BuildContext context) async {
    final cubit = context.read<ChallengeGroupCubit>();
    final confirmed = await showConfirmDialog(
      context,
      title: 'Make owner',
      message: '${row.member.fullName} will be able to edit the group, '
          'make other owners and remove members.',
    );
    if (confirmed) await cubit.makeOwner(row.member.userId);
  }

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<_MemberAction>(
      tooltip: 'Options for ${row.member.firstName}',
      icon: Icon(Icons.more_vert_rounded, color: context.colors.inkSoft),
      onSelected: (action) => switch (action) {
        _MemberAction.makeOwner => _makeOwner(context),
        _MemberAction.remove => _remove(context),
      },
      itemBuilder: (_) => [
        if (row.canMakeOwner)
          const PopupMenuItem(
            value: _MemberAction.makeOwner,
            child: Text('Make owner'),
          ),
        if (row.canRemove)
          PopupMenuItem(
            value: _MemberAction.remove,
            child: Text(
              'Remove from group',
              style: TextStyle(color: context.colors.error),
            ),
          ),
      ],
    );
  }
}

/// Asks the last owner who should own the group after they leave. Resolves
/// to the chosen member's id, or `null` when cancelled.
Future<String?> showChooseNextOwnerSheet(
  BuildContext context, {
  required String groupName,
  required List<GroupMember> candidates,
}) =>
    showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) =>
          ChooseNextOwnerSheet(groupName: groupName, candidates: candidates),
    );

class ChooseNextOwnerSheet extends StatefulWidget {
  const ChooseNextOwnerSheet({
    super.key,
    required this.groupName,
    required this.candidates,
  });

  final String groupName;
  final List<GroupMember> candidates;

  @override
  State<ChooseNextOwnerSheet> createState() => _ChooseNextOwnerSheetState();
}

class _ChooseNextOwnerSheetState extends State<ChooseNextOwnerSheet> {
  String? _selected;

  @override
  Widget build(BuildContext context) {
    final maxListHeight = MediaQuery.sizeOf(context).height * 0.5;
    final gutter = context.pageGutter;
    return Padding(
      padding: EdgeInsets.fromLTRB(gutter, 0, gutter, AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetTitle(
            icon: Icons.manage_accounts_outlined,
            title: 'Choose the next owner',
            intro: "You're the only owner of ${widget.groupName}. Choose who "
                'will own it after you leave.',
          ),
          const SizedBox(height: AppSpacing.lg),
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxListHeight),
            child: AppCard(
              padding: EdgeInsets.zero,
              shadow: false,
              child: ListView.separated(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                itemCount: widget.candidates.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final member = widget.candidates[i];
                  final selected = _selected == member.userId;
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14),
                    tileColor: selected ? context.colors.sagePale : null,
                    leading: AppAvatar(
                      imageUrl: member.thumbnailUrl,
                      name: member.fullName,
                      size: 36,
                    ),
                    title: Text(member.fullName),
                    trailing: Icon(
                      selected
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      color: selected
                          ? context.colors.sage
                          : context.colors.inkFaint,
                    ),
                    selected: selected,
                    onTap: () => setState(() => _selected = member.userId),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
              const SizedBox(width: AppSpacing.sm),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: context.colors.error,
                  disabledBackgroundColor:
                      context.colors.error.withValues(alpha: 0.3),
                ),
                onPressed: _selected == null
                    ? null
                    : () => Navigator.of(context).pop(_selected),
                child: const Text('Leave group'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
