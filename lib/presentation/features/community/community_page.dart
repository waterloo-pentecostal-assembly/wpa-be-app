import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/challenge_groups/community_cubit.dart';
import '../../../application/common/load_status.dart';
import '../../../domain/challenge_groups/entities.dart';
import '../../../domain/prayer_requests/entities.dart';
import '../../../domain/testimonies/entities.dart';
import '../../design_system/components.dart';
import '../../foundation/feature_flags/feature_gate.dart';
import '../../foundation/feedback/toast.dart';
import '../../foundation/navigation/app_navigator.dart';
import '../community_posts/post_copy.dart';
import '../community_posts/posts_section.dart';
import '../devotionals/devotionals_section.dart';
import 'community_sections.dart';
import 'group_forms.dart';
import 'group_widgets.dart';

/// Minimum card width before the group lists go to two columns.
const _cardMinWidth = 320.0;

/// Community tab: challenge groups, prayer requests, testimonies and
/// devotionals, one section at a time. The section (and the prayer request /
/// testimony tab) is part of the location (`CommunityRoute`), so the home
/// screen, notifications and the [CommunitySectionSwitcher] open them through
/// the navigator.
///
/// Expects a [CommunityCubit], the prayer request and testimony list cubits
/// (`AllPostsCubit`, `MyPostsCubit`, `MyClosedPostsCubit`) and a
/// `DevotionalsCubit` above it; each section reads only its own (the
/// devotionals cubit is only read, and so loaded, when the user gets
/// [Feature.devotionals]). Without the feature, the Devotionals section is
/// not offered and its location shows the groups.
class CommunityPage extends StatelessWidget {
  const CommunityPage({
    super.key,
    this.section = CommunitySection.groups,
    this.postsTab = PostsTab.all,
  });

  final CommunitySection section;

  /// Tab of the prayer request and testimony sections.
  final PostsTab postsTab;

  @override
  Widget build(BuildContext context) {
    final navigator = context.navigator;
    final sections = visibleCommunitySections(
      devotionals: context.isFeatureEnabled(Feature.devotionals),
    );
    final section =
        sections.contains(this.section) ? this.section : sections.first;
    final header = [
      const PageHeading(
        'Community',
        padding: EdgeInsets.only(top: 20, bottom: 18),
      ),
      CommunitySectionSwitcher(
        sections: sections,
        selected: section,
        onSelected: (s) => navigator.openCommunity(section: s),
      ),
      const SizedBox(height: AppSpacing.xl),
    ];
    // Keyed so each section (and tab) starts at the top of its own scroll.
    final body = switch (section) {
      CommunitySection.groups => PageScrollView(
          key: const ValueKey('groups'),
          children: [...header, const _ChallengeGroupsSection()],
        ),
      CommunitySection.prayer => PostsSection<PrayerRequest>(
          key: ValueKey('prayer-${postsTab.name}'),
          copy: PostCopy.prayerRequests,
          tab: postsTab,
          header: header,
          onTabSelected: (tab) => navigator.openPrayerRequests(tab: tab),
        ),
      CommunitySection.testimonies => PostsSection<Testimony>(
          key: ValueKey('testimonies-${postsTab.name}'),
          copy: PostCopy.testimonies,
          tab: postsTab,
          header: header,
          onTabSelected: (tab) => navigator.openTestimonies(tab: tab),
        ),
      CommunitySection.devotionals => DevotionalsSection(
          key: const ValueKey('devotionals'),
          header: header,
        ),
    };
    return MultiBlocListener(
      listeners: [
        BlocListener<CommunityCubit, CommunityState>(
          listenWhen: (a, b) => a.messageId != b.messageId && b.message != null,
          listener: (context, state) =>
              state.messageKind == CommunityMessageKind.error
                  ? AppToast.error(context, state.message!)
                  : AppToast.info(context, state.message!),
        ),
        BlocListener<CommunityCubit, CommunityState>(
          listenWhen: (a, b) =>
              a.openGroupEffectId != b.openGroupEffectId &&
              b.openGroupId != null,
          listener: (context, state) =>
              context.navigator.openChallengeGroup(state.openGroupId!),
        ),
      ],
      child: Scaffold(body: body),
    );
  }
}

