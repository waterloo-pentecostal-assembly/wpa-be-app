import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/authentication/form_status.dart';
import '../../../application/challenge_groups/invite_members_cubit.dart';
import '../../../application/common/load_status.dart';
import '../../../domain/challenge_groups/entities.dart';
import '../../design_system/components.dart';
import '../../foundation/feedback/toast.dart';

/// Search people by name, pick them, and invite them to a challenge group.
/// Expects an [InviteMembersCubit] above it.
class InviteMembersPage extends StatelessWidget {
  const InviteMembersPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<InviteMembersCubit>();
    return MultiBlocListener(
      listeners: [
        BlocListener<InviteMembersCubit, InviteMembersState>(
          listenWhen: (a, b) => a.messageId != b.messageId && b.message != null,
          listener: (context, state) => AppToast.error(context, state.message!),
        ),
        BlocListener<InviteMembersCubit, InviteMembersState>(
          listenWhen: (a, b) =>
              a.submitStatus != b.submitStatus &&
              b.submitStatus == FormStatus.success,
          listener: (context, state) {
            final n = state.selected.length;
            AppToast.info(context, n == 1 ? 'Invite sent' : '$n invites sent');
            Navigator.maybePop(context);
          },
        ),
      ],
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: BlocBuilder<InviteMembersCubit, InviteMembersState>(
            builder: (context, state) {
              final submitting = state.submitStatus == FormStatus.submitting;
              return Column(
                children: [
                  AppHeader(
                    eyebrow: 'Grow the group',
                    title: 'Invite people',
                    trailing: FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 42),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                      ),
                      onPressed: state.canSubmit ? cubit.submit : null,
                      child: submitting
                          ? const SizedBox.square(
                              dimension: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(state.selected.isEmpty
                              ? 'Invite'
                              : 'Invite (${state.selected.length})'),
                    ),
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

  Widget _body(BuildContext context, InviteMembersState state) {
    if (state.status.isFailure) {
      return ErrorState(state.errorMessage ?? 'Unable to load group');
    }
    if (state.status.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    final cubit = context.read<InviteMembersCubit>();
    final gutter = context.pageGutter;
    final full = state.openSeats <= 0;
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: kReadingMaxWidth),
        child: Padding(
          padding: EdgeInsets.fromLTRB(gutter, AppSpacing.xl, gutter, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                autofocus: true,
                onChanged: cubit.queryChanged,
                textInputAction: TextInputAction.search,
                style: context.textStyles.input,
                decoration: const InputDecoration(
                  hintText: 'Search by name',
                  prefixIcon: Icon(Icons.person_search_outlined),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Icon(
                    full ? Icons.block_rounded : Icons.event_seat_outlined,
                    size: 16,
                    color:
                        full ? context.colors.amberDeep : context.colors.sage,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      !full
                          ? '${state.openSeats} '
                              '${state.openSeats == 1 ? 'spot' : 'spots'} '
                              'left in ${state.group?.name ?? 'the group'}'
                          : '${state.group?.name ?? 'The group'} is full',
                      style: context.textStyles.muted,
                    ),
                  ),
                ],
              ),
              if (state.selected.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    for (final user in state.selected)
                      InputChip(
                        avatar: AppAvatar(
                          imageUrl: user.thumbnailUrl,
                          name: user.fullName,
                          size: 24,
                        ),
                        label: Text(user.fullName),
                        backgroundColor: context.colors.sagePale,
                        side: BorderSide(color: context.colors.sageLine),
                        labelStyle: context.text.labelMedium
                            ?.copyWith(color: context.colors.sageInk),
                        onDeleted: () => cubit.toggle(user),
                        deleteButtonTooltipMessage: 'Remove ${user.fullName}',
                      ),
                  ],
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              Expanded(child: _results(context, state)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _results(BuildContext context, InviteMembersState state) {
    if (!state.isSearchable) {
      return const Align(
        alignment: Alignment.topCenter,
        child: EmptyState(
          'Type at least two letters of a first or last name.',
          icon: Icons.person_search_outlined,
        ),
      );
    }
    if (state.searchStatus.isFailure) {
      return ErrorState(state.searchError ?? 'Unable to search');
    }
    if (state.searchStatus.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.results.isEmpty) {
      return const Align(
        alignment: Alignment.topCenter,
        child: EmptyState(
          'No one found. Try a first or last name.',
          icon: Icons.search_off_rounded,
        ),
      );
    }
    return Align(
      alignment: Alignment.topCenter,
      child: Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.lg),
        child: AppCard(
          padding: EdgeInsets.zero,
          child: ListView.separated(
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            itemCount: state.results.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final user = state.results[i];
              return CandidateTile(user: user, status: state.statusOf(user));
            },
          ),
        ),
      ),
    );
  }
}

/// A search result: selectable unless already in (or invited to) the group.
class CandidateTile extends StatelessWidget {
  const CandidateTile({super.key, required this.user, required this.status});

  final DirectoryUser user;
  final InviteCandidateStatus status;

  @override
  Widget build(BuildContext context) {
    final subtitle = switch (status) {
      InviteCandidateStatus.member => 'Already in the group',
      InviteCandidateStatus.invited => 'Already invited',
      _ => null,
    };
    final selectable = status == InviteCandidateStatus.available ||
        status == InviteCandidateStatus.selected;
    final checked = status != InviteCandidateStatus.available;
    return CheckboxListTile(
      value: checked,
      onChanged: selectable
          ? (_) => context.read<InviteMembersCubit>().toggle(user)
          : null,
      tileColor: status == InviteCandidateStatus.selected
          ? context.colors.sagePale
          : null,
      secondary: AppAvatar(
        imageUrl: user.thumbnailUrl,
        name: user.fullName,
        size: 38,
      ),
      title: Text(user.fullName, style: context.text.titleSmall),
      subtitle: subtitle == null
          ? null
          : Text(subtitle, style: context.text.bodySmall),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14),
      shape: const RoundedRectangleBorder(),
    );
  }
}
