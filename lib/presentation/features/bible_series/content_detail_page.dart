import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/bible/scripture_cubit.dart';
import '../../../application/common/load_status.dart';
import '../../../application/completions/content_detail_cubit.dart';
import '../../../domain/bible_series/entities.dart';
import '../../design_system/components.dart';
import '../../foundation/feedback/toast.dart';
import '../../foundation/formatting/dates.dart';
import 'bodies/audio_body.dart';
import 'bodies/image_input_body.dart';
import 'bodies/link_body.dart';
import 'bodies/question_body.dart';
import 'bodies/scripture_body.dart';
import 'bodies/simple_bodies.dart';
import 'bodies/video_body.dart';
import 'completion_button.dart';
import 'scripture/verse_action_bar.dart';

/// A content of a series day (READ, REFLECT, ...). Expects a
/// [ContentDetailCubit] and a [ScriptureCubit] above it; the scripture is
/// loaded once the content is. [contentType] is shown while loading.
///
/// One reading column (max [kReadingMaxWidth]) centred on every width, with
/// the "when you're ready" completion section at the end and the verse
/// actions as the bottom bar while verses are selected.
class ContentDetailPage extends StatelessWidget {
  const ContentDetailPage({super.key, required this.contentType});

  final String contentType;

  void _back(BuildContext context) {
    // Back first clears a verse selection.
    final scripture = context.read<ScriptureCubit>();
    if (scripture.state.selectedVerseIds.isNotEmpty) {
      scripture.clearSelection();
      return;
    }
    if (context.read<ContentDetailCubit>().requestExit()) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<ContentDetailCubit, ContentDetailState>(
          listenWhen: (a, b) => a.effectId != b.effectId && b.effect != null,
          listener: (context, state) => _showEffect(context, state),
        ),
        BlocListener<ContentDetailCubit, ContentDetailState>(
          listenWhen: (a, b) => !a.status.isSuccess && b.status.isSuccess,
          listener: (context, state) => context
              .read<ScriptureCubit>()
              .load(state.content!.scripturePassageIds),
        ),
        BlocListener<ScriptureCubit, ScriptureState>(
          listenWhen: (a, b) => a.messageId != b.messageId && b.message != null,
          listener: (context, state) => state.messageIsError
              ? AppToast.error(context, state.message!)
              : AppToast.info(context, state.message!),
        ),
      ],
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _back(context);
        },
        child: Scaffold(
          bottomNavigationBar: const VerseActionBar(),
          body: SafeArea(
            bottom: false,
            child: BlocBuilder<ContentDetailCubit, ContentDetailState>(
              buildWhen: (a, b) => a.status != b.status || a.series != b.series,
              builder: (context, state) {
                final content = state.content;
                return Column(
                  children: [
                    AppHeader(
                      title: _displayType(content?.contentType ?? contentType),
                      eyebrow: content == null ? null : _eyebrow(state),
                      small: true,
                      onBack: () => _back(context),
                    ),
                    if (state.status.isFailure)
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: context.pageGutter,
                          vertical: AppSpacing.lg,
                        ),
                        child: Align(
                          alignment: Alignment.topLeft,
                          child: Text(
                            'Error: ${state.errorMessage}',
                            style: context.textStyles.muted,
                          ),
                        ),
                      )
                    else if (state.status.isSuccess)
                      Expanded(child: _ContentBodies(content: content!)),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  /// `REFLECT` -> `Reflect`, for the serif header.
  static String _displayType(String type) {
    final t = type.trim();
    if (t.isEmpty) return t;
    return t
        .toLowerCase()
        .split(' ')
        .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }

  /// `DAY 1 · 2 MAR 2026 · GOSPEL OF JOHN` from what is loaded.
  static String _eyebrow(ContentDetailState state) {
    final content = state.content!;
    return [
      content.title,
      DateFormats.shortDate(content.date),
      state.series?.title ?? '',
    ].where((p) => p.trim().isNotEmpty).join(' · ');
  }

  static void _showEffect(BuildContext context, ContentDetailState state) {
    switch (state.effect!) {
      case ContentDetailEffect.noResponses:
        showMessageDialog(
          context,
          title: 'No responses found',
          message: 'Please fill out responses before completing',
        );
      case ContentDetailEffect.savedAsDraft:
        showMessageDialog(
          context,
          title: 'Response(s) Saved as Draft',
          message: 'You can now exit this page and work on it later',
        );
      case ContentDetailEffect.uploadInProgress:
        showMessageDialog(
          context,
          title: 'Uploading Image in Progress',
          message: 'Must wait for image to uplaod before exiting this page',
        );
      case ContentDetailEffect.actionError:
        AppToast.error(context, state.actionError ?? '');
    }
  }
}

class _ContentBodies extends StatelessWidget {
  const _ContentBodies({required this.content});

  final SeriesContent content;

  @override
  Widget build(BuildContext context) {
    final gutter = context.pageGutter;
    return PageScrollView(
      maxWidth: kReadingMaxWidth,
      safeTop: false,
      padding: EdgeInsets.fromLTRB(gutter, AppSpacing.xl, gutter, 48),
      children: [
        for (var i = 0; i < content.body.length; i++)
          if (content.body[i] is! EmptyBody)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.lg),
              // Fill the reading column (children get loose widths).
              child: SizedBox(
                width: double.infinity,
                child: _body(i, content.body[i]),
              ),
            ),
        const SizedBox(width: double.infinity, child: CompletionButton()),
      ],
    );
  }

  Widget _body(int index, SeriesContentBody body) => switch (body) {
        AudioBody() => AudioBodyView(body: body, bodyIndex: index),
        TextBody() => TextBodyView(body: body),
        ScriptureBody() => ScriptureBodyView(body: body),
        QuestionBody() => QuestionBodyView(body: body, bodyIndex: index),
        ImageInputBody() => ImageInputBodyView(bodyIndex: index),
        LinkBody() => LinkBodyView(body: body),
        VideoBody() => VideoBodyView(body: body),
        TitleBody() => TitleBodyView(body: body),
        DividerBody() => const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Divider(),
          ),
        EmptyBody() => const SizedBox.shrink(),
      };
}
