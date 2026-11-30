import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../application/common/load_status.dart';
import '../../../../application/community_posts/post_list_cubit.dart';
import '../../../../domain/common/community_post.dart';
import '../../../../domain/prayer_requests/entities.dart';
import '../../../../domain/testimonies/entities.dart';
import '../../../design_system/components.dart';
import '../../../foundation/feedback/toast.dart';
import '../../../foundation/formatting/dates.dart';
import '../../../foundation/navigation/app_navigator.dart';
import '../../community_posts/new_post_form.dart';
import '../../community_posts/post_card.dart';
import '../../community_posts/post_copy.dart';

/// How many prayer requests, testimonies and devotionals the home screen
/// shows.
const kHomePreviewCount = 3;

/// Lines of a prayer request / testimony shown on its home card; the rest is
/// in the Community tab.
const kHomePostMaxLines = 4;

/// Home "Life together · Pray & celebrate": the newest prayer requests, then
/// the newest testimonies ([kHomePreviewCount] of each), each as a card with
/// Pray / Amen (beside the current series card on tablets). Each has + to
/// share one and "View all", which opens its section of the Community tab;
/// when there are none it says so.
///
/// Expects `AllPostsCubit<PrayerRequest>` and `AllPostsCubit<Testimony>`
/// above it, loading [kHomePreviewCount] posts.
class LifeTogetherSection extends StatelessWidget {
  const LifeTogetherSection({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          eyebrow: 'Life together',
          title: 'Pray & celebrate',
          padding: EdgeInsets.only(bottom: AppSpacing.lg),
        ),
        PostsPreview<PrayerRequest>(copy: PostCopy.prayerRequests),
        SizedBox(height: AppSpacing.xl),
        PostsPreview<Testimony>(copy: PostCopy.testimonies),
      ],
    );
  }
}

/// The newest prayer requests or testimonies: a heading with + and "View
/// all", then a carousel of cards (one with the next peeking in on phones
/// and in the tablet's side column, up to three across), or a loading,
/// error or empty state.
class PostsPreview<T extends CommunityPost> extends StatelessWidget {
  const PostsPreview({super.key, required this.copy});

  final PostCopy copy;

  void _viewAll(BuildContext context) => copy.isPrayerRequest
      ? context.navigator.openPrayerRequests()
      : context.navigator.openTestimonies();

  @override
  Widget build(BuildContext context) {
    final prayer = copy.isPrayerRequest;
    final heading = Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: LayoutBuilder(
        builder: (context, constraints) => Row(
          children: [
            // Narrow (the tablet's side column, small phones): room for the
            // title instead.
            if (constraints.maxWidth >= _minWidthForIcon) ...[
              IconTile(
                iconWidget: postKindIcon(copy),
                size: 40,
                color: prayer ? context.colors.sage : context.colors.amberDeep,
                background:
                    prayer ? context.colors.sagePale : context.colors.amberPale,
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Text(
                copy.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.text.titleLarge,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            AddCircleButton(
              tooltip: copy.shareLabel,
              onTap: () => showNewPostForm(context, copy),
            ),
            const SizedBox(width: 4),
            HomeViewAllLink(
              semanticLabel: 'View all ${copy.title.toLowerCase()}',
              onTap: () => _viewAll(context),
            ),
          ],
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        heading,
        BlocConsumer<AllPostsCubit<T>, PostListState<T>>(
          // Pray / Amen failures (the Community tab has its own cubits).
          listenWhen: (a, b) =>
              b.message != null &&
              a.messageId != b.messageId &&
              b.messageKind == PostListMessageKind.error,
          listener: (context, state) => AppToast.error(context, state.message!),
          builder: (context, state) {
            final cubit = context.read<AllPostsCubit<T>>();
            if (state.status.isLoading) {
              return CardCarousel(
                itemCount: kHomePreviewCount,
                itemBuilder: (_, __) =>
                    const PlaceholderBox(height: 176, radius: AppRadii.xl),
                minCardWidth: _minCardWidth,
                maxPerView: kHomePreviewCount,
              );
            }
            if (state.status.isFailure) {
              return AppCard(
                shadow: false,
                padding: EdgeInsets.zero,
                child: ErrorState(
                  copy.loadError,
                  centered: false,
                  onRetry: cubit.load,
                ),
              );
            }
            final posts = state.posts.take(kHomePreviewCount).toList();
            if (posts.isEmpty) return _Empty(copy: copy);
            return CardCarousel(
              itemCount: posts.length,
              itemBuilder: (context, i) => PostPreviewCard(
                post: posts[i],
                copy: copy,
                isReacting: state.reactingIds.contains(posts[i].id),
                onReact: () => cubit.react(posts[i].id),
                onTap: () => _viewAll(context),
              ),
              minCardWidth: _minCardWidth,
              maxPerView: kHomePreviewCount,
            );
          },
        ),
      ],
    );
  }
}

/// Narrowest card before the carousel shows fewer side by side.
const _minCardWidth = 260.0;

/// Narrowest heading with the icon beside the title.
const _minWidthForIcon = 340.0;

/// A prayer request / testimony on the home screen: who and when, the first
/// [kHomePostMaxLines] lines of it, then Pray / Amen at the foot. Tapping
/// the card opens the rest ([onTap]).
class PostPreviewCard extends StatelessWidget {
  const PostPreviewCard({
    super.key,
    required this.post,
    required this.copy,
    required this.isReacting,
    required this.onReact,
    required this.onTap,
  });

  final CommunityPost post;
  final PostCopy copy;
  final bool isReacting;
  final VoidCallback onReact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final name = post.isAnonymous ? 'Anonymous' : post.author.fullName;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      onTap: onTap,
      // In a carousel row of equal cards, Pray / Amen sits at the foot.
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  AppAvatar(
                    imageUrl:
                        post.isAnonymous ? null : post.author.thumbnailUrl,
                    name: name,
                    size: 32,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.titleSmall,
                        ),
                        Text(
                          DateFormats.readableDate(post.date),
                          style: context.text.labelSmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                post.body,
                maxLines: kHomePostMaxLines,
                overflow: TextOverflow.ellipsis,
                style: context.textStyles.quote,
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: ReactButton(
              copy: copy,
              hasReacted: post.hasReacted,
              isReacting: isReacting,
              onPressed: onReact,
            ),
          ),
        ],
      ),
    );
  }
}

/// "No prayer requests right now…" with a button to share one.
class _Empty extends StatelessWidget {
  const _Empty({required this.copy});

  final PostCopy copy;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      shadow: false,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(copy.emptyAll, style: context.textStyles.muted),
          const SizedBox(height: AppSpacing.md),
          SoftButton(
            label: copy.shareLabel,
            icon: Icons.add_rounded,
            onPressed: () => showNewPostForm(context, copy),
          ),
        ],
      ),
    );
  }
}

/// "View all →" beside a home section heading, spoken with what it opens.
class HomeViewAllLink extends StatelessWidget {
  const HomeViewAllLink({
    super.key,
    required this.semanticLabel,
    required this.onTap,
  });

  /// e.g. "View all prayer requests".
  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      label: semanticLabel,
      excludeSemantics: true,
      onTap: onTap,
      child: LinkButton(label: 'View all', onPressed: onTap),
    );
  }
}
