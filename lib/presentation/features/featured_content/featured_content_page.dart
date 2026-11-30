import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/bible/scripture_cubit.dart';
import '../../../application/common/load_status.dart';
import '../../../application/featured_content/featured_content_detail_cubit.dart';
import '../../../domain/bible_series/entities.dart';
import '../../../domain/featured_content/entities.dart';
import '../../design_system/components.dart';
import '../../foundation/feedback/toast.dart';
import '../bible_series/bodies/scripture_body.dart';
import '../bible_series/scripture/verse_action_bar.dart';
import '../engage/widgets/featured_content_cards.dart';

/// A featured item, with its passage in the Bible reader (version, verse
/// selection, save, notes, compare, copy, as on a series day). A featured
/// verse: the passage, then its full note. A pastor's encouragement: the
/// pastor, the full message, then the passage. Expects a
/// [FeaturedContentDetailCubit] above it.
///
/// One reading column (max [kReadingMaxWidth]) centred on every width, with
/// the verse actions as the bottom bar while verses are selected.
class FeaturedContentPage extends StatelessWidget {
  const FeaturedContentPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<FeaturedContentDetailCubit, FeaturedContentDetailState>(
      builder: (context, state) {
        final cubit = context.read<FeaturedContentDetailCubit>();
        final content = state.content;
        final scripture = cubit.scripture;
        if (state.status.isSuccess && content != null && scripture != null) {
          return BlocProvider.value(
            value: scripture,
            child: _Loaded(content: content),
          );
        }
        return Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                AppHeader(
                  title: 'Featured',
                  small: true,
                  onBack: () => Navigator.maybePop(context),
                ),
                Expanded(
                  child: state.status.isFailure
                      ? ErrorState(
                          state.errorMessage ?? 'Unable to load this content',
                          onRetry: cubit.load,
                        )
                      : const LoadingState(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Loaded extends StatelessWidget {
  const _Loaded({required this.content});

  final FeaturedContent content;

  void _back(BuildContext context) {
    // Back first clears a verse selection.
    final scripture = context.read<ScriptureCubit>();
    if (scripture.state.selectedVerseIds.isNotEmpty) {
      scripture.clearSelection();
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final gutter = context.pageGutter;
    final passage = SizedBox(
      width: double.infinity,
      child: ScriptureBodyView(
        body: ScriptureBody(passageIds: [content.passageId]),
      ),
    );
    final (eyebrow, title, children) = switch (content) {
      final FeaturedVerse verse => (
          'A moment to pause',
          'Featured verse',
          [
            passage,
            if (verse.note.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xl),
              SizedBox(width: double.infinity, child: _Note(verse.note)),
            ],
          ],
        ),
      final PastorsEncouragement e => (
          "Pastor's encouragement",
          e.title,
          [
            if (e.author != null) ...[
              PastorByline(
                author: e.author,
                avatarSize: 44,
                showLabel: false,
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
            SelectableText(
              e.body,
              style: context.textStyles.reading
                  .copyWith(fontSize: 19, height: 1.6),
            ),
            const SizedBox(height: AppSpacing.xxl),
            passage,
          ],
        ),
    };
    return BlocListener<ScriptureCubit, ScriptureState>(
      listenWhen: (a, b) => a.messageId != b.messageId && b.message != null,
      listener: (context, state) => state.messageIsError
          ? AppToast.error(context, state.message!)
          : AppToast.info(context, state.message!),
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _back(context);
        },
        child: Scaffold(
          bottomNavigationBar: const VerseActionBar(),
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                AppHeader(
                  title: title,
                  eyebrow: eyebrow,
                  small: true,
                  onBack: () => _back(context),
                ),
                Expanded(
                  child: PageScrollView(
                    maxWidth: kReadingMaxWidth,
                    safeTop: false,
                    padding:
                        EdgeInsets.fromLTRB(gutter, AppSpacing.lg, gutter, 48),
                    children: children,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The featured verse's full note.
class _Note extends StatelessWidget {
  const _Note(this.note);

  final String note;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: context.colors.sagePale,
      borderColor: context.colors.sageLine,
      shadow: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Eyebrow('Note'),
          const SizedBox(height: AppSpacing.sm),
          SelectableText(
            note,
            style: context.text.bodyLarge?.copyWith(height: 1.6),
          ),
        ],
      ),
    );
  }
}