class _ChallengeGroupsSection extends StatelessWidget {
  const _ChallengeGroupsSection();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CommunityCubit, CommunityState>(
      builder: (context, state) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _GroupsHero(),
            if (state.invites.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xxl),
              const SectionHeader(eyebrow: 'Waiting for you', title: 'Invites'),
              AdaptiveWrapGrid(
                minItemWidth: _cardMinWidth,
                maxColumns: 2,
                children: [
                  for (final group in state.invites)
                    InviteCard(
                      group: group,
                      invite: state.inviteFor(group),
                      isPending: state.pendingInviteIds.contains(group.id),
                    ),
                ],
              ),
            ],
            const SizedBox(height: AppSpacing.xxl),
            const SectionHeader(eyebrow: 'Your groups', title: 'My groups'),
            _myGroups(state),
            const SizedBox(height: AppSpacing.xxl),
            const SectionHeader(eyebrow: 'Discover', title: 'Public groups'),
            const _FindGroupLink(),
          ],
        );
      },
    );
  }

  Widget _myGroups(CommunityState state) {
    if (state.status.isFailure) {
      return ErrorState(
        state.errorMessage ?? 'Unable to load groups',
        centered: false,
      );
    }
    if (state.status.isLoading) {
      return const AdaptiveWrapGrid(
        key: Key('groups-skeleton'),
        minItemWidth: _cardMinWidth,
        maxColumns: 2,
        children: [GroupCardSkeleton(), GroupCardSkeleton()],
      );
    }
    if (state.groups.isEmpty) {
      return const AppCard(
        shadow: false,
        child: EmptyState(
          "You're not in a challenge group yet. Create one and "
          'invite others, or join with a code.',
          icon: Icons.emoji_events_outlined,
        ),
      );
    }
    return AdaptiveWrapGrid(
      minItemWidth: _cardMinWidth,
      maxColumns: 2,
      children: [for (final group in state.groups) GroupCard(group: group)],
    );
  }
}

/// Dark hero introducing challenge groups, with the create / join actions.
class _GroupsHero extends StatelessWidget {
  const _GroupsHero();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<CommunityCubit>();
    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Eyebrow('Better together', color: context.colors.onHeroSoft),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Challenge Groups',
          style: context.text.headlineMedium?.copyWith(color: Colors.white),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Go through the series together. See how your group is '
          'doing and nudge anyone who could use encouragement.',
          style: context.text.bodyMedium?.copyWith(
            color: Colors.white.withValues(alpha: 0.72),
          ),
        ),
      ],
    );
    final actions = Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        FilledButton.icon(
          style: FilledButton.styleFrom(
            // White on the hero card in both themes.
            backgroundColor: Colors.white,
            foregroundColor: context.colors.sageDark,
          ),
          onPressed: () => showCreateGroupSheet(
            context,
            onSubmit: (d) => cubit.createGroup(
              name: d.name,
              description: d.description,
              isPublic: d.isPublic,
            ),
          ),
          icon: const Icon(Icons.add_rounded, size: 20),
          label: const Text('Create group'),
        ),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            backgroundColor: Colors.white.withValues(alpha: 0.08),
            foregroundColor: Colors.white,
            side: BorderSide(color: Colors.white.withValues(alpha: 0.3)),
          ),
          onPressed: () => showJoinGroupSheet(
            context,
            onSubmit: cubit.joinWithCode,
          ),
          icon: const Icon(Icons.vpn_key_outlined, size: 18),
          label: const Text('Join with code'),
        ),
      ],
    );
    return HeroCard(
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 560) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const GroupBadge(icon: Icons.groups_outlined),
                const SizedBox(height: AppSpacing.lg),
                copy,
                const SizedBox(height: AppSpacing.lg),
                actions,
              ],
            );
          }
          return Row(
            children: [
              const GroupBadge(icon: Icons.groups_outlined, size: 60),
              const SizedBox(width: AppSpacing.lg),
              Expanded(child: copy),
              const SizedBox(width: AppSpacing.xl),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 200),
                child: actions,
              ),
            ],
          );
        },
      ),
    );
  }
}

/// A group the user belongs to (dark sage card).
class GroupCard extends StatelessWidget {
  const GroupCard({super.key, required this.group});

  final ChallengeGroup group;

