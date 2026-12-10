import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/challenge_groups/find_groups_cubit.dart';
import '../../../application/common/load_status.dart';
import '../../../domain/challenge_groups/entities.dart';
import '../../design_system/components.dart';
import '../../foundation/feedback/toast.dart';
import '../../foundation/navigation/app_navigator.dart';

/// Minimum card width before the list goes to two columns.
const _cardMinWidth = 320.0;

/// "Find a group" (Community → Find a group): public groups anyone can
/// join, newest first, searchable by name or description. Pull to refresh;
/// joining a group opens it. Admins can also View a group they aren't in
/// (to moderate it from its page). Expects a [FindGroupsCubit].
class FindGroupsPage extends StatelessWidget {
  const FindGroupsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<FindGroupsCubit>();
    return MultiBlocListener(
      listeners: [
        BlocListener<FindGroupsCubit, FindGroupsState>(
          listenWhen: (a, b) => a.messageId != b.messageId && b.message != null,
          listener: (context, state) => state.messageIsError
              ? AppToast.error(context, state.message!)
              : AppToast.info(context, state.message!),
        ),
        BlocListener<FindGroupsCubit, FindGroupsState>(
          listenWhen: (a, b) =>
              a.openGroupEffectId != b.openGroupEffectId &&
              b.openGroupId != null,
          listener: (context, state) =>
              context.navigator.openChallengeGroup(state.openGroupId!),
        ),
      ],
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              const AppHeader(title: 'Find a group', eyebrow: 'Discover'),
              Expanded(
                child: PageScrollView(
                  safeTop: false,
                  onRefresh: cubit.load,
                  children: [
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Public groups anyone can join. Join one to go through '
                      'the series together.',
                      style: context.textStyles.muted,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextField(
                      key: const Key('find-group-search'),
                      onChanged: cubit.queryChanged,
                      textInputAction: TextInputAction.search,
                      decoration: const InputDecoration(
                        hintText: 'Search by name or description',
                        prefixIcon: Icon(Icons.search_rounded),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    const _Results(),
                    const SizedBox(height: AppSpacing.xl),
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

class _Results extends StatelessWidget {
  const _Results();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<FindGroupsCubit, FindGroupsState>(
      buildWhen: (a, b) =>
          a.status != b.status ||
          a.groups != b.groups ||
          a.query != b.query ||
          a.joiningIds != b.joiningIds,
      builder: (context, state) {
        if (state.status.isFailure) {
          return ErrorState(
            state.errorMessage ?? 'Unable to load groups',
            centered: false,
            onRetry: context.read<FindGroupsCubit>().load,
          );
        }
        // Keep showing the last results while a new search runs.
        if ((state.status.isLoading || state.status == LoadStatus.initial) &&
            state.groups.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(AppSpacing.xl),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (state.groups.isEmpty) {
          return EmptyState(
            state.isSearching
                ? 'No public groups match your search.'
                : 'No public groups yet. Create one and make it public.',
            icon: Icons.travel_explore_rounded,
          );
        }
        return AdaptiveWrapGrid(
          minItemWidth: _cardMinWidth,
          maxColumns: 2,
          children: [
            for (final group in state.groups)
              PublicGroupCard(
                group: group,
                status: state.statusOf(group),
                canView: state.isAdmin,
              ),
          ],
        );
      },
    );
  }
}

/// A public group: name, description, member count and Join (or Open /
/// Full). With [canView] (admins), a View button opens the group's page even
/// when the user isn't in it. Expects a [FindGroupsCubit].
class PublicGroupCard extends StatelessWidget {
  const PublicGroupCard({
    super.key,
    required this.group,
    required this.status,
    this.canView = false,
  });

  final ChallengeGroup group;
  final PublicGroupStatus status;
  final bool canView;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<FindGroupsCubit>();
    final count = group.members.length;
    final Widget action = switch (status) {
      PublicGroupStatus.joined => TextButton(
          onPressed: () => context.navigator.openChallengeGroup(group.id),
          child: const Text('Open'),
        ),
      PublicGroupStatus.full =>
        const FilledButton(onPressed: null, child: Text('Full')),
      PublicGroupStatus.joining => const FilledButton(
          onPressed: null,
          child: SizedBox.square(
            dimension: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Colors.white,
            ),
          ),
        ),
      PublicGroupStatus.joinable => FilledButton.icon(
          onPressed: () => cubit.join(group),
          icon: const Icon(Icons.add_rounded, size: 18),
          label: const Text('Join'),
        ),
    };
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
                    if (group.description.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        group.description,
                        style: context.text.bodySmall,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          const Divider(),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              FacePile(
                people: [
                  for (final m in group.members) (m.thumbnailUrl, m.fullName),
                ],
                size: AppSizes.avatarSmall,
                max: 3,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  count == 1 ? '1 member' : '$count members',
                  style: context.text.labelSmall,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              if (canView && status != PublicGroupStatus.joined) ...[
                TextButton(
                  onPressed: () =>
                      context.navigator.openChallengeGroup(group.id),
                  child: const Text('View'),
                ),
                const SizedBox(width: AppSpacing.xs),
              ],
              action,
            ],
          ),
        ],
      ),
    );
  }
}
