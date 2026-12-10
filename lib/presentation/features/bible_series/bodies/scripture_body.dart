import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../application/bible/scripture_cubit.dart';
import '../../../../application/common/load_status.dart';
import '../../../../domain/bible/exceptions.dart';
import '../../../../domain/bible_series/entities.dart';
import '../../../design_system/components.dart';
import '../scripture/bible_version_picker.dart';
import '../scripture/passage_view.dart';
import '../scripture/reading_settings.dart';

/// The scripture passages of a [ScriptureBody], loaded from the Bible API
/// by the [ScriptureCubit] above it: a reader toolbar with the text
/// settings (Aa) and version buttons, a hint, the passages and their
/// copyright.
class ScriptureBodyView extends StatelessWidget {
  const ScriptureBodyView({super.key, required this.body});

  final ScriptureBody body;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          margin: const EdgeInsets.only(top: AppSpacing.sm),
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: context.colors.line)),
          ),
          child: const Row(
            children: [
              Expanded(child: Eyebrow('Bible reader')),
              SizedBox(width: AppSpacing.md),
              ReadingSettingsButton(),
              SizedBox(width: AppSpacing.sm),
              BibleVersionButton(),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.md),
          child: Text(
            'Tap a verse to save it, compare versions or add a private '
            'note. Tap more verses to select a passage.',
            style: context.text.bodySmall,
          ),
        ),
        for (final id in body.passageIds) _Passage(passageId: id),
        _Copyright(passageIds: body.passageIds),
      ],
    );
  }
}

/// The current version's abbreviation (e.g. `KJV ▾`) as a pill; opens the
/// version picker. Hidden until the version is known.
class BibleVersionButton extends StatelessWidget {
  const BibleVersionButton({super.key});

  @override
  Widget build(BuildContext context) {
    final label = context.select((ScriptureCubit c) {
      final s = c.state;
      return s.bibleId == null ? null : s.abbreviationOf(s.bibleId);
    });
    if (label == null) return const SizedBox.shrink();
    return Material(
      color: context.colors.surface,
      shape: StadiumBorder(side: BorderSide(color: context.colors.line)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: () {
          final cubit = context.read<ScriptureCubit>();
          showBibleVersionPicker(
            context,
            source: cubit,
            versionsOf: (s) => (status: s.versionsStatus, versions: s.versions),
            onRetry: cubit.retryVersions,
            selectedId: cubit.state.preferredBibleId,
            showSeriesVersion: cubit.state.seriesBibleId != null,
            seriesBibleId: cubit.state.seriesBibleId,
            onSelected: cubit.selectBible,
          );
        },
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 7, 6, 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.menu_book_outlined,
                size: 16,
                color: context.colors.sage,
              ),
              const SizedBox(width: 6),
              Text(
                label.isEmpty ? 'Version' : label,
                style: context.text.labelMedium?.copyWith(
                  color: context.colors.sage,
                ),
              ),
              Icon(
                Icons.arrow_drop_down,
                size: 20,
                color: context.colors.sage,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Passage extends StatelessWidget {
  const _Passage({required this.passageId});

  final String passageId;

  @override
  Widget build(BuildContext context) {
    final load =
        context.select((ScriptureCubit c) => c.state.passages[passageId]);
    final passage = load?.passage;
    if (passage != null) return PassageView(passage: passage);
    if (load != null && load.notFound) {
      return const ErrorState(kPassageNotFoundMessage, centered: false);
    }
    if (load?.status == LoadStatus.failure) {
      return ErrorState(
        'Unable to load scripture',
        centered: false,
        onRetry: () => context.read<ScriptureCubit>().retryPassage(passageId),
      );
    }
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
      child: LoadingState(),
    );
  }
}

/// The copyright of the loaded passages, each distinct notice once.
class _Copyright extends StatelessWidget {
  const _Copyright({required this.passageIds});

  final List<String> passageIds;

  @override
  Widget build(BuildContext context) {
    final passages = context.select((ScriptureCubit c) => c.state.passages);
    final notices = {
      for (final id in passageIds)
        if (passages[id]?.passage?.copyright case final c? when c.isNotEmpty) c,
    };
    if (notices.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: Text(notices.join('\n'), style: context.text.bodySmall),
    );
  }
}
