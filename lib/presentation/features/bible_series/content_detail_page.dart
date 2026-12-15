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
      child: _ExitScope(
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
                      onBack: () => Navigator.maybePop(context),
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
          title: 'Response(s) saved as draft',
          message: 'You can now exit this page and work on it later',
        );
      case ContentDetailEffect.uploadInProgress:
        showMessageDialog(
          context,
          title: 'Image upload in progress',
          message: 'Must wait for image to uplaod before exiting this page',
        );
      case ContentDetailEffect.actionError:
        AppToast.error(context, state.actionError ?? '');
    }
  }
}

/// Leaving the screen. Back (header, system, or the iOS edge swipe) closes
/// it, except that it first clears a verse selection and is blocked while an
/// image uploads. On the way out the responses are saved as a draft.
class _ExitScope extends StatelessWidget {
  const _ExitScope({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final selecting = context
        .select((ScriptureCubit c) => c.state.selectedVerseIds.isNotEmpty);
    final uploading =
        context.select((ContentDetailCubit c) => c.state.isUploading);
    return PopScope(
      // Blocking pops also turns off the iOS swipe, so only when needed.
      canPop: !selecting && !uploading,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          final exit = context.read<ContentDetailCubit>().requestExit();
          if (exit == ContentExit.savingDraft) {
            AppToast.info(context, 'Draft saved');
          }
        } else if (selecting) {
          context.read<ScriptureCubit>().clearSelection();
        } else {
          // Shows why (the upload dialog).
          context.read<ContentDetailCubit>().requestExit();
        }
      },
      child: child,
    );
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
