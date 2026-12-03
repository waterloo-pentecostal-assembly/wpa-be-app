import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/admin/admin_queue_cubit.dart';
import '../../../application/common/load_status.dart';
import '../../../domain/authentication/entities.dart';
import '../../../domain/common/community_post.dart';
import '../../../domain/prayer_requests/entities.dart';
import '../../../domain/testimonies/entities.dart';
import '../../design_system/components.dart';
import '../../foundation/feedback/toast.dart';
import '../../foundation/formatting/dates.dart';

/// A moderation queue (users, prayer requests or testimonies). Expects the
/// matching [AdminQueueCubit] subtype `C` above it.
///
/// Phone: one review card per row. Tablet: two columns of cards.
class AdminQueuePage<T, C extends AdminQueueCubit<T>> extends StatelessWidget {
  const AdminQueuePage({
    super.key,
    required this.title,
    required this.itemBuilder,
  });

  final String title;
  final Widget Function(BuildContext context, T item) itemBuilder;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<C, AdminQueueState<T>>(
      listenWhen: (a, b) => a.errorId != b.errorId && b.errorMessage != null,
      listener: (context, s) => AppToast.error(context, s.errorMessage!),
      builder: (context, state) {
        final cubit = context.read<C>();
        if (state.status.isLoading) return const Scaffold(body: LoadingState());
        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                AppHeader(title: title, eyebrow: 'Pending review'),
                Expanded(
                  child: PageScrollView(
                    safeTop: false,
                    onRefresh: cubit.load,
                    padding: EdgeInsets.fromLTRB(
                      context.pageGutter,
                      AppSpacing.lg,
                      context.pageGutter,
                      AppSpacing.xxxl,
                    ),
                    children: [
                      if (state.items.isEmpty)
                        const EmptyState(
                          'There are no pending items in this queue.',
                          title: 'All caught up.',
                          icon: Icons.check_rounded,
                        )
                      else
                        AdaptiveWrapGrid(
                          minItemWidth: 320,
                          maxColumns: 2,
                          children: [
                            for (final item in state.items)
                              AdminQueueCard(
                                kindLabel: _kindOf(item, context.colors).$1,
                                accent: _kindOf(item, context.colors).$2,
                                onReject: () => cubit.reject(item),
                                onApprove: () => cubit.approve(item),
                                child: itemBuilder(context, item),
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
      },
    );
  }

  /// Label and accent colour of a queue item.
  static (String, Color) _kindOf(Object? item, AppPalette c) => switch (item) {
        LocalUser() => ('New user', c.slate),
        PrayerRequest() => ('Prayer request', c.sage),
        Testimony() => ('Testimony', c.amber),
        _ => ('Pending', c.sage),
      };
}

/// Review card: kind label, the item, then Reject and Approve.
class AdminQueueCard extends StatelessWidget {
  const AdminQueueCard({
    super.key,
    required this.child,
    required this.onReject,
    required this.onApprove,
    this.kindLabel,
    this.accent,
  });

  final Widget child;
  final VoidCallback onReject;
  final VoidCallback onApprove;

  /// Small upper-case label above the item ("Prayer request").
  final String? kindLabel;

  /// Leading stripe and label colour.
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final accent = this.accent ?? context.colors.sage;
    return AppCard(
      accent: accent,
      padding: const EdgeInsets.fromLTRB(18, 16, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (kindLabel != null) ...[
            Align(
              alignment: Alignment.centerLeft,
              child: StatusBadge(kindLabel!, color: accent),
            ),
            const SizedBox(height: 10),
          ],
          child,
          const SizedBox(height: 14),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              Tooltip(
                message: 'Reject',
                child: OutlinedButton.icon(
                  onPressed: onReject,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: context.colors.error,
                    minimumSize: const Size(0, 40),
                  ),
                  icon: const Icon(Icons.close_rounded, size: 18),
                  label: const Text('Reject'),
                ),
              ),
              Tooltip(
                message: 'Approve',
                child: FilledButton.icon(
                  onPressed: onApprove,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 40),
                  ),
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: const Text('Approve'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Name and email of a user awaiting verification.
class UnverifiedUserTile extends StatelessWidget {
  const UnverifiedUserTile({super.key, required this.user});

  final LocalUser user;

  @override
  Widget build(BuildContext context) {
    final name = '${user.firstName} ${user.lastName}';
    return Row(
      children: [
        AppAvatar(
          imageUrl: user.thumbnailUrl,
          previewUrl: user.profilePhotoUrl,
          name: name,
          size: 42,
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: context.text.titleLarge),
              const SizedBox(height: 2),
              Text(user.email, style: context.textStyles.muted),
            ],
          ),
        ),
      ],
    );
  }
}

/// A post awaiting approval: who shared it, when, and the body.
class PendingPostTile extends StatelessWidget {
  const PendingPostTile({super.key, required this.post});

  final CommunityPost post;

  @override
  Widget build(BuildContext context) {
    final author = post.isAnonymous ? 'Anonymous' : post.author.fullName;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$author · ${DateFormats.readableDate(post.date)}',
          style: context.text.bodySmall,
        ),
        const SizedBox(height: 8),
        Text(post.body, style: context.textStyles.quote),
      ],
    );
  }
}
