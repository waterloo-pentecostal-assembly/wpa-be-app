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

/// Prayer requests / testimonies: All, My open and My closed tabs.
///
/// Expects [AllPostsCubit], [MyPostsCubit] and [MyClosedPostsCubit] of [T]
/// above it. One column of cards on phones, two on tablets.
class PostsPage<T extends CommunityPost> extends StatelessWidget {
  const PostsPage({super.key, required this.copy, required this.initialTab});

  final PostCopy copy;
  final PostsTab initialTab;

  @override
  Widget build(BuildContext context) {
    final gutter = context.pageGutter;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: DefaultTabController(
          length: 3,
          initialIndex: initialTab.index,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppHeader(
                title: copy.title,
                eyebrow: copy.isPrayerRequest
                    ? 'Pray together'
                    : 'Celebrate together',
                trailing: AddCircleButton(
                  tooltip: copy.newPostHint,
                  onTap: () => showNewPostForm(context, copy),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(gutter, 16, gutter, 4),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: kPageMaxWidth),
                    child: PillTabBar(tabs: copy.tabs),
                  ),
                ),
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    _PostList<T, AllPostsCubit<T>>(
                      copy: copy,
                      paged: true,
                      showShare: true,
                    ),
                    _PostList<T, MyPostsCubit<T>>(copy: copy, showShare: true),
                    _PostList<T, MyClosedPostsCubit<T>>(copy: copy),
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

class _PostList<T extends CommunityPost, C extends PostListCubit<T>>
    extends StatefulWidget {
  const _PostList({
    required this.copy,
    this.paged = false,
    this.showShare = false,
  });

  final PostCopy copy;
  final bool paged;

  /// Show the "share" prompt above the cards.
  final bool showShare;

  @override
  State<_PostList<T, C>> createState() => _PostListState<T, C>();
}

class _PostListState<T extends CommunityPost, C extends PostListCubit<T>>
    extends State<_PostList<T, C>> with AutomaticKeepAliveClientMixin {
  static const _scrollThreshold = 200.0;

  /// Content width from which cards sit two per row.
  static const _twoColumnWidth = 620.0;
  final _scrollController = ScrollController();

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    if (widget.paged) _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    final position = _scrollController.position;
    if (position.maxScrollExtent - position.pixels <= _scrollThreshold) {
      final cubit = context.read<C>();
      if (cubit is AllPostsCubit<T>) cubit.loadMore();
    }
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
        copy: widget.copy,
        hasReacted: post.hasReacted,
        isReacting: state.reactingIds.contains(post.id),
        onPressed: () => cubit.react(post.id),
      );
    }
    return ReactionIndicator(post: post, copy: widget.copy);
  }

  Widget _card(C cubit, PostListState<T> state, T post) => PostCard(
        key: ValueKey(post.id),
        post: post,
        copy: widget.copy,
        trailing: _trailing(cubit, state, post),
        onMenuAction: (a) => _onMenu(cubit, post, a),
      );

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final gutter = context.pageGutter;
    return BlocConsumer<C, PostListState<T>>(
      listenWhen: (a, b) => b.message != null && a.messageId != b.messageId,
      listener: (context, state) =>
          state.messageKind == PostListMessageKind.error
              ? AppToast.error(context, state.message!)
              : AppToast.info(context, state.message!),
      builder: (context, state) {
        if (state.status.isLoading) return const LoadingState();
        if (state.status.isFailure) {
          return Padding(
            padding: EdgeInsets.symmetric(horizontal: gutter - 16),
            child: ErrorState(widget.copy.loadError, centered: false),
          );
        }
        final cubit = context.read<C>();
        return LayoutBuilder(
          builder: (context, constraints) {
            final content =
                (constraints.maxWidth - 2 * gutter).clamp(0.0, kPageMaxWidth);
            final columns = content >= _twoColumnWidth ? 2 : 1;
            final posts = state.posts;
            final rows = (posts.length / columns).ceil();
            final lead = widget.showShare ? 1 : 0;
            return RefreshIndicator(
              onRefresh: cubit.refresh,
              child: ListView.builder(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(gutter, 16, gutter, 40),
                itemCount: lead + rows,
                itemBuilder: (context, i) {
                  final Widget child;
                  if (i < lead) {
                    child = _SharePrompt(copy: widget.copy);
                  } else {
                    final start = (i - lead) * columns;
                    child = Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var c = 0; c < columns; c++) ...[
                          if (c > 0) const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: start + c < posts.length
                                ? _card(cubit, state, posts[start + c])
                                : const SizedBox.shrink(),
                          ),
                        ],
                      ],
                    );
                  }
                  return Center(
                    child: ConstrainedBox(
                      constraints:
                          const BoxConstraints(maxWidth: kPageMaxWidth),
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.md),
                        child: child,
                      ),
                    ),
                  );
                },
              ),
            );
          },
        );
      },
    );
  }
}

/// "What's on your heart?" prompt that opens the new post form.
class _SharePrompt extends StatelessWidget {
  const _SharePrompt({required this.copy});

  final PostCopy copy;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
      decoration: BoxDecoration(
        color: AppColors.sagePale,
        borderRadius: BorderRadius.circular(AppRadii.xl),
        border: Border.all(color: AppColors.sageSoft),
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