  @override
  Widget build(BuildContext context) {
    final count = group.members.length;
    return AppCard(
      color: context.colors.sageDark,
      borderColor: context.colors.sageDark,
      radius: AppRadii.xl,
      padding: const EdgeInsets.all(AppSpacing.lg),
      onTap: () => context.navigator.openChallengeGroup(group.id),
      child: Row(
        children: [
          IconTile(
            icon: Icons.emoji_events_outlined,
            color: context.colors.onHeroWarm,
            background: Colors.white.withValues(alpha: 0.1),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Eyebrow('Challenge group', color: context.colors.onHeroSoft),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  group.name,
                  style: context.text.titleLarge?.copyWith(color: Colors.white),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  [
                    count == 1 ? '1 member' : '$count members',
                    if (group.isPublic) 'Public',
                  ].join(' · '),
                  style: context.text.bodySmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.7),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                FacePile(
                  people: [
                    for (final m in group.members) (m.thumbnailUrl, m.fullName),
                  ],
                  size: 26,
                  ringColor: context.colors.sageDark,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: context.colors.surface,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.arrow_forward_rounded,
              size: 18,
              color: context.colors.sage,
            ),
          ),
        ],
      ),
    );
  }
}

/// Placeholder shaped like a [GroupCard], while the groups load.
class GroupCardSkeleton extends StatelessWidget {
  const GroupCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final color = Colors.white.withValues(alpha: 0.14);
    return AppCard(
      color: context.colors.sageDark,
      borderColor: context.colors.sageDark,
      radius: AppRadii.xl,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: SkeletonPulse(
        child: Row(
          children: [
            SkeletonBox(
              width: 44,
              height: 44,
              radius: AppRadii.md,
              color: color,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBox(width: 90, height: 10, color: color),
                  const SizedBox(height: AppSpacing.sm),
                  SkeletonBox(width: 160, height: 20, color: color),
                  const SizedBox(height: AppSpacing.sm),
                  SkeletonBox(width: 110, height: 12, color: color),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      for (var i = 0; i < 3; i++)
                        Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: SkeletonBox(
                            height: 26,
                            circle: true,
                            color: color,
                          ),
                        ),
                    ],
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

/// A pending invite with Accept / Decline.
class InviteCard extends StatelessWidget {
  const InviteCard({
    super.key,
    required this.group,
    required this.invite,
    required this.isPending,
  });

  final ChallengeGroup group;
  final GroupInvite? invite;

  /// Accept or decline is in flight.
  final bool isPending;

  Future<void> _decline(BuildContext context) async {
    final cubit = context.read<CommunityCubit>();
    final confirmed = await showConfirmDialog(
      context,
      title: 'Decline invite',
      message: 'Decline the invite to ${group.name}?',
    );
    if (confirmed) await cubit.declineInvite(group);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<CommunityCubit>();
    final count = group.members.length;
    final from = invite?.invitedByName ?? '';
    return AppCard(
      accent: context.colors.amber,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconTile(
                icon: Icons.mail_outline_rounded,
                size: 40,
                color: context.colors.amberDeep,
                background: context.colors.amberPale,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      group.name,
                      style: context.text.titleLarge,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      [
                        if (from.isNotEmpty) '$from invited you',
                        count == 1 ? '1 member' : '$count members',
                      ].join(' · '),
                      style: context.text.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: isPending ? null : () => _decline(context),
                child: const Text('Decline'),
              ),
              const SizedBox(width: AppSpacing.sm),
              FilledButton(
                onPressed: isPending ? null : () => cubit.acceptInvite(group),
                child: const Text('Accept'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// "Find a group": opens the page of public groups anyone can join.
class _FindGroupLink extends StatelessWidget {
  const _FindGroupLink();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Find a group. Browse and join public groups.',
      excludeSemantics: true,
      onTap: context.navigator.openFindGroups,
      child: AppCard(
        key: const Key('find-group-link'),
        onTap: context.navigator.openFindGroups,
        child: Row(
          children: [
            IconTile(
              icon: Icons.travel_explore_rounded,
              size: 44,
              color: context.colors.sage,
              background: context.colors.sagePale,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Find a group', style: context.text.titleLarge),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    'Browse and join public groups anyone can join.',
                    style: context.text.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Icon(
              Icons.arrow_forward_rounded,
              size: 20,
              color: context.colors.sage,
            ),
          ],
        ),
      ),
    );
  }
}
