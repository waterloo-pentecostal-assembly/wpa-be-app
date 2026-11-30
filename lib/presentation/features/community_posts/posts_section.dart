import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/common/load_status.dart';
import '../../../application/community_posts/post_list_cubit.dart';
import '../../../domain/common/community_post.dart';
import '../../design_system/components.dart';
import '../../foundation/feedback/toast.dart';
import '../../foundation/navigation/app_navigator.dart';
import 'new_post_form.dart';
import 'post_card.dart';
import 'post_copy.dart';

/// Prayer requests or testimonies in the Community tab: [header] (the page
/// heading and section switcher), a share prompt, the All / Mine /
/// Answered|Archived tabs, then the cards of [tab], all in one page scroll.
/// All loads more near the end of the page.
///
/// Expects [AllPostsCubit], [MyPostsCubit] and [MyClosedPostsCubit] of [T]
/// above it. One column of cards on phones, two (masonry) on tablets.
class PostsSection<T extends CommunityPost> extends StatelessWidget {
  const PostsSection({
    super.key,
    required this.copy,
    required this.tab,
    required this.header,
    required this.onTabSelected,
  });

  final PostCopy copy;
  final PostsTab tab;
  final List<Widget> header;
  final ValueChanged<PostsTab> onTabSelected;

  @override
  Widget build(BuildContext context) => switch (tab) {
        PostsTab.all => _PostFeed<T, AllPostsCubit<T>>(section: this),
        PostsTab.mine => _PostFeed<T, MyPostsCubit<T>>(section: this),
        PostsTab.closed => _PostFeed<T, MyClosedPostsCubit<T>>(section: this),
      };
}

class _PostFeed<T extends CommunityPost, C extends PostListCubit<T>>
    extends StatefulWidget {
  const _PostFeed({required this.section});

  final PostsSection<T> section;

  @override
  State<_PostFeed<T, C>> createState() => _PostFeedState<T, C>();
}

class _PostFeedState<T extends CommunityPost, C extends PostListCubit<T>>
    extends State<_PostFeed<T, C>> {
  static const _scrollThreshold = 200.0;

  final _scrollController = ScrollController();

  PostsSection<T> get _section => widget.section;
  PostCopy get _copy => _section.copy;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    final position = _scrollController.position;
    if (position.maxScrollExtent - position.pixels > _scrollThreshold) return;
    final cubit = context.read<C>();
    if (cubit is AllPostsCubit<T>) cubit.loadMore();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onMenu(C cubit, T post, PostMenuAction action) {
    switch (action) {
      case PostMenuAction.delete:
        cubit.deletePost(post.id);
      case PostMenuAction.close:
        cubit.closePost(post.id);
      case PostMenuAction.report:
        cubit.reportPost(post.id);
    }
  }

  Widget _trailing(C cubit, PostListState<T> state, T post) {
    if (cubit is AllPostsCubit<T>) {
      return ReactButton(
        copy: _copy,
        hasReacted: post.hasReacted,
        isReacting: state.reactingIds.contains(post.id),
        onPressed: () => cubit.react(post.id),
      );
    }
    return ReactionIndicator(post: post, copy: _copy);
  }

  Widget _card(C cubit, PostListState<T> state, T post) => PostCard(
        key: ValueKey(post.id),
        post: post,
        copy: _copy,
        trailing: _trailing(cubit, state, post),
        onMenuAction: (a) => _onMenu(cubit, post, a),
      );

  List<Widget> _content(C cubit, PostListState<T> state) {
    if (state.status.isLoading) {
      return const [
        Padding(
          padding: EdgeInsets.all(AppSpacing.xxl),
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }
    if (state.status.isFailure) {
      return [
        SizedBox(
          width: double.infinity,
          child: ErrorState(
            _copy.loadError,
            centered: false,
            onRetry: cubit.load,
          ),
        ),
      ];
    }
    final posts = state.posts;
    if (posts.isEmpty) {
      return [
        SizedBox(
          width: double.infinity,
          child: AppCard(
            shadow: false,
            child: EmptyState(
              _copy.emptyFor(_section.tab),
              iconWidget: postKindIcon(_copy),
            ),
          ),
        ),
      ];
    }
    return [
      // Two columns from about 620 wide, each card under the shorter one.
      AdaptiveWrapGrid(
        maxColumns: 2,
        children: [for (final post in posts) _card(cubit, state, post)],
      ),
      const SizedBox(height: AppSpacing.md),
      if (state.isLoadingMore)
        const Padding(
          padding: EdgeInsets.all(AppSpacing.lg),
          child: Center(child: CircularProgressIndicator()),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<C, PostListState<T>>(
      listenWhen: (a, b) => b.message != null && a.messageId != b.messageId,
      listener: (context, state) =>
          state.messageKind == PostListMessageKind.error
              ? AppToast.error(context, state.message!)
              : AppToast.info(context, state.message!),
      builder: (context, state) {
        final cubit = context.read<C>();
        return PageScrollView(
          controller: _scrollController,
          onRefresh: cubit.refresh,
          children: [
            ..._section.header,
            if (_section.tab != PostsTab.closed) ...[
              _SharePrompt(copy: _copy),
              const SizedBox(height: AppSpacing.md),
            ],
            SegmentedTabs<PostsTab>(
              options: [
                for (final t in PostsTab.values)
                  SegmentOption(value: t, label: _copy.tabs[t.index]),
              ],
              selected: _section.tab,
              onChanged: (t) {
                if (t != _section.tab) _section.onTabSelected(t);
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            ..._content(cubit, state),
          ],
        );
      },
    );
  }
}

/// "How can we pray with you?" prompt that opens the new post form.
class _SharePrompt extends StatelessWidget {
  const _SharePrompt({required this.copy});

  final PostCopy copy;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
      decoration: BoxDecoration(
        color: context.colors.sagePale,
        borderRadius: BorderRadius.circular(AppRadii.xl),
        border: Border.all(color: context.colors.sageSoft),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Eyebrow('Your church family'),
                const SizedBox(height: 4),
                Text(
                  copy.isPrayerRequest
                      ? 'How can we pray with you?'
                      : 'Where have you seen God at work?',
                  style: context.text.titleLarge,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          FilledButton.icon(
            onPressed: () => showNewPostForm(context, copy),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Share'),
          ),
        ],
      ),
    );
  }
}
